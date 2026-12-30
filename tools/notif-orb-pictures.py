#!/usr/bin/env python3
"""Compose the 16:9 notification pictures.

Each picture is a white canvas, the My Reflections orb small in the
top-left, and a soft pastel rounded box holding one existing app image
shown complete (contain, never cropped).

The orb is assets/player_entry/orb_clarity.png: on 27 Dec the Home My
Notes cards used that still on the third card, My Reflections
(commit 2902ed66 and the Dec 27 notes card list). The box colours are
washed versions of those notes-card tints. The orb and the box stay
inside the vertical safe area so a 2:1 notification crop does not cut
them.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "flutter_app" / "assets"
ORB = APP / "player_entry" / "orb_clarity.png"
OUT_DIRS = [
    APP / "icons" / "notif" / "pictures",
    ROOT / "flutter_app" / "android-config" / "notification-pictures",
]
SHEET = Path("/opt/cursor/artifacts/notif-orb-box-contact-sheet.jpg")

W, H = 1280, 720
# 16:9 shown at 2:1 loses 40px from the top and bottom of a 720px frame.
SAFE_TOP = 52
SAFE_BOTTOM = H - 52
ORB_SIZE = 88
BOX_RADIUS = 48

# Notes-card tints from the Dec 27 Home cards, washed toward white.
PEACH = (231, 160, 138)
TEAL = (46, 154, 144)
LILAC = (122, 108, 196)
CREAM = (224, 161, 90)
SAGE = (124, 154, 118)
SKY = (112, 156, 196)
BLUSH = (206, 142, 158)
MINT = (118, 176, 156)
SAND = (196, 164, 120)
MIST = (148, 156, 188)

# key, source image, notes-card tint, contact-sheet label
PICTURES = [
    ("word_of_day", APP / "routine" / "words_hero.jpg", CREAM, "Word of the day"),
    ("streak", APP / "images" / "streak_hero.jpg", PEACH, "Streak"),
    ("weekly", APP / "images" / "quotes_calendar_flow_bg.jpg", SKY, "Weekly summary"),
    ("rewards", APP / "images" / "earn_amber_hero.jpg", SAND, "Rewards"),
    ("requests", APP / "request" / "avatar_word_header.jpg", SAGE, "Requests"),
    ("new_content", APP / "progress" / "item_1.jpg", LILAC, "New content"),
    ("subscription", APP / "subscribe_notice" / "classic_step1_hero.webp", MIST, "Subscription"),
    ("inbox", APP / "notes" / "notes_sunlit_reflection.jpg", BLUSH, "Inbox"),
    ("routine", APP / "routine" / "session_hero.jpg", MINT, "Routine"),
    ("app_update", APP / "icons" / "nowssb-logo.png", TEAL, "App update"),
]


def mix(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def contain(src: Image.Image, box: tuple[int, int]) -> Image.Image:
    img = src.convert("RGBA")
    bw, bh = box
    scale = min(bw / img.width, bh / img.height)
    size = (max(1, round(img.width * scale)), max(1, round(img.height * scale)))
    return img.resize(size, Image.Resampling.LANCZOS)


def pastel_box(canvas: Image.Image, box: tuple[int, int, int, int], tint: tuple[int, int, int]) -> None:
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    start = mix((255, 255, 255), tint, 0.22)
    end = mix((255, 255, 255), tint, 0.50)
    grad = Image.new("RGB", (w, h))
    px = grad.load()
    for y in range(h):
        for x in range(w):
            t = (x / max(1, w - 1) + y / max(1, h - 1)) / 2
            px[x, y] = mix(start, end, t)
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, h - 1), radius=BOX_RADIUS, fill=255)
    canvas.paste(grad, (x0, y0), mask)
    edge = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(edge).rounded_rectangle(box, radius=BOX_RADIUS, outline=(255, 255, 255, 190), width=2)
    canvas.paste(Image.alpha_composite(canvas.convert("RGBA"), edge).convert("RGB"))


def compose(source: Path, tint: tuple[int, int, int]) -> Image.Image:
    canvas = Image.new("RGB", (W, H), (255, 255, 255))
    orb = Image.open(ORB).convert("RGBA")
    orb = orb.resize((ORB_SIZE, ORB_SIZE), Image.Resampling.LANCZOS)
    orb_x, orb_y = 64, SAFE_TOP
    canvas.paste(orb, (orb_x, orb_y), orb)

    box = (64, orb_y + ORB_SIZE + 14, W - 64, SAFE_BOTTOM)
    pastel_box(canvas, box, tint)

    pad = 28
    inner = (box[2] - box[0] - pad * 2, box[3] - box[1] - pad * 2)
    art = contain(Image.open(source), inner)
    ax = box[0] + pad + (inner[0] - art.width) // 2
    ay = box[1] + pad + (inner[1] - art.height) // 2
    canvas.paste(art, (ax, ay), art)
    return canvas


def contact_sheet(pictures: list[tuple[str, Image.Image]]) -> Image.Image:
    cols, rows = 2, 5
    thumb_w, thumb_h = 640, 360
    label_h = 36
    gap = 16
    sheet = Image.new(
        "RGB",
        (cols * thumb_w + (cols + 1) * gap, rows * (thumb_h + label_h) + (rows + 1) * gap),
        (255, 255, 255),
    )
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.truetype("/usr/share/fonts/truetype/macos/Inter-Medium.ttf", 22)
    for i, (label, picture) in enumerate(pictures):
        col, row = i % cols, i // cols
        x = gap + col * (thumb_w + gap)
        y = gap + row * (thumb_h + label_h + gap)
        sheet.paste(picture.resize((thumb_w, thumb_h), Image.Resampling.LANCZOS), (x, y))
        draw.text((x + 8, y + thumb_h + 6), label, fill=(40, 40, 40), font=font)
    return sheet


def main() -> None:
    if not ORB.exists():
        raise SystemExit(f"missing orb: {ORB}")
    for directory in OUT_DIRS:
        directory.mkdir(parents=True, exist_ok=True)
    made: list[tuple[str, Image.Image]] = []
    for key, source, tint, label in PICTURES:
        if not source.exists():
            raise SystemExit(f"missing source image: {source}")
        picture = compose(source, tint)
        made.append((f"{label}  ·  {key}", picture))
        for directory in OUT_DIRS:
            dest = directory / f"{key}.jpg"
            picture.save(dest, "JPEG", quality=88, optimize=True, progressive=True)
            print(f"{dest.relative_to(ROOT)} {dest.stat().st_size}")
    SHEET.parent.mkdir(parents=True, exist_ok=True)
    contact_sheet(made).save(SHEET, "JPEG", quality=88, optimize=True)
    print(f"{SHEET} {SHEET.stat().st_size}")


if __name__ == "__main__":
    main()
