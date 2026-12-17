#!/usr/bin/env bash
# ============================================================================
# mg_ai_pipeline.sh — خط MG للمحتوى: سكريبت ريل عربي + تفريغ صوت عربي
#
# الاستخدام:
#   bash Scripts/mg_ai_pipeline.sh script --topic "الهيمكسازول وفطر الجذور" \
#        [--seconds 45] [--extra "ملاحظة للكاتب"] [--out output/reel.md]
#   bash Scripts/mg_ai_pipeline.sh transcribe --input voice.m4a [--lang ar] [--out-prefix output/voice]
#   bash Scripts/mg_ai_pipeline.sh check        # يتأكد إن المفاتيح بتتقرا من الخزنة
#
# المفاتيح: مفيش مفتاح في الكود ولا في الريبو.
#   ١) لو متغير البيئة موجود (GEMINI_API_KEY / OPENROUTER_API_KEY / GROQ_API_KEY) بيستخدمه.
#   ٢) غير كده بيقرا نسخة الخزنة من  ~/.vault/<prefix>-*/password
#      (تتعمل بأمر: tools vault write-file --name "Gemini API key" --key password ...).
#   ٣) في الآخر الملفات اللي اتقرت بتتمسح (shred -u) والمتغيرات بتتشال.
#
# سكريبت الريل: Gemini 3.5 Flash Lite → OpenRouter nemotron-3-ultra → Groq
# التفريغ:      Groq whisper-large-v3 → Gemini gemini-transcribe-1
#
# المتطلبات: bash، curl، jq، python3 (مكتبة قياسية)، و ffmpeg لتحويل الميديا.
# ============================================================================
set -uo pipefail

GEMINI_MODEL="${GEMINI_MODEL:-gemini-3.5-flash-lite}"
OPENROUTER_MODEL="${OPENROUTER_MODEL:-nvidia/nemotron-3-ultra-550b-a55b:free}"
GROQ_MODEL="${GROQ_MODEL:-openai/gpt-oss-120b}"
GROQ_WHISPER_MODEL="${GROQ_WHISPER_MODEL:-whisper-large-v3}"
GEMINI_TRANSCRIBE_MODEL="${GEMINI_TRANSCRIBE_MODEL:-gemini-transcribe-1}"
VAULT_DIR="${VAULT_DIR:-$HOME/.vault}"
OUT_DIR="${OUT_DIR:-output}"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/mgai.XXXXXX")"
SECRET_FILES=(); CHAIN=""; LANG_CODE=""
KEY_GEMINI=""; KEY_OPENROUTER=""; KEY_GROQ=""

say() { printf '%s\n' "$*" >&2; }
die() { say "خطأ: $*"; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "محتاج $1 ومش متاح في PATH"; }

cleanup() {
  local f
  for f in "${SECRET_FILES[@]:-}"; do
    [ -n "${f:-}" ] && [ -f "$f" ] || continue
    if command -v shred >/dev/null 2>&1; then shred -u "$f" 2>/dev/null || rm -f "$f"; else rm -f "$f"; fi
    rmdir "$(dirname "$f")" 2>/dev/null || true
  done
  rm -rf "$TMP"
  unset KEY_GEMINI KEY_OPENROUTER KEY_GROQ 2>/dev/null || true
}
trap cleanup EXIT INT TERM

# $1 = متغير البيئة  $2 = بادئة اسم الخزنة  $3 = المتغير الهدف
resolve_key() {
  local var="$1" prefix="$2" target="$3" f
  if [ -n "${!var:-}" ]; then printf -v "$target" '%s' "${!var}"; return 0; fi
  for f in "$VAULT_DIR/$prefix"-*/password; do
    [ -f "$f" ] || continue
    SECRET_FILES+=("$f"); printf -v "$target" '%s' "$(cat "$f")"; return 0
  done
  return 1
}
need_gemini()     { [ -n "$KEY_GEMINI" ] || resolve_key GEMINI_API_KEY gemini-api-key KEY_GEMINI; }
need_openrouter() { [ -n "$KEY_OPENROUTER" ] || resolve_key OPENROUTER_API_KEY openrouter-api-key KEY_OPENROUTER; }
need_groq()       { [ -n "$KEY_GROQ" ] || resolve_key GROQ_API_KEY groq-api-key KEY_GROQ; }

# ============================================================
# ١) سكريبت الريل: هوك + متن + دعوة لاتخاذ إجراء
# ============================================================
build_prompt() { # $1=الموضوع $2=الثواني $3=ملاحظات
  local topic="$1" secs="$2" extra="$3"
  cat <<TXT
اكتب سكريبت ريل بالعربية المصرية (كلام بيتقال قدام الكاميرا، مش مقال) عن: ${topic}

المدة: ${secs} ثانية، يعني حوالي $(( secs * 22 / 10 )) كلمة.

المطلوب بالترتيب، وكل جزء تحته سطر واحد بس يوصف المشهد:
1) HOOK — أول ٣ ثواني، جملة واحدة توقف التمرير، تبدأ بمشكلة المزارع مش بتعريف المنتج.
2) مقدمة قصيرة (جملتين) — ليه الموضوع يهم اللي بيزرع دلوقتي.
3) المتن — من ٣ لـ ٥ نقاط، كل نقطة جملة واحدة واضحة وقابلة للتنفيذ (المشكلة، الجرعة أو الطريقة، التوقيت، الغلطة الشائعة).
4) CTA — دعوة واحدة واضحة (يسأل على واتساب الشركة، أو يكتب سؤاله في التعليقات).

قواعد:
- أي رقم أو جرعة أو تركيز تكتبه لازم تكون متأكد منه علميًا؛ لو مش متأكد اكتب «[راجع الجرعة من الملصق]» بدل ما تخترع رقم.
- مفيش تكرار، ومفيش حشو زي «في النهاية» أو «دعونا نتعرف».
- أول سطر: «# عنوان الفيديو» وتحته هاشتاجين.
- آخر سطر: «## ملاحظات للمونتاج» وفيه ٣ ملاحظات قصيرة.

${extra}
TXT
}

# $1 = المزود: gemini | openrouter | groq — بينجح لو النص اتكتب في $TMP/text.md
try_text() {
  local p="$1" out="$TMP/$1.json" code=000 body="$TMP/$1-req.json" model
  case "$p" in
    gemini)
      model="$GEMINI_MODEL"; need_gemini || { CHAIN+="gemini: مفتاح مش موجود"$'\n'; return 1; }
      jq -n --arg p "$PROMPT" '{contents:[{parts:[{text:$p}]}],generationConfig:{temperature:0.85}}' > "$body" || return 1
      code=$(curl -sS -m 120 -o "$out" -w '%{http_code}' \
        "https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent" \
        -H "x-goog-api-key: ${KEY_GEMINI}" -H 'Content-Type: application/json' --data-binary @"$body" 2>"$TMP/err") || code=000
      if [ "$code" = 200 ]; then
        jq -r '[.candidates[0].content.parts[]?.text] | join("")' "$out" > "$TMP/text.md" 2>/dev/null
      fi ;;
    openrouter)
      model="$OPENROUTER_MODEL"; need_openrouter || { CHAIN+="openrouter: مفتاح مش موجود"$'\n'; return 1; }
      jq -n --arg m "$model" --arg p "$PROMPT" '{model:$m,messages:[{role:"user",content:$p}],temperature:0.85}' > "$body" || return 1
      code=$(curl -sS -m 180 -o "$out" -w '%{http_code}' https://openrouter.ai/api/v1/chat/completions \
        -H "Authorization: Bearer ${KEY_OPENROUTER}" -H 'Content-Type: application/json' \
        -H 'HTTP-Referer: https://github.com/greenox3578/Content-Creation-Infrastructure' \
        -H 'X-Title: MG Content Pipeline' --data-binary @"$body" 2>"$TMP/err") || code=000
      if [ "$code" = 200 ]; then jq -r '.choices[0].message.content // empty' "$out" > "$TMP/text.md" 2>/dev/null; fi ;;
    groq)
      model="$GROQ_MODEL"; need_groq || { CHAIN+="groq: مفتاح مش موجود"$'\n'; return 1; }
      jq -n --arg m "$model" --arg p "$PROMPT" '{model:$m,messages:[{role:"user",content:$p}],temperature:0.85}' > "$body" || return 1
      code=$(curl -sS -m 120 -o "$out" -w '%{http_code}' https://api.groq.com/openai/v1/chat/completions \
        -H "Authorization: Bearer ${KEY_GROQ}" -H 'Content-Type: application/json' --data-binary @"$body" 2>"$TMP/err") || code=000
      if [ "$code" = 200 ]; then jq -r '.choices[0].message.content // empty' "$out" > "$TMP/text.md" 2>/dev/null; fi ;;
    *) die "مزود مش معروف: $p" ;;
  esac
  if [ "$code" = 200 ] && [ -s "$TMP/text.md" ]; then CHAIN+="$p/$model: ok"$'\n'; return 0; fi
  CHAIN+="$p/$model: HTTP ${code} $(jq -r '.error.message // .error // empty' "$out" 2>/dev/null | head -c 200)"$'\n'
  return 1
}

cmd_script() {
  local topic="" secs=45 extra="" out="" slug
  while [ $# -gt 0 ]; do case "$1" in
    --topic) topic="${2:-}"; shift 2 ;;
    --seconds) secs="${2:-45}"; shift 2 ;;
    --extra) extra="${2:-}"; shift 2 ;;
    --out) out="${2:-}"; shift 2 ;;
    *) die "وسيط مش معروف: $1" ;;
  esac; done
  [ -n "$topic" ] || die "لازم --topic"
  need jq; need curl
  slug=$(printf '%s' "$topic" | python3 -c 'import re,sys; s=re.sub(r"[ /\\:*?\"<>|]+","-",sys.stdin.read()).strip("-"); print(s[:40])')
  [ -n "$out" ] || { mkdir -p "$OUT_DIR"; out="$OUT_DIR/reel-${slug}-$(date +%Y%m%d-%H%M).md"; }
  mkdir -p "$(dirname "$out")"
  PROMPT="$(build_prompt "$topic" "$secs" "$extra")"
  say "بنكتب سكريبت ريل عن: $topic (${secs} ثانية)"
  if try_text gemini; then :
  elif try_text openrouter; then :
  elif try_text groq; then :
  else say "$CHAIN"; die "كل المزودين فشلوا"; fi
  { printf '<!-- مولَّد %s | الموضوع: %s | %s ثانية -->\n\n' "$(date -Iseconds)" "$topic" "$secs"; cat "$TMP/text.md"; } > "$out"
  printf 'provider=%s\nout=%s\nchars=%s\nchain:\n%s' "$(printf '%s' "$CHAIN" | tail -1 | cut -d: -f1)" "$out" "$(wc -m < "$out")" "$CHAIN"
}

# ============================================================
# ٢) تفريغ الصوت لنص عربي
# ============================================================
prepare_media() { # $1=الإدخال $2=المخرج
  local in="$1" out="$2" size ok=0
  size=$(stat -c%s "$in" 2>/dev/null || echo 0)
  case "${in,,}" in *.mp3|*.wav|*.m4a|*.ogg|*.opus|*.flac|*.mp4|*.mpeg|*.mpga|*.webm) ok=1 ;; esac
  if [ "$ok" = 1 ] && [ "$size" -lt 24000000 ]; then cp "$in" "$out"; return $?; fi
  command -v ffmpeg >/dev/null 2>&1 || die "الميديا محتاجة تحويل بـ ffmpeg ومش متاح"
  say "بنحوّل الميديا لـ mp3 مونو 16k (الحجم الأصلي $size بايت)"
  ffmpeg -nostdin -loglevel error -y -i "$in" -vn -ac 1 -ar 16000 -b:a 64k "$out" || die "ffmpeg فشل في تحويل $in"
}

try_stt() { # $1 = المزود  $2 = الميديا  $3 = بادئة المخرج
  local p="$1" media="$2" prefix="$3" out="$TMP/stt-$1.json" code=000 args=()
  case "$p" in
    groq)
      need_groq || { CHAIN+="groq: مفتاح مش موجود"$'\n'; return 1; }
      args=(-F "file=@${media}" -F "model=${GROQ_WHISPER_MODEL}" -F "response_format=verbose_json")
      [ -n "$LANG_CODE" ] && args+=(-F "language=${LANG_CODE}")
      code=$(curl -sS -m 300 -o "$out" -w '%{http_code}' https://api.groq.com/openai/v1/audio/transcriptions \
        -H "Authorization: Bearer ${KEY_GROQ}" "${args[@]}" 2>"$TMP/err") || code=000
      if [ "$code" = 200 ] && jq -e '.text' "$out" >/dev/null 2>&1; then
        python3 - "$out" "$prefix" <<'PY' || return 1
import json, sys
src, prefix = sys.argv[1], sys.argv[2]
d = json.load(open(src, encoding="utf-8"))
def ts(t):
    h, rem = divmod(float(t), 3600); m, s = divmod(rem, 60)
    return f"{int(h):02d}:{int(m):02d}:{s:06.3f}".replace(".", ",")
segs = d.get("segments") or []
with open(prefix + ".txt", "w", encoding="utf-8") as txt:
    if segs:
        for seg in segs: txt.write(seg["text"].strip() + "\n")
    else:
        txt.write((d.get("text") or "").strip() + "\n")
if segs:
    with open(prefix + ".srt", "w", encoding="utf-8") as srt:
        for i, seg in enumerate(segs, 1):
            srt.write(f"{i}\n{ts(seg['start'])} --> {ts(seg['end'])}\n{seg['text'].strip()}\n\n")
print(f"segments={len(segs)} language={d.get('language')} duration={d.get('duration')}")
PY
        CHAIN+="groq/$GROQ_WHISPER_MODEL: ok (language=$(jq -r '.language // "?"' "$out"), duration=$(jq -r '.duration // "?"' "$out")s)"$'\n'
        return 0
      fi
      CHAIN+="groq/$GROQ_WHISPER_MODEL: HTTP ${code} $(jq -r '.error.message // empty' "$out" 2>/dev/null | head -c 200)"$'\n' ;;
    gemini)
      need_gemini || { CHAIN+="gemini: مفتاح مش موجود"$'\n'; return 1; }
      if [ "$(stat -c%s "$media")" -gt 14000000 ]; then
        CHAIN+="gemini/$GEMINI_TRANSCRIBE_MODEL: الملف أكبر من 14 ميجا"$'\n'; return 1
      fi
      if GEMINI_API_KEY="$KEY_GEMINI" GEMINI_TRANSCRIBE_MODEL="$GEMINI_TRANSCRIBE_MODEL" \
         python3 - "$media" "${prefix}.txt" "$LANG_CODE" 2>"$TMP/gem-err" <<'PY'
import base64, json, mimetypes, os, sys, urllib.error, urllib.request
from pathlib import Path
src, out, lang = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
model = os.environ["GEMINI_TRANSCRIBE_MODEL"]; key = os.environ["GEMINI_API_KEY"]
mime = mimetypes.guess_type(src.name)[0] or ""
if not mime.startswith("audio/"):
    mime = {".ogg": "audio/ogg", ".opus": "audio/opus", ".m4a": "audio/mp4"}.get(src.suffix.lower(), "audio/mp3")
cfg = {"mode": "verbatim"}
if lang: cfg["language_codes"] = [lang]
payload = {"model": model,
           "input": [{"type": "audio", "data": base64.b64encode(src.read_bytes()).decode(), "mime_type": mime}],
           "generation_config": {"transcription_config": cfg}}
req = urllib.request.Request("https://generativelanguage.googleapis.com/v1beta/interactions",
    data=json.dumps(payload).encode(), method="POST",
    headers={"x-goog-api-key": key, "Content-Type": "application/json"})
try:
    body = urllib.request.urlopen(req, timeout=180).read()
except urllib.error.HTTPError as e:
    sys.exit(f"HTTP {e.code}: {e.read().decode('utf-8', 'replace')[:300]}")
except urllib.error.URLError as e:
    sys.exit(f"request failed: {e.reason}")
res = json.loads(body)
parts = [c["text"] for step in res.get("steps", []) if step.get("type") == "model_output"
         for c in step.get("content", []) if c.get("type") == "text" and c.get("text")]
text = "\n".join(parts).strip()
if not text: sys.exit("no transcript text returned")
out.write_text(text + "\n", encoding="utf-8")
PY
      then CHAIN+="gemini/$GEMINI_TRANSCRIBE_MODEL: ok"$'\n'; return 0; fi
      CHAIN+="gemini/$GEMINI_TRANSCRIBE_MODEL: $(head -c 220 "$TMP/gem-err" 2>/dev/null | tr -d '\n')"$'\n' ;;
    *) die "مزود مش معروف: $p" ;;
  esac
  return 1
}

cmd_transcribe() {
  local input="" prefix="" base media
  while [ $# -gt 0 ]; do case "$1" in
    --input) input="${2:-}"; shift 2 ;;
    --lang) LANG_CODE="${2:-}"; shift 2 ;;
    --out-prefix) prefix="${2:-}"; shift 2 ;;
    *) die "وسيط مش معروف: $1" ;;
  esac; done
  [ -n "$input" ] || die "لازم --input"
  [ -f "$input" ] || die "الملف مش موجود: $input"
  need jq; need curl; need python3
  base=$(basename "${input%.*}")
  [ -n "$prefix" ] || { mkdir -p "$OUT_DIR"; prefix="$OUT_DIR/$base"; }
  mkdir -p "$(dirname "$prefix")"
  media="$TMP/media.${input##*.}"
  prepare_media "$input" "$media" || die "تحويل الميديا فشل"
  say "بنفرّغ الصوت: $input"
  if try_stt groq "$media" "$prefix"; then :
  elif try_stt gemini "$media" "$prefix"; then :
  else say "$CHAIN"; die "التفريغ فشل عند كل المزودين"; fi
  printf 'provider=%s\nout=%s.txt\nsrt=%s\nchars=%s\nchain:\n%s' \
    "$(printf '%s' "$CHAIN" | tail -1 | cut -d: -f1)" "$prefix" \
    "$([ -f "${prefix}.srt" ] && echo "${prefix}.srt" || echo none)" \
    "$(wc -m < "${prefix}.txt")" "$CHAIN"
}

cmd_check() {
  need jq
  local ok=0 n
  for n in "Gemini:gemini-api-key:GEMINI_API_KEY" "OpenRouter:openrouter-api-key:OPENROUTER_API_KEY" "Groq:groq-api-key:GROQ_API_KEY"; do
    local label prefix var f
    label="${n%%:*}"; local rest="${n#*:}"
    prefix="${rest%%:*}"; var="${rest#*:}"
    if [ -n "${!var:-}" ]; then printf '%s: من متغير البيئة %s\n' "$label" "$var"; ok=$((ok+1)); continue; fi
    for f in "$VAULT_DIR/$prefix"-*/password; do
      if [ -f "$f" ]; then printf '%s: نسخة خزنة موجودة %s (طول %s)\n' "$label" "$f" "$(wc -c < "$f")"; ok=$((ok+1)); break; fi
    done
    [ "$ok" -gt 0 ] || printf '%s: مفيش مفتاح\n' "$label"
  done
  [ "$ok" -gt 0 ] || die "مفيش أي مفتاح — اعمل tools vault write-file الأول"
}

case "${1:-}" in
  script)     shift; cmd_script "$@" ;;
  transcribe) shift; cmd_transcribe "$@" ;;
  check)      cmd_check ;;
  *) sed -n '2,20p' "$0"; exit 1 ;;
esac
