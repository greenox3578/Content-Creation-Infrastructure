#!/usr/bin/env bash
# ============================================================
# قالب — توليد سكريبت فيديو بمفتاح Gemini المجاني
# القالب ده مش متجرّب على كل بيئة. عدّل المتغيرات قبل التشغيل.
# المتطلبات: curl + jq + مفتاح مجاني من https://aistudio.google.com (بدون كارت)
# الاستخدام: GEMINI_API_KEY=... bash 09_gemini_script.sh "موضوع الفيديو" 60 out.md
# لتغيير الموديل: GEMINI_MODEL=gemini-4-hydrogen bash 09_gemini_script.sh ...
# الحدود المجانية: https://ai.google.dev/gemini-api/docs/rate-limits
# ============================================================
set -euo pipefail

TOPIC="${1:?usage: $0 <topic> [seconds] [out.md]}"
SECONDS_LEN="${2:-60}"
OUT="${3:-script.md}"
# الافتراضي: gemini-3.5-flash-lite (متحقق إنه شغال على المفتاح المجاني)
# بديل اختياري: gemini-4-hydrogen — بيرجع 503 وقت الضغط، فمتخليهوش الافتراضي
MODEL="${GEMINI_MODEL:-gemini-3.5-flash-lite}"
: "${GEMINI_API_KEY:?لازم تحدد GEMINI_API_KEY في متغيرات البيئة}"

PROMPT=$(cat <<TXT
اكتب سكريبت فيديو قصير بالعربية المصرية عن: ${TOPIC}
المدة المستهدفة: ${SECONDS_LEN} ثانية (حوالي $((${SECONDS_LEN} * 2)) كلمة).
المطلوب بالترتيب:
1) هوك في أول 5 ثواني يوقف التمرير.
2) مقدمة قصيرة تشرح ليه الموضوع يهم المشاهد.
3) من 3 لـ 5 نقاط، كل نقطة جملة واحدة واضحة.
4) خاتمة + دعوة لاتخاذ إجراء واحدة.
اكتب بصيغة Markdown، وحط [مشهد مقترح] قبل كل جزء.
متنكررش، ومتكتبش أي حاجة مش متأكد منها.
TXT
)

jq -n --arg p "$PROMPT" '{contents:[{parts:[{text:$p}]}]}' \
| curl -sS --fail --retry 3 --retry-delay 2 --retry-all-errors \
    "https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent?key=${GEMINI_API_KEY}" \
    -H 'Content-Type: application/json' -d @- \
| jq -r '.candidates[0].content.parts[0].text' > "$OUT"

echo "done: $OUT ($MODEL)"
