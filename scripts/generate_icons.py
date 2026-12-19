#!/usr/bin/env python3
"""Generate crisp KotaPro Windows .ico, macOS app icons, and Android mipmap PNGs."""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image, ImageDraw

CARBON = (0x17, 0x17, 0x19, 255)
VERMILION = (0xFF, 0x60, 0x3B, 255)
PORCELAIN = (0xF7, 0xF5, 0xEF, 255)

ANDROID_SIZES = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}

ICO_SIZES = [16, 24, 32, 48, 64, 128, 256]
MAC_SIZES = {
    "app_icon_16.png": 16,
    "app_icon_32.png": 32,
    "app_icon_64.png": 64,
    "app_icon_128.png": 128,
    "app_icon_256.png": 256,
    "app_icon_512.png": 512,
    "app_icon_1024.png": 1024,
}


def draw_mark(size: int) -> Image.Image:
    scale = 4
    canvas = size * scale
    img = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    radius = int(canvas * 0.18)
    draw.rounded_rectangle((0, 0, canvas - 1, canvas - 1), radius=radius, fill=CARBON)

    def p(x: float, y: float) -> tuple[int, int]:
        return int(x * canvas), int(y * canvas)

    stem_w = max(2, int(canvas * 0.10))
    blade_w = max(2, int(canvas * 0.09))
    draw.line([p(0.30, 0.18), p(0.30, 0.82)], fill=VERMILION, width=stem_w)
    draw.line([p(0.33, 0.50), p(0.76, 0.20)], fill=PORCELAIN, width=blade_w)
    draw.line([p(0.33, 0.50), p(0.78, 0.82)], fill=VERMILION, width=stem_w)
    draw.polygon([p(0.68, 0.14), p(0.84, 0.14), p(0.62, 0.36)], fill=VERMILION)
    return img.resize((size, size), Image.Resampling.LANCZOS)


def write_windows_ico(root: Path) -> Path:
    out = root / "windows" / "runner" / "resources" / "app_icon.ico"
    out.parent.mkdir(parents=True, exist_ok=True)
    images = [draw_mark(s) for s in ICO_SIZES]
    images[-1].save(out, format="ICO", sizes=[(s, s) for s in ICO_SIZES])
    return out


def write_android_mipmaps(root: Path) -> list[Path]:
    written: list[Path] = []
    res = root / "android" / "app" / "src" / "main" / "res"
    for folder, size in ANDROID_SIZES.items():
        dest = res / folder / "ic_launcher.png"
        dest.parent.mkdir(parents=True, exist_ok=True)
        draw_mark(size).save(dest, format="PNG")
        written.append(dest)
    return written


def write_wizard_images(root: Path) -> list[Path]:
    dest_dir = root / "installer" / "windows-wizard"
    dest_dir.mkdir(parents=True, exist_ok=True)
    written: list[Path] = []

    banner = Image.new("RGB", (164, 314), CARBON[:3])
    draw = ImageDraw.Draw(banner)
    draw.rectangle((0, 0, 6, 313), fill=VERMILION[:3])
    mark = draw_mark(92).convert("RGBA")
    banner.paste(mark, (36, 78), mark)
    draw.rectangle((36, 188, 128, 191), fill=VERMILION[:3])
    banner_path = dest_dir / "wizard.bmp"
    banner.save(banner_path, format="BMP")
    written.append(banner_path)

    small = Image.new("RGB", (55, 58), CARBON[:3])
    small_mark = draw_mark(46).convert("RGBA")
    small.paste(small_mark, (4, 6), small_mark)
    small_path = dest_dir / "wizard-small.bmp"
    small.save(small_path, format="BMP")
    written.append(small_path)
    return written


def write_macos_icons(root: Path) -> list[Path]:
    written: list[Path] = []
    dest_dir = root / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    dest_dir.mkdir(parents=True, exist_ok=True)
    for name, size in MAC_SIZES.items():
        dest = dest_dir / name
        draw_mark(size).save(dest, format="PNG")
        written.append(dest)
    return written


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--windows", action="store_true")
    parser.add_argument("--android", action="store_true")
    parser.add_argument("--macos", action="store_true")
    args = parser.parse_args()
    selected = args.windows or args.android or args.macos
    do_windows = args.windows or not selected
    do_android = args.android or not selected
    do_macos = args.macos or not selected
    if do_windows and (args.root / "windows").exists():
        print(f"Wrote {write_windows_ico(args.root)}")
        for path in write_wizard_images(args.root):
            print(f"Wrote {path}")
    if do_android and (args.root / "android").exists():
        for path in write_android_mipmaps(args.root):
            print(f"Wrote {path}")
    if do_macos and (args.root / "macos").exists():
        for path in write_macos_icons(args.root):
            print(f"Wrote {path}")


if __name__ == "__main__":
    main()
