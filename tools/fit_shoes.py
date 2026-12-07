"""Transplant worn lace-up shoes from a Rocketbox avatar onto Paloma.

Run with Blender 4.2 or later:
    blender -b --python tools/fit_shoes.py -- <rocketbox_root> assets/models/ward_shoes.glb

Rocketbox's adult female avatars share one skeleton, so Medical_Female_02's shoes already
sit on Paloma's feet in rest pose. The shoe faces are cut out by their texture islands,
split into a left and a right shoe, given their own cropped texture with scuffs and dust,
and exported as two static meshes in Paloma's model space. scripts/player/paloma_model.gd
hangs each one from its foot bone and removes the old flat slippers.
"""

import pathlib
import sys

import bmesh
import bpy
import numpy as np

ARGS = sys.argv[sys.argv.index("--") + 1 :]
ROCKETBOX = pathlib.Path(ARGS[0])
OUT = pathlib.Path(ARGS[1])
AVATAR = "Medical_Female_02"
# Shoe islands of the Rocketbox adult female atlas, in Blender UV space (v up).
ISLANDS = [(0.165, 0.335), (0.665, 0.835)]
V_RANGE = (0.715, 0.89)
RNG = np.random.default_rng(57)


def image_array(image: bpy.types.Image) -> np.ndarray:
    w, h = image.size
    px = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(px)
    return px.reshape(h, w, 4)


def new_image(name: str, data: np.ndarray, colour: bool) -> bpy.types.Image:
    h, w = data.shape[:2]
    image = bpy.data.images.new(name, w, h, alpha=False)
    if not colour:
        image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(np.ascontiguousarray(data, np.float32).ravel())
    image.file_format = "JPEG"
    image.pack()
    return image


def noise(h: int, w: int, cells: int) -> np.ndarray:
    total = np.zeros((h, w))
    amp = 1.0
    for o in range(5):
        n = cells * 2**o
        grid = RNG.random((n + 1, n + 1))
        ys = np.linspace(0, n, h)
        xs = np.linspace(0, n, w)
        y0, x0 = np.floor(ys).astype(int).clip(0, n - 1), np.floor(xs).astype(int).clip(0, n - 1)
        fy, fx = (ys - y0)[:, None], (xs - x0)[None, :]
        a, b = grid[y0][:, x0], grid[y0][:, x0 + 1]
        c, d = grid[y0 + 1][:, x0], grid[y0 + 1][:, x0 + 1]
        total += amp * (a * (1 - fx) * (1 - fy) + b * fx * (1 - fy) + c * (1 - fx) * fy + d * fx * fy)
        amp *= 0.5
    return (total - total.min()) / (total.max() - total.min())


def main() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    folder = ROCKETBOX / "Assets/Avatars/Professions" / AVATAR
    bpy.ops.import_scene.fbx(filepath=str(folder / "Export" / f"{AVATAR}.fbx"))
    for image in bpy.data.images:
        source = folder / "Textures" / pathlib.Path(image.filepath.replace("\\", "/")).name
        if source.exists():
            image.filepath = str(source)
            image.reload()
    body = next(o for o in bpy.data.objects if o.type == "MESH")
    material = body.data.materials[0]
    nodes = material.node_tree.nodes
    albedo = next(n.image for n in nodes if n.type == "TEX_IMAGE" and "normal" not in n.image.name.lower())
    normal = next((n.image for n in nodes if n.type == "TEX_IMAGE" and "normal" in n.image.name.lower()), None)

    # Cut the shoes out of the body by their texture islands.
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.mode_set(mode="EDIT")
    bm = bmesh.from_edit_mesh(body.data)
    uv = bm.loops.layers.uv.active
    world = body.matrix_world
    for face in bm.faces:
        inside = all(
            any(lo <= l[uv].uv.x <= hi for lo, hi in ISLANDS) and V_RANGE[0] <= l[uv].uv.y <= V_RANGE[1] for l in face.loops
        )
        face.select = inside and all((world @ v.co).z < 0.2 for v in face.verts)
    bmesh.update_edit_mesh(body.data)
    bpy.ops.mesh.separate(type="SELECTED")
    bpy.ops.object.mode_set(mode="OBJECT")
    shoes = next(o for o in bpy.data.objects if o.type == "MESH" and o is not body)
    bpy.ops.object.select_all(action="DESELECT")
    shoes.select_set(True)
    bpy.context.view_layer.objects.active = shoes
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for o in list(bpy.data.objects):
        if o is not shoes:
            bpy.data.objects.remove(o)

    # One small atlas: the two islands side by side, scuffed and dusty.
    src = image_array(albedo)
    nrm = image_array(normal) if normal else None
    h, w = src.shape[:2]
    pad = 6
    crops, norms, boxes = [], [], []
    v0, v1 = int(V_RANGE[0] * h) - pad, int(V_RANGE[1] * h) + pad
    for lo, hi in ISLANDS:
        u0, u1 = int(lo * w) - pad, int(hi * w) + pad
        boxes.append((u0, u1))
        crops.append(src[v0:v1, u0:u1].copy())
        if nrm is not None:
            n = nrm[v0:v1, u0:u1].copy()
            n[..., 1] = 1.0 - n[..., 1]  # Rocketbox normals are DirectX; glTF expects OpenGL.
            norms.append(n)
    atlas = np.concatenate(crops, axis=1)
    ah, aw = atlas.shape[:2]
    dust = noise(ah, aw, 6)
    scuff = noise(ah, aw, 40)
    worn = np.clip((dust - 0.45) * 2.2, 0, 1) * 0.55 + np.clip((scuff - 0.7) * 4, 0, 1) * 0.35
    grey = np.array([0.36, 0.33, 0.29, 1.0])
    atlas = atlas * (1 - worn[..., None]) + grey * worn[..., None] * (0.6 + 0.4 * scuff[..., None])
    atlas[..., 3] = 1.0
    shoe_albedo = new_image("ward_shoe", atlas, True)
    shoe_normal = new_image("ward_shoe_normal", np.concatenate(norms, axis=1), False) if norms else None

    uv_layer = shoes.data.uv_layers.active.data
    offset = 0
    offsets = []
    for u0, u1 in boxes:
        offsets.append(offset)
        offset += u1 - u0
    for loop in uv_layer:
        u, v = loop.uv
        k = 0 if u < 0.5 else 1
        loop.uv = ((offsets[k] + u * w - boxes[k][0]) / aw, (v * h - v0) / ah)

    shoe_mat = bpy.data.materials.new("ward_shoe")
    shoe_mat.use_nodes = True
    tree = shoe_mat.node_tree
    bsdf = tree.nodes["Principled BSDF"]
    tex = tree.nodes.new("ShaderNodeTexImage")
    tex.image = shoe_albedo
    tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.58
    if shoe_normal:
        ntex = tree.nodes.new("ShaderNodeTexImage")
        ntex.image = shoe_normal
        nmap = tree.nodes.new("ShaderNodeNormalMap")
        tree.links.new(ntex.outputs["Color"], nmap.inputs["Color"])
        tree.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    shoes.data.materials.clear()
    shoes.data.materials.append(shoe_mat)
    for poly in shoes.data.polygons:
        poly.use_smooth = True

    # Left and right become separate meshes so each can follow its own foot bone.
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.separate(type="LOOSE")
    bpy.ops.object.mode_set(mode="OBJECT")
    parts = [o for o in bpy.data.objects if o.type == "MESH"]
    for side, sign in (("L", 1), ("R", -1)):
        pieces = [o for o in parts if sign * sum(v.co.x for v in o.data.vertices) > 0]
        bpy.ops.object.select_all(action="DESELECT")
        for o in pieces:
            o.select_set(True)
        bpy.context.view_layer.objects.active = pieces[0]
        if len(pieces) > 1:
            bpy.ops.object.join()
        bpy.context.view_layer.objects.active.name = f"shoe_{side}"
        print("SHOE", side, len(pieces), "pieces")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(OUT),
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_image_format="JPEG",
        export_jpeg_quality=90,
        export_animations=False,
        export_skins=False,
    )
    print("EXPORTED", OUT, atlas.shape)


main()
