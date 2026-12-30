#!/usr/bin/env python3
"""Compose the 16:9 notification pictures.

Each picture is a white canvas, the My Reflections orb small in the
top-left, and one 16:9 rounded box. The box is filled edge to edge by a
single landscape image, clipped to the rounded corners.

The orb is assets/player_entry/orb_clarity.png: on 27 Dec the Home My
Notes cards used that still on the third card, My Reflections
(commit 2902ed66 and the Dec 27 notes card list). The orb and the box
stay inside the vertical safe area so a 2:1 notification crop does not
cut them.

Routine uses the app's landscape breath-room photo, a calm meditation
room with no bowls. The other nine sources are 16:9 photographs of
people meditating, kept in tools/notif-picture-sources. None of the
fills shows a bowl, a singing bowl, an orb, a logo, or headphones.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "flutter_app" / "assets"
SOURCES = ROOT / "tools" / "notif-picture-sources"
ORB = APP / "player_entry" / "orb_clarity.png"
OUT_DIRS = [
    APP / "icons" / "notif" / "pictures",
    ROOT / "flutter_app" / "android-config" / "notification-pictures",
]
SHEET = Path("/opt/cursor/artifacts/notif-meditation-contact-sheet.jpg")

W, H = 1280, 720
# 16:9 shown at 2:1 loses 40px from the top and bottom of a 720px frame.
SAFE_TOP = 52
SAFE_BOTTOM = H - 52
ORB_SIZE = 88
ORB_X = 64
BOX_GAP = 14
BOX_RADIUS = 48
BOX_TOP = SAFE_TOP + ORB_SIZE + BOX_GAP
BOX_H = SAFE_BOTTOM - BOX_TOP
BOX_W = round(BOX_H * 16 / 9)

# key, source image, contact-sheet label
PICTURES = [
    ("word_of_day", SOURCES / "notif_word_of_day.jpg", "Word of the day"),
    ("streak", SOURCES / "notif_streak.jpg", "Streak"),
    ("weekly", SOURCES / "notif_weekly.jpg", "Weekly summary"),
    ("rewards", SOURCES / "notif_rewards.jpg", "Rewards"),
    ("requests", SOURCES / "notif_requests.jpg", "Requests"),
    ("new_content", SOURCES / "notif_new_content.jpg", "New content"),
    ("subscription", SOURCES / "notif_subscription.jpg", "Subscription"),
    ("inbox", SOURCES / "notif_inbox.jpg", "Inbox"),
    ("routine", APP / "images" / "breath_room.jpg", "Routine"),
    ("app_update", SOURCES / "notif_app_update.jpg", "App update"),
]


def cover(src: Image.Image, size: tuple[int, int]) -> Image.Image:
    img = src.convert("RGB")
    tw, th = size
    scale = max(tw / img.width, th / img.height)
    resized = img.resize(
        (max(1, round(img.width * scale)), max(1, round(img.height * scale))),
        Image.Resampling.LANCZOS,
    )
    left = (resized.width - tw) // 2
    top = (resized.height - th) // 2
    return resized.crop((left, top, left + tw, top + th))


def compose(source: Path) -> Image.Image:
    canvas = Image.new("RGB", (W, H), (255, 255, 255))
    orb = Image.open(ORB).convert("RGBA")
    orb = orb.resize((ORB_SIZE, ORB_SIZE), Image.Resampling.LANCZOS)
    canvas.paste(orb, (ORB_X, SAFE_TOP), orb)

    box = (ORB_X, BOX_TOP, ORB_X + BOX_W, BOX_TOP + BOX_H)
    art = cover(Image.open(source), (BOX_W, BOX_H))
    mask = Image.new("L", (BOX_W, BOX_H), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, BOX_W - 1, BOX_H - 1), radius=BOX_RADIUS, fill=255)
    canvas.paste(art, (box[0], box[1]), mask)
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


def save_picture(picture: Image.Image, dest: Path) -> None:
    quality = 88
    while quality >= 70:
        picture.save(dest, "JPEG", quality=quality, optimize=True, progressive=True)
        if dest.stat().st_size < 220000:
            return
        quality -= 4
    raise SystemExit(f"{dest} is still {dest.stat().st_size} bytes")


def main() -> None:
    if not ORB.exists():
        raise SystemExit(f"missing orb: {ORB}")
    for directory in OUT_DIRS:
        directory.mkdir(parents=True, exist_ok=True)
    made: list[tuple[str, Image.Image]] = []
    for key, source, label in PICTURES:
        if not source.exists():
            raise SystemExit(f"missing source image: {source}")
        picture = compose(source)
        made.append((f"{label}  ·  {key}", picture))
        for directory in OUT_DIRS:
            dest = directory / f"{key}.jpg"
            save_picture(picture, dest)
            print(f"{dest.relative_to(ROOT)} {dest.stat().st_size}")
    SHEET.parent.mkdir(parents=True, exist_ok=True)
    contact_sheet(made).save(SHEET, "JPEG", quality=88, optimize=True)
    print(f"{SHEET} {SHEET.stat().st_size}")
    print(f"box {BOX_W}x{BOX_H}")


if __name__ == "__main__":
    main()
