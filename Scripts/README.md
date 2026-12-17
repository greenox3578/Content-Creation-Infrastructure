# Scripts — الأفكار والبحث وكتابة السكريبت

أدوات بتشتغل محليًا على جهازك (مفيش اشتراك ومفيش API مدفوع) عشان تولّد أفكار، تلخّص مصادر، وتكتب سكريبت.

## الأدوات (متحقَّق منها)

| الأداة | المستودع | الترخيص | وظيفتها | إزاي تبدأ |
|---|---|---|---|---|
| Ollama | [ollama/ollama](https://github.com/ollama/ollama) | MIT | تشغيل نماذج لغوية محلية بأمر واحد، وواجهة API محلية على `localhost:11434` | `curl -fsSL https://ollama.com/install.sh \| sh` ثم `ollama run qwen2.5` |
| llama.cpp | [ggml-org/llama.cpp](https://github.com/ggml-org/llama.cpp) | MIT | نفس الفكرة بمحرك C/C++ خفيف، بيشتغل على CPU، وبيعمل سيرفر محلي | `llama-cli -m model.gguf -p "اكتب فكرة فيديو"` |
| textgen | [oobabooga/textgen](https://github.com/oobabooga/textgen) | AGPL-3.0 | واجهة رسومية محلية للنماذج (نص + رؤية + أدوات)، مناسبة للتجربة السريعة | نزّل الإصدار من صفحة Releases وشغّل التطبيق |
| Transformers | [huggingface/transformers](https://github.com/huggingface/transformers) | Apache-2.0 | مكتبة بايثون للنماذج: تلخيص، ترجمة، توليد، تصنيف | `pip install transformers torch` |
| SearXNG | [searxng/searxng](https://github.com/searxng/searxng) | AGPL-3.0 | محرك بحث تجميعي تشغّله بنفسك، نتايج من محركات كتير بدون مفاتيح API | Docker: `docker run -p 8080:8080 searxng/searxng` |
| Argos Translate | [argosopentech/argos-translate](https://github.com/argosopentech/argos-translate) | MIT | ترجمة أوفلاين بدون نت ولا مفتاح، بين لغات كتير ومنها العربي | `pip install argostranslate` ثم `argos-translate --from-lang en --to-lang ar "text"` |

## استعمالها مع بعض

1. **البحث:** شغّل SearXNG محليًا، ابحث عن الموضوع، واجمع 5-10 لينكات/مقتطفات.
2. **التلخيص والزوايا:** ابعت المقتطفات للنموذج المحلي واطلب 10 زوايا مختلفة للموضوع.
3. **السكريبت:** اختار زاوية واكتب البرومبت بالهيكل اللي في `Templates/06_script_with_ollama.sh` (هوك، مقدمة، متن، خاتمة، دعوة لاتخاذ إجراء).
4. **المراجعة:** اطلب من النموذج يقيّم السكريبت ويقصّره 20%، وبعدها عدّل بإيدك.

## سكريبت التشغيل الكامل: `mg_ai_pipeline.sh`

سكريبت واحد بيوصّل مفاتيح الخزنة بخط الإنتاج: يكتب سكريبت ريل عربي، ويفرّغ صوت أو فيديو لنص عربي. مفيش مفتاح في الكود ولا في المستودع: بيقرا نسخة الخزنة وقت التشغيل ويمسحها بعد ما يخلص.

```bash
# سكريبت ريل: هوك + متن + دعوة لاتخاذ إجراء
bash Scripts/mg_ai_pipeline.sh script --topic "الهيمكسازول وفطر الجذور" --seconds 45

# تفريغ صوت أو فيديو: نص + SRT
bash Scripts/mg_ai_pipeline.sh transcribe --input voice.m4a --lang ar
```

**سلسلة الاحتياط** (اتجرّبت فعليًا 17 ديسمبر 2026):

| الخطوة | الأساسي | لو فشل |
|---|---|---|
| سكريبت الريل | Gemini `gemini-3.5-flash-lite` | OpenRouter `nemotron-3-ultra-550b:free` → Groq `gpt-oss-120b` |
| تفريغ الصوت | Groq `whisper-large-v3` (نص + SRT) | Gemini `gemini-transcribe-1` (نص بس) |

**المفاتيح:** قبل التشغيل لازم نسخة من الخزنة في `~/.vault`:

```bash
tools vault write-file --name "Gemini API key" --key password --return-channel whatsapp
# ونفس الأمر لـ "OpenRouter API key" و "Groq API key"
```

السكريبت بيدوّر على `~/.vault/<prefix>-*/password`، ولو لقى متغير بيئة (`GEMINI_API_KEY` / `OPENROUTER_API_KEY` / `GROQ_API_KEY`) بيمشي عليه، وفي الآخر بيمسح النسخ اللي قراها بـ `shred -u`. أمر `bash Scripts/mg_ai_pipeline.sh check` بيوريك المفاتيح اللي شايفها من غير ما يطبع قيمتها.

## ملاحظات مهمة

- لو محتاج موديل أكبر من اللي على جهازك، أو محتاج سرعة أو قراءة صور: [`AI_APIs/README.md`](../AI_APIs/README.md) فيه Gemini و OpenRouter بمفتاح مجاني.
- **ترخيص النماذج مش ترخيص الأداة.** النموذج اللي بتنزّله ليه ترخيصه الخاص؛ بعضها مسموح تجاريًا وبعضها لأ. راجع صفحة النموذج قبل الاستخدام التجاري.
- النماذج الكبيرة (30B+) محتاجة كارت رسومات قوي. ابدأ بـ 3B–8B على CPU، والجودة هتكون كافية للسكريبت والزوايا.
- متحطّش مفاتيح API في السكريبتات: استخدم متغيرات بيئة.

## مرشّحة للتحقق (لم نتأكد منها في هذا الإصدار)

- أدوات سحب/تحويل صفحات الويب للبحث (مثال: `scrapy/scrapy`) — الترخيص BSD؛ محتاجة مراجعة قبل الإضافة للقائمة الأساسية.
- مكتبات تنظيم البرومبتات وتقييمها — الاختيار بيتغير بسرعة، يستحسن نراجعها قبل التثبيت.

## أمر واحد للتشغيل — `mg_run.sh`

`Scripts/mg_run.sh` هو نقطة التشغيل اللي بنستخدمها. بيعمل تلات حاجات في مرة واحدة:

1. **يفحص المفاتيح** اللي الوضع الحالي محتاجها في `~/.vault` (من غير ما يطبع أي قيمة).
2. **يشغّل** `mg_ai_pipeline.sh` بنفس الوسائط.
3. **ينضّف** أي نسخة مفتاح باقية بعد التشغيل (`shred`)، حتى لو التشغيل فشل أو اتقطع.

```bash
# سكريبت ريل
bash Scripts/mg_run.sh script --topic "الهيمكسازول وفطر الجذور" --seconds 45
# تفريغ صوت أو فيديو
bash Scripts/mg_run.sh transcribe --input /downloads/voice.m4a --lang ar
# حالة المفاتيح (بدون قيم)
bash Scripts/mg_run.sh check
# أمر سحب المفاتيح من الخزنة
bash Scripts/mg_run.sh pull
```

**سحب المفاتيح** (بيتنفّذ في صندوق الأدوات، سطر واحد، قبل التشغيل):

```bash
for n in "Gemini API key" "OpenRouter API key" "Groq API key"; do tools vault write-file --name "$n" --key password --return-channel telegram --json; done
```

لو نسيت السحب، `mg_run.sh` بيوقف فورًا (كود خروج 3) ويطبع نفس السطر ده — مش بيحاول يشغّل بمفاتيح ناقصة.

**قواعد ثابتة:** مفيش مفتاح في أي ملف داخل الريبو، مفيش مفتاح في اللوج، ومفيش أي تعديل على الماستر من هذا الخط.
