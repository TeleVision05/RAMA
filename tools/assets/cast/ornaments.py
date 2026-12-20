"""Jewellery and worn gear: necklaces, armlets, bangles, anklets, girdles, a quiver."""
import math

import bpy
from mathutils import Vector

import castkit as ck
from castkit import kit


def necklace(fig, mat, drop=0.05, thick=0.005, name="Hara", pendant=None):
    """A loop round the base of the neck that falls by `drop` (of body height) on the chest."""
    h = fig.h
    z_back = 0.848 * h

    def zfun(ang):
        front = (1 - math.sin(ang)) / 2          # 1 at the front, 0 at the back
        return z_back - drop * h * front ** 1.6
    pts = fig.ring(zfun, thick + 0.002, steps=40)
    loop = kit.catmull_rom(pts[::2] + [pts[0]], per_segment=3)
    cord = kit.sweep(name, loop, lambda t, d: (thick, thick), segs=6, mat=mat, cap=False)
    fig.weights(cord)
    if pendant:
        low = min(pts, key=lambda p: p.z + abs(p.x))
        bpy.ops.mesh.primitive_uv_sphere_add(radius=thick * 3.2, segments=10, ring_count=6,
                                             location=low + Vector((0, -thick * 1.5, -thick * 2.5)))
        gem = bpy.context.active_object
        gem.name = name + "Pendant"
        gem.scale = (1.0, 0.5, 1.25)
        bpy.ops.object.transform_apply(scale=True)
        gem.data.materials.append(pendant)
        gem.data.shade_smooth()
        fig.weights(gem)


def limb_band(fig, mat, bone, t, width=0.012, thick=0.004, name="Band"):
    """A band round one limb, rigid to its bone."""
    pts = fig.limb_ring(bone, t, thick + 0.001)
    if len(pts) < 8:
        return
    band = kit.sweep(f"{name}_{bone}", pts, lambda u, d: (thick, width), segs=6, mat=mat,
                     n0=tuple(fig.bones[bone][1] - fig.bones[bone][0]), cap=False)
    fig.bind(band, bone)


def armlets(fig, mat, width=0.014):
    """Keyura: bands on the upper arms."""
    for side in ("l", "r"):
        limb_band(fig, mat, f"upperarm_{side}", 0.42, width=width, name="Keyura")


def bangles(fig, mat, count=1):
    """Valaya: bangles at the wrists."""
    for side in ("l", "r"):
        for k in range(count):
            limb_band(fig, mat, f"lowerarm_{side}", 0.90 - 0.06 * k, width=0.006, thick=0.0045, name=f"Valaya{k}")


def anklets(fig, mat):
    """Nupura: anklets."""
    for side in ("l", "r"):
        limb_band(fig, mat, f"calf_{side}", 0.90, width=0.007, thick=0.005, name="Nupura")


def girdle(fig, mat, clasp=None):
    """Mekhala: a jewelled girdle worn low on the hips over the lower cloth."""
    pts = fig.ring(0.535 * fig.h, 0.034)
    cord = kit.sweep("Mekhala", pts, lambda t, d: (0.007, 0.012), segs=6, mat=mat, n0=(1, 0, 0), cap=False)
    fig.weights(cord)
    if clasp:
        front = min(pts, key=lambda p: p.y)
        boss = kit.lathe("MekhalaClasp", [(0.0, 0.0), (0.022, 0.003), (0.016, 0.010), (0.0, 0.014)], segs=10,
                         mat=clasp, sharp_angle=40)
        boss.rotation_euler = (math.pi / 2, 0.0, 0.0)
        ck.place(boss, front + Vector((0.0, -0.004, 0.0)))
        fig.weights(boss)


def quiver(fig, wood, cane, feather, shaft, arrows=6):
    """Tunira: a cane quiver slung across the back, rigid to the upper spine."""
    back = fig.out((-0.03, fig.yc + 1.0, 0.70 * fig.h), (0, -1, 0))
    profile = [(0.0, 0.0), (0.040, 0.0), (0.046, 0.02), (0.050, 0.46), (0.056, 0.50), (0.052, 0.52), (0.044, 0.52),
               (0.042, 0.06), (0.0, 0.05)]
    body = kit.lathe("Tunira", profile, segs=14, mat=cane, sharp_angle=40)
    parts = [body]
    for z in (0.05, 0.27, 0.48):
        parts.append(kit.lathe(f"TuniraBand{z}", [(0.049, z), (0.054, z + 0.004), (0.054, z + 0.022), (0.049, z + 0.026)],
                               segs=14, mat=wood, sharp_angle=40))
    for k in range(arrows):
        ang = 2 * math.pi * k / arrows
        x, y = 0.022 * math.cos(ang), 0.022 * math.sin(ang)
        rod = kit.sweep(f"QShaft{k}", [Vector((x, y, 0.30)), Vector((x * 1.3, y * 1.3, 0.70))],
                        lambda t, d: (0.004, 0.004), segs=5, mat=shaft)
        vane = kit.box(f"QVane{k}", (0.002, 0.030, 0.085), (x * 1.28, y * 1.28, 0.645), feather)
        vane.rotation_euler = (0.0, 0.0, ang + math.pi / 2)
        parts += [rod, vane]
    quiver_obj = kit.join(parts, "Tunira")
    quiver_obj.rotation_euler = (math.radians(-7), math.radians(-23), 0.0)
    ck.place(quiver_obj, (0.10, back.y + 0.060, 0.50 * fig.h))
    fig.bind(quiver_obj, "spine_03")
