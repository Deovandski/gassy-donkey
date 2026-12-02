#!/usr/bin/env python3
"""The website's loading-screen sprite (#7): Deo's 2016 donkey, shrunk to PixelLoader's 32x32 grid.

  python3 tools/make_pixel_donkey.py     # writes src/lib/pixelPets.ts

Reads the copy of the 2016 run sprite, frame 1 (game/art/legacy/donkey/run_1.png, made by import_legacy_art.py;
the original is legacy/2016-unity/Assets/Sprites/Base Donkey/). Each grid cell takes the sprite's own colour
there: brown body, dark outline, grey muzzle, pink ear; the eye goes where the sprite's eye is, and a one-cell
outline goes around the shape so it reads at this size. Deo chose this sprite in #8's form (2026-12-01).
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "game" / "art" / "legacy" / "donkey" / "run_1.png"
OUT = ROOT / "src" / "lib" / "pixelPets.ts"
N = 32
# The sprite's colours, sampled from it, and the colour each one is drawn in.
PAL = {"body": (92, 58, 6), "dark": (30, 20, 8), "grey": (150, 148, 138), "pink": (214, 150, 180), "white": (240, 240, 235)}
DRAW = {"body": "#5c3a06", "dark": "#1e1408", "grey": "#96948a", "pink": "#d696b4", "eye": "#0a0a0a"}


def category(p: tuple[int, int, int, int]) -> str | None:
    r, g, b, a = p
    if a < 128:
        return None
    return min(PAL, key=lambda k: sum((x - y) ** 2 for x, y in zip(PAL[k], (r, g, b))))


def grid() -> list[list[str | None]]:
    src = Image.open(SRC).convert("RGBA")
    src = src.crop(src.getbbox())
    w, h = src.size
    scale = max(w, h) / (N - 2)  # a one-cell margin for the outline
    ow, oh = round(w / scale), round(h / scale)
    ox, oy = (N - ow) // 2, N - 1 - oh  # feet on the bottom row
    pix = src.load()
    cats: dict[str, list[tuple[int, int]]] = {}
    for y in range(h):
        for x in range(w):
            c = category(pix[x, y])
            if c:
                cats.setdefault(c, []).append((x, y))
    g: list[list[str | None]] = [[None] * N for _ in range(N)]
    for cy in range(oh):
        for cx in range(ow):
            counts: dict[str, int] = {}
            total = 0
            for y in range(int(cy * scale), min(int((cy + 1) * scale), h)):
                for x in range(int(cx * scale), min(int((cx + 1) * scale), w)):
                    total += 1
                    c = category(pix[x, y])
                    if c:
                        counts[c] = counts.get(c, 0) + 1
            if not total or sum(counts.values()) / total < 0.4:
                continue
            if counts.get("grey", 0) / total >= 0.2:
                pick = "grey"
            elif counts.get("pink", 0) / total >= 0.12:
                pick = "pink"
            else:
                pick = "dark" if counts.get("dark", 0) / total >= 0.45 else "body"
            g[oy + cy][ox + cx] = pick

    def cell(pts: list[tuple[int, int]]) -> tuple[int, int]:
        mx = sum(p[0] for p in pts) / len(pts)
        my = sum(p[1] for p in pts) / len(pts)
        return ox + int(mx / scale), oy + int(my / scale)

    eye = [p for p in cats.get("white", []) if p[0] > w * 0.75 and p[1] < h * 0.45]  # the eye-white, in the head
    if eye:
        ex, ey = cell(eye)
        g[ey][ex] = "eye"
    ear = [p for p in cats.get("pink", []) if p[1] < h * 0.3]
    if ear:
        ax, ay = cell(ear)
        g[ay][ax] = "pink"
    out = [row[:] for row in g]
    for y in range(N):
        for x in range(N):
            if g[y][x] is None and any(0 <= y + dy < N and 0 <= x + dx < N and g[y + dy][x + dx]
                                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y][x] = "dark"
    return out


def main() -> None:
    g = grid()
    lines = []
    for name in ("dark", "body", "grey", "pink", "eye"):
        pts = [[x, y] for y in range(N) for x in range(N) if g[y][x] == name]
        if pts:
            coords = ", ".join(f"[{x}, {y}]" for x, y in pts)
            lines.append(f"      {{ t: 'px', pts: [{coords}], c: '{DRAW[name]}' }}, // {name}")
    OUT.write_text(
        "// The loading screen's sprite (PixelLoader, #3/#7): shapes on a 32x32 grid (see\n"
        "// src/components/reusable/PixelLoader.astro). Deo's 2016 donkey (run frame 1), shrunk by\n"
        "// tools/make_pixel_donkey.py, which writes this file: re-run it rather than editing by hand.\n"
        "type Pt = [number, number];\n"
        "type Shape =\n"
        "  | { t: 'ellipse'; cx: number; cy: number; rx: number; ry: number; c: string }\n"
        "  | { t: 'rect'; x: number; y: number; w: number; h: number; c: string }\n"
        "  | { t: 'poly'; pts: Pt[]; c: string }\n"
        "  | { t: 'px'; pts: Pt[]; c: string };\n\n"
        "export const PIXEL_PETS: Record<string, { color: string; shapes: Shape[] }> = {\n"
        "  donkey: {\n"
        f"    color: '{DRAW['body']}',\n"
        "    shapes: [\n" + "\n".join(lines) + "\n    ],\n  },\n};\n",
        encoding="utf-8")
    print(f"{OUT.relative_to(ROOT)}: {sum(1 for r in g for c in r if c)} cells")


if __name__ == "__main__":
    main()
