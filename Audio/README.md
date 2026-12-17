# Audio — تعليق صوتي، تحسين الصوت، وتفريغ لنص

## الأدوات (متحقَّق منها)

### تفريغ الصوت لنص (ASR)

| الأداة | المستودع | الترخيص | ملاحظات |
|---|---|---|---|
| Whisper | [openai/whisper](https://github.com/openai/whisper) | MIT | المرجع الأساسي. يدعم العربية ويطلع SRT/VTT مباشرة |
| faster-whisper | [SYSTRAN/faster-whisper](https://github.com/SYSTRAN/faster-whisper) | MIT | نفس النموذج بمحرك CTranslate2: أسرع وذاكرة أقل |
| whisper.cpp | [ggml-org/whisper.cpp](https://github.com/ggml-org/whisper.cpp) | MIT | نسخة C/C++ بتشتغل على CPU بدون بايثون |

```bash
# Whisper
pip install -U openai-whisper
whisper voice.mp3 --language Arabic --model medium --output_format srt

# faster-whisper (أسرع على نفس الجهاز)
pip install faster-whisper
python - <<'PY'
from faster_whisper import WhisperModel
m = WhisperModel("medium", compute_type="int8")
segments, info = m.transcribe("voice.mp3", language="ar")
with open("out.srt", "w", encoding="utf-8") as f:
    for i, s in enumerate(segments, 1):
        fmt = lambda t: f"{int(t//3600):02d}:{int(t%3600//60):02d}:{t%60:06.3f}".replace(".", ",")
        f.write(f"{i}\n{fmt(s.start)} --> {fmt(s.end)}\n{s.text.strip()}\n\n")
PY
```

### تعليق صوتي (TTS)

| الأداة | المستودع | الترخيص | ملاحظات |
|---|---|---|---|
| Piper | [OHF-Voice/piper1-gpl](https://github.com/OHF-Voice/piper1-gpl) | GPL-3.0 | سريع جدًا وبيشتغل على CPU، فيه أصوات عربية. (المستودع القديم `rhasspy/piper` متوقف — انظر قسم المرشّحة) |
| eSpeak NG | [espeak-ng/espeak-ng](https://github.com/espeak-ng/espeak-ng) | GPL-3.0 | صوت آلي واضح إنه روبوت، لكنه صغير جدًا وسريع، ومناسب للمراجعة السريعة أو كأداة نطق صوتي |

```bash
pip install piper-tts
echo "مرحبًا، ده تعليق صوتي تجريبي" | piper -m ar_JO-kareem-medium.onnx -f out.wav
```

### معالجة وتحسين الصوت

| الأداة | المستودع | الترخيص | ملاحظات |
|---|---|---|---|
| pydub | [jiaaro/pydub](https://github.com/jiaaro/pydub) | MIT | تعديل صوتي ببايثون: قص، دمج، تغيير سرعة، كتم صمت (بيحتاج FFmpeg) |
| DeepFilterNet | [Rikorose/DeepFilterNet](https://github.com/Rikorose/DeepFilterNet) | MIT / Apache-2.0 (مزدوج — GitHub ما حددوش تلقائيًا) | إزالة ضوضاء الكلام بجودة عالية |
| FFmpeg | [FFmpeg/FFmpeg](https://github.com/FFmpeg/FFmpeg) | LGPL-2.1+ / GPL-2.0+ حسب البناء | تسوية الصوت (loudnorm)، فلترة، تحويل صيغ |

```bash
# تسوية مستوى الصوت لمعايير البودكاست
ffmpeg -i in.wav -af loudnorm=I=-16:TP=-1.5:LRA=11 -ar 48000 out.wav
```

## استعمالها مع بعض

1. سجّل الصوت (أو ولّده بـ Piper).
2. نظّف الضوضاء: DeepFilterNet أو فلتر FFmpeg.
3. سوّي المستوى بـ `loudnorm` عشان الصوت يبقى ثابت في كل الحلقات.
4. فرّغ بـ Whisper واطلع SRT للفيديو، أو استخدم النص للتلخيص والوصف.

## ملاحظات

- أصوات Piper ليها تراخيص منفصلة لكل صوت؛ راجعها قبل الاستخدام التجاري.
- التفريغ العربي أدق بنموذج `medium` أو أكبر؛ `tiny` بينفع للتجربة بس.
- لو عايز تفريغ أسرع من غير تحميل نموذج: Groq فيه `whisper-large-v3` بمفتاح مجاني، والقسم كله في [`AI_APIs/README.md`](../AI_APIs/README.md) والقالب في `Templates/11_groq_transcribe.sh`.
- سجّل الصوت دايمًا mono 48kHz قبل أي معالجة.

### تراخيص تانية مسموحة تجاريًا (منفصلة عن القائمة الأساسية)

| الأداة | المستودع | الترخيص | ملاحظات |
|---|---|---|---|
| WhisperX | [m-bain/whisperX](https://github.com/m-bain/whisperX) | BSD-2-Clause | تفريغ مع تحديد المتحدثين وطوابع زمنية أدق، فوق faster-whisper. متحقق 17 ديسمبر 2026 |

## مرشّحة للتحقق (لم نتأكد منها في هذا الإصدار)

- `rhasspy/piper` — MIT، لكن المستودع **archived** (متوقف)؛ البديل الحالي هو `OHF-Voice/piper1-gpl`.
- `audacity/audacity` — محرر صوت رسومي، لكن GitHub ما حددش ترخيصه تلقائيًا (NOASSERTION)؛ يحتاج مراجعة.
- `m-bain/whisperX` — **اتحققت** (BSD-2-Clause، متحقق 17 ديسمبر 2026) وانتقلت لقسم «تراخيص تانية مسموحة تجاريًا».
- `rany2/edge-tts` — أصوات عربية (منها مصري) بجودة عالية وبدون مفتاح، وشغال فعلاً، بس GitHub ما حددش ترخيصه (NOASSERTION)، وبيستخدم خدمة Edge مش API رسمي. راجع الترخيص قبل الاعتماد عليه.
- `hexgrad/kokoro` — Apache-2.0، صوت مفتوح المصدر كويس، بس **مفيهوش عربي**.
