#!/usr/bin/env bash
# ============================================================
# قالب — إزالة خلفية صور بدفعة واحدة (rembg)
# القالب ده مش متجرّب على كل بيئة.
# المتطلبات: pip install "rembg[cli]"
# الاستخدام: bash 07_remove_background.sh ./in ./out
# ============================================================
set -euo pipefail

IN_DIR="${1:?usage: $0 <in-dir> <out-dir>}"
OUT_DIR="${2:?usage: $0 <in-dir> <out-dir>}"
MODEL="${REMBG_MODEL:-u2net}"   # u2net | isnet-general-use | birefnet-general

mkdir -p "$OUT_DIR"
rembg p -m "$MODEL" "$IN_DIR" "$OUT_DIR"

# توحيد المقاس (اختياري، لو FFmpeg متثبت): 1080x1080 بخلفية شفافة
if command -v ffmpeg >/dev/null 2>&1; then
  for f in "$OUT_DIR"/*.png; do
    [ -e "$f" ] || continue
    ffmpeg -y -i "$f" -vf "scale=1080:1080:force_original_aspect_ratio=decrease,pad=1080:1080:(ow-iw)/2:(oh-ih)/2:color=black@0" "${f%.png}_1080.png"
  done
fi
echo "done: $OUT_DIR"
