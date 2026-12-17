#!/usr/bin/env bash
# ============================================================================
# mg_run.sh — نقطة تشغيل واحدة لخط المحتوى (سكريبت ريل عربي + تفريغ صوت عربي)
#
# الاستخدام:
#   bash Scripts/mg_run.sh script --topic "الهيمكسازول وفطر الجذور" \
#        [--seconds 45] [--extra "ملاحظة للكاتب"] [--out output/reel.md]
#   bash Scripts/mg_run.sh transcribe --input /downloads/voice.m4a [--lang ar]
#   bash Scripts/mg_run.sh check      # حالة المفاتيح (بدون طباعة أي قيمة)
#   bash Scripts/mg_run.sh pull       # يطبع أمر سحب المفاتيح من الخزنة
#
# اللي بيعمله:
#   ١) يتأكد إن مفاتيح الخزنة اللي التشغيل محتاجها موجودة في ~/.vault
#      (ملفات 0600 بتنزل بأمر tools vault write-file — مش بيطبع أي مفتاح).
#   ٢) ينادي mg_ai_pipeline.sh بنفس الوسائط.
#   ٣) ينضّف أي نسخة مفتاح باقية بعد التشغيل (shred) — حتى لو التشغيل فشل
#      أو اتقطع في النص.
#
# قواعد MG: مفيش مفتاح في أي ملف داخل الريبو، مفيش مفتاح في اللوج،
#            ومفيش أي تعديل على الماستر.
# ============================================================================
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PIPE="$HERE/mg_ai_pipeline.sh"
VAULT_DIR="${VAULT_DIR:-$HOME/.vault}"

say() { printf '%s\n' "$*" >&2; }

# اسم الخزنة | بادئة مجلد النسخة | متغير البيئة
KEYS_ALL=(
  "Gemini API key|gemini-api-key|GEMINI_API_KEY"
  "OpenRouter API key|openrouter-api-key|OPENROUTER_API_KEY"
  "Groq API key|groq-api-key|GROQ_API_KEY"
)

keys_for() { # $1 = script | transcribe
  case "${1:-}" in
    script)     printf '%s\n' "${KEYS_ALL[0]}" "${KEYS_ALL[1]}" "${KEYS_ALL[2]}" ;;
    transcribe) printf '%s\n' "${KEYS_ALL[2]}" "${KEYS_ALL[0]}" ;;
    *) return 1 ;;
  esac
}

# أمر السحب — بيتنفّذ في صندوق الأدوات (tools box) مرة واحدة قبل التشغيل
pull_cmd() {
  local cmd="for n in" name prefix var
  while IFS='|' read -r name prefix var; do cmd+=" \"${name}\""; done < <(keys_for "$1")
  cmd+='; do tools vault write-file --name "$n" --key password --return-channel telegram --json; done'
  printf '%s\n' "$cmd"
}

have_key() { # $1=بادئة  $2=متغير البيئة
  local prefix="$1" var="$2" f
  [ -n "${!var:-}" ] && return 0
  for f in "$VAULT_DIR/$prefix"-*/password; do [ -f "$f" ] && return 0; done
  return 1
}

sweep() { # ينضّف نسخ المفاتيح الخاصة بالوضع الحالي (شبكة أمان فوق تنظيف السكربت)
  local name prefix var f
  while IFS='|' read -r name prefix var; do
    for f in "$VAULT_DIR/$prefix"-*/password; do
      [ -f "$f" ] || continue
      if command -v shred >/dev/null 2>&1; then shred -u "$f" 2>/dev/null || rm -f "$f"; else rm -f "$f"; fi
      rmdir "$(dirname "$f")" 2>/dev/null || true
    done
  done < <(keys_for "${1:-script}")
}

cmd="${1:-}"
case "$cmd" in
  script|transcribe) ;;
  check|pull)
    echo "الوضع: $cmd"
    for mode in script transcribe; do
      echo "-- $mode: $(pull_cmd "$mode")"
    done
    exit 0 ;;
  *)
    sed -n '3,12p' "$0" >&2; exit 1 ;;
esac

[ -f "$PIPE" ] || { say "مش لاقي $PIPE"; exit 1; }

# ١) فحص المفاتيح قبل التشغيل
missing=()
while IFS='|' read -r name prefix var; do
  have_key "$prefix" "$var" || missing+=("$name")
done < <(keys_for "$cmd")

if [ "${#missing[@]}" -gt 0 ]; then
  say "مفاتيح ناقصة: ${missing[*]}"
  say "شغّل السطر ده في صندوق الأدوات، وبعدها أعد نفس الأمر ده:"
  say "  $(pull_cmd "$cmd")"
  exit 3
fi

# ٢) التشغيل + ٣) التنظيف مهما حصل
trap 'sweep "$cmd"' EXIT INT TERM
bash "$PIPE" "$@"
rc=$?
exit $rc
