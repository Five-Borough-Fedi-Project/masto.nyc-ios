#!/usr/bin/env python3
"""Builds the welcome screen's logo: the 5BFP mark with "Masto NYC" set beside it.

  python3 tools/artwork/welcome_logo.py [path/to/Inter-Bold.otf]

Upstream's welcome screen shows the Mastodon wordmark, a trademark this fork may not use. It sits
in a UIImageView constrained to 300pt wide with no height constraint, so it takes the image's
intrinsic height: the replacement keeps upstream's 300x77pt proportions, or the buttons under it
move. Rendered at @3x (900x231px) so it stays sharp on every phone.

The name is white with a dark outline because it sits over the welcome illustration's sky, which
is light in places; the Android fork found plain white text unreadable over the same kind of art.
Inter is SIL OFL, which permits rendering it into an image. Needs Pillow.
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "tools/artwork/5bfp-mark.png"
OUT = ROOT / "MastodonSDK/Sources/MastodonAsset/Assets.xcassets/Scene/Welcome/mastodon.logo.imageset/masto-nyc-logo.png"
SCALE = 3
W, H = 300 * SCALE, 77 * SCALE
GAP = 14 * SCALE
NAME = "Masto NYC"
INK = (32, 32, 32, 255)


def main():
    font_path = sys.argv[1] if len(sys.argv) > 1 else "/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf"
    mark = Image.open(SRC).convert("RGBA")
    mark = mark.crop(mark.getbbox())
    mark = mark.resize((round(mark.width * H / mark.height), H), Image.LANCZOS)

    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    room = W - mark.width - GAP
    stroke = 3 * SCALE
    size = H
    while True:
        font = ImageFont.truetype(font_path, size)
        l, t, r, b = font.getbbox(NAME, stroke_width=stroke)
        if r - l <= room and b - t <= H * 0.62:
            break
        size -= 1
    text_w = r - l
    x0 = (W - (mark.width + GAP + text_w)) // 2
    canvas.alpha_composite(mark, (x0, 0))
    draw = ImageDraw.Draw(canvas)
    draw.text((x0 + mark.width + GAP - l, (H - (b - t)) // 2 - t), NAME, font=font,
              fill=(255, 255, 255, 255), stroke_width=stroke, stroke_fill=INK)
    canvas.save(OUT, optimize=True)
    print("wrote", OUT.relative_to(ROOT), canvas.size, "font size", size)


if __name__ == "__main__":
    main()
