#!/usr/bin/env bash
# ============================================================
# قالب — تفريغ صوت/فيديو لنص و SRT باستخدام faster-whisper
# القالب ده مش متجرّب على كل بيئة. عدّل المتغيرات قبل التشغيل.
# المتطلبات: pip install faster-whisper
# الاستخدام: bash 01_transcribe_whisper.sh input.mp3 out_prefix ar
# ============================================================
set -euo pipefail

INPUT="${1:?usage: $0 <input-media> <out-prefix> [language]}"
PREFIX="${2:?usage: $0 <input-media> <out-prefix> [language]}"
LANG_CODE="${3:-ar}"
MODEL="${WHISPER_MODEL:-medium}"      # tiny | base | small | medium | large-v3
DEVICE="${WHISPER_DEVICE:-cpu}"       # cpu | cuda

python3 - "$INPUT" "$PREFIX" "$LANG_CODE" "$MODEL" "$DEVICE" <<'PY'
import sys
from faster_whisper import WhisperModel

src, prefix, lang, model_name, device = sys.argv[1:6]
compute = "int8" if device == "cpu" else "float16"
model = WhisperModel(model_name, device=device, compute_type=compute)
segments, info = model.transcribe(src, language=lang, vad_filter=True)

def ts(t):
    h, rem = divmod(t, 3600)
    m, s = divmod(rem, 60)
    return f"{int(h):02d}:{int(m):02d}:{s:06.3f}".replace(".", ",")

with open(f"{prefix}.srt", "w", encoding="utf-8") as srt, \
     open(f"{prefix}.txt", "w", encoding="utf-8") as txt:
    for i, seg in enumerate(segments, 1):
        srt.write(f"{i}\n{ts(seg.start)} --> {ts(seg.end)}\n{seg.text.strip()}\n\n")
        txt.write(seg.text.strip() + "\n")
print(f"done: {prefix}.srt / {prefix}.txt  (language={info.language})")
PY
