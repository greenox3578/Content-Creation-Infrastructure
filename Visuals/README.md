# Visuals — توليد الصور، إزالة الخلفيات، ومعالجة المرئيات

## الأدوات (متحقَّق منها)

### توليد وتعديل الصور

| الأداة | المستودع | الترخيص | ملاحظات |
|---|---|---|---|
| ComfyUI | [Comfy-Org/ComfyUI](https://github.com/Comfy-Org/ComfyUI) | GPL-3.0 | واجهة عُقد (nodes) لتوليد الصور والفيديو، وبتدي API محلي تقدر تنادي عليه من السكريبت |
| Diffusers | [huggingface/diffusers](https://github.com/huggingface/diffusers) | Apache-2.0 | مكتبة بايثون لتوليد الصور والفيديو، مناسبة للأتمتة والدفعات |
| rembg | [danielgatis/rembg](https://github.com/danielgatis/rembg) | MIT | إزالة خلفية الصور بأمر واحد أو من بايثون |
| OpenCV | [opencv/opencv](https://github.com/opencv/opencv) | Apache-2.0 | معالجة صور وفيديو: قص، تحجيم، كتابة نص، إضافة شعار، تحويل صيغ |
| PaddleOCR | [PaddlePaddle/PaddleOCR](https://github.com/PaddlePaddle/PaddleOCR) | Apache-2.0 | قراءة نص من الصور: ملصقات منتجات، فواتير، أوراق، ولوحات. بيدعم العربي وبيشتغل على CPU |

```bash
# إزالة خلفية
pip install rembg
rembg i input.jpg output.png
rembg p ./images_in ./images_out      # دفعة كاملة

# توليد صورة بـ diffusers (محتاج كارت رسومات أو صبر على CPU)
pip install diffusers torch accelerate
python - <<'PY'
from diffusers import AutoPipelineForText2Image
import torch
pipe = AutoPipelineForText2Image.from_pretrained("stabilityai/sd-turbo", torch_dtype=torch.float16, variant="fp16")
img = pipe(prompt="cinematic still, morning light, minimal composition", num_inference_steps=2).images[0]
img.save("out.png")
PY
```

## استعمالها مع بعض

1. **توليد الخلفيات والمشاهد** بـ ComfyUI (تجربة يدوية سريعة) أو Diffusers (دفعة أتوماتيك).
2. **إزالة الخلفية** بـ rembg لو عايز تحط المنتج/الشخص على خلفية تانية.
3. **التجميع والقص والتحجيم** بـ OpenCV أو FFmpeg (مقاس 9:16 للريلز/شورتس، 1:1 للإنستجرام).
4. **التحقق البصري:** افتح الصورة الناتجة وشوفها بعينك قبل ما تدخلها الفيديو — المقاسات والحواف والألوان هي أول حاجة بتفضح الشغل الأوتوماتيك.

## ملاحظات

- **النماذج مش مفتوحة دائمًا:** كتير من نماذج توليد الصور ليها تراخيص استخدام (أحيانًا بتمنع الاستخدام التجاري أو بتحتاج موافقة). راجع ترخيص النموذج نفسه، مش الأداة بس.
- النماذج محتاجة كارت رسومات 8GB+ لتجربة مريحة؛ على CPU هتكون بطيئة جدًا.
- أي صورة فيها شخص حقيقي: خد موافقة قبل النشر، ومتنسبش صورة لحد.
- لو محتاج موديل رؤية يقرا صورة ملصق أو فاتورة ويرجّع النص: `Templates/12_read_image.sh` بمفتاح مجاني (التفاصيل في [`AI_APIs/README.md`](../AI_APIs/README.md)).

## تراخيص تانية مسموحة تجاريًا (منفصلة عن القائمة الأساسية)

| الأداة | المستودع | الترخيص | ملاحظات |
|---|---|---|---|
| Real-ESRGAN | [xinntao/Real-ESRGAN](https://github.com/xinntao/Real-ESRGAN) | BSD-3-Clause | تكبير وتحسين جودة الصور القديمة أو الصغيرة. متحقق 17 ديسمبر 2026 |

## مرشّحة للتحقق (لم نتأكد منها في هذا الإصدار)

- `Sanster/IOPaint` — إزالة/تعديل عناصر من الصورة، Apache-2.0، لكن المستودع **archived** (آخر تحديث أبريل 2025).
- `xinntao/Real-ESRGAN` — **اتحققت** (BSD-3-Clause، 17 ديسمبر 2026) وانتقلت لقسم «تراخيص تانية مسموحة تجاريًا».
- موديلات توليد صور بكود مفتوح: `QwenLM/Qwen-Image` و `black-forest-labs/flux` (الاتنين Apache-2.0 للكود). **ترخيص الأوزان منفصل وبيختلف**، فراجعه قبل الاستخدام التجاري.
- `python-pillow/Pillow` — مكتبة الصور الأساسية في بايثون. GitHub بيرجّع ترخيصها NOASSERTION (وهي MIT-CMU في ملف الترخيص)؛ محتاجة مراجعة يدوية قبل ما تتنقل للقائمة الأساسية.
