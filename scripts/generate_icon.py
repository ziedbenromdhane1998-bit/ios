#!/usr/bin/env python3
"""Generate a simple premium AppIcon.png without external Python packages.

Run with:
    py -3 scripts/generate_icon.py
"""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path

SIZE = 1024
OUT = Path(__file__).resolve().parent.parent / "TripMate/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"


def mix(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))  # type: ignore[return-value]


def sign(p: tuple[float, float], a: tuple[float, float], b: tuple[float, float]) -> float:
    return (p[0] - b[0]) * (a[1] - b[1]) - (a[0] - b[0]) * (p[1] - b[1])


def in_triangle(p: tuple[float, float], a: tuple[float, float], b: tuple[float, float], c: tuple[float, float]) -> bool:
    d1 = sign(p, a, b)
    d2 = sign(p, b, c)
    d3 = sign(p, c, a)
    has_neg = d1 < 0 or d2 < 0 or d3 < 0
    has_pos = d1 > 0 or d2 > 0 or d3 > 0
    return not (has_neg and has_pos)


def distance_to_bezier(
    p: tuple[float, float],
    p0: tuple[float, float],
    p1: tuple[float, float],
    p2: tuple[float, float],
) -> float:
    best = float("inf")
    for step in range(65):
        t = step / 64
        mt = 1 - t
        x = mt * mt * p0[0] + 2 * mt * t * p1[0] + t * t * p2[0]
        y = mt * mt * p0[1] + 2 * mt * t * p1[1] + t * t * p2[1]
        best = min(best, math.hypot(p[0] - x, p[1] - y))
    return best


def main() -> None:
    navy = (22, 50, 79)      # #16324F
    deep = (13, 33, 51)
    teal = (54, 191, 192)    # #36BFC0
    coral = (255, 159, 104)  # #FF9F68

    rows: list[bytes] = []
    for y in range(SIZE):
        ny = y / (SIZE - 1)
        row = bytearray()
        for x in range(SIZE):
            nx = x / (SIZE - 1)

            # Diagonal gradient with a soft teal glow.
            gradient = mix(navy, deep, (nx + ny) / 2)
            glow = math.exp(-(((nx - 0.72) ** 2) / 0.08 + ((ny - 0.30) ** 2) / 0.12))
            color = mix(gradient, teal, 0.22 * glow)

            # Curved route line.
            if distance_to_bezier((nx, ny), (0.16, 0.72), (0.50, 0.18), (0.86, 0.58)) < 0.012:
                color = coral

            # Paper-plane silhouette with folded shading.
            a, b, c = (0.34, 0.46), (0.70, 0.34), (0.55, 0.70)
            d = (0.515, 0.505)
            if in_triangle((nx, ny), a, b, c):
                if in_triangle((nx, ny), a, b, d):
                    color = (245, 249, 250)
                elif in_triangle((nx, ny), a, d, c):
                    color = (214, 229, 234)
                else:
                    color = (255, 255, 255)

            # Small coral destination dot.
            if math.hypot(nx - 0.86, ny - 0.58) < 0.018:
                color = coral

            row.extend((color[0], color[1], color[2], 255))
        rows.append(bytes(row))

    raw = b"".join(b"\x00" + row for row in rows)

    def chunk(kind: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    png = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(raw, level=9))
        + chunk(b"IEND", b"")
    )
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(png)
    print(f"Wrote {OUT.relative_to(OUT.parents[3])} ({len(png):,} bytes)")


if __name__ == "__main__":
    main()
