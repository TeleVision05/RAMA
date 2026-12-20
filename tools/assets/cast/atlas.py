"""Two draw calls per character: one atlas for the body, one palette for everything worn.

As built, a character had a material for the skin, the eyes, the brows, the lashes, the
teeth, the tongue and one for every colour of cloth and metal: twelve surfaces, each a
draw call in the colour pass and again in every shadow cascade. A village of twenty was
several hundred draws of people alone. Here the face textures are packed into a strip
above the skin texture, and every flat costume colour becomes a cell of one small palette
(with its metalness and roughness in a matching texture), so the body is one surface and
the costume is another.
"""
import bmesh
import bpy
import numpy as np

STRIP = 0.125                                   # top band of the body atlas, for the face parts
CELLS = {"eyes": (0.0, 0.125), "brows": (0.125, 0.25), "lashes": (0.375, 0.25)}   # u start, width
INSET = 4                                       # texels kept clear inside each cell
DROPPED = ("teeth", "tongue")                   # inside a mouth that never opens
GRID, CELL = 8, 32                              # the costume palette: 64 colours, 32 px each


def role_of(name):
    """What a body part is, from the name MPFB gave it (None for copies such as extra heads)."""
    low = name.lower()
    if "head" in low:
        return None
    for key, role in (("low-poly", "eyes"), ("eyebrow", "brows"), ("eyelash", "lashes"),
                      ("teeth", "drop"), ("tongue", "drop")):
        if key in low:
            return role
    return "skin" if name == "Body" else None


def _bsdf(mat):
    return mat.node_tree.nodes.get("Principled BSDF") if mat and mat.use_nodes else None


def _image_of(mat):
    bsdf = _bsdf(mat)
    if bsdf and bsdf.inputs["Base Color"].links:
        node = bsdf.inputs["Base Color"].links[0].from_node
        if node.type == "TEX_IMAGE" and node.image:
            return node.image
    for node in mat.node_tree.nodes if mat and mat.use_nodes else []:
        if node.type == "TEX_IMAGE" and node.image:
            return node.image
    return None


def _pixels(image, w, h):
    copy = image.copy()
    copy.scale(w, h)
    px = np.empty(w * h * 4, dtype=np.float32)
    copy.pixels.foreach_get(px)
    bpy.data.images.remove(copy)
    return px.reshape(h, w, 4)


def _single_uv(obj):
    """Exactly one UV layer, called UVMap, so joined meshes share it."""
    uvs = obj.data.uv_layers
    if not uvs:
        uvs.new(name="UVMap")
    keep = uvs.active or uvs[0]
    for layer in [u for u in uvs if u != keep]:
        uvs.remove(layer)
    uvs[0].name = "UVMap"


def _rects(size):
    """Role -> (u0, v0, du, dv) in atlas UV space, and the matching pixel boxes."""
    band = int(round(size * (1.0 - STRIP)))
    uv = {"skin": (0.0, 0.0, 1.0, band / size)}
    px = {"skin": (0, 0, size, band)}
    for role, (start, width) in CELLS.items():
        x0, w = int(start * size) + INSET, int(width * size) - 2 * INSET
        y0, h = band + INSET, size - band - 2 * INSET
        uv[role] = (x0 / size, y0 / size, w / size, h / size)
        px[role] = (x0, y0, w, h)
    return uv, px


def _atlas_material(name, image, roughness):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = False
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    bsdf = nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = roughness
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = image
    links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    # Round(alpha) is the pattern the glTF exporter writes as alphaMode MASK: brows and
    # lashes are cut out, not blended, so the body stays in the opaque pass and casts shadows.
    clip = nodes.new("ShaderNodeMath")
    clip.operation = "ROUND"
    links.new(tex.outputs["Alpha"], clip.inputs[0])
    links.new(clip.outputs[0], bsdf.inputs["Alpha"])
    if hasattr(mat, "blend_method"):
        mat.blend_method = "CLIP"
    return mat


def body_atlas(parts, size=1024):
    """Pack skin, eyes, brows and lashes into one texture and give the body one material."""
    roles = {}
    for obj in parts:
        role = role_of(obj.name)
        for mat in obj.data.materials if role else []:
            roles.setdefault(mat, role)
    uv_rect, px_rect = _rects(size)
    canvas = np.zeros((size, size, 4), dtype=np.float32)
    roughness = 0.6
    for mat, role in roles.items():
        image = _image_of(mat)
        if role == "drop" or image is None:
            continue
        x0, y0, w, h = px_rect[role]
        block = _pixels(image, w, h)
        if role in ("skin", "eyes"):
            block[:, :, 3] = 1.0
        canvas[y0:y0 + h, x0:x0 + w] = block
        if role == "skin" and _bsdf(mat):
            roughness = _bsdf(mat).inputs["Roughness"].default_value
    image = bpy.data.images.new("body_atlas", size, size, alpha=True)
    image.pixels.foreach_set(canvas.ravel())
    image.pack()
    atlas = _atlas_material("body", image, roughness)
    for obj in parts:
        _remap_body(obj, roles, uv_rect, atlas)


def _remap_body(obj, roles, uv_rect, atlas):
    _single_uv(obj)
    mats = list(obj.data.materials)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    layer = bm.loops.layers.uv.active
    doomed = []
    for face in bm.faces:
        mat = mats[face.material_index] if face.material_index < len(mats) else None
        role = roles.get(mat, "skin")
        if role == "drop":
            doomed.append(face)
            continue
        u0, v0, du, dv = uv_rect[role]
        for loop in face.loops:
            u, v = loop[layer].uv
            loop[layer].uv = (u0 + min(max(u, 0.0), 1.0) * du, v0 + min(max(v, 0.0), 1.0) * dv)
        face.material_index = 0
    bmesh.ops.delete(bm, geom=doomed, context="FACES")
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.materials.clear()
    obj.data.materials.append(atlas)


def _srgb(c):
    c = np.clip(np.asarray(c, dtype=np.float32), 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)


def _swatch(mat):
    """(sRGB colour, metallic, roughness) of a material, averaging its texture if it has one."""
    bsdf = _bsdf(mat)
    if bsdf is None:
        return np.array((0.5, 0.5, 0.5), dtype=np.float32), 0.0, 0.8
    image = _image_of(mat) if bsdf.inputs["Base Color"].links else None
    if image is not None:
        colour = _pixels(image, 32, 32)[:, :, :3].reshape(-1, 3).mean(axis=0)
    else:
        colour = _srgb(tuple(bsdf.inputs["Base Color"].default_value)[:3])
    return colour, bsdf.inputs["Metallic"].default_value, bsdf.inputs["Roughness"].default_value


def _palette_material(swatches):
    size = GRID * CELL
    base = np.ones((size, size, 4), dtype=np.float32)
    orm = np.ones((size, size, 4), dtype=np.float32)
    for i, (colour, metallic, roughness) in enumerate(swatches):
        y, x = divmod(i, GRID)
        base[y * CELL:(y + 1) * CELL, x * CELL:(x + 1) * CELL, :3] = colour
        orm[y * CELL:(y + 1) * CELL, x * CELL:(x + 1) * CELL, 1] = roughness
        orm[y * CELL:(y + 1) * CELL, x * CELL:(x + 1) * CELL, 2] = metallic
    images = []
    for name, px, space in (("costume_palette", base, "sRGB"), ("costume_orm", orm, "Non-Color")):
        image = bpy.data.images.new(name, size, size, alpha=True)
        image.colorspace_settings.name = space
        image.pixels.foreach_set(px.ravel())
        image.pack()
        images.append(image)
    mat = bpy.data.materials.new("costume")
    mat.use_nodes = True
    mat.use_backface_culling = False
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    bsdf = nodes["Principled BSDF"]
    colour = nodes.new("ShaderNodeTexImage")
    colour.image = images[0]
    links.new(colour.outputs["Color"], bsdf.inputs["Base Color"])
    data = nodes.new("ShaderNodeTexImage")
    data.image = images[1]
    split = nodes.new("ShaderNodeSeparateColor")
    links.new(data.outputs["Color"], split.inputs["Color"])
    links.new(split.outputs["Green"], bsdf.inputs["Roughness"])
    links.new(split.outputs["Blue"], bsdf.inputs["Metallic"])
    return mat


def costume_palette(objs):
    """Give everything worn one material: each flat colour becomes a cell of a palette texture."""
    order = []
    for obj in objs:
        for mat in obj.data.materials:
            if mat not in order:
                order.append(mat)
    if not order:
        return
    if len(order) > GRID * GRID:
        raise ValueError(f"{len(order)} costume materials do not fit a {GRID}x{GRID} palette")
    palette = _palette_material([_swatch(mat) for mat in order])
    for obj in objs:
        _single_uv(obj)
        mats = list(obj.data.materials)
        layer = obj.data.uv_layers[0].data
        for poly in obj.data.polygons:
            mat = mats[poly.material_index] if poly.material_index < len(mats) else order[0]
            y, x = divmod(order.index(mat), GRID)
            centre = ((x + 0.5) / GRID, (y + 0.5) / GRID)
            for li in poly.loop_indices:
                layer[li].uv = centre
            poly.material_index = 0
        obj.data.materials.clear()
        obj.data.materials.append(palette)
