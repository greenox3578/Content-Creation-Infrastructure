#!/usr/bin/env bash
# ============================================================
# قالب — توليد سكريبت فيديو بنموذج محلي عبر Ollama
# القالب ده مش متجرّب على كل بيئة.
# المتطلبات: Ollama متثبت وشغال + موديل مسحوب (مثال: ollama pull qwen2.5)
# الاستخدام: bash 06_script_with_ollama.sh "موضوع الفيديو" 60 out.md
# ============================================================
set -euo pipefail

TOPIC="${1:?usage: $0 <topic> [seconds] [out.md]}"
SECONDS_LEN="${2:-60}"
OUT="${3:-script.md}"
MODEL="${OLLAMA_MODEL:-qwen2.5}"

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

# API المحلي بتاع Ollama (مفيش مفاتيح ولا حساب)
curl -s http://localhost:11434/api/generate \
  -d "$(jq -n --arg m "$MODEL" --arg p "$PROMPT" '{model:$m, prompt:$p, stream:false}')" \
  | jq -r '.response' > "$OUT"

echo "done: $OUT"
