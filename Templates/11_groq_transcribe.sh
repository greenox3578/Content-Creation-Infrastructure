#!/usr/bin/env bash
# ============================================================
# قالب — تفريغ صوت/فيديو لنص و SRT بمفتاح Groq المجاني (whisper-large-v3)
# القالب ده مش متجرّب على كل بيئة.
# المتطلبات: curl + jq + python3 + مفتاح مجاني من https://console.groq.com
# الاستخدام: GROQ_API_KEY=... bash 11_groq_transcribe.sh voice.mp3 subs ar
# الحدود: 100 طلب/يوم لكل موديل، و1800 ثانية صوت/ساعة و7200/يوم لـ whisper
# (https://console.groq.com/docs/rate-limits)
# الطلب الواحد بيكتب الملفين مع بعض، عشان ما نضيّعش من الحد اليومي.
# ============================================================
set -euo pipefail

INPUT="${1:?usage: $0 <input-media> <out-prefix> [language]}"
PREFIX="${2:?usage: $0 <input-media> <out-prefix> [language]}"
LANG_CODE="${3:-ar}"
MODEL="${GROQ_WHISPER_MODEL:-whisper-large-v3}"
: "${GROQ_API_KEY:?لازم تحدد GROQ_API_KEY في متغيرات البيئة}"

curl -sS --fail https://api.groq.com/openai/v1/audio/transcriptions \
  -H "Authorization: Bearer ${GROQ_API_KEY}" \
  -F "file=@${INPUT}" \
  -F "model=${MODEL}" \
  -F "language=${LANG_CODE}" \
  -F "response_format=verbose_json" \
  -o "${PREFIX}.json"

python3 - "${PREFIX}" <<'PY'
import json, sys
prefix = sys.argv[1]
d = json.load(open(f"{prefix}.json", encoding="utf-8"))

def ts(t):
    h, rem = divmod(float(t), 3600)
    m, s = divmod(rem, 60)
    return f"{int(h):02d}:{int(m):02d}:{s:06.3f}".replace(".", ",")

segs = d.get("segments") or []
with open(f"{prefix}.srt", "w", encoding="utf-8") as srt, \
     open(f"{prefix}.txt", "w", encoding="utf-8") as txt:
    for i, seg in enumerate(segs, 1):
        srt.write(f"{i}\n{ts(seg['start'])} --> {ts(seg['end'])}\n{seg['text'].strip()}\n\n")
        txt.write(seg["text"].strip() + "\n")
    if not segs:
        txt.write(d.get("text", "").strip() + "\n")
print(f"done: {prefix}.srt / {prefix}.txt  (language={d.get('language')})")
PY
