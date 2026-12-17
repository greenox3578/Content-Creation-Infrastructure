# Agents — وكلاء يشتغلوا على جهازك بمفتاح مجاني

الوكلاء دول برامج بتشتغل **على جهازك انت** (ويندوز/ماك/لينكس)، وبتاخد مفتاح مجاني من `AI_APIs` وتشتغل بيه. مش محتاجين سيرفر ولا اشتراك.

## الأدوات (متحقَّق منها من GitHub API في 17 ديسمبر 2026)

| الأداة | المستودع | الترخيص | وظيفتها | إيه اللي محتاجينه |
|---|---|---|---|---|
| Cline | [cline/cline](https://github.com/cline/cline) | Apache-2.0 | وكيل جوه VS Code: يقرا المشروع، يكتب كود، يشغّل أوامر، ويعدّل ملفات | VS Code + مفتاح |
| Aider | [Aider-AI/aider](https://github.com/Aider-AI/aider) | Apache-2.0 | وكيل في التيرمنال: تعديل كود بالكلام وربطه بـ git | Python + مفتاح |
| OpenHands | [All-Hands-AI/OpenHands](https://github.com/All-Hands-AI/OpenHands) | MIT | وكيل أكبر بيشتغل على مهام كاملة (كود، ملفات، تيرمنال) | Docker أو جهاز قوي + مفتاح |
| Open WebUI | [open-webui/open-webui](https://github.com/open-webui/open-webui) | GitHub ما حددش ترخيصه تلقائيًا (NOASSERTION) — راجعه | واجهة شات زي ChatGPT على مفاتيحك انت | Docker + مفتاح |
| LibreChat | [danny-avila/LibreChat](https://github.com/danny-avila/LibreChat) | MIT | نفس الفكرة: واجهة شات لكل الموديلات، مع ملفات ومحادثات محفوظة | Docker + مفتاح |
| AnythingLLM | [Mintplex-Labs/anything-llm](https://github.com/Mintplex-Labs/anything-llm) | MIT | شات على مستنداتك (PDF، شيتات، نوتس) ببحث داخلي | برنامج جاهز أو Docker |
| Langflow | [langflow-ai/langflow](https://github.com/langflow-ai/langflow) | MIT | بناء فلوهات بالعقل البصري (nodes) وتشغيلها كـ API | Python + مفتاح |
| CrewAI | [crewAIInc/crewAI](https://github.com/crewAIInc/crewAI) | MIT | تنسيق أكتر من وكيل على مهمة واحدة (بايثون) | Python + مفتاح |

## إزاي تختار

- **بتعدّل كود في مشروع** → Cline جوه VS Code.
- **شغل سريع في التيرمنال** → Aider.
- **مهمة كبيرة تسيبها تشتغل لوحدها** → OpenHands.
- **واجهة شات على مفاتيحك بدل الاشتراكات** → Open WebUI أو LibreChat.
- **شات على ملفاتك ومستنداتك** → AnythingLLM.
- **أتمتة بشكل بصري** → Langflow.

## ربط المفتاح

Groq و OpenRouter بيكلموا نفس واجهة OpenAI، فمعظم الأدوات دي بتقبل:
- **Groq:** `base_url = https://api.groq.com/openai/v1` والموديل `openai/gpt-oss-120b`.
- **OpenRouter:** `base_url = https://openrouter.ai/api/v1` والموديل `nvidia/nemotron-3-ultra-550b-a55b:free`.
- **Gemini:** ليه واجهة متوافقة مع OpenAI على `https://generativelanguage.googleapis.com/v1beta/openai/` (اختبرها قبل ما تعتمد عليها: بعض الأدوات بتتعامل معاها بشكل مختلف).

المفتاح يتحط في إعدادات الأداة أو في متغير بيئة، ومش في أي ملف مرفوع.

## بترخيص مش مفتوح أو المشروع متوقف (منفصلين عن الجدول فوق)

- **n8n** ([n8n-io/n8n](https://github.com/n8n-io/n8n)) — ترخيص Sustainable Use: مجاني للاستخدام الداخلي، ومش مسموح تبيعه كخدمة. مش مفتوح المصدر بالمعنى المتعارف عليه.
- **Dify** ([langgenius/dify](https://github.com/langgenius/dify)) — GitHub ما حددش ترخيصه تلقائيًا (NOASSERTION)، وبيضيف شروط على الاستخدام التجاري. راجعه.
- **Flowise** ([FlowiseAI/Flowise](https://github.com/FlowiseAI/Flowise)) — المستودع **archived** (متوقف).
- **AutoGen** ([microsoft/autogen](https://github.com/microsoft/autogen)) — المستودع **archived**، وترخيصه على GitHub ظاهر CC-BY-4.0.

## ملاحظات

- الوكلاء دول بيشغّلوا أوامر على جهازك. اشتغل دايمًا في مجلد مشروع، واعمل commit أو نسخة قبل أي تشغيل.
- أداة واحدة تكفي للبداية. Cline أو Aider أقصر طريق، والباقي بعد ما تحتاج.
- **Grocy** ([grocy/grocy](https://github.com/grocy/grocy)، MIT) مش وكيل ذكاء اصطناعي: ده نظام مخزون وباركود جاهز، ومنفصل تمامًا عن المحتوى. مذكور هنا عشان ما يتلخبطش مع الوكلاء.
