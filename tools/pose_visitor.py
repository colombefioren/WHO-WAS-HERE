"""Blender --background --python tools/pose_visitor.py -- Female_Adult_14/ output.glb"""

from pathlib import Path
import sys
import math
import bpy
from mathutils import Matrix, Vector

folder, output = map(Path, sys.argv[sys.argv.index("--") + 1 :])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(folder / "Export" / "Female_Adult_14.fbx"))
for image in bpy.data.images:
    path = folder / "Textures" / Path(image.filepath.replace("\\", "/")).name
    if path.is_file():
        image.filepath = str(path)
        image.reload()
        image.scale(1024, 1024)
        image.pack()
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
mesh = next(o for o in bpy.data.objects if o.type == "MESH")
for side, sign in [("L", 1), ("R", -1)]:
    for parent, child, vector in [
        ("Thigh", "Calf", (0.97, 0.15 * sign, -0.17)),
        ("Calf", "Foot", (-0.14, 0.06 * sign, -0.98)),
        ("UpperArm", "Forearm", (0.26, 0.19 * sign, -0.95)),
        ("Forearm", "Hand", (0.82, -0.39 * sign, 0.26)),
    ]:
        bpy.context.view_layer.update()
        p = arm.pose.bones[f"Bip01 {side} {parent}"]
        c = arm.pose.bones[f"Bip01 {side} {child}"]
        q = (
            (c.head - p.head)
            .normalized()
            .rotation_difference(Vector(vector).normalized())
        )
        h = p.head.copy()
        p.matrix = (
            Matrix.Translation(h)
            @ q.to_matrix().to_4x4()
            @ Matrix.Translation(-h)
            @ p.matrix
        )
for p in arm.pose.bones:
    if "Finger" in p.name:
        p.rotation_mode = "XYZ"
        p.rotation_euler.z += math.radians(12)
bpy.context.view_layer.update()
bpy.ops.object.select_all(action="DESELECT")
mesh.select_set(True)
bpy.context.view_layer.objects.active = mesh
bpy.ops.object.convert(target="MESH")
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
for o in list(bpy.data.objects):
    if o != mesh:
        bpy.data.objects.remove(o)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
floor = min(v.co.z for v in mesh.data.vertices)
mesh.data.transform(Matrix.Translation((0, 0, -floor)))
for poly in mesh.data.polygons:
    poly.use_smooth = True
mesh.name = "Visitor"
bpy.ops.export_scene.gltf(
    filepath=str(output),
    export_format="GLB",
    export_yup=True,
    export_animations=False,
    export_skins=False,
    export_image_format="JPEG",
    export_jpeg_quality=89,
)
