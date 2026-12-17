#!/usr/bin/env bash
# ============================================================
# Template: Gemini Transcribe 1 speech-to-text
# Requirements: Python 3 (standard library only) and a Gemini API key.
# Usage: GEMINI_API_KEY=... bash 13_gemini_transcribe.sh voice.ogg [out.txt] [language]
# Example: GEMINI_API_KEY=... bash 13_gemini_transcribe.sh voice.ogg transcript.txt ar-EG
# Omit [language] to let Gemini detect it automatically.
# Default model: gemini-transcribe-1
# Inline audio request limit: 14 MB; use the Files API for larger recordings.
# Docs: https://ai.google.dev/gemini-api/docs/transcribe
# ============================================================
set -euo pipefail

INPUT="${1:?usage: $0 <input-audio> [output.txt] [language-code]}"
OUT="${2:-${INPUT%.*}.txt}"
LANG_CODE="${3:-}"
MODEL="${GEMINI_TRANSCRIBE_MODEL:-gemini-transcribe-1}"
: "${GEMINI_API_KEY:?لازم تحدد GEMINI_API_KEY في متغيرات البيئة}"

python3 - "$INPUT" "$OUT" "$LANG_CODE" "$MODEL" <<'PY'
import base64
import json
import mimetypes
import os
from pathlib import Path
import sys
import time
import urllib.error
import urllib.request

input_path = Path(sys.argv[1])
output_path = Path(sys.argv[2])
language_code = sys.argv[3]
model = sys.argv[4]
api_key = os.environ["GEMINI_API_KEY"]

if not input_path.is_file():
    raise SystemExit(f"input file not found: {input_path}")
if input_path.stat().st_size > 14_000_000:
    raise SystemExit("input exceeds 14 MB; use the Gemini Files API for larger recordings")

mime_type, _ = mimetypes.guess_type(input_path.name)
if not mime_type or not mime_type.startswith("audio/"):
    suffix = input_path.suffix.lower()
    mime_type = {".ogg": "audio/ogg", ".opus": "audio/opus", ".m4a": "audio/m4a"}.get(suffix)
if not mime_type or not mime_type.startswith("audio/"):
    raise SystemExit("could not determine an audio MIME type from the input filename")

transcription_config = {"mode": "verbatim"}
if language_code:
    transcription_config["language_codes"] = [language_code]

payload = {
    "model": model,
    "input": [{
        "type": "audio",
        "data": base64.b64encode(input_path.read_bytes()).decode("ascii"),
        "mime_type": mime_type,
    }],
    "generation_config": {"transcription_config": transcription_config},
}
request = urllib.request.Request(
    "https://generativelanguage.googleapis.com/v1beta/interactions",
    data=json.dumps(payload).encode("utf-8"),
    headers={"x-goog-api-key": api_key, "Content-Type": "application/json"},
    method="POST",
)
started = time.perf_counter()
try:
    with urllib.request.urlopen(request, timeout=180) as response:
        response_body = response.read()
except urllib.error.HTTPError as error:
    details = error.read().decode("utf-8", errors="replace")
    raise SystemExit(f"Gemini API returned HTTP {error.code}: {details}")
except urllib.error.URLError as error:
    raise SystemExit(f"Gemini API request failed: {error.reason}")
request_seconds = time.perf_counter() - started

result = json.loads(response_body)
text_parts = []
for step in result.get("steps", []):
    if step.get("type") == "model_output":
        for content in step.get("content", []):
            if content.get("type") == "text" and content.get("text"):
                text_parts.append(content["text"])
transcript = "\n".join(text_parts).strip()
if not transcript:
    raise SystemExit("Gemini returned no transcript text")

output_path.write_text(transcript + "\n", encoding="utf-8")
print(f"done: {output_path} ({model}, API request {request_seconds:.2f}s)")
PY
