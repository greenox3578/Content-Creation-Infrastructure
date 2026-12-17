# Video_Automation — المونتاج البرمجي، الترجمة، وإنتاج الفيديو

## الأدوات (متحقَّق منها)

| الأداة | المستودع | الترخيص | ملاحظات |
|---|---|---|---|
| FFmpeg | [FFmpeg/FFmpeg](https://github.com/FFmpeg/FFmpeg) | LGPL-2.1+ / GPL-2.0+ حسب بناء الحزمة | العمود الفقري: قص، دمج، تحجيم، حرق ترجمة، خلط صوت، تحويل صيغ، تسريع/تبطيء |
| MoviePy | [Zulko/moviepy](https://github.com/Zulko/moviepy) | MIT | مونتاج ببايثون: تركيب مقاطع، نص متحرك، شرائح صور، صوت |
| VidGear | [abhiTronix/vidgear](https://github.com/abhiTronix/vidgear) | Apache-2.0 | قراءة/كتابة فيديو عالية الأداء (خيوط متوازية + FFmpeg)، مناسبة للمعالجة على دفعات |
| OpenTimelineIO | [AcademySoftwareFoundation/OpenTimelineIO](https://github.com/AcademySoftwareFoundation/OpenTimelineIO) | Apache-2.0 | قراءة وكتابة تايم لاين وتبادله بين برامج المونتاج (EDL / XML) |

## أهم أوامر FFmpeg اللي هتستخدمها كل يوم

```bash
# قص من 00:30 لمدة 15 ثانية بدون إعادة ترميز (سريع جدًا)
ffmpeg -ss 00:00:30 -i in.mp4 -t 15 -c copy cut.mp4

# دمج عدة مقاطع بنفس المواصفات
printf "file '%s'\n" part1.mp4 part2.mp4 part3.mp4 > list.txt
ffmpeg -f concat -safe 0 -i list.txt -c copy merged.mp4

# 16:9 إلى 9:16 (قص من النص)
ffmpeg -i in.mp4 -vf "crop=ih*9/16:ih,scale=1080:1920" -c:a copy vertical.mp4

# حرق الترجمة على الفيديو
ffmpeg -i in.mp4 -vf "subtitles=subs.srt:force_style='FontName=Arial,FontSize=22'" -c:a copy out.mp4

# استخراج الصوت، أو استبداله
ffmpeg -i in.mp4 -vn -acodec pcm_s16le audio.wav
ffmpeg -i in.mp4 -i voice.wav -map 0:v -map 1:a -c:v copy -shortest out.mp4
```

## استعمالها مع بعض

1. **الصوت أولًا:** اطلع السكريبت والفويس أوفر، سوّي مستواه، واعرف طوله بالثانية.
2. **بناء المشاهد:** MoviePy يجمّع صور/مقاطع + صوت + نص في تايم لاين.
3. **التجميع النهائي بـ FFmpeg:** دمج، حرق الترجمة، تصدير بمواصفات المنصة (1080x1920 للشورتس، 1920x1080 ليوتيوب).
4. **مراجعة بصرية:** شغّل الفيديو واتفرج عليه كامل قبل النشر — الحواف، التوقيت، وضوح النص مش بيبانوا في الكود.

## مواصفات تصدير مقترحة

| المنصة | المقاس | الفريمات | ملاحظات |
|---|---|---|---|
| يوتيوب (أفقي) | 1920x1080 | 30 | H.264 + AAC، صوت 48kHz |
| شورتس/ريلز/تيك توك | 1080x1920 | 30 | ابدأ بمقاس عمودي من الأول، متقصّش بعدين |
| مربع (إنستجرام فيد) | 1080x1080 | 30 | النص في النص الآمن |

## ملاحظات

- نسخة FFmpeg اللي بتتثبت من مدير الحزم بتختلف في الترخيص حسب الخيارات المفعّلة؛ لو بتوزّع منتج تجاري راجع ترخيص البناء اللي بتستخدمه.
- MoviePy بيعتمد على FFmpeg تحت الكواليس، فلازم يكون متثبت.
- التصدير بياخد وقت على CPU؛ استخدم `-preset veryfast` أثناء المراجعة و`-preset slow` في النسخة النهائية.

## تراخيص تانية مسموحة تجاريًا (منفصلة عن القائمة الأساسية)

| الأداة | المستودع | الترخيص | ملاحظات |
|---|---|---|---|
| auto-editor | [WyattBlue/auto-editor](https://github.com/WyattBlue/auto-editor) | Unlicense | قص الصمت والأجزاء الميتة من الفيديو أوتوماتيك، بيوفر وقت مونتاج كبير. متحقق 17 ديسمبر 2026 |
| yt-dlp | [yt-dlp/yt-dlp](https://github.com/yt-dlp/yt-dlp) | Unlicense | تحميل مواد مرجعية وملفات فيديو للتحليل (راجع حقوق الاستخدام قبل النشر) |

## مرشّحة للتحقق (لم نتأكد منها في هذا الإصدار)

- `AcademySoftwareFoundation/OpenTimelineIO` — **اتحققت** (Apache-2.0، 17 ديسمبر 2026) وانتقلت للقائمة الأساسية.
- `blender/blender` — إنتاج ثلاثي الأبعاد ومونتاج فيديو داخل Blender؛ لم نتحقق منه في هذا الإصدار.
- `WyattBlue/auto-editor` — **اتحققت** (Unlicense، 17 ديسمبر 2026) وانتقلت لقسم «تراخيص تانية مسموحة تجاريًا».
- توليد فيديو من نص أو صورة: `Wan-Video/Wan2.2` و `Lightricks/LTX-Video` (الاتنين Apache-2.0 للكود). محتاجين كارت رسومات قوي، وترخيص الأوزان منفصل.
