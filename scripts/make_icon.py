#!/usr/bin/env python3
"""Generate the Countdown Assistant app icon.

Development dependency: Pillow and numpy.
Outputs:
  Resources/AppIcon.icns
  docs/icon.png

Usage:
  python3 scripts/make_icon.py
"""

from __future__ import annotations

import io
import struct
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SIZE = 1024
SS = 2
W = SIZE * SS


def sc(value: float) -> float:
    return value * SS


def pt(x: float, y: float) -> tuple[float, float]:
    return (sc(x), sc(y))


def linear_gradient(size: int, stops: list[tuple[float, tuple[int, int, int]]], diagonal: bool) -> Image.Image:
    height = width = size
    y, x = np.mgrid[0:height, 0:width].astype(np.float32)
    if diagonal:
        t = (x / (width - 1)) * 0.62 + (y / (height - 1)) * 0.38
    else:
        t = y / (height - 1)
    positions = np.array([stop[0] for stop in stops], dtype=np.float32)
    colors = np.array([stop[1] for stop in stops], dtype=np.float32)
    pixels = np.zeros((height, width, 4), dtype=np.uint8)
    for channel in range(3):
        pixels[..., channel] = np.clip(np.interp(t, positions, colors[:, channel]), 0, 255).astype(np.uint8)
    pixels[..., 3] = 255
    return Image.fromarray(pixels, "RGBA")


def cubic(p0: tuple[float, float], p1: tuple[float, float], p2: tuple[float, float], p3: tuple[float, float], steps: int = 28) -> list[tuple[float, float]]:
    points = []
    for index in range(steps + 1):
        t = index / steps
        u = 1 - t
        x = (u**3) * p0[0] + 3 * (u**2) * t * p1[0] + 3 * u * (t**2) * p2[0] + (t**3) * p3[0]
        y = (u**3) * p0[1] + 3 * (u**2) * t * p1[1] + 3 * u * (t**2) * p2[1] + (t**3) * p3[1]
        points.append((sc(x), sc(y)))
    return points


def star(cx: float, cy: float, outer: float, inner: float) -> list[tuple[float, float]]:
    points = []
    for index in range(8):
        angle = -np.pi / 2 + index * np.pi / 4
        radius = outer if index % 2 == 0 else inner
        points.append(pt(cx + np.cos(angle) * radius, cy + np.sin(angle) * radius))
    return points


def make_icon() -> Image.Image:
    # Soft drop shadow behind the rounded square, matching the visual weight of Big Sur icons.
    squircle_mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(squircle_mask).rounded_rectangle(
        (sc(102), sc(102), sc(922), sc(922)), radius=sc(224), fill=255
    )

    shadow_mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(shadow_mask).rounded_rectangle(
        (sc(102), sc(116), sc(922), sc(936)), radius=sc(224), fill=255
    )
    shadow_mask = shadow_mask.filter(ImageFilter.GaussianBlur(sc(20)))
    canvas = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    shadow_layer = Image.new("RGBA", (W, W), (42, 20, 70, 0))
    shadow_layer.putalpha(shadow_mask.point(lambda value: int(value * 0.28)))
    canvas.alpha_composite(shadow_layer)

    # Sunset gradient: coral -> rose -> violet.
    base = linear_gradient(
        W,
        [
            (0.0, (255, 134, 62)),
            (0.48, (235, 70, 128)),
            (1.0, (99, 75, 255)),
        ],
        diagonal=True,
    )

    # Soft light bloom and deep-violet depth inside the squircle.
    blooms = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    draw = ImageDraw.Draw(blooms)
    draw.ellipse((sc(110), sc(40), sc(570), sc(500)), fill=(255, 236, 200, 78))
    draw.ellipse((sc(560), sc(540), sc(1060), sc(1040)), fill=(36, 18, 122, 96))
    blooms = blooms.filter(ImageFilter.GaussianBlur(sc(68)))
    base.alpha_composite(blooms)
    base.putalpha(squircle_mask)

    icon = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    icon.alpha_composite(base)

    # ---- Hourglass glyph -------------------------------------------------
    glass_mask = Image.new("L", (W, W), 0)
    gd = ImageDraw.Draw(glass_mask)

    # The glass is one continuous curved silhouette narrowing at the neck.
    outline: list[tuple[float, float]] = []
    outline += cubic((398, 286), (398, 372), (466, 434), (494, 496))
    outline += [pt(494, 524)]
    outline += cubic((494, 524), (470, 606), (398, 654), (398, 736))
    outline += [pt(626, 736)]
    outline += cubic((626, 736), (626, 654), (554, 606), (530, 524))
    outline += [pt(530, 496)]
    outline += cubic((530, 496), (558, 434), (626, 372), (626, 286))
    gd.polygon(outline, fill=255)

    cap_mask = Image.new("L", (W, W), 0)
    cd = ImageDraw.Draw(cap_mask)
    cd.rounded_rectangle((sc(338), sc(244), sc(686), sc(292)), radius=sc(24), fill=255)
    cd.rounded_rectangle((sc(338), sc(732), sc(686), sc(780)), radius=sc(24), fill=255)
    glyph_mask = ImageChops.lighter(glass_mask, cap_mask)

    # Drop shadow of the glyph onto the gradient.
    shadow_offset = Image.new("L", (W, W), 0)
    shadow_offset.paste(glyph_mask, (0, int(sc(14))))
    shadow_blur = shadow_offset.filter(ImageFilter.GaussianBlur(sc(15)))
    glyph_shadow = Image.new("RGBA", (W, W), (40, 18, 84, 0))
    glyph_shadow.putalpha(shadow_blur.point(lambda value: int(value * 0.34)))
    icon.alpha_composite(glyph_shadow)

    cream = linear_gradient(
        W,
        [
            (0.0, (255, 255, 250)),
            (0.55, (255, 246, 231)),
            (1.0, (255, 226, 201)),
        ],
        diagonal=False,
    )
    cream.putalpha(glyph_mask)
    icon.alpha_composite(cream)

    # Golden sand: remaining sand in the upper bulb, a thin stream, and a mound below.
    sand_mask = Image.new("L", (W, W), 0)
    sd = ImageDraw.Draw(sand_mask)
    sd.polygon(
        [
            pt(430, 416),
            pt(594, 416),
            pt(586, 446),
            pt(552, 490),
            pt(531, 512),
            pt(531, 524),
            pt(493, 524),
            pt(493, 500),
            pt(472, 478),
            pt(438, 436),
        ],
        fill=255,
    )
    sd.rounded_rectangle((sc(508), sc(516), sc(516), sc(650)), radius=sc(4), fill=255)
    sd.polygon(
        [
            pt(424, 736),
            pt(600, 736),
            pt(594, 712),
            pt(562, 678),
            pt(532, 650),
            pt(512, 638),
            pt(492, 650),
            pt(462, 678),
            pt(430, 712),
        ],
        fill=255,
    )
    sand_mask = ImageChops.multiply(sand_mask, glass_mask)
    sand = linear_gradient(
        W,
        [
            (0.0, (255, 229, 145)),
            (0.5, (255, 203, 103)),
            (1.0, (246, 166, 74)),
        ],
        diagonal=False,
    )
    sand.putalpha(sand_mask)
    icon.alpha_composite(sand)

    # A soft highlight on the upper-left of the glass gives it a glassy sheen.
    sheen_mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(sheen_mask).polygon(
        [
            pt(424, 312),
            pt(448, 312),
            pt(476, 400),
            pt(492, 462),
            pt(470, 428),
            pt(438, 360),
        ],
        fill=255,
    )
    sheen_mask = ImageChops.multiply(sheen_mask, glass_mask).filter(ImageFilter.GaussianBlur(sc(2)))
    sheen = Image.new("RGBA", (W, W), (255, 255, 255, 0))
    sheen.putalpha(sheen_mask.point(lambda value: int(value * 0.38)))
    icon.alpha_composite(sheen)

    # Caps sit above the glass and sand.
    cap_fill = linear_gradient(
        W,
        [
            (0.0, (255, 255, 250)),
            (1.0, (255, 234, 211)),
        ],
        diagonal=False,
    )
    cap_fill.putalpha(cap_mask)
    icon.alpha_composite(cap_fill)

    # Tiny highlight strips on the caps.
    highlights = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    hd = ImageDraw.Draw(highlights)
    hd.rounded_rectangle((sc(358), sc(251), sc(474), sc(258)), radius=sc(4), fill=(255, 255, 255, 150))
    hd.rounded_rectangle((sc(358), sc(739), sc(454), sc(746)), radius=sc(4), fill=(255, 255, 255, 120))
    icon.alpha_composite(highlights)

    # A small sparkle and dot add a hopeful, celebratory touch.
    sparkles = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    spd = ImageDraw.Draw(sparkles)
    spd.polygon(star(742, 310, 34, 8.5), fill=(255, 255, 255, 232))
    spd.ellipse((sc(686), sc(250), sc(698), sc(262)), fill=(255, 255, 255, 190))
    spd.ellipse((sc(766), sc(362), sc(775), sc(371)), fill=(255, 255, 255, 150))
    spd.polygon(star(310, 664, 17, 4.2), fill=(255, 255, 255, 160))
    icon.alpha_composite(sparkles)

    # Keep everything strictly inside the rounded square.
    final_alpha = ImageChops.multiply(icon.getchannel("A"), squircle_mask)
    icon.putalpha(final_alpha)

    return icon.resize((SIZE, SIZE), Image.LANCZOS)


def icns_chunk(type_code: str, png_data: bytes) -> bytes:
    return type_code.encode("ascii") + struct.pack(">I", len(png_data) + 8) + png_data


def write_icns(icon: Image.Image, path: Path) -> None:
    # PNG-backed ICNS chunks covering all standard retina and non-retina sizes.
    entries = [
        ("icp4", 16),
        ("icp5", 32),
        ("icp6", 64),
        ("ic07", 128),
        ("ic08", 256),
        ("ic09", 512),
        ("ic10", 1024),
        ("ic11", 32),
        ("ic12", 64),
        ("ic13", 256),
        ("ic14", 512),
    ]
    cache: dict[int, bytes] = {}
    body = b""
    for type_code, size in entries:
        if size not in cache:
            resized = icon.resize((size, size), Image.LANCZOS)
            buffer = io.BytesIO()
            resized.save(buffer, format="PNG", optimize=True)
            cache[size] = buffer.getvalue()
        body += icns_chunk(type_code, cache[size])
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(b"icns" + struct.pack(">I", len(body) + 8) + body)


def main() -> None:
    icon = make_icon()
    resources = ROOT / "Resources"
    docs = ROOT / "docs"
    docs.mkdir(parents=True, exist_ok=True)
    icon.save(docs / "icon.png", format="PNG", optimize=True)
    write_icns(icon, resources / "AppIcon.icns")
    print(f"Wrote {resources / 'AppIcon.icns'}")
    print(f"Wrote {docs / 'icon.png'}")


if __name__ == "__main__":
    main()
