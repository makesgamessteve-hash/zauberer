#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Concept frames for the five proposed art directions (docs/visual-style/02-style-options.md).

Each direction's treatment is applied to the same real baseline captures
(tools/design/style_baseline.lua: flight, interior, character, the book) at the
game's internal resolution (640x360), so the directions can be compared on the
same scenes. These are CONCEPTS made by image processing, not game captures:
every panel is stamped "CONCEPT". Needs Pillow and NumPy.

    python3 tools/design/style_concepts.py --baseline DIR --out docs/visual-style/concepts
"""
from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 640, 360
SCENES = ("flight_day", "interior", "character", "book")


def hexes(*codes: str) -> np.ndarray:
    return np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in codes], dtype=np.float32)


BAYER8 = np.array([[0, 32, 8, 40, 2, 34, 10, 42], [48, 16, 56, 24, 50, 18, 58, 26],
                   [12, 44, 4, 36, 14, 46, 6, 38], [60, 28, 52, 20, 62, 30, 54, 22],
                   [3, 35, 11, 43, 1, 33, 9, 41], [51, 19, 59, 27, 49, 17, 57, 25],
                   [15, 47, 7, 39, 13, 45, 5, 37], [63, 31, 55, 23, 61, 29, 53, 21]], dtype=np.float32) / 64.0


def nearest(rgb: np.ndarray, pal: np.ndarray) -> np.ndarray:
    """Each pixel to its nearest palette colour (Euclidean RGB)."""
    flat = rgb.reshape(-1, 3)
    out = np.empty_like(flat)
    for i in range(0, len(flat), 65536):
        chunk = flat[i:i + 65536]
        d = ((chunk[:, None, :] - pal[None, :, :]) ** 2).sum(-1)
        out[i:i + 65536] = pal[d.argmin(1)]
    return out.reshape(rgb.shape)


def dithered(rgb: np.ndarray, pal: np.ndarray, amount: float) -> np.ndarray:
    h, w, _ = rgb.shape
    t = np.tile(BAYER8, (h // 8 + 1, w // 8 + 1))[:h, :w, None]
    return nearest(np.clip(rgb + (t - 0.5) * amount, 0, 255), pal)


def lum(rgb: np.ndarray) -> np.ndarray:
    return (0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]) / 255.0


def sky_mask(rgb: np.ndarray) -> np.ndarray:
    """Sky: blue-ish, bright, in the upper part, connected to the top edge row by row."""
    rgb = np.asarray(Image.fromarray(rgb.astype(np.uint8)).filter(ImageFilter.MedianFilter(5)), np.float32)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    blue = (b > r + 12) & (b > 110) & (lum(rgb) > 0.35)
    h = rgb.shape[0]
    mask = np.zeros(blue.shape, bool)
    for y in range(h * 2 // 3):
        mask[y] = blue[y] & (mask[y - 1] if y else True)
    return mask


def edges(rgb: np.ndarray, threshold: float) -> np.ndarray:
    l = lum(rgb)
    gx = np.abs(np.diff(l, axis=1, append=l[:, -1:]))
    gy = np.abs(np.diff(l, axis=0, append=l[-1:, :]))
    return (gx + gy) > threshold


# 1. Remastered 1996: the concept's own direction, done thoroughly (the game's 64 colours, a warm
#    day grade, readable shadows, fog that warms to the horizon).
GAME_PALETTE: np.ndarray | None = None


def remastered(rgb: np.ndarray, scene: str) -> np.ndarray:
    out = rgb.copy()
    l = lum(out)[..., None]
    out = out * (1.0 + 0.18 * (l - 0.5))  # (a little more contrast)
    warm = np.array([1.06, 1.0, 0.9], np.float32)
    out = out * (warm * l + (1 - l) * np.array([0.92, 0.97, 1.08], np.float32))  # warm lights, cool shades
    if scene != "book":
        y = np.linspace(0, 1, out.shape[0])[:, None, None]
        haze = np.array([236, 214, 170], np.float32)
        k = np.clip(0.55 - np.abs(y - 0.42) * 2.2, 0, 0.35)  # (warm aerial haze at the horizon)
        out = out * (1 - k) + haze * k
    return dithered(np.clip(out, 0, 255), GAME_PALETTE, 18)


# 2. Illuminated miniature: flat unshaded fields of strong colour, ink outlines, gold skies.
MINIATURE = hexes("#1a1410", "#f3e7c9", "#e8cf8a", "#d9a520", "#b07a1e", "#1f3a93", "#3d63c8", "#2fa4a0",
                  "#2e8b57", "#6aa84f", "#d2452b", "#d98c8c", "#7a2e1d", "#a0825a", "#6b4f3a", "#ffffff")


def smooth(rgb: np.ndarray, size: int) -> np.ndarray:
    """Large flat fields from the noisy textures (a median, then a mode filter)."""
    img = Image.fromarray(rgb.astype(np.uint8)).filter(ImageFilter.MedianFilter(size)).filter(ImageFilter.ModeFilter(size))
    return np.asarray(img, np.float32)


def miniature(rgb: np.ndarray, scene: str) -> np.ndarray:
    if scene == "book":  # (the UI: the colours only; the brief describes the rest)
        return nearest(rgb, MINIATURE)
    sky = sky_mask(rgb) if scene != "book" else np.zeros(rgb.shape[:2], bool)
    flat = Image.fromarray(smooth(rgb, 7 if scene != "book" else 3).astype(np.uint8))
    out = nearest(np.asarray(flat, np.float32) * 1.08, MINIATURE)
    y = np.linspace(0, 1, rgb.shape[0])[:, None]
    gold = (1 - y) * np.array([217, 165, 32], np.float32) + y * np.array([243, 231, 201], np.float32)
    out[sky] = np.broadcast_to(gold[:, None, :], out.shape)[sky]
    out[edges(np.asarray(flat, np.float32), 0.16)] = MINIATURE[0]
    return out


# 3. Kilim world: the world as a woven textile: 4-pixel stitches, natural dyes, stepped outlines.
DYES = hexes("#2a2622", "#efe3c6", "#9e2a2b", "#c4572c", "#22305e", "#3f5d8c", "#e0a526", "#5a3e2b",
             "#7d9a4a", "#2c6e6a", "#b9a27a")


def kilim(rgb: np.ndarray, scene: str) -> np.ndarray:
    if scene == "book":
        return nearest(rgb, DYES)
    src = smooth(rgb, 5) if scene != "book" else rgb
    small = Image.fromarray(src.astype(np.uint8)).resize((W // 4, H // 4), Image.BOX)
    q = nearest(np.asarray(small, np.float32) * 1.05, DYES)
    big = np.repeat(np.repeat(q, 4, 0), 4, 1)
    yy, xx = np.mgrid[0:big.shape[0], 0:big.shape[1]]
    stitch = ((xx % 4 == 3) | (yy % 4 == 3))  # (the weft between stitches)
    diag = ((xx + yy) % 4 == 0) & ~stitch     # (each stitch's slant)
    big[stitch] *= 0.72
    big[diag] = big[diag] * 0.88 + 255 * 0.12
    return big


# 4. Shadow theatre: the world as cut-out silhouettes before a lantern-lit screen.
def shadow(rgb: np.ndarray, scene: str) -> np.ndarray:
    if scene == "book":
        return nearest(rgb, hexes("#180e0a", "#fadb96", "#d66e32", "#8c2f1e", "#2f5d73", "#b8862b", "#f7efe0"))
    rgb = smooth(rgb, 7) if scene != "book" else rgb
    l = lum(rgb)
    sky = sky_mask(rgb) if scene != "book" else np.zeros(l.shape, bool)
    y = np.linspace(0, 1, rgb.shape[0])[:, None, None]
    screen = (1 - y) * np.array([250, 222, 150], np.float32) + y * np.array([214, 110, 50], np.float32)
    out = np.broadcast_to(screen, rgb.shape).copy()
    hue = rgb / np.maximum(rgb.max(-1, keepdims=True), 1) * 150  # (dyed hide: the colour, darkened)
    mid = (~sky) & (l >= 0.42)
    dark = (~sky) & (l < 0.42)
    out[mid] = out[mid] * 0.35 + hue[mid] * 0.65
    out[dark] = np.array([24, 14, 10], np.float32)
    out[edges(rgb, 0.22) & ~sky] = np.array([24, 14, 10], np.float32)
    yy, xx = np.mgrid[0:rgb.shape[0], 0:rgb.shape[1]]
    d = np.sqrt(((xx - rgb.shape[1] / 2) / rgb.shape[1]) ** 2 + ((yy - rgb.shape[0] / 2) / rgb.shape[0]) ** 2)
    return out * np.clip(1.15 - d * 0.9, 0.4, 1)[..., None]


# 5. Painted twilight: smooth, painterly, no pixels or dither; soft light and colour grading.
def painted(rgb: np.ndarray, scene: str) -> np.ndarray:
    img = Image.fromarray(rgb.astype(np.uint8)).resize((W * 2, H * 2), Image.BICUBIC)
    img = img.filter(ImageFilter.GaussianBlur(2.2)).filter(ImageFilter.ModeFilter(7))
    out = np.asarray(img, np.float32)
    l = lum(out)[..., None]
    teal, amber = np.array([40, 90, 120], np.float32), np.array([255, 190, 120], np.float32)
    out = out * 0.78 + (teal * (1 - l) + amber * l) * 0.22
    glow = np.asarray(Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(10)),
                      np.float32)
    out = 255 - (255 - out) * (255 - glow * 0.35) / 255  # (a soft bloom)
    return np.asarray(Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).resize((W, H), Image.LANCZOS),
                      np.float32)


DIRECTIONS = (("1-remastered-1996", "Remastered 1996", remastered),
              ("2-illuminated-miniature", "Illuminated Miniature", miniature),
              ("3-kilim-world", "Kilim World", kilim),
              ("4-shadow-theatre", "Shadow Theatre", shadow),
              ("5-painted-twilight", "Painted Twilight", painted))


def stamp(img: Image.Image, text: str) -> Image.Image:
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, 8 + 6 * len(text), 14), fill=(0, 0, 0))
    d.text((4, 2), text, fill=(255, 255, 255))
    return img


def main() -> None:
    global GAME_PALETTE
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--baseline", required=True, type=Path)
    ap.add_argument("--palette", type=Path, default=Path("assets/base/palettes/base.png"))
    ap.add_argument("--out", required=True, type=Path)
    a = ap.parse_args()
    GAME_PALETTE = np.asarray(Image.open(a.palette).convert("RGB"), np.float32).reshape(-1, 3)
    a.out.mkdir(parents=True, exist_ok=True)
    frames = {s: np.asarray(Image.open(a.baseline / f"style_{s}.png").convert("RGB").resize((W, H), Image.NEAREST),
                            np.float32) for s in SCENES}
    overview = Image.new("RGB", (W * 2, H * 3), "black")
    base = stamp(Image.fromarray(frames["flight_day"].astype(np.uint8)), "BASELINE (game capture)")
    overview.paste(base, (0, 0))
    for n, (slug, name, fn) in enumerate(DIRECTIONS, 1):
        sheet = Image.new("RGB", (W * 2, H * 2), "black")
        for i, s in enumerate(SCENES):
            panel = Image.fromarray(np.clip(fn(frames[s], s), 0, 255).astype(np.uint8))
            sheet.paste(stamp(panel.copy(), f"CONCEPT {n}: {name} - {s}"), ((i % 2) * W, (i // 2) * H))
            if s == "flight_day":
                overview.paste(stamp(panel.copy(), f"CONCEPT {n}: {name}"), ((n % 2) * W, (n // 2) * H))
        sheet.save(a.out / f"{slug}.png", optimize=True)
        print(a.out / f"{slug}.png")
    overview.save(a.out / "0-overview.png", optimize=True)


if __name__ == "__main__":
    main()
