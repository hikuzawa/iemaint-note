#!/usr/bin/env python3
"""Generate Nordic Home Care app icon for 家メンテノート (IeMaint Note).

Uses pure Python stdlib (zero external dependencies) with SDF anti-aliasing
to produce crisp 1024x1024 RGB icon assets and every iOS AppIcon PNG.
"""

from __future__ import annotations

import json
import math
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APPICON_DIR = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"

SAGE_TOP = (62.0, 118.0, 100.0)      # #3E7664 soft Nordic sage
SAGE_BOTTOM = (43.0, 83.0, 71.0)     # #2B5347 deep Nordic sage
SAGE_DARK = (52.0, 99.0, 84.0)       # inner door/window
LINEN = (248.0, 247.0, 243.0)        # #F8F7F3 warm linen
TERRACOTTA = (217.0, 119.0, 54.0)    # #D97736 warm accent


def clamp(v: float, lo: float = 0.0, hi: float = 1.0) -> float:
    return lo if v < lo else (hi if v > hi else v)


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = clamp((x - edge0) / (edge1 - edge0))
    return t * t * (3.0 - 2.0 * t)


def blend(dst: tuple[float, float, float], src: tuple[float, float, float], alpha: float) -> tuple[float, float, float]:
    a = clamp(alpha)
    return (
        dst[0] * (1.0 - a) + src[0] * a,
        dst[1] * (1.0 - a) + src[1] * a,
        dst[2] * (1.0 - a) + src[2] * a,
    )


def sd_circle(px: float, py: float, cx: float, cy: float, r: float) -> float:
    return math.hypot(px - cx, py - cy) - r


def sd_segment(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
    pax, pay = px - ax, py - ay
    bax, bay = bx - ax, by - ay
    h = clamp((pax * bax + pay * bay) / (bax * bax + bay * bay))
    return math.hypot(pax - bax * h, pay - bay * h)


def sd_rounded_box(px: float, py: float, cx: float, cy: float, hx: float, hy: float, r: float) -> float:
    dx = abs(px - cx) - hx + r
    dy = abs(py - cy) - hy + r
    return math.hypot(max(dx, 0.0), max(dy, 0.0)) + min(max(dx, dy), 0.0) - r


def sd_triangle_gable(px: float, py: float) -> float:
    # Slightly wider/taller triangle tucked seamlessly beneath the roof eaves stroke
    pts = [(-222.0, -18.0), (0.0, -220.0), (222.0, -18.0)]
    d = min(
        sd_segment(px, py, pts[0][0], pts[0][1], pts[1][0], pts[1][1]),
        sd_segment(px, py, pts[1][0], pts[1][1], pts[2][0], pts[2][1]),
        sd_segment(px, py, pts[2][0], pts[2][1], pts[0][0], pts[0][1]),
    )
    inside = (py <= -18.0) and (abs(px) * 202.0 + (-18.0 - py) * 222.0 <= 222.0 * 202.0)
    return -d if inside else d


def sample_pixel(u: float, v: float, aa: float) -> tuple[int, int, int]:
    """Sample icon color in normalized [-500, 500] coordinates."""
    # Vertical sage gradient background
    t = clamp((v + 500.0) / 1000.0)
    col = (
        SAGE_TOP[0] + (SAGE_BOTTOM[0] - SAGE_TOP[0]) * t,
        SAGE_TOP[1] + (SAGE_BOTTOM[1] - SAGE_TOP[1]) * t,
        SAGE_TOP[2] + (SAGE_BOTTOM[2] - SAGE_TOP[2]) * t,
    )

    # Subtle luminous halo behind house motif
    d_halo = sd_circle(u, v, 0.0, 12.0, 350.0)
    col = blend(col, (255.0, 255.0, 255.0), (1.0 - smoothstep(-aa, aa, d_halo)) * 0.085)

    # House body (warm linen rounded rectangle)
    d_body = sd_rounded_box(u, v, 0.0, 95.0, 195.0, 140.0, 42.0)
    d_gable = sd_triangle_gable(u, v)
    d_house = min(d_body, d_gable)

    # Roof eaves stroke
    d_roof_l = sd_segment(u, v, -262.0, -28.0, 0.0, -242.0) - 29.0
    d_roof_r = sd_segment(u, v, 0.0, -242.0, 262.0, -28.0) - 29.0
    d_house = min(d_house, d_roof_l, d_roof_r)
    col = blend(col, LINEN, 1.0 - smoothstep(-aa, aa, d_house))

    # Centered Nordic arched doorway cutout in deep sage
    d_door_rect = sd_rounded_box(u, v, 0.0, 178.0, 56.0, 58.0, 10.0)
    d_door_arch = sd_circle(u, v, 0.0, 128.0, 56.0)
    d_door = min(d_door_rect, d_door_arch)
    col = blend(col, SAGE_DARK, 1.0 - smoothstep(-aa, aa, d_door))

    # Small calm square window above doorway
    d_win = sd_rounded_box(u, v, 0.0, -56.0, 34.0, 34.0, 14.0)
    col = blend(col, SAGE_DARK, 1.0 - smoothstep(-aa, aa, d_win))

    # Bottom-right terracotta check badge with sage separation ring
    bx, by, br = 198.0, 188.0, 118.0
    d_ring = sd_circle(u, v, bx, by, br + 22.0)
    col = blend(col, (47.0, 90.0, 77.0), 1.0 - smoothstep(-aa, aa, d_ring))

    d_badge = sd_circle(u, v, bx, by, br)
    col = blend(col, TERRACOTTA, 1.0 - smoothstep(-aa, aa, d_badge))

    # Crisp warm linen checkmark inside badge
    d_chk1 = sd_segment(u, v, bx - 46.0, by + 2.0, bx - 10.0, by + 38.0) - 16.0
    d_chk2 = sd_segment(u, v, bx - 10.0, by + 38.0, bx + 52.0, by - 36.0) - 16.0
    d_chk = min(d_chk1, d_chk2)
    col = blend(col, LINEN, 1.0 - smoothstep(-aa, aa, d_chk))

    return (
        int(round(clamp(col[0], 0.0, 255.0))),
        int(round(clamp(col[1], 0.0, 255.0))),
        int(round(clamp(col[2], 0.0, 255.0))),
    )


def render_rgb(size: int) -> bytes:
    """Render an RGB image of [size]x[size] packed as PNG scanlines."""
    aa = 1000.0 / size * 0.85
    raw_rows = bytearray()
    for y in range(size):
        raw_rows.append(0)  # filter type None
        v = ((y + 0.5) / size - 0.5) * 1000.0
        for x in range(size):
            u = ((x + 0.5) / size - 0.5) * 1000.0
            r, g, b = sample_pixel(u, v, aa)
            raw_rows.extend((r, g, b))
    return bytes(raw_rows)


def encode_png_rgb(size: int, scanlines: bytes) -> bytes:
    def chunk(tag: bytes, data: bytes) -> bytes:
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    ihdr = struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)  # 8-bit RGB, no alpha
    compressed = zlib.compress(scanlines, level=6)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", compressed) + chunk(b"IEND", b"")


def main() -> None:
    master_size = 1024
    cache: dict[int, bytes] = {}

    def get_png(px: int) -> bytes:
        if px not in cache:
            cache[px] = encode_png_rgb(px, render_rgb(px))
        return cache[px]

    out_master = ROOT / "assets/icon.png"
    out_master.parent.mkdir(parents=True, exist_ok=True)
    out_master.write_bytes(get_png(master_size))
    print(f"Saved {out_master} ({master_size}x{master_size} RGB PNG)")

    contents = json.loads((APPICON_DIR / "Contents.json").read_text(encoding="utf-8"))
    written = 0
    for entry in contents["images"]:
        filename = entry.get("filename")
        if not filename:
            continue
        size_str = entry["size"].split("x")[0]
        scale_str = entry["scale"].replace("x", "")
        px = round(float(size_str) * float(scale_str))
        (APPICON_DIR / filename).write_bytes(get_png(px))
        written += 1
    print(f"Generated {written} iOS AppIcon files in {APPICON_DIR}")


if __name__ == "__main__":
    main()
