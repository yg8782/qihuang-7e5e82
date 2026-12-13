#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""生成 App 图标（暗黑金 · 岐黄）。"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ICONSET = os.path.join(ROOT, "Resources", "Assets.xcassets", "AppIcon.appiconset")
FONT = "/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc"
GOLD = (205, 165, 90)
GOLD_DIM = (150, 118, 62)


def make(size=1024):
    img = Image.new("RGB", (size, size), (8, 8, 10))
    d = ImageDraw.Draw(img)

    # 背景径向渐变
    cx, cy = size / 2, size / 2
    maxr = size * 0.72
    for i in range(int(maxr), 0, -2):
        t = i / maxr
        c = (int(26 * (1 - t) + 8 * t), int(23 * (1 - t) + 8 * t), int(17 * (1 - t) + 10 * t))
        d.ellipse([cx - i, cy - i, cx + i, cy + i], fill=c)

    # 外圈金环
    pad = size * 0.115
    d.ellipse([pad, pad, size - pad, size - pad], outline=GOLD_DIM, width=int(size * 0.006))
    pad2 = size * 0.155
    d.ellipse([pad2, pad2, size - pad2, size - pad2], outline=(70, 58, 38), width=int(size * 0.003))

    # 中心「岐黄」二字（竖排）
    f1 = ImageFont.truetype(FONT, int(size * 0.30))
    chars = ["岐", "黄"]
    gap = size * 0.325
    total_h = gap * (len(chars) - 1)
    start_y = cy - total_h / 2
    for i, ch in enumerate(chars):
        bbox = d.textbbox((0, 0), ch, font=f1)
        w = bbox[2] - bbox[0]
        h = bbox[3] - bbox[1]
        d.text((cx - w / 2 - bbox[0], start_y + i * gap - h / 2 - bbox[1]),
               ch, font=f1, fill=GOLD)

    # 上下小横线
    lw = size * 0.10
    d.rounded_rectangle([cx - lw / 2, size * 0.175, cx + lw / 2, size * 0.185],
                        radius=size * 0.005, fill=GOLD_DIM)
    d.rounded_rectangle([cx - lw / 2, size * 0.815, cx + lw / 2, size * 0.825],
                        radius=size * 0.005, fill=GOLD_DIM)
    return img


def main():
    os.makedirs(ICONSET, exist_ok=True)
    big = make(1024)
    big.save(os.path.join(ICONSET, "icon-1024.png"))
    sizes = [20, 29, 40, 58, 60, 76, 80, 87, 120, 152, 167, 180, 1024]
    for s in sizes:
        big.resize((s, s), Image.LANCZOS).save(os.path.join(ICONSET, "icon-%d.png" % s))

    import json
    images = [{"filename": "icon-1024.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}]
    spec = [
        ("iphone", "20x20", "2x", 40), ("iphone", "20x20", "3x", 60),
        ("iphone", "29x29", "2x", 58), ("iphone", "29x29", "3x", 87),
        ("iphone", "40x40", "2x", 80), ("iphone", "40x40", "3x", 120),
        ("iphone", "60x60", "2x", 120), ("iphone", "60x60", "3x", 180),
        ("ipad", "20x20", "1x", 20), ("ipad", "20x20", "2x", 40),
        ("ipad", "29x29", "1x", 29), ("ipad", "29x29", "2x", 58),
        ("ipad", "40x40", "1x", 40), ("ipad", "40x40", "2x", 80),
        ("ipad", "76x76", "1x", 76), ("ipad", "76x76", "2x", 152),
        ("ipad", "83.5x83.5", "2x", 167),
    ]
    for idiom, size, scale, px in spec:
        images.append({"filename": "icon-%d.png" % px, "idiom": idiom,
                       "scale": scale, "size": size})
    json.dump({"images": images, "info": {"author": "xcode", "version": 1}},
              open(os.path.join(ICONSET, "Contents.json"), "w"), indent=2)
    json.dump({"info": {"author": "xcode", "version": 1}},
              open(os.path.join(ROOT, "Resources", "Assets.xcassets", "Contents.json"), "w"), indent=2)
    print("图标已生成", len(images), "个条目")


if __name__ == "__main__":
    main()
