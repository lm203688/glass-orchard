#!/usr/bin/env python3
"""Deterministic 1024 icon for Hidden Ones: The Glass Orchard."""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")
FONT_BOLD = os.path.join(ASSETS, "fonts", "DejaVuSerif-Bold.ttf")
os.makedirs(ASSETS, exist_ok=True)


def make_icon():
    S = 1024
    yy, xx = np.mgrid[0:S, 0:S]
    t = yy / float(S)
    arr = np.zeros((S, S, 3), dtype=np.float32)
    arr[:, :, 0] = 8 + 16 * t
    arr[:, :, 1] = 20 + 30 * t
    arr[:, :, 2] = 23 + 26 * t

    def glow(cx, cy, radius, color, strength):
        d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
        a = np.clip(1.0 - d / radius, 0, 1) ** 2 * strength
        for i in range(3):
            arr[:, :, i] += (color[i] - arr[:, :, i]) * a

    glow(512, 470, 760, (44, 116, 104), 0.60)
    glow(260, 300, 440, (238, 176, 86), 0.28)
    glow(790, 760, 380, (116, 176, 152), 0.22)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")
    # Conservatory roof lines.
    for i in range(6):
        x = 110 + i * 160
        d.line([(512, 110), (x, 420)], fill=(150, 196, 180, 30), width=7)
    d.line([(70, 420), (954, 420)], fill=(150, 196, 180, 34), width=8)
    # Brass ring.
    cx, cy, R = 512, 540, 336
    d.ellipse([cx - R - 20, cy - R - 14, cx + R + 20, cy + R + 36], fill=(0, 0, 0, 100))
    d.ellipse([cx - R, cy - R, cx + R, cy + R], fill=(24, 38, 36, 190), outline=(196, 156, 88, 255), width=32)
    d.ellipse([cx - R + 22, cy - R + 22, cx + R - 22, cy + R - 22], outline=(250, 214, 146, 140), width=9)
    # Glass pear body (two overlapping circles) with gradient layers.
    pear_d = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    pd = ImageDraw.Draw(pear_d, "RGBA")
    pd.ellipse([cx - 150, cy - 28, cx + 150, cy + 250], fill=(112, 190, 170, 235))
    pd.ellipse([cx - 104, cy - 168, cx + 104, cy + 44], fill=(124, 204, 182, 235))
    # Inner cast shadow / translucency.
    pd.ellipse([cx - 104, cy + 68, cx + 98, cy + 228], fill=(78, 152, 136, 110))
    pd.ellipse([cx - 84, cy - 126, cx - 24, cy - 40], fill=(226, 250, 234, 150))
    pd.arc([cx - 128, cy + 18, cx + 28, cy + 198], 112, 196, fill=(236, 255, 242, 160), width=12)
    # Stem and leaf.
    pd.line([(cx + 6, cy - 166), (cx + 22, cy - 258)], fill=(112, 82, 48, 255), width=22)
    pd.polygon([(cx + 18, cy - 244), (cx + 102, cy - 286), (cx + 196, cy - 232), (cx + 126, cy - 168), (cx + 50, cy - 190)], fill=(100, 164, 90, 255))
    pd.line([(cx + 34, cy - 236), (cx + 166, cy - 242)], fill=(58, 108, 62, 220), width=9)
    pear_d = pear_d.filter(ImageFilter.GaussianBlur(0.8))
    img.alpha_composite(pear_d)
    # Amber fruits / lantern glints.
    for fx, fy, fr in [(250, 620, 24), (790, 560, 20), (742, 760, 16)]:
        for rr, aa in [(fr * 3, 30), (fr * 2, 55)]:
            d.ellipse([fx - rr, fy - rr, fx + rr, fy + rr], fill=(250, 188, 96, aa))
        d.ellipse([fx - fr, fy - fr, fx + fr, fy + fr], fill=(244, 176, 82, 245))
    # Tiny wordmark on lower ring.
    try:
        font = ImageFont.truetype(FONT_BOLD, 44)
        txt = "THE GLASS ORCHARD"
        bb = d.textbbox((0, 0), txt, font=font)
        d.text((512 - (bb[2] - bb[0]) / 2, 908), txt, font=font, fill=(242, 214, 154, 225))
    except Exception:
        pass
    # Vignette.
    vig = Image.new("L", (S, S), 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse([-260, -260, S + 260, S + 260], fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(120))
    black = Image.new("RGBA", (S, S), (4, 7, 8, 255))
    img = Image.composite(img, black, vig)
    img = img.filter(ImageFilter.UnsharpMask(radius=2, percent=80, threshold=3))
    img.convert("RGB").save(os.path.join(ASSETS, "icon.png"))
    img.convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(ASSETS, "icon_512.png"))
    print("icon written")


if __name__ == "__main__":
    make_icon()
