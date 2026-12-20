"""Barrel-vaulted roofs and their horseshoe gables, shared by the long house and the gatehouse.

The vault runs along X; `Vault` carries its cross-section so one description serves a
2.8 m house roof and a 7 m gatehouse roof alike.
"""
import math

import propkit as P
from propkit import M


class Vault:
    def __init__(self, a_half=2.8, b_rise=1.9, z_c=1.7):
        self.a, self.b, self.zc = a_half, b_rise, z_c

    def pt(self, phi, off=0.0, sgn=1):
        return sgn * (self.a + off) * math.sin(phi), self.zc + (self.b + off) * math.cos(phi)

    @property
    def top(self):
        return self.zc + self.b


def thatch(v, length, base, seed, n_courses=6, step=0.30, over=0.65, liner_step=12, cx=0.0):
    """Courses of ragged thatch up both flanks, a liner beneath and a tied ridge roll."""
    xs = [cx - length / 2 - over + i * step for i in range(int((length + 2 * over) / step) + 2)]
    phi0, phi1 = math.radians(72), 0.0
    for sgn in (-1, 1):
        for k in range(n_courses):
            pa = phi0 + (phi1 - phi0) * k / n_courses
            pb = max(phi0 + (phi1 - phi0) * (k + 1.4) / n_courses, 0.0)
            y0, z0 = v.pt(pa, 0.09, sgn)
            y1, z1 = v.pt(pa, 0.02, sgn)
            y2, z2 = v.pt(pb, 0.0, sgn)
            y3, z3 = v.pt(pb, -0.30, sgn)
            y4, z4 = v.pt(pa, -0.30, sgn)
            loop = [(y0, z0 - 0.12, 1.0), (y1, z1 + 0.02, 0.3), (y2, z2, 0.1), (y3, z3, 0.0), (y4, z4 - 0.1, 0.0)]
            if sgn < 0:
                loop = loop[::-1]
            shade = 0.80 + 0.34 * ((k * 5 + seed) % 4) / 3.0
            P.sweep_x(f"vault_{sgn}_{k}", loop, xs, M(base, shade), "soft", seed=seed * 17 + k + sgn * 3, jit=0.07, zjit=0.10)
    angs = [math.radians(a) for a in range(74, -75, -liner_step)]
    outer = [v.pt(a, -0.04) for a in angs]
    inner = [v.pt(a, -0.33) for a in reversed(angs)]
    P.sweep_x("vault_liner", outer + inner, xs, M("thatch_dark", 0.8), "soft", seed=1)
    rz = v.top + 0.05
    ridge = [(cx + x, 0.0, rz) for x in (-length / 2 - 0.7, -length / 2 - 0.3, 0, length / 2 + 0.3, length / 2 + 0.7)]
    P.tube("ridge_roll", [P.V(*p) for p in ridge], 0.20, M(base, 0.8), "soft", segs=8, taper=lambda t: 0.6 + 0.4 * math.sin(math.pi * t))
    for i in range(max(2, int(length))):
        x = cx - length / 2 + 0.5 + i * (length - 1.0) / max(1, int(length) - 1)
        P.torus("ridge_band", (x, 0, rz), 0.2, 0.018, M("rope"), "soft", segs=10, msegs=4, rot=(0, math.pi / 2, 0))


def gable(v, x, sgn_x, window=True, horns=True, fill_to=2.2, half_floor=1.75):
    """Bamboo-mat tympanum, curved ribs radiating from a hub and a horseshoe window."""
    outline = [v.pt(math.radians(a), -0.30) for a in range(70, -71, -10)]
    poly = [(-half_floor, fill_to), (half_floor, fill_to)] + list(reversed(outline))
    P.prism("gable_mat", poly, 0.07, M("bamboo", 0.85), "soft", origin=(x, 0, 0), ex=(0, 1, 0), ey=(0, 0, 1), ez=(1, 0, 0), z0=-0.035)
    hub_z = fill_to + 0.25 * (v.top - fill_to) / 1.9 * 1.0
    hub = (x + sgn_x * 0.05, 0.0, hub_z)
    for i in range(11):
        phi = math.radians(-78 + 15.6 * i)
        yy, zz = v.pt(phi, -0.2)
        P.rod("rib", hub, (x + sgn_x * 0.05, yy, zz), 0.03, M("bamboo_old"), "soft", segs=5)
        P.rod("rib_out", (x + sgn_x * 0.05, yy * 0.97, zz - 0.05), (x + sgn_x * 0.45, yy * 1.02, zz + 0.02), 0.032, M("bamboo_old"), "soft", segs=5)
    if window:
        s = v.b / 1.9
        wz = fill_to + (v.top - fill_to) * 0.55
        hs = [(0.6 * s * math.sin(t), wz + 0.55 * s * math.cos(t) * (1.0 if math.cos(t) > 0 else 0.35)) for t in [math.radians(a) for a in range(-150, 151, 15)]]
        P.prism("window_dark", hs, 0.05, M("dark"), "soft", origin=(x + sgn_x * 0.06, 0, 0), ex=(0, 1, 0), ey=(0, 0, 1), ez=(1, 0, 0))
        rim = [(x + sgn_x * 0.10, y, z) for y, z in hs] + [(x + sgn_x * 0.10, *hs[0])]
        P.tube("window_rim", [P.V(*p) for p in rim], 0.035, M("teak"), "soft", segs=6, cap=False)
    fr = [(x + sgn_x * 0.08, *v.pt(math.radians(a), -0.28)) for a in range(72, -73, -6)]
    P.tube("vault_frame", [P.V(*p) for p in fr], 0.05, M("teak", 0.9), "soft", segs=6)
    if horns:  # the crossed finial horns Bharhut shows at the ridge end
        base = (x + sgn_x * 0.62, 0, v.top + 0.10)
        for sy in (-1, 1):
            P.rod("horn", base, (base[0] + sgn_x * 0.18, sy * 0.38, base[2] + 0.85), 0.03, M("bamboo"), "soft", segs=5)
            P.sphere("horn_knob", (base[0] + sgn_x * 0.18, sy * 0.38, base[2] + 0.88), (0.05,) * 3, M("brass"), segs=6, rings=4)
