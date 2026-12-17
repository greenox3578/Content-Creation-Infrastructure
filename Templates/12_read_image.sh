#!/usr/bin/env bash
# ============================================================
# قالب — قراءة صورة (ملصق منتج، فاتورة، ورقة نبات) وطباعة النص اللي فيها
# القالب ده مش متجرّب على كل بيئة.
# المتطلبات: curl + jq + base64 + مفتاح مجاني (Gemini أو OpenRouter)
# الاستخدام:
#   GEMINI_API_KEY=...     bash 12_read_image.sh label.jpg "اكتب كل النص والأرقام"
#   OPENROUTER_API_KEY=... bash 12_read_image.sh label.jpg "اكتب كل النص والأرقام" openrouter
# ملاحظة: الموديل بيقرا الصورة وبيجاوب بالكلام، وممكن يغلط في الأرقام الصغيرة.
# راجع الناتج بعينك على الصورة قبل ما تعتمد عليه في أي شغل.
# ============================================================
set -euo pipefail

IMG="${1:?usage: $0 <image> [prompt] [gemini|openrouter]}"
PROMPT="${2:-اكتب كل النص اللي في الصورة بالحرف، وكل الأرقام والوحدات. لو حاجة مش واضحة قول مش واضحة.}"
PROVIDER="${3:-gemini}"

case "$IMG" in
  *.jpg|*.jpeg) MIME="image/jpeg" ;;
  *.png)        MIME="image/png" ;;
  *.webp)       MIME="image/webp" ;;
  *)            MIME="image/jpeg" ;;
esac
B64="$(base64 -w0 "$IMG")"

if [ "$PROVIDER" = "openrouter" ]; then
  : "${OPENROUTER_API_KEY:?لازم تحدد OPENROUTER_API_KEY}"
  MODEL="${OPENROUTER_VISION_MODEL:-nvidia/nemotron-3.5-super-vl:free}"
  jq -n --arg m "$MODEL" --arg p "$PROMPT" --arg uri "data:${MIME};base64,${B64}" \
        '{model:$m, messages:[{role:"user", content:[{type:"text",text:$p},{type:"image_url",image_url:{url:$uri}}]}]}' \
  | curl -sS --fail https://openrouter.ai/api/v1/chat/completions \
      -H "Authorization: Bearer ${OPENROUTER_API_KEY}" \
      -H 'Content-Type: application/json' -d @- \
  | jq -r '.choices[0].message.content'
else
  : "${GEMINI_API_KEY:?لازم تحدد GEMINI_API_KEY}"
  MODEL="${GEMINI_VISION_MODEL:-gemini-4-hydrogen}"
  jq -n --arg p "$PROMPT" --arg mime "$MIME" --arg b64 "$B64" \
        '{contents:[{parts:[{text:$p},{inline_data:{mime_type:$mime,data:$b64}}]}]}' \
  | curl -sS --fail --retry 3 --retry-delay 2 --retry-all-errors \
      "https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent?key=${GEMINI_API_KEY}" \
      -H 'Content-Type: application/json' -d @- \
  | jq -r '.candidates[0].content.parts[0].text'
fi
