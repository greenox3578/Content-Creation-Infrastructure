#!/usr/bin/env bash
# ============================================================
# قالب — تنظيف الصوت وتسويته (FFmpeg + pydub)
# القالب ده مش متجرّب على كل بيئة.
# المتطلبات: ffmpeg  +  pip install pydub
# الاستخدام: bash 03_clean_audio.sh raw.wav clean.wav
# ============================================================
set -euo pipefail

IN="${1:?usage: $0 <in.wav> <out.wav>}"
OUT="${2:?usage: $0 <in.wav> <out.wav>}"

# 1) فلتر أساسي: إزالة ترددات منخفضة + تنظيف ضوضاء خفيف + تسوية مستوى
ffmpeg -y -i "$IN" -af "highpass=f=80,afftdn=nf=-25,loudnorm=I=-16:TP=-1.5:LRA=11" \
       -ar 48000 -ac 1 "$OUT"

# 2) قص الصمت من البداية والنهاية (pydub)
python3 - "$OUT" <<'PY'
import sys
from pydub import AudioSegment
from pydub.silence import detect_leading_silence

path = sys.argv[1]
audio = AudioSegment.from_file(path)
trim = lambda a: a[detect_leading_silence(a, silence_threshold=-45.0, chunk_size=10):]
audio = trim(trim(audio).reverse()).reverse()
audio.export(path, format="wav")
print(f"trimmed silence: {path} ({len(audio)/1000:.1f}s)")
PY
