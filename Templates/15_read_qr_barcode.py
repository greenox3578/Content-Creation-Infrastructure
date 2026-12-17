#!/usr/bin/env python3
"""Decode QR codes and linear barcodes from one image or a directory."""

from __future__ import annotations

import argparse
from pathlib import Path
import sys

import cv2

IMAGE_SUFFIXES = {".bmp", ".jpeg", ".jpg", ".png", ".tif", ".tiff", ".webp"}


def image_paths(source: Path) -> list[Path]:
    if source.is_file():
        return [source]
    if source.is_dir():
        return sorted(
            (path for path in source.rglob("*") if path.is_file() and path.suffix.lower() in IMAGE_SUFFIXES),
            key=lambda path: str(path).casefold(),
        )
    raise FileNotFoundError(f"file or directory not found: {source}")


def strings(value: object) -> list[str]:
    if value is None:
        return []
    if isinstance(value, str):
        return [value] if value else []
    try:
        return [str(item) for item in value if item is not None and str(item)]
    except TypeError:
        text = str(value)
        return [text] if text else []


def decode_qr(detector: cv2.QRCodeDetector, image) -> list[tuple[str, str]]:
    found: list[tuple[str, str]] = []
    if hasattr(detector, "detectAndDecodeMulti"):
        try:
            result = detector.detectAndDecodeMulti(image)
            if len(result) >= 2:
                found.extend(("QR", text) for text in strings(result[1]))
        except cv2.error:
            pass

    if not found:
        try:
            result = detector.detectAndDecode(image)
            if result and result[0]:
                found.append(("QR", str(result[0])))
        except cv2.error:
            pass
    return found


def decode_barcodes(detector, image) -> list[tuple[str, str]]:
    found: list[tuple[str, str]] = []

    # This API returns the decoded content and its symbology (for example, EAN-13).
    if hasattr(detector, "detectAndDecodeWithType"):
        try:
            result = detector.detectAndDecodeWithType(image)
            if len(result) >= 3:
                values = strings(result[1])
                types = strings(result[2])
                found.extend(
                    (types[index] if index < len(types) else "barcode", value)
                    for index, value in enumerate(values)
                )
        except cv2.error:
            pass

    # Fallback for builds exposing the multi-code interface instead.
    if not found and hasattr(detector, "detectAndDecodeMulti"):
        try:
            result = detector.detectAndDecodeMulti(image)
            if len(result) >= 3:
                values = strings(result[1])
                types = strings(result[2])
                found.extend(
                    (types[index] if index < len(types) else "barcode", value)
                    for index, value in enumerate(values)
                )
        except cv2.error:
            pass
    return found


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Read QR codes and linear barcodes from an image or recursively from a folder."
    )
    parser.add_argument("path", type=Path, help="image file or folder containing images")
    args = parser.parse_args()

    try:
        paths = image_paths(args.path)
    except FileNotFoundError as error:
        print(error, file=sys.stderr)
        return 2

    if not paths:
        print(f"no supported images found: {args.path}")
        return 0

    barcode_module = getattr(cv2, "barcode", None)
    barcode_class = getattr(barcode_module, "BarcodeDetector", None)
    if barcode_class is None:
        barcode_class = getattr(cv2, "barcode_BarcodeDetector", None)
    if barcode_class is None:
        print(
            "BarcodeDetector is missing. Install opencv-contrib-python-headless (not opencv-python).",
            file=sys.stderr,
        )
        return 2

    qr_detector = cv2.QRCodeDetector()
    barcode_detector = barcode_class()
    had_error = False
    base = args.path if args.path.is_dir() else args.path.parent

    for path in paths:
        image = cv2.imread(str(path))
        label = str(path.relative_to(base)) if args.path.is_dir() else path.name
        if image is None:
            print(f"{label}: could not read image", file=sys.stderr)
            had_error = True
            continue

        decoded = decode_qr(qr_detector, image) + decode_barcodes(barcode_detector, image)
        # Avoid reporting the same payload twice if OpenCV's fallback APIs overlap.
        unique = list(dict.fromkeys(decoded))
        if unique:
            for kind, value in unique:
                print(f"{label}: [{kind}] {value}")
        else:
            print(f"{label}: no QR code or barcode found")

    return 1 if had_error else 0


if __name__ == "__main__":
    raise SystemExit(main())
