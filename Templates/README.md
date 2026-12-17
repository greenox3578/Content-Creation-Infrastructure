# Templates — قوالب تشغيل جاهزة

كل ملف هنا **قالب**، مش سكريبت نهائي: انسخه لمشروعك، عدّل المتغيرات في أول الملف، وبعدها شغّله.

- القوالب صحيحة الشكل ومكتوبة حسب واجهات الأدوات الحالية، لكن **مش كلها متجرّبة على كل نظام تشغيل**.
- كل قالب مكتوب في أوله: المتطلبات، والاستخدام.
- المتطلبات بتتثبت بأمر واحد، ومفيش أي مفاتيح أو حسابات مطلوبة.

## الفهرس

| # | الملف | بيعمل إيه | المتطلبات | الاستخدام |
|---|---|---|---|---|
| 01 | `01_transcribe_whisper.sh` | تفريغ صوت/فيديو لنص + SRT بـ faster-whisper | `pip install faster-whisper` | `bash 01_transcribe_whisper.sh voice.mp3 out ar` |
| 02 | `02_tts_piper.sh` | تحويل نص لتعليق صوتي + تسوية المستوى | `pip install piper-tts` + ملف صوت onnx | `bash 02_tts_piper.sh script.txt out.wav voice.onnx` |
| 03 | `03_clean_audio.sh` | تنظيف ضوضاء + تسوية + قص الصمت | `ffmpeg` + `pip install pydub` | `bash 03_clean_audio.sh raw.wav clean.wav` |
| 04 | `04_burn_subtitles.sh` | حرق SRT على الفيديو بتنسيق مقروء | `ffmpeg` + خط عربي | `bash 04_burn_subtitles.sh in.mp4 subs.srt out.mp4` |
| 05 | `05_slideshow_moviepy.py` | صور + صوت → فيديو (MoviePy) | `pip install moviepy` | `python 05_slideshow_moviepy.py --images ./img --audio v.wav --out out.mp4` |
| 06 | `06_script_with_ollama.sh` | توليد سكريبت فيديو بنموذج محلي | Ollama شغال + `jq` | `bash 06_script_with_ollama.sh "موضوع" 60 script.md` |
| 07 | `07_remove_background.sh` | إزالة خلفية صور بدفعة | `pip install "rembg[cli]"` | `bash 07_remove_background.sh ./in ./out` |
| 08 | `08_vertical_reframe.sh` | تحويل 16:9 إلى 9:16 للشورتس | `ffmpeg` | `bash 08_vertical_reframe.sh in.mp4 out.mp4 center` |
| 09 | `09_gemini_script.sh` | سكريبت فيديو بمفتاح Gemini المجاني | `curl` + `jq` + `GEMINI_API_KEY` | `GEMINI_API_KEY=... bash 09_gemini_script.sh "موضوع" 60 script.md` |
| 10 | `10_openrouter_script.sh` | نفس السكريبت بمفتاح OpenRouter | `curl` + `jq` + `OPENROUTER_API_KEY` | `OPENROUTER_API_KEY=... bash 10_openrouter_script.sh "موضوع" 60 script.md` |
| 11 | `11_groq_transcribe.sh` | تفريغ صوت لـ SRT و TXT بـ Groq whisper | `curl` + `jq` + `python3` + `GROQ_API_KEY` | `GROQ_API_KEY=... bash 11_groq_transcribe.sh voice.mp3 subs ar` |
| 12 | `12_read_image.sh` | قراءة نص صورة (ملصق/فاتورة) بموديل رؤية | `curl` + `jq` + `base64` + مفتاح | `GEMINI_API_KEY=... bash 12_read_image.sh label.jpg "اكتب النص"` |
| 13 | `13_gemini_transcribe.sh` | تفريغ صوت بـ Gemini Transcribe 1 | `python3` + `GEMINI_API_KEY` | `GEMINI_API_KEY=... bash 13_gemini_transcribe.sh voice.ogg out.txt ar-EG` |
| 14 | `14_gemini_sheet_audit.sh` | تدقيق شيت كامل (تناقضات/نواقص/تصنيفات/تكرار) في طلب Gemini واحد | `python3` + `GEMINI_API_KEY` | `GEMINI_API_KEY=... bash 14_gemini_sheet_audit.sh sheet.xlsx audit/` |
| 15 | `15_read_qr_barcode.py` | قراءة QR والباركود الخطي من صورة أو فولدر، لو ظاهرين بوضوح | `pip install opencv-contrib-python-headless` | `python3 15_read_qr_barcode.py ./image-or-folder` |
| 16 | `16_ocr_space_read.sh` | قراءة فاتورة أو جدول أو ملصق **مطبوع** بـ OCR.space، وبيرجّع الجدول Markdown | `curl` + `jq` + ImageMagick أو ffmpeg + مفتاح OCR.space (من الخزنة) | `bash 16_ocr_space_read.sh invoice.jpg 3` |

## خط إنتاج كامل في 6 أوامر

```bash
bash 06_script_with_ollama.sh "فكرة الفيديو" 60 script.md      # 1) السكريبت
bash 02_tts_piper.sh script.md voice.wav voice.onnx             # 2) التعليق الصوتي
bash 03_clean_audio.sh voice.wav voice_clean.wav                # 3) تنظيف الصوت
bash 01_transcribe_whisper.sh voice_clean.wav subs ar           # 4) الترجمة
python 05_slideshow_moviepy.py --images ./img --audio voice_clean.wav --out draft.mp4   # 5) التجميع
bash 04_burn_subtitles.sh draft.mp4 subs.srt final.mp4          # 6) حرق الترجمة
```

## خط إنتاج بمفتاح مجاني (بديل لما الجهاز ما يشيلش الشغل)

```bash
GEMINI_API_KEY=... bash 09_gemini_script.sh "فكرة الفيديو" 60 script.md   # 1) السكريبت
bash 02_tts_piper.sh script.md voice.wav voice.onnx                        # 2) التعليق الصوتي (محلي)
GROQ_API_KEY=... bash 11_groq_transcribe.sh voice.wav subs ar             # 3) التفريغ
python 05_slideshow_moviepy.py --images ./img --audio voice.wav --out draft.mp4
bash 04_burn_subtitles.sh draft.mp4 subs.srt final.mp4
GEMINI_API_KEY=... bash 12_read_image.sh label.jpg                        # أي صورة محتاج تقراها
bash 16_ocr_space_read.sh invoice.jpg 3                                   # فاتورة/جدول مطبوع -> جدول Markdown
```

## نصائح

- **اختبر بملف صغير الأول** (10 ثواني) قبل ما تشغّل على مشروع كامل.
- خلّي المخرجات في مجلد `output/` (موجود في `.gitignore`) عشان المستودع يفضل نضيف.
- أي مفتاح أو إعداد خاص يتحط في متغيرات بيئة، مش في الملف.
- القوالب 09 لـ 12 محتاجة مفتاح مجاني في متغير بيئة (`GEMINI_API_KEY` / `OPENROUTER_API_KEY` / `GROQ_API_KEY`). الحدود المجانية بتتغير، وموثّقة في `AI_APIs/README.md` بتاريخ تحقق.
- القالب 16 بياخد مفتاح OCR.space من الخزنة وقت التشغيل (`tools vault write-file`)، وبيقراه في ملف مؤقت `0600` ويتمسح بعد التشغيل. لو شغال بره بيئة الخزنة: `OCR_SPACE_API_KEY` أو `OCR_SPACE_KEY_FILE`. المفتاح ما بيتكتبش في الملف ولا في المستودع. الحدود والأكواد في `AI_APIs/ocr-space.md`.
- لو أمر فشل، اقرأ رسالة الخطأ كاملة: أغلب المشاكل مسار غلط أو مكتبة ناقصة.
