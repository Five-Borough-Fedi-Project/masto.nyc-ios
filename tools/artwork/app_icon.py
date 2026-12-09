#!/usr/bin/env python3
"""Builds the app icon artwork from Five Borough Fedi Project's mark.

  python3 tools/artwork/app_icon.py

Source: tools/artwork/5bfp-mark.png, the yellow elephant with the green Liberty crown, cropped from
the 5BFP lockup. It is the same art as masto.nyc-android's launcher icon and welcome-screen mark
(splash_mark_5bfp.png there), so both apps carry one identity.

Writes:
  AppIcon.icon/Assets/masto-nyc-mark.png      the foreground layer of the Icon Composer icon
  OpenInActionExtension/.../MastodonActionExtensionIcon@3x.png
                                               the action extension's icon, flattened on white

Sizing. iOS masks to a squircle, which keeps far more of the corners than Android's worst-case
circle, but Icon Composer adds its own specular edge and the Liquid Glass rendering darkens the
rim, so the art's bounding box is held to 72% of the canvas and centred on its visual mass rather
than its box: the crown is a light, open shape and centring the box leaves the icon looking
bottom-heavy. Needs Pillow.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "tools/artwork/5bfp-mark.png"
CANVAS = 1024
FRACTION = 0.72
BACKGROUND = (255, 255, 255, 255)


def mark_on_canvas():
    mark = Image.open(SRC).convert("RGBA")
    mark = mark.crop(mark.getbbox())
    scale = CANVAS * FRACTION / max(mark.size)
    size = (round(mark.width * scale), round(mark.height * scale))
    mark = mark.resize(size, Image.LANCZOS)
    canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    # Centre of alpha mass, not of the bounding box.
    alpha = mark.split()[-1]
    total = sx = sy = 0
    px = alpha.load()
    for y in range(0, mark.height, 2):
        for x in range(0, mark.width, 2):
            a = px[x, y]
            total += a; sx += a * x; sy += a * y
    cx, cy = sx / total, sy / total
    # Split the difference between mass centre and box centre; full mass-centring overcorrects.
    ox = round(CANVAS / 2 - (cx + mark.width / 2) / 2)
    oy = round(CANVAS / 2 - (cy + mark.height / 2) / 2)
    canvas.alpha_composite(mark, (ox, oy))
    return canvas


def main():
    layer = mark_on_canvas()
    out = ROOT / "AppIcon.icon/Assets/masto-nyc-mark.png"
    layer.save(out, optimize=True)
    print("wrote", out.relative_to(ROOT))

    flat = Image.new("RGBA", (CANVAS, CANVAS), BACKGROUND)
    flat.alpha_composite(layer)
    out = ROOT / "OpenInActionExtension/Media.xcassets/Icon.appiconset/MastodonActionExtensionIcon@3x.png"
    flat.convert("RGB").save(out, optimize=True)
    print("wrote", out.relative_to(ROOT))


if __name__ == "__main__":
    main()
