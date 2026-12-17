#!/usr/bin/env bash
# ============================================================
# Template: full-sheet data audit with one Gemini request
# Requirements: Python 3 (standard library only) and a Gemini API key.
# Usage: GEMINI_API_KEY=... bash 14_gemini_sheet_audit.sh sheet.xlsx [out-dir]
# Options (env vars):
#   GEMINI_MODEL        model id (default: gemini-3.5-flash; gemini-4-hydrogen is stronger but has a 20 req/day free quota)
#   GEMINI_AUDIT_SHEET  sheet name to export (default: every sheet, one CSV each)
#   GEMINI_AUDIT_FILE   send the original .xlsx as a document part too (1 = yes, default 0)
#   GEMINI_AUDIT_DATES  "production-column,shelf-life-column" to add computed expiry/withdrawal/remaining-days columns
#   GEMINI_AUDIT_FIND  minimum findings to ask for (default: 25)
#   GEMINI_AUDIT_PROMPT path to a custom prompt file (default: built-in audit prompt)
# Example: GEMINI_API_KEY=... bash 14_gemini_sheet_audit.sh master.xlsx audit/
# Example: GEMINI_API_KEY=... GEMINI_AUDIT_DATES='تاريخ الإنتاج,مدة الصلاحية (بالشهر)' bash 14_gemini_sheet_audit.sh master.xlsx audit/
# Output: <out-dir>/<sheet>.csv, <out-dir>/answer.json, <out-dir>/metrics.json
# Notes:
#   - One request carries the whole sheet. Nothing is chunked, so a finding that spans
#     two distant rows still gets seen. The model never edits the file: this is read-only.
#   - xlsx is unzipped with the standard library. A cell that holds a formula and has no
#     cached value arrives empty; pass GEMINI_AUDIT_DATES (and/or export from Excel first)
#     so the model still sees the computed dates.
#   - The model writes findings as JSON; this script only saves and counts them.
#   - Free-tier quotas are per model per day and reset on a fixed clock. A 429 is not
#     retried here: it prints the model's own reset time. A 503 is the model being busy,
#     so retry later rather than in a tight loop.
# Docs: https://ai.google.dev/gemini-api/docs and https://ai.google.dev/gemini-api/docs/rate-limits
# ============================================================
set -euo pipefail

INPUT="${1:?usage: $0 <sheet.xlsx|sheet.csv> [out-dir]}"
OUT_DIR="${2:-audit}"
MODEL="${GEMINI_MODEL:-gemini-3.5-flash}"
SHEET="${GEMINI_AUDIT_SHEET:-}"
SEND_FILE="${GEMINI_AUDIT_FILE:-0}"
DATES="${GEMINI_AUDIT_DATES:-}"
MIN_FINDINGS="${GEMINI_AUDIT_FIND:-25}"
PROMPT_FILE="${GEMINI_AUDIT_PROMPT:-}"
: "${GEMINI_API_KEY:?لازم تحدد GEMINI_API_KEY في متغيرات البيئة}"

mkdir -p "$OUT_DIR"

python3 - "$INPUT" "$OUT_DIR" "$MODEL" "$SHEET" "$SEND_FILE" "$DATES" "$MIN_FINDINGS" "$PROMPT_FILE" <<'PY'
import base64
import csv
import datetime
import io
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
import zipfile
from pathlib import Path
import xml.etree.ElementTree as ET

input_path = Path(sys.argv[1])
out_dir = Path(sys.argv[2])
model = sys.argv[3]
wanted_sheet = sys.argv[4].strip()
send_file = sys.argv[5].strip() in ("1", "true", "yes")
dates_spec = sys.argv[6].strip()
min_findings = int(sys.argv[7] or 25)
prompt_file = sys.argv[8].strip()
api_key = os.environ["GEMINI_API_KEY"]

if not input_path.is_file():
    raise SystemExit(f"input file not found: {input_path}")

NS = {
    "m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main",
    "r": "http://schemas.openxmlformats.org/officeDocument/2006/relationships",
}


def col_index(ref):
    letters = re.match(r"([A-Z]+)", ref or "A").group(1)
    n = 0
    for ch in letters:
        n = n * 26 + (ord(ch) - 64)
    return n - 1


DATE_FMT_IDS = set(range(14, 23)) | set(range(45, 48))


def date_styles(zf, names):
    """Style indexes whose number format is a date, so serial numbers come out as dates."""
    if "xl/styles.xml" not in names:
        return set()
    root = ET.fromstring(zf.read("xl/styles.xml"))
    custom = {}
    for fmt in root.findall("m:numFmts/m:numFmt", NS):
        code = (fmt.get("formatCode") or "").lower()
        code = re.sub(r'\[[^\]]*\]|"[^"]*"', "", code)
        if re.search(r"[ymd]", code):
            custom[int(fmt.get("numFmtId"))] = True
    styles = set()
    for index, xf in enumerate(root.findall("m:cellXfs/m:xf", NS)):
        num_fmt = int(xf.get("numFmtId") or 0)
        if num_fmt in DATE_FMT_IDS or custom.get(num_fmt):
            styles.add(index)
    return styles


def serial_to_date(text):
    try:
        serial = float(text)
    except (TypeError, ValueError):
        return text
    if serial < 20000 or serial > 80000:
        return text
    return (datetime.date(1899, 12, 30) + datetime.timedelta(days=int(serial))).isoformat()


def xlsx_to_sheets(path):
    """Return [(sheet_name, header_row_index, rows)] using only the standard library."""
    with zipfile.ZipFile(path) as zf:
        names = set(zf.namelist())
        dates = date_styles(zf, names)
        shared = []
        if "xl/sharedStrings.xml" in names:
            root = ET.fromstring(zf.read("xl/sharedStrings.xml"))
            for si in root.findall("m:si", NS):
                shared.append("".join(t.text or "" for t in si.iter("{%s}t" % NS["m"])))
        rels = {}
        if "xl/_rels/workbook.xml.rels" in names:
            for rel in ET.fromstring(zf.read("xl/_rels/workbook.xml.rels")):
                rels[rel.get("Id")] = rel.get("Target")
        book = ET.fromstring(zf.read("xl/workbook.xml"))
        sheets = []
        for sheet in book.findall("m:sheets/m:sheet", NS):
            name = sheet.get("name")
            target = rels.get(sheet.get("{%s}id" % NS["r"]), "")
            target = target.lstrip("/")
            if not target.startswith("xl/"):
                target = "xl/" + target
            if target not in names:
                continue
            grid = []
            root = ET.fromstring(zf.read(target))
            for row in root.findall("m:sheetData/m:row", NS):
                cells = {}
                for cell in row.findall("m:c", NS):
                    ref = cell.get("r") or ""
                    idx = col_index(ref)
                    ctype = cell.get("t")
                    value = cell.find("m:v", NS)
                    inline = cell.find("m:is", NS)
                    if ctype == "s" and value is not None:
                        text = shared[int(value.text)] if value.text else ""
                    elif ctype == "inlineStr" and inline is not None:
                        text = "".join(t.text or "" for t in inline.iter("{%s}t" % NS["m"]))
                    elif ctype == "str" and value is not None:
                        text = value.text or ""
                    elif value is not None and value.text is not None:
                        text = value.text
                        if ctype in (None, "n") and cell.get("s") is not None and int(cell.get("s")) in dates:
                            text = serial_to_date(text)
                        elif ctype is None:
                            try:
                                num = float(text)
                                if num.is_integer() and abs(num) < 1e6 and "." not in text:
                                    text = str(int(num))
                            except ValueError:
                                pass
                    else:
                        text = ""
                    if cell.find("m:f", NS) is not None and not text:
                        text = ""  # formula with no cached value
                    cells[idx] = text
                width = (max(cells) + 1) if cells else 0
                grid.append([cells.get(i, "") for i in range(width)])
            if not grid:
                continue
            # header = first row with 3 or more non-empty cells
            header_idx = 0
            for i, row in enumerate(grid[:10]):
                if sum(1 for v in row if str(v).strip()) >= 3:
                    header_idx = i
                    break
            width = max(len(r) for r in grid)
            header = [str(grid[header_idx][i]).strip() if i < len(grid[header_idx]) else "" for i in range(width)]
            rows = []
            for row in grid[header_idx + 1:]:
                if not any(str(v).strip() for v in row):
                    continue
                rows.append([str(row[i]) if i < len(row) else "" for i in range(width)])
            sheets.append((name, header_idx + 2, header, rows))
        return sheets


def parse_date(text):
    text = str(text or "").strip()
    for fmt in ("%Y-%m-%d", "%d/%m/%Y", "%m/%d/%Y", "%Y-%m-%dT%H:%M:%S", "%d-%m-%Y"):
        try:
            return datetime.datetime.strptime(text[:19], fmt).date()
        except ValueError:
            continue
    return None


def add_months(day, months):
    month = day.month - 1 + months
    year = day.year + month // 12
    month = month % 12 + 1
    last = [31, 29 if year % 4 == 0 and (year % 100 != 0 or year % 400 == 0) else 28,
            31, 30, 31, 30, 31, 31, 30, 31, 30, 31][month - 1]
    return datetime.date(year, month, min(day.day, last))


sheets = []
if input_path.suffix.lower() == ".csv":
    with input_path.open(encoding="utf-8-sig", newline="") as handle:
        table = list(csv.reader(handle))
    header = table[0] if table else []
    sheets.append((input_path.stem, 1, header, table[1:]))
else:
    sheets = xlsx_to_sheets(input_path)
if not sheets:
    raise SystemExit("no sheet data found in the input file")

if wanted_sheet:
    sheets = [s for s in sheets if s[0] == wanted_sheet]
    if not sheets:
        raise SystemExit(f"sheet not found: {wanted_sheet}")

today = datetime.date.today()
summary_lines = []
csv_texts = []
for name, first_row, header, rows in sheets:
    prod_col = shelf_col = None
    if dates_spec:
        parts = [p.strip() for p in dates_spec.split(",")]
        if len(parts) == 2 and parts[0] in header and parts[1] in header:
            prod_col, shelf_col = header.index(parts[0]), header.index(parts[1])
    out_header = list(header)
    if prod_col is not None:
        out_header += ["computed_expiry", "computed_withdrawal", "days_remaining"]
    buffer = io.StringIO()
    writer = csv.writer(buffer)
    writer.writerow(out_header)
    for row in rows:
        out_row = list(row)
        if prod_col is not None:
            produced = parse_date(row[prod_col])
            try:
                months = int(float(row[shelf_col]))
            except (ValueError, IndexError):
                months = None
            if produced and months:
                expiry = add_months(produced, months)
                out_row += [expiry.isoformat(), add_months(expiry, -1).isoformat(), (expiry - today).days]
            else:
                out_row += ["", "", ""]
        writer.writerow(out_row)
    safe_name = re.sub(r"[^\w\-]+", "_", name) or "sheet"
    path = out_dir / f"{safe_name}.csv"
    path.write_text(buffer.getvalue(), encoding="utf-8")
    csv_texts.append((name, first_row, len(rows), len(header), buffer.getvalue()))
    summary_lines.append(f"- sheet «{name}»: header on row {first_row}, {len(rows)} data rows, {len(header)} columns")

if prompt_file:
    prompt = Path(prompt_file).read_text(encoding="utf-8")
else:
    prompt = f"""أنت مدقق بيانات. راجع الجدول المرفق كاملًا (كل الصفوف، مش عينة) واستخرج المشاكل الحقيقية في خمسة محاور:
1) تناقضات بين الأعمدة: قيمة عمود تخالف عمودًا آخر يوصف نفس الشيء، أو تخرج عن قاعدة العمل المذكورة.
2) صفوف ناقصة البيانات: خلايا مطلوبة فاضية أو فيها «غير محدد».
3) تصنيفات غير منطقية: تصنيف لا يناسب المادة الفعالة أو الاستخدام، أو مسميات تصنيف غير موحدة لنفس المعنى.
4) تكرار: كود أو اسم أو باركود مكرر، وأسماء شبه متطابقة (فرق حرف أو همزة أو مسافة) لنفس المادة والشركة.
5) أرقام غير متسقة: تواريخ، صلاحية، أسعار، وحدات، كميات.

قواعد:
- لكل ملاحظة اذكر رقم الصف كما في الملف، والمفتاح (الكود) واسم الصنف، والأعمدة، والقيم كما هي حرفيًا، وسبب المشكلة، والإصلاح المقترح.
- ادمج المتكرر من نفس النوع في ملاحظة واحدة واذكر كل أرقام الصفوف المتأثرة.
- لا تخترع بيانات غير موجودة، ولا تعتبر الفارغ المقصود خطأ.
- رتّب من الأهم للأقل أهمية للمحاسبة والجرد.
- اكتب الشرح بالعربية، وأخرج JSON فقط بالشكل:
{{"rows_scanned": N, "summary": {{"تناقضات": n, "نواقص": n, "تصنيف": n, "تكرار": n, "أرقام": n}}, "findings": [{{"rank": 1, "axis": "...", "severity": "حرج|عالي|متوسط|منخفض", "row": N, "code": "...", "item": "...", "columns": ["..."], "found": "...", "problem": "...", "fix": "...", "affected_rows": [N]}}]}}
أخرج {min_findings} ملاحظة على الأقل إن وُجدت."""

parts = [{"text": prompt + "\n\n" + "\n".join(summary_lines)}]
if send_file and input_path.suffix.lower() != ".csv":
    mime = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
    parts.append({"inline_data": {"mime_type": mime, "data": base64.b64encode(input_path.read_bytes()).decode("ascii")}})
for name, _first_row, _rows, _cols, text in csv_texts:
    parts.append({"text": f"=== CSV: {name} ===\n{text}"})

body = {
    "contents": [{"role": "user", "parts": parts}],
    "generationConfig": {"temperature": 0.2, "maxOutputTokens": 30000, "responseMimeType": "application/json"},
}


def call(action, payload, timeout):
    request = urllib.request.Request(
        f"https://generativelanguage.googleapis.com/v1beta/models/{model}:{action}",
        data=json.dumps(payload).encode("utf-8"),
        headers={"x-goog-api-key": api_key, "Content-Type": "application/json"},
    )
    with urllib.request.urlopen(request, timeout=timeout) as response:
        return response.read()


def api_error(error):
    details = error.read().decode("utf-8", errors="replace")
    try:
        message = json.loads(details)["error"]["message"]
    except (ValueError, KeyError):
        message = details[:400]
    if error.code == 429:
        hint = "quota exhausted for this model"
        match = re.search(r"retry in ([0-9hms.]+)", message)
        if match:
            hint += f", retry in {match.group(1)}"
        return f"HTTP 429 ({hint}): {message[:300]}"
    if error.code == 503:
        return f"HTTP 503 (model busy, retry later): {message[:200]}"
    return f"HTTP {error.code}: {message[:400]}"


started = time.perf_counter()
try:
    tokens = json.loads(call("countTokens", {"contents": body["contents"]}, 120)).get("totalTokens")
except urllib.error.HTTPError as error:
    raise SystemExit(api_error(error))
except urllib.error.URLError as error:
    raise SystemExit(f"Gemini API request failed: {error.reason}")
count_seconds = time.perf_counter() - started

started = time.perf_counter()
try:
    raw = call("generateContent", body, 1800)
except urllib.error.HTTPError as error:
    raise SystemExit(api_error(error))
except urllib.error.URLError as error:
    raise SystemExit(f"Gemini API request failed: {error.reason}")
generate_seconds = time.perf_counter() - started

result = json.loads(raw)
text = "".join(
    part.get("text", "")
    for candidate in result.get("candidates", [])
    for part in candidate.get("content", {}).get("parts", [])
)
answer_path = out_dir / "answer.json"
answer_path.write_text(text, encoding="utf-8")
try:
    findings = json.loads(text).get("findings", [])
except ValueError:
    findings = []
metrics = {
    "model": model,
    "input_file": str(input_path),
    "input_bytes": input_path.stat().st_size,
    "sheets": [{"name": n, "rows": r, "columns": c} for n, _f, r, c, _t in csv_texts],
    "file_part_sent": send_file,
    "prompt_tokens": tokens,
    "usage": result.get("usageMetadata", {}),
    "count_seconds": round(count_seconds, 2),
    "generate_seconds": round(generate_seconds, 2),
    "answer_chars": len(text),
    "findings": len(findings),
    "finish_reason": [c.get("finishReason") for c in result.get("candidates", [])],
}
(out_dir / "metrics.json").write_text(json.dumps(metrics, ensure_ascii=False, indent=1), encoding="utf-8")
print(json.dumps({k: metrics[k] for k in ("model", "prompt_tokens", "generate_seconds", "answer_chars", "findings")}, ensure_ascii=False))
if not findings:
    raise SystemExit("no JSON findings parsed - see answer.json")
print(f"done: {out_dir / 'answer.json'} ({metrics['findings']} findings)")
PY
