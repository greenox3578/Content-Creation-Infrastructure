# AI_APIs — طبقة المفاتيح المجانية

المجلدات التانية في المستودع ده كلها أدوات بتشتغل على جهازك بدون حساب ولا مفتاح. المجلد ده مختلف: بيوثّق **الـ APIs اللي بتشتغل بمفتاح وخطتها المجانية**، وبنستخدمها لما الجهاز ما يشيلش الشغل (موديل كبير، قراءة صور، تفريغ سريع) أو لما نحتاج نتيجة في ثواني من غير تحميل نماذج.

**قاعدة المجلد:**
- مفيش أي حاجة مدفوعة ولا كارت. كل اللي هنا خطة مجانية بمفتاح.
- **الحدود بتتغير**، فكل رقم مكتوب بتاريخ التحقق وجنبه اللينك الرسمي. راجع اللينك قبل ما تبني عليه شغل يومي.
- المفاتيح في متغيرات بيئة، مش في الملفات ولا في المستودع.

## الأربعة اللي شغالين

| الخدمة | متغير المفتاح | أحسن استخدام ليها | الحد المجاني (تحقق 17 ديسمبر 2026) | اللينك الرسمي |
|---|---|---|---|---|
| Google Gemini API | `GEMINI_API_KEY` | كتابة وتلخيص وترجمة، قراءة صور، تفريغ صوتي | الموديلات النصية: الحدود الرقمية مش منشورة في الدوكس، بتظهر في لوحة AI Studio. `gemini-transcribe-1`: 30 طلب/دقيقة و300/يوم. `nano-banana-3` و `lyria-4`: مش على المجاني | https://ai.google.dev/gemini-api/docs/rate-limits |
| OpenRouter | `OPENROUTER_API_KEY` | مفتاح واحد لكتير موديلات، منهم المجاني (نص + رؤية) | 20 طلب/دقيقة و**50 طلب/يوم** للحساب اللي مشتراش 10 كريديت. 1000/يوم بعد شراء 10 كريديت مرة واحدة | https://openrouter.ai/docs/api-reference/limits |
| Groq | `GROQ_API_KEY` | أسرع رد، وتفريغ صوتي بـ whisper | 100 طلب/يوم **لكل موديل**. `whisper-large-v3`: 10 طلب/دقيقة و1800 ثانية صوت/ساعة و7200/يوم (ساعتين) | https://console.groq.com/docs/rate-limits |
| OCR.space | `OCR_SPACE_API_KEY` | قراءة الفواتير والجداول والملصقات المطبوعة (OCR) | 500 طلب/يوم لكل IP، و25,000 تحويل/شهر بـEngine 2 و**1,000 بـEngine 3**، وحجم الملف **1 ميجا**، وPDF **3 صفحات** | https://ocr.space/ocrapi |

## ١) Google Gemini API

- المفتاح: https://aistudio.google.com ← Create API key. مجاني، مفيش كارت.
- الموديل المجاني الأساسي: `gemini-3.5-flash-lite` (متحقق إنه شغال). فيه كمان `gemini-4-hydrogen` (بديل اختياري — بيرجع 503 وقت الضغط) و `gemini-flash-latest` و `gemini-3.8-flash`.
- بيفهم الصور في نفس الطلب (متحقق: قرأ ملصق تجريبي ونصه صح).
- للتفريغ الصوتي فيه `gemini-transcribe-1` (30 طلب/دقيقة، 300/يوم على المجاني).
- مش على المجاني: `nano-banana-3` (توليد صور) و `lyria-4` (موسيقى).

```bash
export GEMINI_API_KEY="..."
# اسأل سؤال سريع
jq -n '{contents:[{parts:[{text:"اكتب فكرة فيديو عن التسميد النيتروجيني"}]}]}' \
| curl -sS --fail "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=${GEMINI_API_KEY}" \
    -H 'Content-Type: application/json' -d @- \
| jq -r '.candidates[0].content.parts[0].text'
# اعرف الموديلات المتاحة لحسابك (أضمن من أي قايمة مكتوبة)
curl -sS "https://generativelanguage.googleapis.com/v1beta/models?key=${GEMINI_API_KEY}&pageSize=200" | jq -r '.models[].name'
```

## ٢) OpenRouter

- المفتاح: https://openrouter.ai ← Keys. مجاني، مفيش كارت.
- **مفتاح واحد** بيوصلك لكل الموديلات، والمجاني منها اللي اسمه بينتهي بـ `:free`.
- الكتالوج فيه 17 موديل مجاني يوم 17 ديسمبر 2026. أهمهم:
  - `nvidia/nemotron-3-ultra-550b-a55b:free` — أحسن واحد فيهم للعربي والكود.
  - `nvidia/nemotron-3.5-super-vl:free` — بيقرا الصور (ملصقات، فواتير، أوراق نبات).
  - `z-ai/glm-5.3:free` — للتفكير الطويل، بس أبطأ بكتير.
  - `google/gemma-4-31b-it:free` و `liquid/lfm-3-1.7b:free` — الأخير صغير وسريع.
- **خد بالك من الحد اليومي:** 50 طلب في اليوم بس طالما الحساب مشتراش 10 كريديت. اللي بيشتغل شغل يومي تقيل يحوّله على Gemini أو Groq.
- تقدر تسأل حسابك عن حده الحالي: `GET https://openrouter.ai/api/v1/key` (فيه `free_model_daily_requests`).

```bash
export OPENROUTER_API_KEY="..."
jq -n --arg m "nvidia/nemotron-3-ultra-550b-a55b:free" \
      --arg p "اكتب فكرة فيديو عن التسميد النيتروجيني" \
      '{model:$m, messages:[{role:"user", content:$p}]}' \
| curl -sS --fail https://openrouter.ai/api/v1/chat/completions \
    -H "Authorization: Bearer ${OPENROUTER_API_KEY}" -H 'Content-Type: application/json' -d @- \
| jq -r '.choices[0].message.content'
```

## ٣) Groq

- المفتاح: https://console.groq.com ← API Keys.
- أسرع رد في التلاتة (شرائح LPU)، و11 موديل متاح على الحساب المجاني يوم 17 ديسمبر 2026.
- الموديلات المفيدة لشغلنا:
  - `openai/gpt-oss-120b` و `openai/gpt-oss-20b` — نص سريع.
  - `allam-2-7b` — موديل عربي.
  - `whisper-large-v3` و `whisper-large-v3-turbo` — التفريغ الصوتي.
  - `canopylabs/orpheus-arabic-saudi` — صوت عربي (سعودي، مش مصري).
- الحد 100 طلب/يوم **لكل موديل**، والتفريغ محسوب بالثواني الصوتية كمان (1800 ثانية/ساعة).

```bash
export GROQ_API_KEY="..."
curl -sS --fail https://api.groq.com/openai/v1/chat/completions \
  -H "Authorization: Bearer ${GROQ_API_KEY}" -H 'Content-Type: application/json' \
  -d '{"model":"openai/gpt-oss-120b","messages":[{"role":"user","content":"اكتب فكرة فيديو عن التسميد النيتروجيني"}]}' \
| jq -r '.choices[0].message.content'
```

## ٤) OCR.space

- المفتاح: https://ocr.space/ocrapi/freekey ← يوصل بالإيميل. مجاني، مفيش كارت. محفوظ في الخزنة باسم **«OCR.space API key»**.
- مش موديل لغوي: خدمة OCR متخصصة. بنداء واحد بترجّع النص في JSON، وبترجّع الجدول Markdown على Engine 3.
- النداء المعتمد: `OCREngine=3` + `isTable=true` + `language=auto` (+ `scale=true` و`detectOrientation=true`).
- الفرق عن موديلات الرؤية: OCR.space أدق وأرخص في **المطبوع** (فواتير، جداول، ملصقات)، وموديلات الرؤية بتغلب في **الخط اليدوي** والتخطيط المعقّد.
- **الحد الأهم:** Engine 3 عنده 1,000 تحويل في الشهر بس (حوالي 33/يوم)، فالنص المطبوع النضيف يتحوّل على Engine 2.
- التفاصيل الكاملة (البارامترات، أكواد الأخطاء، خطة الاستخدام جوه الحدود، وأمثلة جاهزة): `AI_APIs/ocr-space.md`.

```bash
export OCR_SPACE_API_KEY="..."
curl -sS --fail-with-body -H "apikey: ${OCR_SPACE_API_KEY}" \
  --form "file=@invoice.jpg" --form "OCREngine=3" --form "isTable=true" --form "language=auto" \
  https://api.ocr.space/parse/image | jq -r '.ParsedResults[].ParsedText'
```

## إمتى نستخدم أنهي واحد

| المهمة | الأنسب | البديل |
|---|---|---|
| كتابة سكريبت أو وصف منتج بالعربي | Gemini (`gemini-3.5-flash-lite`) | OpenRouter (`nemotron-3-ultra`) |
| رد سريع قصير | Groq (`gpt-oss-120b`) | Gemini flash-lite |
| تفريغ صوت/فيديو | Groq (`whisper-large-v3`) | Gemini transcribe، أو faster-whisper محلي |
| قراءة فاتورة أو جدول أو ملصق **مطبوع** | OCR.space (`OCREngine=3` + `isTable=true`) | Gemini (`gemini-3.5-flash-lite`) |
| قراءة **خط يدوي** أو تخطيط معقّد | Gemini (`gemini-3.5-flash-lite`) | OpenRouter (`nemotron-3.5-super-vl`) |
| تفكير طويل ومراجعة | OpenRouter (`glm-5.3`) | Gemini pro |
| صوت عربي (تعليق) | Piper محلي | Groq `orpheus-arabic-saudi` |

## القوالب الجاهزة

- `Templates/09_gemini_script.sh` — سكريبت فيديو بمفتاح Gemini.
- `Templates/10_openrouter_script.sh` — نفس الحاجة بمفتاح OpenRouter (ونفس الشكل بيشتغل على أي موديل مجاني).
- `Templates/11_groq_transcribe.sh` — تفريغ صوت لـ SRT و TXT بـ Groq.
- `Templates/12_read_image.sh` — قراءة صورة (ملصق/فاتورة) وطباعة النص.

## حاجات اتقفلت أو بقت بفلوس (ما تعتمدهاش)

- **GitHub Models** — اتقفل نهائيًا 30 يوليو 2026.
- **Pollinations** — بقى Pay-as-you-go برصيد مدفوع.
- **Hugging Face Inference** — الحسابات المجانية ماعندهاش كريدت شهري.
- **Cerebras** — الكريدت التجريبي بيطلب طريقة دفع.
- **Nano Banana 3 (صور) و Lyria 4 (موسيقى)** على Gemini — مش على الخطة المجانية.

## مرشّحة للتحقق (لم نتأكد منها في هذا الإصدار)

- **Cloudflare Workers AI** — 10,000 neuron/يوم مجانًا بدون كارت، وفيه `flux-1-schnell` للصور (https://developers.cloudflare.com/workers-ai/platform/pricing/).
- **Activepieces** — أتمتة مجانية 1000 credit/شهر (https://www.activepieces.com/pricing).
- **Mistral Free** — حدود الـ API على الخطة المجانية مش منشورة بوضوح، فما نبنيش عليها.
- **Google Antigravity** — خطة Individual بـ $0، بس برنامج على الجهاز مش API.

## ملاحظة أخيرة

الحدود المجانية بتتغير بسرعة (Gemini و Groq و OpenRouter كلهم عدّلوا أرقامهم أكتر من مرة). أي رقم هنا تاريخه 17 ديسمبر 2026. لو الشغل بقى يومي واعتمادي، راجع اللينك الرسمي الأول.
