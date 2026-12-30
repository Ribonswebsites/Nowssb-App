#!/usr/bin/env python3
"""Cut the official NowssB logo into launcher, favicon, and status icons.

The source cutouts live in assets/icons/nowssb-logo.png (black body) and
assets/icons/nowssb-logo-light.png (white body). This script writes every
derived size the Flutter build, the website favicon, and Android notifications
need. Run it after the cutouts change, then commit the output.

  python3 tools/nowssb-brand-icons.py
"""

from __future__ import annotations

import os
from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
LOGO = ROOT / "assets" / "icons" / "nowssb-logo.png"
LOGO_LIGHT = ROOT / "assets" / "icons" / "nowssb-logo-light.png"

MIPMAPS = {
    "mipmap-ldpi": 36,
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}
ADAPTIVE = {
    "mipmap-ldpi": 108,
    "mipmap-mdpi": 108,
    "mipmap-hdpi": 162,
    "mipmap-xhdpi": 216,
    "mipmap-xxhdpi": 324,
    "mipmap-xxxhdpi": 432,
}
STAT = {
    "drawable-mdpi": 24,
    "drawable-hdpi": 36,
    "drawable-xhdpi": 48,
    "drawable-xxhdpi": 72,
    "drawable-xxxhdpi": 96,
}
IOS = [
    ("Icon-20@2x.png", 40),
    ("Icon-20@3x.png", 60),
    ("Icon-29@2x.png", 58),
    ("Icon-29@3x.png", 87),
    ("Icon-40@2x.png", 80),
    ("Icon-40@3x.png", 120),
    ("Icon-60@2x.png", 120),
    ("Icon-60@3x.png", 180),
    ("Icon-20-ipad@1x.png", 20),
    ("Icon-20-ipad@2x.png", 40),
    ("Icon-29-ipad@1x.png", 29),
    ("Icon-29-ipad@2x.png", 58),
    ("Icon-40-ipad@1x.png", 40),
    ("Icon-40-ipad@2x.png", 80),
    ("Icon-76@1x.png", 76),
    ("Icon-76@2x.png", 152),
    ("Icon-83.5@2x.png", 167),
    ("Icon-1024.png", 1024),
]


def defringe(im: Image.Image) -> Image.Image:
    """Replace white-matte fringe with nearby opaque colour and tighten alpha."""
    im = im.convert("RGBA")
    px = im.load()
    w, h = im.size
    opaque = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] >= 250:
                opaque.append((x, y))
    # Coarse grid so nearest-neighbour search stays cheap.
    cell = 8
    buckets: dict[tuple[int, int], list[tuple[int, int]]] = {}
    for x, y in opaque:
        buckets.setdefault((x // cell, y // cell), []).append((x, y))

    def nearest(x: int, y: int) -> tuple[int, int, int] | None:
        best = None
        best_d = 1e9
        cx, cy = x // cell, y // cell
        for rad in range(0, 12):
            for iy in range(cy - rad, cy + rad + 1):
                for ix in range(cx - rad, cx + rad + 1):
                    for ox, oy in buckets.get((ix, iy), ()):
                        d = (ox - x) * (ox - x) + (oy - y) * (oy - y)
                        if d < best_d:
                            best_d = d
                            r, g, b, _ = px[ox, oy]
                            best = (r, g, b)
            if best is not None and rad >= 1:
                return best
        return best

    out = im.copy()
    opx = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                opx[x, y] = (0, 0, 0, 0)
                continue
            if a >= 250:
                continue
            near = nearest(x, y)
            if near is None:
                opx[x, y] = (0, 0, 0, 0)
                continue
            nr, ng, nb = near
            lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
            nlum = 0.2126 * nr + 0.7152 * ng + 0.0722 * nb
            # White halo: keep the interior colour and drop faint fringe.
            if lum > nlum + 28:
                r, g, b = nr, ng, nb
            if a < 18:
                opx[x, y] = (0, 0, 0, 0)
            else:
                opx[x, y] = (r, g, b, a)
    # One-pixel alpha choke removes leftover pale rim without eating the globe.
    alpha = out.split()[-1].filter(ImageFilter.MinFilter(3))
    rgb = out.convert("RGB")
    cleaned = Image.merge("RGBA", (*rgb.split(), alpha))
    # Restore interior colour on remaining edge pixels after the choke.
    cpx = cleaned.load()
    apx = alpha.load()
    for y in range(h):
        for x in range(w):
            a = apx[x, y]
            if a == 0:
                cpx[x, y] = (0, 0, 0, 0)
                continue
            if a < 250:
                near = nearest(x, y)
                if near:
                    cpx[x, y] = (*near, a)
    return cleaned


def trim(im: Image.Image, pad: int = 2) -> Image.Image:
    bbox = im.getbbox()
    if not bbox:
        return im
    l, t, r, b = bbox
    l = max(0, l - pad)
    t = max(0, t - pad)
    r = min(im.width, r + pad)
    b = min(im.height, b + pad)
    return im.crop((l, t, r, b))


def paste_centered(canvas: Image.Image, logo: Image.Image, box: float) -> None:
    """Fit logo into a centred square whose side is `box` of the canvas."""
    side = int(round(min(canvas.size) * box))
    fitted = logo.copy()
    fitted.thumbnail((side, side), Image.Resampling.LANCZOS)
    x = (canvas.width - fitted.width) // 2
    y = (canvas.height - fitted.height) // 2
    canvas.alpha_composite(fitted, (x, y))


def square_icon(logo: Image.Image, size: int, fill: float, bg=(255, 255, 255, 255)) -> Image.Image:
    canvas = Image.new("RGBA", (size, size), bg)
    paste_centered(canvas, logo, fill)
    return canvas


def save_png(im: Image.Image, path: Path, rgb: bool = False) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    out = im.convert("RGB") if rgb else im
    out.save(path, "PNG", optimize=True)
    print("wrote", path.relative_to(ROOT), out.size)


def status_icon(logo: Image.Image, size: int) -> Image.Image:
    """White silhouette, alpha from the logo, for the Android status bar."""
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    paste_centered(canvas, logo, 0.92)
    r, g, b, a = canvas.split()
    white = Image.new("L", canvas.size, 255)
    return Image.merge("RGBA", (white, white, white, a))


def main() -> None:
    if not LOGO.exists() or not LOGO_LIGHT.exists():
        raise SystemExit("missing cleaned logo cutouts in assets/icons/")
    dark = trim(Image.open(LOGO).convert("RGBA"))
    light = trim(Image.open(LOGO_LIGHT).convert("RGBA"))

    # Website / PWA / canonical launcher source.
    save_png(square_icon(dark, 512, 0.78), ROOT / "assets" / "icons" / "app-icon-512.png", rgb=True)
    save_png(square_icon(dark, 192, 0.78), ROOT / "assets" / "icons" / "app-icon-192.png", rgb=True)
    save_png(square_icon(dark, 64, 0.86), ROOT / "assets" / "icons" / "favicon.png", rgb=True)
    save_png(square_icon(dark, 512, 0.78), ROOT / "assets" / "icon.png", rgb=True)

    # In-app cutouts (also copied into the Flutter bundle by flutter-assets).
    save_png(dark, ROOT / "assets" / "icons" / "nowssb-logo.png")
    save_png(light, ROOT / "assets" / "icons" / "nowssb-logo-light.png")
    flutter_icons = ROOT / "flutter_app" / "assets" / "icons"
    save_png(dark, flutter_icons / "nowssb-logo.png")
    save_png(light, flutter_icons / "nowssb-logo-light.png")

    adaptive = ROOT / "flutter_app" / "android-config" / "adaptive-res"
    for folder, px in MIPMAPS.items():
        legacy = square_icon(dark, px, 0.78)
        save_png(legacy, adaptive / folder / "ic_launcher.png", rgb=True)
        save_png(legacy, adaptive / folder / "ic_launcher_round.png", rgb=True)
        save_png(Image.new("RGBA", (px, px), (255, 255, 255, 255)), adaptive / folder / "ic_launcher_background.png", rgb=True)
        fg_size = ADAPTIVE[folder]
        fg = Image.new("RGBA", (fg_size, fg_size), (0, 0, 0, 0))
        # Adaptive safe zone is the inner 66/108 (~61%). Keep the mark inside it.
        paste_centered(fg, dark, 0.58)
        save_png(fg, adaptive / folder / "ic_launcher_foreground.png")
        old = ROOT / "flutter_app" / "android-config" / "mipmap" / folder / "ic_launcher.png"
        if folder != "mipmap-ldpi":
            save_png(legacy, old, rgb=True)

    save_png(square_icon(dark, 512, 0.78), ROOT / "flutter_app" / "android-config" / "adaptive" / "drawable-nodpi" / "ic_launcher_base.png", rgb=True)
    save_png(square_icon(dark, 432, 0.62), adaptive / "drawable" / "splash.png", rgb=True)

    ios = ROOT / "flutter_app" / "ios-config" / "AppIcon.appiconset"
    for name, px in IOS:
        save_png(square_icon(dark, px, 0.78), ios / name, rgb=True)
    save_png(square_icon(dark, 1024, 0.78), ROOT / "ios-config" / "icon-source.png", rgb=True)
    save_png(square_icon(dark, 1024, 0.78), ROOT / "ios" / "App" / "App" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon-512@2x.png", rgb=True)

    # Status-bar silhouettes.
    default_stat = status_icon(dark, 96)
    save_png(default_stat, ROOT / "flutter_app" / "android-config" / "ic_stat_nowssb.png")
    for folder, px in STAT.items():
        save_png(status_icon(dark, px), ROOT / "flutter_app" / "android-config" / "notification" / folder / "ic_stat_nowssb.png")

    # Web notification badge: same silhouette, used by the site service worker.
    save_png(status_icon(dark, 96), ROOT / "assets" / "icons" / "notif-badge.png")
    save_png(square_icon(dark, 192, 0.78), ROOT / "assets" / "icons" / "notif-icon-192.png", rgb=True)
    save_png(square_icon(dark, 512, 0.78), ROOT / "assets" / "icons" / "notif-icon-512.png", rgb=True)

    # Flutter web, if a later `flutter create` keeps this folder.
    web = ROOT / "flutter_app" / "web"
    save_png(square_icon(dark, 32, 0.86), web / "favicon.png", rgb=True)
    save_png(square_icon(dark, 192, 0.78), web / "icons" / "Icon-192.png", rgb=True)
    save_png(square_icon(dark, 512, 0.78), web / "icons" / "Icon-512.png", rgb=True)
    save_png(square_icon(dark, 192, 0.62), web / "icons" / "Icon-maskable-192.png", rgb=True)
    save_png(square_icon(dark, 512, 0.62), web / "icons" / "Icon-maskable-512.png", rgb=True)

    preview = ROOT / "assets" / "icons" / "app-icon-preview.png"
    save_png(square_icon(dark, 512, 0.78), preview, rgb=True)


if __name__ == "__main__":
    main()
