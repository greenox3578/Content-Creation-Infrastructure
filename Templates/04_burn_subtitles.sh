#!/usr/bin/env bash
# ============================================================
# قالب — حرق الترجمة (SRT) على الفيديو مع تنسيق مقروء
# القالب ده مش متجرّب على كل بيئة.
# المتطلبات: ffmpeg  (+ خط عربي متثبت على الجهاز، مثل Noto Naskh Arabic)
# الاستخدام: bash 04_burn_subtitles.sh in.mp4 subs.srt out.mp4 [FontName]
# ============================================================
set -euo pipefail

IN="${1:?usage: $0 <video> <subs.srt> <out.mp4> [font]}"
SRT="${2:?usage: $0 <video> <subs.srt> <out.mp4> [font]}"
OUT="${3:?usage: $0 <video> <subs.srt> <out.mp4> [font]}"
FONT="${4:-Noto Naskh Arabic}"

# مسار ملف الترجمة داخل الفلتر: لازم نهرب ':' و '\'
SUB_ESCAPED="$(printf '%s' "$SRT" | sed -e 's/\\/\\\\/g' -e "s/:/\\\\:/g" -e "s/'/\\\\'/g")"

ffmpeg -y -i "$IN" \
  -vf "subtitles='${SUB_ESCAPED}':force_style='FontName=${FONT},FontSize=22,PrimaryColour=&H00FFFFFF,OutlineColour=&H00000000,BorderStyle=1,Outline=2,Shadow=0,Alignment=2,MarginV=40'" \
  -c:v libx264 -preset veryfast -crf 20 -c:a copy "$OUT"

echo "done: $OUT"
