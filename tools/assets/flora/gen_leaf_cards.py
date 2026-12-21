#!/usr/bin/env python3
"""RAMA flora: procedural leaf-cluster atlases for alpha-tested foliage cards.

Why this exists. The old canopy drew every leaf as 2-10 flat triangles with an opaque
texture, so every outline was a straight-edged diamond (see the diagnosis in the commit
message). Here the OUTLINE lives in the texture instead: each atlas is 2x2 cells of
512 px, each cell a spray of antialiased, individually shaded leaves of the species'
true shape, with an alpha edge that survives mip-mapping. The mesh side
(scripts/world/flora_cards.gd) lays these on curved cards with spherical normals.

Run: python3 tools/assets/flora/gen_leaf_cards.py [species ...]
Output: assets/textures/flora/card_<species>.png   (1024x1024 RGBA, cell = 512)
Everything is drawn from maths; no external assets.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "..", "assets", "textures", "flora"))
CELL = 512
SS = 2  # supersample factor for the cell canvas


# --------------------------------------------------------------------------- leaf shape
def width_profile(t, broad, tip, base_w, drip=0.0, lobes=0.0):
    """Half-width (0..1) at t in [0,1] from petiole to tip."""
    t = np.clip(t, 0.0, 1.0)
    rise = base_w + (1.0 - base_w) * np.sin(np.clip(t / broad, 0, 1) * np.pi * 0.5) ** 0.75
    a = np.clip((t - broad) / max(1.0 - broad, 1e-3), 0.0, 1.0)
    fall = np.cos(a * np.pi * 0.5) ** (1.2 + (0.34 - 1.2) * tip)
    w = np.where(t < broad, rise, fall)
    if drip > 0.0:  # acuminate drip tip (pipal)
        k = np.clip((t - (1.0 - drip)) / drip, 0.0, 1.0)
        w = np.where(t > 1.0 - drip, w * (0.16 + 0.84 * (1.0 - k) ** 1.6) + 0.0, w)
    if lobes > 0.0:  # heart base: lobes bulge below the widest point
        w = w + lobes * np.exp(-(t / 0.12) ** 2)
    return np.clip(w, 0.0, 1.0)


def leaf_tile(rng, length, width, shape, color, vein_n=7, wavy=0.0, gloss=0.18, notch=0.0):
    """One shaded leaf, petiole at the bottom centre, tip at the top. Returns RGBA PIL image."""
    h = int(length)
    w = int(width)
    pad = max(2, int(h * 0.12))  # petiole room
    H = h + pad
    ys, xs = np.mgrid[0:H, 0:w].astype(np.float64)
    u = (xs + 0.5) / w * 2.0 - 1.0
    t = 1.0 - (ys + 0.5 - 0) / h  # t=1 at tip (row 0), t=0 at base row h
    t = np.where(ys > h, -(ys - h) / h, t)
    au = np.abs(u)
    wf = width_profile(t, **shape)
    if wavy > 0.0:
        wf = wf * (1.0 + wavy * np.sin(t * 38.0 + rng.random() * 6.0) * np.clip(t * 4, 0, 1))
    inside = (t >= 0.0) & (t <= 1.0)
    edge = (wf - au) * (w * 0.5)  # signed distance in px, + inside
    alpha = np.clip(edge + 0.5, 0.0, 1.0) * inside
    if notch > 0.0:  # cleft at the heart base
        cut = (t < notch) & (au < 0.20 * (1.0 - t / notch))
        alpha = np.where(cut, 0.0, alpha)
    # petiole strip
    pet = (t < 0.0) & (t > -0.12) & (au < 0.05)
    alpha = np.where(pet, 1.0, alpha)

    base = np.array(color, dtype=np.float64) / 255.0
    jit = 1.0 + rng.normal(0, 0.07)
    hue_shift = rng.normal(0, 0.03)
    col = np.empty((H, w, 3))
    for c in range(3):
        col[..., c] = base[c] * jit
    col[..., 0] *= 1.0 + hue_shift * 2.0
    col[..., 2] *= 1.0 - hue_shift * 1.5
    # tonal structure
    shade = 0.80 + 0.28 * np.clip(t, 0, 1) ** 0.8 + gloss * np.clip(u, -1, 1) * 0.5
    shade -= 0.16 * au**4
    mid = np.exp(-((u / (0.045 + 0.035 * (1 - np.clip(t, 0, 1)))) ** 2)) * (t < 0.97)
    ph = vein_n * np.clip(t, 0, 1) - 0.9 * au
    vein = np.exp(-((((ph % 1.0) - 0.5) / 0.09) ** 2)) * np.clip(au * 3, 0, 1) * (au < wf * 0.92)
    shade += mid * 0.22 + vein * 0.09
    noise = rng.normal(0, 1, (H // 6 + 2, w // 6 + 2))
    n_img = Image.fromarray(((noise * 40 + 128).clip(0, 255)).astype(np.uint8)).resize((w, H), Image.BICUBIC)
    shade += (np.asarray(n_img, dtype=np.float64) / 255.0 - 0.5) * 0.18
    rgb = np.clip(col * shade[..., None], 0, 1)
    pet_col = np.array([0.45, 0.42, 0.22])
    rgb = np.where(pet[..., None], pet_col, rgb)
    out = np.dstack([rgb, alpha])
    return Image.fromarray((out * 255).astype(np.uint8), "RGBA")


# --------------------------------------------------------------------------- composition
def paste_rot(canvas, tile, x, y, angle_deg, scale=1.0):
    """Paste `tile` rotated about its bottom-centre (the petiole) at canvas pixel (x, y)."""
    if scale != 1.0:
        tile = tile.resize((max(2, int(tile.width * scale)), max(2, int(tile.height * scale))), Image.LANCZOS)
    pad = max(tile.width, tile.height)
    big = Image.new("RGBA", (tile.width + 2 * pad, tile.height + 2 * pad), (0, 0, 0, 0))
    big.paste(tile, (pad, pad))
    cx, cy = pad + tile.width / 2.0, pad + tile.height
    rot = big.rotate(-angle_deg, resample=Image.BICUBIC, center=(cx, cy))
    _comp(canvas, rot, int(x - cx), int(y - cy))


def _comp(canvas, img, ox, oy):
    # alpha_composite refuses out-of-bounds placement; clip manually.
    cw, ch = canvas.size
    sx0, sy0 = max(0, -ox), max(0, -oy)
    dx0, dy0 = max(0, ox), max(0, oy)
    w = min(img.width - sx0, cw - dx0)
    h = min(img.height - sy0, ch - dy0)
    if w <= 0 or h <= 0:
        return
    canvas.alpha_composite(img.crop((sx0, sy0, sx0 + w, sy0 + h)), (dx0, dy0))


def twig_line(draw, p0, p1, width, color):
    draw.line([p0, p1], fill=color + (255,), width=max(1, int(width)))


def spray(rng, cfg):
    """One cell: a fan of twigs from the bottom centre, each carrying leaves.

    cfg keys: shape, color, young (colour or None), young_frac, n_twigs, spread, tw_len,
    leaf_len, leaf_w, leaves_per_twig, leaf_angle, vein_n, wavy, notch, twig_color,
    droop, core (dark filler leaves), pinnate (leaflets per side or 0)
    """
    S = CELL * SS
    W = int(S * 1.7)
    cv = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ax, ay = W * 0.5, W * 0.99
    dr = ImageDraw.Draw(cv)
    tcol = cfg["twig_color"]

    def make_leaf(scale, young=False):
        col = cfg["young"] if (young and cfg.get("young")) else cfg["color"]
        L = cfg["leaf_len"] * SS * scale
        return leaf_tile(rng, L, L * cfg["leaf_w"], cfg["shape"], col, cfg.get("vein_n", 7),
                         cfg.get("wavy", 0.0), notch=cfg.get("notch", 0.0))

    # dark filler core so the cluster is dense where the twigs meet
    core_col = tuple(int(c * 0.62) for c in cfg["color"])
    for _ in range(cfg.get("core", 9)):
        a = rng.uniform(-70, 70)
        r = rng.uniform(0.02, 0.28) * S
        px = ax + math.sin(math.radians(a)) * r
        py = ay - math.cos(math.radians(a)) * r * 1.15
        L = cfg["leaf_len"] * SS * rng.uniform(0.7, 1.0)
        lt = leaf_tile(rng, L, L * cfg["leaf_w"], cfg["shape"], core_col, cfg.get("vein_n", 7),
                       cfg.get("wavy", 0.0), notch=cfg.get("notch", 0.0))
        paste_rot(cv, lt, px, py, a + rng.uniform(-35, 35))

    n = cfg["n_twigs"]
    for k in range(n):
        base_a = (k / max(n - 1, 1) - 0.5) * 2.0 * cfg["spread"] * 0.62 + rng.normal(0, 4)
        length = cfg["tw_len"] * S * rng.uniform(0.82, 1.08) * 1.25
        ang = math.radians(base_a)
        pts = [(ax, ay)]
        cur = (ax, ay)
        steps = 10
        a_cur = ang
        for i in range(steps):
            a_cur += cfg.get("droop", 0.0) * math.copysign(1, math.sin(ang) or 1) * 0.012 + rng.normal(0, 0.02)
            cur = (cur[0] + math.sin(a_cur) * length / steps, cur[1] - math.cos(a_cur) * length / steps)
            pts.append(cur)
        for i in range(steps):
            twig_line(dr, pts[i], pts[i + 1], (2.6 - 1.8 * i / steps) * SS, tcol)
        m = cfg["leaves_per_twig"] + 1
        for j in range(m):
            s = 0.28 + 0.72 * (j + 1) / m
            idx = min(int(s * steps), steps - 1)
            frac = s * steps - idx
            p = (pts[idx][0] + (pts[idx + 1][0] - pts[idx][0]) * frac, pts[idx][1] + (pts[idx + 1][1] - pts[idx][1]) * frac)
            side = 1 if j % 2 == 0 else -1
            la = math.degrees(a_cur if j == m - 1 else ang) + (0 if j == m - 1 else side * cfg["leaf_angle"] + rng.normal(0, 8))
            sc = (1.0 - 0.42 * s) * rng.uniform(0.85, 1.1)
            young = rng.random() < cfg.get("young_frac", 0.0)
            paste_rot(cv, make_leaf(sc, young), p[0], p[1], la)
    return cv


def pinnate_spray(rng, cfg):
    """Ashoka-style compound leaves: rachis with opposite leaflet pairs, drooping."""
    S = CELL * SS
    W = int(S * 1.7)
    cv = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ax, ay = W * 0.5, W * 0.99
    dr = ImageDraw.Draw(cv)
    n = cfg["n_twigs"]
    for k in range(n):
        base_a = (k / max(n - 1, 1) - 0.5) * 2.0 * cfg["spread"] * 0.7 + rng.normal(0, 5)
        ang = math.radians(base_a)
        length = cfg["tw_len"] * S * rng.uniform(0.85, 1.05)
        pts = [(ax, ay)]
        a_cur = ang
        for i in range(12):
            a_cur += math.copysign(1, math.sin(ang) or 1) * 0.02
            pts.append((pts[-1][0] + math.sin(a_cur) * length / 12, pts[-1][1] - math.cos(a_cur) * length / 12))
        for i in range(12):
            twig_line(dr, pts[i], pts[i + 1], (5 - 3.5 * i / 12) * SS, cfg["twig_color"])
        pairs = cfg["pairs"]
        for j in range(pairs):
            s = 0.18 + 0.82 * j / max(pairs - 1, 1)
            idx = min(int(s * 12), 11)
            frac = s * 12 - idx
            p = (pts[idx][0] + (pts[idx + 1][0] - pts[idx][0]) * frac, pts[idx][1] + (pts[idx + 1][1] - pts[idx][1]) * frac)
            sc = 1.0 - 0.35 * s
            young = rng.random() < cfg.get("young_frac", 0.0)
            col = cfg["young"] if young else cfg["color"]
            L = cfg["leaf_len"] * SS * sc
            for side in (1, -1):
                lt = leaf_tile(rng, L, L * cfg["leaf_w"], cfg["shape"], col, 6, 0.0)
                paste_rot(cv, lt, p[0], p[1], math.degrees(a_cur) + side * cfg["leaf_angle"] + rng.normal(0, 6))
    return cv


def flower_head(rng, cfg):
    """Ashoka flower cell: dome umbels of small four-petalled flowers on a leaf bed."""
    S = CELL * SS
    cv = spray(rng, dict(cfg, n_twigs=3, leaves_per_twig=3, core=4, tw_len=0.42))
    W = cv.width
    ox, oy = W * 0.5 - S * 0.5, W * 0.99 - S * 0.985
    dr = ImageDraw.Draw(cv)
    heads = [(0.5, 0.52, 0.30), (0.26, 0.64, 0.20), (0.74, 0.62, 0.21), (0.40, 0.30, 0.18), (0.66, 0.30, 0.17)]
    for hx, hy, hr in heads:
        cx, cy, R = ox + hx * S, oy + hy * S, hr * S
        # short stalk
        dr.line([(W * 0.5, W * 0.99), (cx, cy + R * 0.6)], fill=(70, 100, 40, 255), width=int(3 * SS))
        for _ in range(int(60 + 70 * hr / 0.3)):
            r = R * math.sqrt(rng.random())
            a = rng.uniform(0, math.tau)
            fx, fy = cx + math.cos(a) * r, cy + math.sin(a) * r * 0.78
            if (fx - cx) ** 2 / R**2 + (fy - cy) ** 2 / (R * 0.8) ** 2 > 1.0:
                continue
            fs = R * 0.13
            tone = rng.uniform(0.0, 1.0)
            petal = (int(232 + 18 * tone), int(70 + 60 * tone), int(18 + 12 * tone), 255)
            rot = rng.uniform(0, math.pi)
            for q in range(4):
                qa = rot + q * math.pi / 2
                tip = (fx + math.cos(qa) * fs, fy + math.sin(qa) * fs)
                l1 = (fx + math.cos(qa + 0.5) * fs * 0.28, fy + math.sin(qa + 0.5) * fs * 0.28)
                l2 = (fx + math.cos(qa - 0.5) * fs * 0.28, fy + math.sin(qa - 0.5) * fs * 0.28)
                dr.polygon([(fx, fy), l1, tip, l2], fill=petal)
            dr.ellipse([fx - fs * 0.16, fy - fs * 0.16, fx + fs * 0.16, fy + fs * 0.16], fill=(250, 200, 60, 255))
    return cv


def to_cell(cv):
    """Fit the working canvas's content into one cell (bottom-centre anchored), then
    premultiplied downsample so dark RGB under transparent pixels cannot fringe."""
    S = CELL * SS
    box = cv.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
    cv = cv.crop(box)
    f = min(0.97 * S / cv.width, 0.97 * S / cv.height, 1.35)
    cv = cv.resize((int(cv.width * f), int(cv.height * f)), Image.LANCZOS)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.alpha_composite(cv, (int((S - cv.width) / 2), int(S * 0.992 - cv.height)))
    return out.convert("RGBa").resize((CELL, CELL), Image.LANCZOS).convert("RGBA")


def sharpen_alpha(img):
    """Keep leaf edges crisp enough for a scissor threshold after mip generation."""
    a = np.asarray(img)[..., 3].astype(np.float64) / 255.0
    a = np.clip((a - 0.5) * 1.35 + 0.5, 0, 1)
    arr = np.asarray(img).copy()
    arr[..., 3] = (a * 255).astype(np.uint8)
    return Image.fromarray(arr, "RGBA")


# --------------------------------------------------------------------------- special plants
def _cell_canvas():
    S = CELL * SS
    return S, Image.new("RGBA", (S, S), (0, 0, 0, 0))


def plantain_cell(rng):
    """One torn banana-leaf paddle per cell: long oblong blade, thick pale midrib, dense
    parallel lateral veins, and slits that run in from the margin along the veins."""
    S, cv = _cell_canvas()
    for k, (ang, dx) in enumerate(((-4 + 8 * 0, 0.0),)):
        H, Wd = int(S * 0.96), int(S * 0.5)
        ys, xs = np.mgrid[0:H, 0:Wd].astype(np.float64)
        u = (xs + 0.5) / Wd * 2.0 - 1.0
        t = 1.0 - (ys + 0.5) / H
        au = np.abs(u)
        wf = 0.95 * np.clip(np.sin(np.pi * np.clip(t, 0, 1) ** 0.75), 0, 1) ** 0.42
        wf = np.where(t < 0.04, 0.12, wf)
        n_v = 46
        lat = (t - 0.34 * au) * n_v
        idx = np.floor(lat).astype(int)
        slit_seed = (idx * 7919 + k * 131 + int(rng.integers(0, 999))) % 1000 / 1000.0
        frac = lat - idx
        slit = (slit_seed < 0.34) & (np.abs(frac - 0.5) < 0.10) & (au > 0.25 + 0.5 * ((slit_seed * 7) % 1))
        alpha = np.clip((wf - au) * Wd * 0.5 + 0.5, 0, 1) * (t >= 0) * (~slit)
        base = np.array((86, 150, 52)) / 255.0
        shade = 0.82 + 0.25 * np.clip(t, 0, 1) + 0.10 * u
        vein = np.exp(-((frac - 0.5) / 0.18) ** 2) * 0.07
        mid = np.exp(-((u / 0.05) ** 2)) * 0.30
        rgb = base[None, None, :] * (shade + vein)[..., None] + np.array((0.45, 0.50, 0.20)) * mid[..., None] * 0.5
        rgb *= (1.0 + rng.normal(0, 0.04))
        tile = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), alpha]) * 255).astype(np.uint8), "RGBA")
        paste_rot(cv, tile, S * (0.5 + dx), S * 0.99, ang)
    return cv


def lotus_pad_cell(rng):
    S, cv = _cell_canvas()
    R = int(S * 0.47)
    ys, xs = np.mgrid[0:2 * R, 0:2 * R].astype(np.float64)
    dx, dy = (xs - R + 0.5) / R, (ys - R + 0.5) / R
    r = np.hypot(dx, dy)
    th = np.arctan2(dy, dx)
    notch_a = rng.uniform(-math.pi, math.pi)
    d_th = np.abs((th - notch_a + math.pi) % math.tau - math.pi)
    notch = (d_th < 0.10 * (1.0 - r * 0.2)) & (r > 0.03)
    alpha = np.clip((0.985 - r) * R * 0.5 + 0.5, 0, 1) * (~notch)
    rays = np.exp(-((((th * 9 / math.pi) % 1.0) - 0.5) / 0.09) ** 2) * np.clip(r * 2, 0, 1) * 0.10
    base = np.array((64, 128, 78)) / 255.0
    shade = 0.78 + 0.30 * (1 - r) + rays
    rgb = base[None, None, :] * shade[..., None]
    rgb += np.array((0.10, 0.12, 0.10)) * np.exp(-r * r * 6.0)[..., None]  # waxy bloom at the centre
    tile = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), alpha]) * 255).astype(np.uint8), "RGBA")
    cv.alpha_composite(tile, (int(S / 2 - R), int(S / 2 - R)))
    return cv


def lotus_flower_cell(rng):
    """Side view of an open lotus: two tiers of pointed petals, pink fading to white at the
    base, yellow seed-head, on a short stalk; plus a closed bud to one side."""
    S, cv = _cell_canvas()
    dr = ImageDraw.Draw(cv)
    cx, cy = S * 0.5, S * 0.62
    dr.line([(cx, S * 0.99), (cx, cy)], fill=(70, 120, 60, 255), width=int(7 * SS))

    def petal(ox, oy, ang, ln, wd, col):
        pts = []
        for i in range(21):
            t = i / 20.0
            w = wd * math.sin(math.pi * t) ** 0.8 * (1 - 0.25 * t)
            pts.append((-w, -ln * t))
        pts += [(w2 * -1, y) for (w2, y) in reversed(pts)]
        ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang))
        poly = [(ox + x * ca - y * sa, oy + x * sa + y * ca) for x, y in pts]
        dr.polygon(poly, fill=col + (255,))

    for tier, (n, ln, wd) in enumerate(((7, 0.33, 0.085), (7, 0.30, 0.08), (5, 0.24, 0.07))):
        for i in range(n):
            ang = (i / (n - 1) - 0.5) * (150 - 35 * tier) + rng.normal(0, 3)
            k = 1.0 - 0.18 * abs(i / (n - 1) - 0.5)
            col = ((238, 150, 190), (244, 188, 212), (250, 222, 232))[tier]
            petal(cx, cy, ang, S * ln * k, S * wd, col)
            # pale petal base for the pink-to-white gradient
            petal(cx, cy, ang, S * ln * k * 0.45, S * wd * 0.8, (252, 236, 240))
    dr.ellipse([cx - S * 0.035, cy - S * 0.03, cx + S * 0.035, cy + S * 0.012], fill=(238, 200, 60, 255))
    # bud
    bx, by = S * 0.82, S * 0.78
    dr.line([(bx, S * 0.99), (bx, by)], fill=(70, 120, 60, 255), width=int(5 * SS))
    petal(bx, by, -4, S * 0.17, S * 0.055, (236, 140, 178))
    petal(bx, by, 10, S * 0.16, S * 0.05, (244, 170, 200))
    return cv


def kusha_cell(rng):
    """A tuft of stiff, narrow, sharp-pointed blades (kusha / darbha) with a few seed plumes."""
    S, cv = _cell_canvas()
    for i in range(34):
        a = rng.uniform(-38, 38)
        ln = S * rng.uniform(0.62, 0.98)
        tile = leaf_tile(rng, ln, ln * 0.050, S_(0.5, 0.02, 0.16), (118, 150, 58), 3, 0.0, gloss=0.1)
        paste_rot(cv, tile, S * 0.5 + rng.normal(0, 14), S * 0.99, a)
    dr = ImageDraw.Draw(cv)
    for i in range(3):
        x0 = S * (0.45 + 0.05 * i)
        a = rng.uniform(-9, 9)
        top = (x0 + math.sin(math.radians(a)) * S * 0.7, S * 0.99 - S * 0.78)
        dr.line([(x0, S * 0.99), top], fill=(150, 140, 80, 255), width=int(2.5 * SS))
        for j in range(12):
            f = j / 11.0
            px = x0 + (top[0] - x0) * (0.55 + 0.45 * f)
            py = S * 0.99 + (top[1] - S * 0.99) * (0.55 + 0.45 * f)
            for sgn in (-1, 1):
                dr.line([(px, py), (px + sgn * S * 0.025, py - S * 0.03)], fill=(176, 160, 96, 255), width=int(1.6 * SS))
    return cv


# --------------------------------------------------------------------------- species
def S_(broad=0.42, tip=0.3, base_w=0.5, drip=0.0, lobes=0.0):
    return dict(broad=broad, tip=tip, base_w=base_w, drip=drip, lobes=lobes)


SPECIES = {  # leaf_len is in supersampled px relative to a 1024 cell; to_cell refits anyway
    # sala: large oblong-ovate, glossy mid-green, a little wavy, hangs in loose whorls
    "sala": dict(kind="spray", shape=S_(0.46, 0.34, 0.45), color=(66, 118, 44), young=(150, 150, 70), young_frac=0.03,
                 n_twigs=5, spread=50, tw_len=0.60, leaf_len=190, leaf_w=0.46, leaves_per_twig=5, leaf_angle=52,
                 vein_n=9, wavy=0.02, twig_color=(66, 52, 34), droop=1.0),
    # banyan: broad elliptic with a blunt point, leathery dark
    "banyan": dict(kind="spray", shape=S_(0.45, 0.45, 0.5), color=(58, 112, 48), young=(170, 120, 70), young_frac=0.03,
                   n_twigs=5, spread=52, tw_len=0.58, leaf_len=165, leaf_w=0.62, leaves_per_twig=5, leaf_angle=58,
                   vein_n=8, twig_color=(80, 70, 56), droop=0.8),
    # pipal: heart-shaped, long drip tip, pale fresh green, trembling on long petioles
    "pipal": dict(kind="spray", shape=S_(0.30, 0.1, 0.78, drip=0.40, lobes=0.10), color=(104, 160, 56), young=(200, 140, 96),
                  young_frac=0.08, n_twigs=5, spread=56, tw_len=0.56, leaf_len=165, leaf_w=0.78,
                  leaves_per_twig=5, leaf_angle=62, vein_n=8, notch=0.07, twig_color=(120, 110, 90), droop=1.4),
    # mango: long lanceolate, wavy, very dark, with coppery new flush
    "mango": dict(kind="spray", shape=S_(0.45, 0.12, 0.34), color=(40, 86, 42), young=(158, 78, 50), young_frac=0.08,
                  n_twigs=5, spread=54, tw_len=0.58, leaf_len=215, leaf_w=0.25, leaves_per_twig=6, leaf_angle=48,
                  vein_n=14, wavy=0.035, twig_color=(70, 60, 40), droop=2.4),
    # jamun: glossy elliptic, dark, strong midrib
    "jamun": dict(kind="spray", shape=S_(0.5, 0.5, 0.55), color=(44, 100, 58), young=(150, 90, 70), young_frac=0.05,
                  n_twigs=5, spread=48, tw_len=0.58, leaf_len=160, leaf_w=0.50, leaves_per_twig=5, leaf_angle=50,
                  vein_n=16, twig_color=(70, 58, 50), droop=0.8),
    # arjuna: oblong, paler blue-green, held in opposite pairs on drooping shoots
    "arjuna": dict(kind="spray", shape=S_(0.5, 0.6, 0.5), color=(96, 142, 74), young=(176, 150, 80), young_frac=0.05,
                   n_twigs=5, spread=46, tw_len=0.58, leaf_len=150, leaf_w=0.42, leaves_per_twig=6, leaf_angle=40,
                   vein_n=10, twig_color=(120, 104, 84), droop=2.0),
    # ashoka: pinnate dark leaflets with flame-red new growth, plus orange-red flower heads
    "ashoka": dict(kind="ashoka", shape=S_(0.5, 0.3, 0.5), color=(34, 86, 42), young=(176, 82, 42), young_frac=0.18,
                   n_twigs=4, spread=48, tw_len=0.84, leaf_len=122, leaf_w=0.38, pairs=6, leaf_angle=64,
                   twig_color=(70, 56, 38), leaves_per_twig=3, core=4),
    # bamboo: narrow lanceolate leaves in drooping sprays on thin culm twigs
    "bamboo": dict(kind="spray", shape=S_(0.5, 0.05, 0.2), color=(112, 150, 50), young=(150, 170, 70), young_frac=0.1,
                   n_twigs=6, spread=66, tw_len=0.62, leaf_len=235, leaf_w=0.115, leaves_per_twig=8, leaf_angle=36,
                   vein_n=3, twig_color=(120, 130, 60), droop=2.8, core=12),
    # tulsi / holy basil: small serrated-looking ovate leaves, green with a purple cast
    "tulsi": dict(kind="spray", shape=S_(0.4, 0.3, 0.55), color=(70, 112, 60), young=(110, 70, 90), young_frac=0.25,
                  n_twigs=7, spread=60, tw_len=0.62, leaf_len=105, leaf_w=0.62, leaves_per_twig=7, leaf_angle=55,
                  vein_n=6, wavy=0.05, twig_color=(98, 64, 78), droop=0.4, core=14),
}


SPECIAL = {
    "plantain": [plantain_cell] * 4,
    "lotus": [lotus_pad_cell, lotus_pad_cell, lotus_flower_cell, lotus_flower_cell],
    "kusha": [kusha_cell] * 4,
}


def build_special(name, seed):
    atlas = Image.new("RGBA", (CELL * 2, CELL * 2), (0, 0, 0, 0))
    for i, fn in enumerate(SPECIAL[name]):
        cell = sharpen_alpha(to_cell(fn(np.random.default_rng(seed * 31 + i))))
        atlas.paste(cell, ((i % 2) * CELL, (i // 2) * CELL))
    return atlas


def build_species(name, seed):
    if name in SPECIAL:
        return build_special(name, seed)
    cfg = SPECIES[name]
    rng = np.random.default_rng(seed)
    atlas = Image.new("RGBA", (CELL * 2, CELL * 2), (0, 0, 0, 0))
    for i in range(4):
        r2 = np.random.default_rng(seed * 31 + i)
        kind = cfg["kind"]
        if kind == "ashoka":
            cv = flower_head(r2, cfg) if i >= 2 else pinnate_spray(r2, cfg)
        else:
            cv = spray(r2, cfg)
        cell = sharpen_alpha(to_cell(cv))
        atlas.paste(cell, ((i % 2) * CELL, (i // 2) * CELL))
    return atlas


def patch_imports():
    """Godot's default import leaves mipmaps OFF (tools/fix_imports.py only walks the top
    level of assets/textures), and an alpha-cut atlas without mips shimmers at range."""
    for name in sorted(os.listdir(OUT)):
        if not name.endswith(".png.import"):
            continue
        path = os.path.join(OUT, name)
        txt = open(path).read()
        if "mipmaps/generate=false" in txt:
            open(path, "w").write(txt.replace("mipmaps/generate=false", "mipmaps/generate=true"))
            print("mipmaps on:", name)


def main():
    os.makedirs(OUT, exist_ok=True)
    names = sys.argv[1:] or list(SPECIES.keys()) + list(SPECIAL.keys())
    for k, name in enumerate(names):
        img = build_species(name, 1000 + k * 17 + sum(map(ord, name)))
        path = os.path.join(OUT, f"card_{name}.png")
        img.save(path, optimize=True)
        print("wrote", path, os.path.getsize(path) // 1024, "KB")
    patch_imports()


if __name__ == "__main__":
    main()
