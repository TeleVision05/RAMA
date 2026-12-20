"""A vanara's coat: fur grown out of the body itself and painted into its skin texture.

An earlier version laid a separate fur shell over the body. Wherever the shell stopped
(round the face, at the wrists) it left a rim with a shadowed gap under it, and the
character read as a man in a hooded suit. Here the body mesh itself is swollen where
the fur is thick, and the fur colour is painted into the body's own texture through a
soft mask, so coat and bare skin meet without an edge.
"""
import bmesh
import bpy
import numpy as np

import castkit as ck
from castkit import smooth

BARE_BONES = ("hand", "index", "middle", "ring", "pinky", "thumb", "ball", "foot")


def uv_raster(mesh, values, size):
    """Per-vertex values (n, k) painted into UV space: a (size, size, k) image and its coverage."""
    mesh.calc_loop_triangles()
    uv = np.empty(len(mesh.loops) * 2, dtype=np.float32)
    mesh.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2) * size
    out = np.zeros((size, size, values.shape[1]), dtype=np.float32)
    seen = np.zeros((size, size), dtype=bool)
    for tri in mesh.loop_triangles:
        p = uv[list(tri.loops)]
        x0, y0 = np.maximum(np.floor(p.min(axis=0)).astype(int) - 1, 0)
        x1, y1 = np.minimum(np.ceil(p.max(axis=0)).astype(int) + 1, size - 1)
        if x1 < x0 or y1 < y0:
            continue
        det = (p[1, 1] - p[2, 1]) * (p[0, 0] - p[2, 0]) + (p[2, 0] - p[1, 0]) * (p[0, 1] - p[2, 1])
        if abs(det) < 1e-9:
            continue
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        a = ((p[1, 1] - p[2, 1]) * (xs - p[2, 0]) + (p[2, 0] - p[1, 0]) * (ys - p[2, 1])) / det
        b = ((p[2, 1] - p[0, 1]) * (xs - p[2, 0]) + (p[0, 0] - p[2, 0]) * (ys - p[2, 1])) / det
        c = 1.0 - a - b
        inside = (a >= 0) & (b >= 0) & (c >= 0)
        v = values[list(tri.vertices)]
        block = a[..., None] * v[0] + b[..., None] * v[1] + c[..., None] * v[2]
        out[y0:y1 + 1, x0:x1 + 1][inside] = block[inside]
        seen[y0:y1 + 1, x0:x1 + 1] |= inside
    return out, seen


def dilate(image, seen, rounds=10):
    """Bleed painted texels outward so filtering at island edges never samples blank ones."""
    for _ in range(rounds):
        for axis, step in ((0, 1), (0, -1), (1, 1), (1, -1)):
            near = np.roll(seen, step, axis=axis) & ~seen
            image[near] = np.roll(image, step, axis=axis)[near]
            seen = seen | near
    return image


def fur_shade(size, seed=7):
    """Clumpy, fine-grained brightness for fur, with no direction (UV islands point every way)."""
    rng = np.random.default_rng(seed)

    def noise(cells):
        grid = rng.random((cells + 1, cells + 1))
        t = np.linspace(0, cells, size)
        rows = np.array([np.interp(t, np.arange(cells + 1), row) for row in grid])
        return np.array([np.interp(t, np.arange(cells + 1), col) for col in rows.T]).T
    return 0.60 + 0.22 * noise(220) + 0.07 * noise(48) + 0.06 * noise(7) + 0.12 * rng.random((size, size))


def coat_fields(fig):
    """Per vertex: how furred (0 bare .. 1 full coat), whether on the head, and a tone."""
    mesh, h, eye = fig.body.data, fig.h, fig.eye
    depth = fig.head_back - fig.head_front
    centre_z = eye.z - 0.048
    half_x, half_z = eye.x + 0.020, 0.098
    bare = fig.bone_weight(BARE_BONES)
    fields = np.zeros((len(mesh.vertices), 3), dtype=np.float32)
    for v in mesh.vertices:
        co, n = v.co, v.normal
        m = 1.0 - smooth(0.25, 0.85, bare[v.index])
        head = smooth(0.855 * h, 0.875 * h, co.z)
        ring = 9.0
        if head > 0.0:
            ring = ((co.x / half_x) ** 2 + ((co.z - centre_z) / half_z) ** 2) ** 0.5
            face = (1.0 - smooth(0.84, 1.08, ring)) * (1.0 - smooth(fig.head_front + depth * 0.34,
                                                                fig.head_front + depth * 0.46, co.y))
            ear = smooth(fig.head_half - 0.034, fig.head_half - 0.018, abs(co.x))
            m *= 1.0 - max(face, ear) * head
        belly = smooth(-0.2, 0.9, -n.y) * smooth(0.50 * h, 0.60 * h, co.z) * (1.0 - smooth(0.78 * h, 0.85 * h, co.z))
        ruff = (1.0 - smooth(1.05, 1.9, ring)) * head
        fields[v.index] = (m, head, 1.0 + 0.16 * belly + 0.22 * ruff)
    return fields


def swell(fig, fields, lift):
    """Push the furred skin outward: thickest in the ruff round the face and on the crown."""
    h = fig.h
    bm = bmesh.new()
    bm.from_mesh(fig.body.data)
    bm.normal_update()
    for v in bm.verts:
        m, head, tone = fields[v.index]
        co = v.co
        tuft = 0.0035 * abs(np.sin(co.x * 150.0) * np.sin(co.z * 130.0 + co.y * 110.0))
        thick = lift * (1.0 + 1.5 * head + 4.0 * (tone - 1.0) * head) + tuft
        if co.z < 0.50 * h:
            thick *= 0.75
        v.co = co + v.normal * (thick * m)
    bm.to_mesh(fig.body.data)
    bm.free()
    fig.body.data.update()


def fur(fig, colour, face=(0.70, 0.37, 0.30), hands=(0.34, 0.22, 0.18), lift=0.007, size=1024):
    """Grow and paint a coat over everything but the face, the ears, the hands and the feet."""
    fields = coat_fields(fig)
    swell(fig, fields, lift)
    paint, seen = uv_raster(fig.body.data, fields, size)
    paint = dilate(paint, seen)
    source = fig.skin_source.copy()
    source.scale(size, size)
    px = np.empty(size * size * 4, dtype=np.float32)
    source.pixels.foreach_get(px)
    px = px.reshape(size, size, 4)
    bpy.data.images.remove(source)
    skin = px[:, :, :3]
    m, head, tone = paint[:, :, 0:1], paint[:, :, 1:2], paint[:, :, 2:3]
    bare = skin * np.array(hands, dtype=np.float32) * (1.0 - head) + skin * np.array(face, dtype=np.float32) * head
    coat = fur_shade(size)[:, :, None] * tone * np.array(colour, dtype=np.float32)
    px[:, :, :3] = np.clip(coat * m + bare * (1.0 - m), 0.0, 1.0)
    image = bpy.data.images.new("skin_coat", size, size, alpha=True)
    image.pixels.foreach_set(px.ravel())
    image.pack()
    for mat in fig.body.data.materials:
        for node in mat.node_tree.nodes if mat and mat.use_nodes else []:
            if node.type == "TEX_IMAGE" and node.image:
                node.image = image
        bsdf = mat.node_tree.nodes.get("Principled BSDF") if mat and mat.use_nodes else None
        if bsdf:
            bsdf.inputs["Roughness"].default_value = 0.82
    # the tail (and anything else loose) takes its fur from this material
    ck.textured_material("fur", ck.fur_image("fur", colour))
