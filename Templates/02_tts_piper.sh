#!/usr/bin/env bash
# ============================================================
# قالب — تحويل نص لتعليق صوتي باستخدام Piper
# القالب ده مش متجرّب على كل بيئة. عدّل المسارات قبل التشغيل.
# المتطلبات: pip install piper-tts  + ملف الصوت (onnx + onnx.json)
# الاستخدام: bash 02_tts_piper.sh script.txt out.wav /models/ar_JO-kareem-medium.onnx
# ============================================================
set -euo pipefail

TEXT_FILE="${1:?usage: $0 <text-file> <out.wav> <voice.onnx>}"
OUT_WAV="${2:?usage: $0 <text-file> <out.wav> <voice.onnx>}"
VOICE="${3:?usage: $0 <text-file> <out.wav> <voice.onnx>}"

# تنظيف بسيط للنص: إزالة أسطر فارغة
TMP="$(mktemp --suffix=.txt)"
trap 'rm -f "$TMP"' EXIT
sed '/^[[:space:]]*$/d' "$TEXT_FILE" > "$TMP"

# piper بيقرأ من stdin ويكتب wav
piper -m "$VOICE" -f "$OUT_WAV" < "$TMP"

# تسوية الصوت (اختياري، لو FFmpeg متثبت)
if command -v ffmpeg >/dev/null 2>&1; then
  ffmpeg -y -i "$OUT_WAV" -af loudnorm=I=-16:TP=-1.5:LRA=11 -ar 48000 "${OUT_WAV%.wav}_norm.wav"
  echo "normalized: ${OUT_WAV%.wav}_norm.wav"
fi
echo "done: $OUT_WAV"
