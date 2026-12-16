#!/usr/bin/env python3
"""
قالب — تجميع شرائح صور + تعليق صوتي في فيديو (MoviePy)
القالب ده مش متجرّب على كل بيئة. عدّل المسارات قبل التشغيل.
المتطلبات: pip install moviepy  (وبيحتاج FFmpeg متثبت)

الاستخدام:
    python 05_slideshow_moviepy.py --images ./images --audio voice.wav --out video.mp4
"""
import argparse
from pathlib import Path

from moviepy import AudioFileClip, ImageClip, concatenate_videoclips


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--images", required=True, help="مجلد الصور (jpg/png)")
    ap.add_argument("--audio", required=True, help="ملف التعليق الصوتي")
    ap.add_argument("--out", default="video.mp4")
    ap.add_argument("--size", default="1080x1920", help="مقاس الإخراج، مثال 1920x1080")
    ap.add_argument("--fps", type=int, default=30)
    args = ap.parse_args()

    w, h = (int(x) for x in args.size.lower().split("x"))
    files = sorted(p for p in Path(args.images).iterdir()
                   if p.suffix.lower() in {".jpg", ".jpeg", ".png", ".webp"})
    if not files:
        raise SystemExit("مفيش صور في المجلد")

    audio = AudioFileClip(args.audio)
    per_image = audio.duration / len(files)   # توزيع الصوت بالتساوي على الصور

    clips = [
        ImageClip(str(f)).with_duration(per_image).resized((w, h))
        for f in files
    ]
    video = concatenate_videoclips(clips, method="compose").with_audio(audio)
    video.write_videofile(args.out, fps=args.fps, codec="libx264",
                          audio_codec="aac", preset="veryfast")
    print(f"done: {args.out} ({video.duration:.1f}s, {len(files)} images)")


if __name__ == "__main__":
    main()
