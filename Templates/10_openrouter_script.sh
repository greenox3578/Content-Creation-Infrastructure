#!/usr/bin/env bash
# ============================================================
# قالب — توليد نص بمفتاح OpenRouter المجاني (واجهة متوافقة مع OpenAI)
# القالب ده مش متجرّب على كل بيئة. عدّل المتغيرات قبل التشغيل.
# المتطلبات: curl + jq + مفتاح مجاني من https://openrouter.ai
# الاستخدام: OPENROUTER_API_KEY=... bash 10_openrouter_script.sh "موضوع الفيديو" 60 out.md
# خد بالك: الموديلات المجانية بحد 20 طلب/دقيقة و50 طلب/يوم على حساب بدون رصيد.
# الحدود: https://openrouter.ai/docs/api-reference/limits
# ============================================================
set -euo pipefail

TOPIC="${1:?usage: $0 <topic> [seconds] [out.md]}"
SECONDS_LEN="${2:-60}"
OUT="${3:-script.md}"
MODEL="${OPENROUTER_MODEL:-nvidia/nemotron-3-ultra-550b-a55b:free}"
: "${OPENROUTER_API_KEY:?لازم تحدد OPENROUTER_API_KEY في متغيرات البيئة}"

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

jq -n --arg m "$MODEL" --arg p "$PROMPT" \
      '{model:$m, messages:[{role:"user", content:$p}]}' \
| curl -sS --fail https://openrouter.ai/api/v1/chat/completions \
    -H "Authorization: Bearer ${OPENROUTER_API_KEY}" \
    -H 'Content-Type: application/json' -d @- \
| jq -r '.choices[0].message.content' > "$OUT"

echo "done: $OUT ($MODEL)"
