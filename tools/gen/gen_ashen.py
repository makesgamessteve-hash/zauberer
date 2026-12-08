# SPDX-License-Identifier: MIT
# REUSE-IgnoreStart
"""Generates the Ashen's creatures (sprites/ashen.*, story redesign M3): cinder hound, ash golem,
acolyte, smoke wraith, raider (standing and yielded, kneeling) and an ash heap where one fell.

Each is a handful of ellipsoids in its own frame (x to its right, y ahead, z up, metres), seen from
eight directions (0 facing the viewer, then clockwise seen from above by 45 degrees, as people are)
with two step frames, by casting a ray through every pixel; lit from the viewer's upper left, its
edge darkened, every colour snapped to the base palette (style guide CHR-1, PAL-1). What glows -
embers, eyes, a caster's hand - is left unshaded and unedged, at its full palette colour. Sheet: one row per kind, 16 frames per row (frame =
row * 16 + direction * 2 + step); 32 x 48 pixel frames, 16 pixels a metre."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from gen_sprites import write_png, PAL  # noqa: E402

FW, FH = 32, 48
PX = 16.0  # pixels a metre
ROWS = ["hound", "golem", "acolyte", "wraith", "raider", "raider_kneeling", "heap"]

COL = {name: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) for name, v in PAL.items()}
COL.update({"ash": (0x5a, 0x58, 0x55), "ash_d": (0x3a, 0x38, 0x36), "char": (0x29, 0x26, 0x24),
            "smoke": (0x8c, 0x8a, 0x8a), "smoke_d": (0x63, 0x61, 0x63), "ember": (0xf7, 0x8c, 0x29),
            "ember_y": (0xf7, 0xd6, 0x5a), "eye": (0xef, 0xef, 0xde)})


def E(c, r, colour, glow=False):
    """An ellipsoid: centre (x, y, z) and radii (metres), its colour, whether it glows."""
    return (c, r, colour, glow)


def legs4(x, y, z, r, length, step, colour):
    """Four legs; a step swings the diagonal pairs."""
    s = 0.08 if step else 0.0
    return [E((-x, y + s, z), (r, r, length), colour), E((x, y - s, z), (r, r, length), colour),
            E((-x, -y - s, z), (r, r, length), colour), E((x, -y + s, z), (r, r, length), colour)]


def legs2(x, z, r, length, step, colour):
    s = 0.12 if step else 0.0
    return [E((-x, s, z), (r, r * 1.1, length), colour), E((x, -s, z), (r, r * 1.1, length), colour)]


def model(kind, step):
    if kind == "hound":
        return [E((0, 0, 0.55), (0.16, 0.42, 0.16), "char"), E((0, 0.24, 0.6), (0.19, 0.2, 0.2), "ash_d"),
                E((0, 0.55, 0.72), (0.12, 0.16, 0.12), "char"), E((0, 0.71, 0.68), (0.06, 0.1, 0.06), "ash_d"),
                E((-0.07, 0.5, 0.87), (0.03, 0.03, 0.07), "char"), E((0.07, 0.5, 0.87), (0.03, 0.03, 0.07), "char"),
                E((0, -0.5, 0.64 + (0.04 if step else 0)), (0.04, 0.18, 0.04), "ash_d"),
                E((-0.06, 0.66, 0.76), (0.028, 0.028, 0.028), "ember_y", True),
                E((0.06, 0.66, 0.76), (0.028, 0.028, 0.028), "ember_y", True),
                E((0, 0.1, 0.71), (0.05, 0.08, 0.02), "ember", True), E((0, -0.2, 0.7), (0.04, 0.06, 0.02), "ember", True),
                ] + legs4(0.1, 0.27, 0.22, 0.05, 0.22, step, "char")
    if kind == "golem":
        swing = 0.1 if step else -0.1
        return [E((-0.3, swing, 0.45), (0.18, 0.2, 0.45), "ash_d"), E((0.3, -swing, 0.45), (0.18, 0.2, 0.45), "ash_d"),
                E((0, 0, 1.35), (0.55, 0.4, 0.55), "ash"), E((0, 0.08, 1.7), (0.4, 0.3, 0.25), "ash"),
                E((0, 0.08, 2.08), (0.22, 0.22, 0.22), "ash_d"),
                E((-0.75, 0.05 - swing, 1.2), (0.18, 0.18, 0.55), "ash"), E((0.75, 0.05 + swing, 1.2), (0.18, 0.18, 0.55), "ash"),
                E((-0.78, 0.1 - swing, 0.62), (0.23, 0.23, 0.23), "ash_d"), E((0.78, 0.1 + swing, 0.62), (0.23, 0.23, 0.23), "ash_d"),
                E((0, 0.28, 2.1), (0.12, 0.03, 0.03), "ember", True), E((0.15, 0.38, 1.4), (0.03, 0.03, 0.2), "ember", True),
                E((-0.2, 0.37, 1.2), (0.12, 0.03, 0.02), "ember", True)]
    if kind == "acolyte":
        return [E((0, 0, 0.5), (0.28, 0.25, 0.5), "ash_d"), E((0, 0, 1.08), (0.22, 0.17, 0.3), "char"),
                E((0, 0.03, 1.5), (0.11, 0.11, 0.11), "skin_d"), E((0, -0.02, 1.55), (0.14, 0.15, 0.15), "char"),
                E((-0.25, 0.08, 1.1), (0.07, 0.07, 0.28), "char"),
                E((0.25, 0.18 + (0.05 if step else 0), 1.15), (0.07, 0.2, 0.07), "char"),
                E((0, 0.2, 0.7), (0.05, 0.02, 0.35), "madder_d"),
                E((0.27, 0.38 + (0.05 if step else 0), 1.15), (0.07, 0.07, 0.07), "ember", True),
                E((-0.04, 0.13, 1.52), (0.02, 0.02, 0.02), "ember_y", True),
                E((0.04, 0.13, 1.52), (0.02, 0.02, 0.02), "ember_y", True)]
    if kind == "wraith":
        sway = 0.06 if step else -0.06
        return [E((0, 0, 0.95), (0.3, 0.25, 0.5), "smoke_d"), E((0, 0.02, 1.4), (0.2, 0.19, 0.25), "smoke"),
                E((sway, -0.1, 0.45), (0.2, 0.2, 0.3), "smoke"), E((-sway, -0.2, 0.15), (0.09, 0.1, 0.15), "smoke_d"),
                E((-0.32, 0.18, 1.0 + sway), (0.06, 0.22, 0.06), "smoke"), E((0.32, 0.18, 1.0 - sway), (0.06, 0.22, 0.06), "smoke"),
                E((-0.07, 0.18, 1.43), (0.035, 0.03, 0.025), "eye", True), E((0.07, 0.18, 1.43), (0.035, 0.03, 0.025), "eye", True)]
    if kind == "raider":
        return (legs2(0.1, 0.42, 0.075, 0.42, step, "walnut")
                + [E((0, 0, 1.05), (0.22, 0.15, 0.35), "brown"), E((0, 0, 0.78), (0.23, 0.16, 0.05), "madder_d"),
                   E((0, 0.01, 1.55), (0.11, 0.11, 0.11), "skin"), E((0, -0.01, 1.62), (0.13, 0.13, 0.08), "madder"),
                   E((0, 0.08, 1.5), (0.1, 0.05, 0.05), "madder"),
                   E((-0.26, 0.05, 1.05), (0.06, 0.06, 0.3), "brown"),
                   E((0.27, 0.05 - (0.15 if step else 0), 1.3 if step else 1.05), (0.06, 0.06, 0.3), "brown"),
                   E((0.29, 0.0 - (0.15 if step else 0), 1.62 if step else 0.72), (0.02, 0.02, 0.16), "grey")])
    if kind == "raider_kneeling":
        return [E((-0.11, 0.12, 0.13), (0.08, 0.27, 0.12), "walnut"), E((0.11, 0.12, 0.13), (0.08, 0.27, 0.12), "walnut"),
                E((0, -0.05, 0.6), (0.22, 0.15, 0.32), "brown"), E((0, 0.05, 1.05), (0.11, 0.11, 0.11), "skin"),
                E((0, 0.03, 1.12), (0.13, 0.13, 0.08), "madder"),
                E((-0.2, 0.12, 0.45), (0.06, 0.12, 0.06), "brown"), E((0.2, 0.12, 0.45), (0.06, 0.12, 0.06), "brown"),
                E((0.0, 0.45, 0.03), (0.16, 0.02, 0.02), "grey")]
    # The ash heap where one of them fell (and something still glowing in it).
    return [E((0, 0, 0.1), (0.5, 0.4, 0.16), "ash"), E((0.15, 0.1, 0.2), (0.22, 0.2, 0.12), "ash_d"),
            E((-0.1, 0.05, 0.23), (0.05, 0.05, 0.03), "ember", True)]


def view(direction):
    """The creature's right and forward as (east, north) on screen for a direction: the eye at rel =
    direction * 45 degrees clockwise from its heading (north = toward the viewer)."""
    rel = math.radians(direction * 45)
    return (math.cos(rel), math.sin(rel)), (-math.sin(rel), math.cos(rel))


def render(kind, direction, step):
    parts = model(kind, step)
    right, fwd = view(direction)
    # The light from the viewer's upper left (east, north, up), into the creature's frame.
    le, ln, lu = -0.5, 0.6, 0.7
    norm = math.sqrt(le * le + ln * ln + lu * lu)
    light = ((le * right[0] + ln * right[1]) / norm, (le * fwd[0] + ln * fwd[1]) / norm, lu / norm)
    dx, dy = -right[1], -fwd[1]  # the ray (into the screen: north -1) in the creature's frame
    base = [[None] * FW for _ in range(FH)]
    glow = [[None] * FW for _ in range(FH)]
    for py in range(FH):
        for px in range(FW):
            u, v = (px + 0.5 - FW / 2) / PX, (FH - (py + 0.5)) / PX
            north0 = 5.0  # the ray starts in front of it (toward the viewer)
            ox, oy = u * right[0] + north0 * right[1], u * fwd[0] + north0 * fwd[1]
            best = None
            for (c, r, colour, is_glow) in parts:
                # ((o + t d - c) / r)^2 summed = 1, along the ray
                ax, ay = dx / r[0], dy / r[1]
                bx, by, bz = (ox - c[0]) / r[0], (oy - c[1]) / r[1], (v - c[2]) / r[2]
                qa = ax * ax + ay * ay
                qb = 2 * (ax * bx + ay * by)
                qc = bx * bx + by * by + bz * bz - 1
                disc = qb * qb - 4 * qa * qc
                if qa <= 0 or disc < 0:
                    continue
                t = (-qb - math.sqrt(disc)) / (2 * qa)
                if best is None or t < best[0]:
                    hx, hy = ox + t * dx, oy + t * dy
                    n = ((hx - c[0]) / r[0] ** 2, (hy - c[1]) / r[1] ** 2, (v - c[2]) / r[2] ** 2)
                    nl = math.sqrt(n[0] ** 2 + n[1] ** 2 + n[2] ** 2) or 1
                    best = (t, colour, is_glow, (n[0] * light[0] + n[1] * light[1] + n[2] * light[2]) / nl)
            if best:
                _, colour, is_glow, lambert = best
                rgb = COL[colour]
                if is_glow:
                    glow[py][px] = rgb
                    base[py][px] = rgb
                else:
                    k = 0.6 + 0.55 * max(0.0, lambert)
                    base[py][px] = tuple(min(255, int(ch * k)) for ch in rgb)
    # The silhouette's edge, darker (it reads against the land).
    edged = [row[:] for row in base]
    for py in range(FH):
        for px in range(FW):
            if base[py][px] and glow[py][px] is None:
                for qx, qy in ((px - 1, py), (px + 1, py), (px, py - 1), (px, py + 1)):
                    if not (0 <= qx < FW and 0 <= qy < FH) or base[qy][qx] is None:
                        edged[py][px] = tuple(int(ch * 0.6) for ch in base[py][px])
                        break
    return edged, glow


def write_meta(out_dir, name, comment):
    with open(os.path.join(out_dir, name + ".lua"), "w", encoding="utf-8") as fh:
        fh.write("-- SPDX-License-Identifier: CC-BY-4.0\n")
        fh.write("-- Generated by tools/gen/gen_ashen.py. Do not edit. %s\n" % comment)
        fh.write("-- frame = row * 16 + direction * 2 + step (direction 0 faces the viewer).\n")
        fh.write("return {\n")
        fh.write('  texture = "sprites/%s.png",\n' % name)
        fh.write("  frame_width = %d,\n  frame_height = %d,\n  frames = %d,\n  fps = 1,\n" % (FW, FH, 16 * len(ROWS)))
        fh.write("  pivot = { 0.5, 0.0 },\n  size = { %.1f, %.1f },\n" % (FW / PX, FH / PX))
        fh.write("  rows = { %s },\n" % ", ".join('"%s"' % r for r in ROWS))
        fh.write("}\n")


def main(out_dir):
    width, height = FW * 16, FH * len(ROWS)
    base = [[(0, 0, 0, 0)] * width for _ in range(height)]
    for r, kind in enumerate(ROWS):
        for direction in range(8):
            for step in range(2):
                b, _ = render(kind, direction, step)
                x0, y0 = (direction * 2 + step) * FW, r * FH
                for y in range(FH):
                    for x in range(FW):
                        if b[y][x]:
                            base[y0 + y][x0 + x] = b[y][x] + (255,)
    os.makedirs(out_dir, exist_ok=True)
    write_png(os.path.join(out_dir, "ashen.png"), width, height, base)
    write_meta(out_dir, "ashen", "The Ashen's creatures.")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/base/sprites")
# REUSE-IgnoreEnd
