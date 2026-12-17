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

## ملاحظات مهمة

- لو محتاج موديل أكبر من اللي على جهازك، أو محتاج سرعة أو قراءة صور: [`AI_APIs/README.md`](../AI_APIs/README.md) فيه Gemini و OpenRouter بمفتاح مجاني.
- **ترخيص النماذج مش ترخيص الأداة.** النموذج اللي بتنزّله ليه ترخيصه الخاص؛ بعضها مسموح تجاريًا وبعضها لأ. راجع صفحة النموذج قبل الاستخدام التجاري.
- النماذج الكبيرة (30B+) محتاجة كارت رسومات قوي. ابدأ بـ 3B–8B على CPU، والجودة هتكون كافية للسكريبت والزوايا.
- متحطّش مفاتيح API في السكريبتات: استخدم متغيرات بيئة.

## مرشّحة للتحقق (لم نتأكد منها في هذا الإصدار)

- أدوات سحب/تحويل صفحات الويب للبحث (مثال: `scrapy/scrapy`) — الترخيص BSD؛ محتاجة مراجعة قبل الإضافة للقائمة الأساسية.
- مكتبات تنظيم البرومبتات وتقييمها — الاختيار بيتغير بسرعة، يستحسن نراجعها قبل التثبيت.
