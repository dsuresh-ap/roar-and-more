"""Sets dinosaur illustrations with clear backgrounds on soft paper scenes.

Usage: python make_dinosaur_pictures.py PICTURES_DIR OUT_DIR   (needs Pillow)
PICTURES_DIR holds one see-through PNG per id.
"""
import pathlib
import sys

from PIL import Image, ImageDraw, ImageFilter

SIZE = 1000
LAND = {"sky": "#EFE3D8", "far": "#DDCBB9", "near": "#C9B79B"}
AIR = {"sky": "#DCE6EA", "far": "#CBDADF", "near": "#BBCDD3"}
SEA = {"sky": "#CFE3E8", "far": "#B9D5DC", "near": "#A6C7D0"}
SCENES = {"pteranodon": AIR, "archaeopteryx": AIR, "plesiosaurus": SEA, "ichthyosaurus": SEA}


def scene(id):
    colors = SCENES.get(id, LAND)
    big = Image.new("RGB", (SIZE * 2, SIZE * 2), colors["sky"])
    draw = ImageDraw.Draw(big)
    if colors is LAND:
        draw.ellipse((-700, 1180, 1500, 2700), fill=colors["far"])
        draw.ellipse((300, 1420, 2900, 3000), fill=colors["near"])
        draw.rectangle((0, 1700, 2000, 2000), fill=colors["near"])
    else:
        draw.ellipse((-600, 1300, 1700, 2900), fill=colors["far"])
        draw.ellipse((700, 1560, 2900, 3000), fill=colors["near"])
    return big.resize((SIZE, SIZE), Image.LANCZOS)


def place(picture, id):
    picture = picture.crop(picture.getchannel("A").point(lambda a: 255 * (a > 12)).getbbox())
    scale = min(860 / picture.width, 820 / picture.height)
    picture = picture.resize((round(picture.width * scale), round(picture.height * scale)), Image.LANCZOS)
    x = (SIZE - picture.width) // 2
    standing = id not in SCENES
    y = min(910 - picture.height, (SIZE - picture.height) // 2 + 90) if standing else (SIZE - picture.height) // 2
    card = scene(id)
    if standing:
        shadow = Image.new("L", (SIZE, SIZE), 0)
        foot = y + picture.height
        ImageDraw.Draw(shadow).ellipse((x + picture.width * 0.15, foot - 34, x + picture.width * 0.85, foot + 22), fill=70)
        card.paste("#5A4A3C", mask=shadow.filter(ImageFilter.GaussianBlur(16)))
    card.paste(picture, (x, y), picture)
    return card


if __name__ == "__main__":
    source, out = map(pathlib.Path, sys.argv[1:])
    out.mkdir(parents=True, exist_ok=True)
    for file in sorted(source.glob("*.png")):
        place(Image.open(file).convert("RGBA"), file.stem).save(out / f"{file.stem}.jpg", quality=84, optimize=True, progressive=True)
