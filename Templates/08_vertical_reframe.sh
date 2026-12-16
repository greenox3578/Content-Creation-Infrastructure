#!/usr/bin/env bash
# ============================================================
# قالب — تحويل فيديو أفقي (16:9) لعمودي (9:16) للشورتس/الريلز
# القالب ده مش متجرّب على كل بيئة.
# المتطلبات: ffmpeg
# الاستخدام: bash 08_vertical_reframe.sh in.mp4 out.mp4 [left|center|right]
# ============================================================
set -euo pipefail

IN="${1:?usage: $0 <in.mp4> <out.mp4> [left|center|right]}"
OUT="${2:?usage: $0 <in.mp4> <out.mp4> [left|center|right]}"
POS="${3:-center}"

case "$POS" in
  left)   X="0" ;;
  right)  X="iw-ow" ;;
  *)      X="(iw-ow)/2" ;;
esac

# نقص العرض لـ 9:16 من الإطار الأصلي، وبعدين نحجّم لـ 1080x1920
ffmpeg -y -i "$IN" \
  -vf "crop=ih*9/16:ih:${X}:0,scale=1080:1920:flags=lanczos" \
  -c:v libx264 -preset veryfast -crf 20 -c:a aac -b:a 160k "$OUT"

echo "done: $OUT (9:16, 1080x1920)"
