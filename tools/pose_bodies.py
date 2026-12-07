"""Pose Microsoft Rocketbox staff avatars as casualties and export static glTF meshes.

Run with Blender 4.2 or later:
    blender -b --python tools/pose_bodies.py -- <rocketbox_root> <output_dir> [preview_dir]

<rocketbox_root> is a checkout (or partial download) of github.com/microsoft/Microsoft-Rocketbox.
Each pose aims limbs in the avatar's standing frame (+X forward, +Y left, +Z up), then the
armature is applied, the figure is laid on the floor and the result is exported as one GLB
with 1K textures. Optional shrouds are simulated as cloth over the posed body.
"""

import math
import pathlib
import sys

import bpy
from mathutils import Matrix, Vector

ARGS = sys.argv[sys.argv.index("--") + 1 :]
ROCKETBOX = pathlib.Path(ARGS[0])
OUT = pathlib.Path(ARGS[1])
PREVIEW = pathlib.Path(ARGS[2]) if len(ARGS) > 2 else None

CHILD = {
    "Bip01 Spine": "Bip01 Spine1",
    "Bip01 Spine1": "Bip01 Spine2",
    "Bip01 Spine2": "Bip01 Neck",
    "Bip01 Neck": "Bip01 Head",
    "Bip01 L UpperArm": "Bip01 L Forearm",
    "Bip01 L Forearm": "Bip01 L Hand",
    "Bip01 R UpperArm": "Bip01 R Forearm",
    "Bip01 R Forearm": "Bip01 R Hand",
    "Bip01 L Thigh": "Bip01 L Calf",
    "Bip01 L Calf": "Bip01 L Foot",
    "Bip01 R Thigh": "Bip01 R Calf",
    "Bip01 R Calf": "Bip01 R Foot",
    "Bip01 L Foot": "Bip01 L Toe0",
    "Bip01 R Foot": "Bip01 R Toe0",
}
ORDER = list(CHILD)

# The imported mesh faces -Y with its left side on +X once the armature is applied.
# Directions in the standing frame. Turns are (bone, axis, degrees) applied afterwards.
POSES = {
    # Fell forward reaching for something, cheek on the floor.
    "prone": {
        "aim": {
            "Bip01 R UpperArm": (0.08, -0.35, 0.93),
            "Bip01 R Forearm": (0.1, -0.05, 0.99),
            "Bip01 L UpperArm": (0.06, 0.97, 0.12),
            "Bip01 L Forearm": (0.12, 0.45, -0.88),
            "Bip01 L Thigh": (0.02, 0.42, -0.9),
            "Bip01 L Calf": (0.03, 0.22, -0.97),
            "Bip01 R Thigh": (0.0, -0.12, -0.99),
            "Bip01 R Calf": (0.0, -0.1, -0.99),
            "Bip01 L Foot": (-0.25, 0.1, -0.96),
            "Bip01 R Foot": (-0.3, -0.15, -0.94),
        },
        "turn": [("Bip01 Head", (0, 0, 1), 72), ("Bip01 Neck", (0, 0, 1), 12), ("Bip01 Neck", (0, 1, 0), 14)],
        "lay": (1, 0, 0, 90),
    },
    # On the back, one arm thrown out, head fallen to the side.
    "supine": {
        "aim": {
            "Bip01 L UpperArm": (-0.05, 0.98, 0.18),
            "Bip01 L Forearm": (0.0, 0.92, 0.38),
            "Bip01 R UpperArm": (0.12, -0.35, -0.93),
            "Bip01 R Forearm": (0.55, 0.25, -0.8),
            "Bip01 L Thigh": (0.03, 0.18, -0.98),
            "Bip01 L Calf": (0.0, 0.2, -0.98),
            "Bip01 R Thigh": (0.45, -0.18, -0.87),
            "Bip01 R Calf": (-0.32, -0.25, -0.91),
            "Bip01 L Foot": (0.55, 0.55, -0.62),
            "Bip01 R Foot": (0.6, -0.5, -0.62),
        },
        "turn": [("Bip01 Head", (0, 0, 1), -62)],
        "lay": (1, 0, 0, -90),
    },
    # Sat down against a wall and never got up.
    "seated": {
        "aim": {
            "Bip01 Spine": (-0.12, -0.08, 0.99),
            "Bip01 Spine1": (0.05, -0.15, 0.99),
            "Bip01 Spine2": (0.22, -0.2, 0.95),
            "Bip01 Neck": (0.55, -0.3, 0.78),
            "Bip01 L UpperArm": (0.1, 0.32, -0.94),
            "Bip01 L Forearm": (0.55, 0.3, -0.78),
            "Bip01 R UpperArm": (0.05, -0.38, -0.92),
            "Bip01 R Forearm": (0.5, -0.12, -0.86),
            "Bip01 L Thigh": (0.93, 0.2, 0.3),
            "Bip01 L Calf": (0.9, 0.1, -0.42),
            "Bip01 R Thigh": (0.98, -0.12, 0.05),
            "Bip01 R Calf": (0.98, -0.18, -0.06),
            "Bip01 L Foot": (0.45, 0.35, 0.82),
            "Bip01 R Foot": (0.3, -0.45, 0.84),
        },
        "turn": [("Bip01 Head", (0, 1, 0), 32), ("Bip01 Head", (1, 0, 0), -22)],
        "lay": None,
    },
}

BODIES = [
    ("Medical_Male_03", "m153", "prone", "casualty_prone", False),
    ("Medical_Female_02", "f153", "seated", "casualty_seated", False),
    ("Medical_Male_01", "m152", "supine", "casualty_supine", False),
    ("Medical_Male_01", "m152", "supine", "casualty_shrouded", True),
]


def name_of(avatar: str, pose: str) -> str:
    return f"{avatar}:{pose}"


def reset() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def textures(folder: pathlib.Path) -> None:
    """Relink the FBX's broken texture paths and resize to 1K with OpenGL normals."""
    for image in bpy.data.images:
        name = pathlib.Path(image.filepath.replace("\\", "/")).name
        source = folder / name
        if not source.exists():
            continue
        image.filepath = str(source)
        image.reload()
        if image.size[0] > 1024:
            image.scale(1024, 1024)
        if "normal" in name:
            pixels = list(image.pixels)
            for i in range(1, len(pixels), 4):
                pixels[i] = 1.0 - pixels[i]
            image.pixels = pixels
            image.colorspace_settings.name = "Non-Color"
        image.file_format = "JPEG"
        image.pack()


def aim(arm, pose_bone, direction) -> None:
    bpy.context.view_layer.update()
    child = arm.pose.bones[CHILD[pose_bone.name]]
    head = pose_bone.head.copy()
    current = (child.head - head).normalized()
    turn = current.rotation_difference(Vector(direction).normalized()).to_matrix().to_4x4()
    pose_bone.matrix = Matrix.Translation(head) @ turn @ Matrix.Translation(-head) @ pose_bone.matrix


def turn(arm, pose_bone, axis, degrees) -> None:
    bpy.context.view_layer.update()
    head = pose_bone.head.copy()
    spin = Matrix.Rotation(math.radians(degrees), 4, Vector(axis))
    pose_bone.matrix = Matrix.Translation(head) @ spin @ Matrix.Translation(-head) @ pose_bone.matrix


def build(avatar: str, code: str, pose: str, shroud: bool):
    reset()
    folder = ROCKETBOX / "Assets/Avatars/Professions" / avatar
    bpy.ops.import_scene.fbx(filepath=str(folder / "Export" / f"{avatar}.fbx"))
    textures(folder / "Textures")
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    mesh = next(o for o in bpy.data.objects if o.type == "MESH")
    spec = POSES[pose]
    for name in ORDER:
        if name in spec["aim"]:
            aim(arm, arm.pose.bones[name], spec["aim"][name])
    for name, axis, degrees in spec["turn"]:
        turn(arm, arm.pose.bones[name], axis, degrees)
    # Relax the fingers into a loose curl.
    for pb in arm.pose.bones:
        if "Finger" in pb.name and not pb.name.endswith(("0", "01", "02")):
            pb.rotation_mode = "XYZ"
            pb.rotation_euler.z += math.radians(28)
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action="DESELECT")
    mesh.select_set(True)
    bpy.context.view_layer.objects.active = mesh
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    for o in list(bpy.data.objects):
        if o is not mesh:
            bpy.data.objects.remove(o)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if spec["lay"]:
        x, y, z, degrees = spec["lay"]
        mesh.data.transform(Matrix.Rotation(math.radians(degrees), 4, Vector((x, y, z))))
    low = min(v.co.z for v in mesh.data.vertices)
    centre = sum((v.co for v in mesh.data.vertices), Vector()) / len(mesh.data.vertices)
    mesh.data.transform(Matrix.Translation((-centre.x, -centre.y, -low)))
    for poly in mesh.data.polygons:
        poly.use_smooth = True
    print("SIZE", name_of(avatar, pose), tuple(round(d, 2) for d in mesh.dimensions))
    if shroud:
        drape(mesh)
    return mesh


def drape(body) -> None:
    """Drop a hospital sheet over the body, leaving the thrown-out arm uncovered."""
    bpy.ops.mesh.primitive_plane_add(size=1, location=(-0.12, 0.0, 0.62))
    sheet = bpy.context.active_object
    sheet.name = "Shroud"
    sheet.scale = (1.3, 2.2, 1)
    bpy.ops.object.transform_apply(scale=True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.subdivide(number_cuts=58)
    bpy.ops.object.mode_set(mode="OBJECT")
    floor = bpy.ops.mesh.primitive_plane_add(size=8, location=(0, 0, 0))
    floor = bpy.context.active_object
    for obstacle in (body, floor):
        obstacle.modifiers.new("Collision", "COLLISION")
        obstacle.collision.thickness_outer = 0.012
        obstacle.collision.cloth_friction = 9
    cloth = sheet.modifiers.new("Cloth", "CLOTH")
    cloth.settings.quality = 10
    cloth.settings.mass = 0.4
    cloth.settings.tension_stiffness = 45
    cloth.settings.compression_stiffness = 45
    cloth.settings.bending_stiffness = 3.5
    cloth.collision_settings.distance_min = 0.008
    cloth.collision_settings.use_self_collision = False
    cloth.collision_settings.self_distance_min = 0.006
    cloth.point_cache.frame_end = 48
    scene = bpy.context.scene
    for frame in range(1, 49):
        scene.frame_set(frame)
    bpy.ops.object.select_all(action="DESELECT")
    sheet.select_set(True)
    bpy.context.view_layer.objects.active = sheet
    bpy.ops.object.convert(target="MESH")
    smooth = sheet.modifiers.new("Smooth", "CORRECTIVE_SMOOTH")
    smooth.iterations = 6
    smooth.use_only_smooth = True
    bpy.ops.object.convert(target="MESH")
    solid = sheet.modifiers.new("Solidify", "SOLIDIFY")
    solid.thickness = 0.006
    bpy.ops.object.convert(target="MESH")
    for poly in sheet.data.polygons:
        poly.use_smooth = True
    linen = bpy.data.materials.new("shroud_linen")
    linen.use_nodes = True
    bsdf = linen.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.42, 0.41, 0.37, 1)
    bsdf.inputs["Roughness"].default_value = 0.93
    sheet.data.materials.append(linen)
    bpy.data.objects.remove(floor)
    body.modifiers.clear()
    # Hide what the sheet covers so the figure costs only the exposed hand and sleeve.
    import bmesh

    bm = bmesh.new()
    bm.from_mesh(body.data)
    gone = [v for v in bm.verts if v.co.x < 0.4]
    bmesh.ops.delete(bm, geom=gone, context="VERTS")
    bm.to_mesh(body.data)
    bm.free()


def preview(name: str) -> None:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    scene.render.resolution_x = 900
    scene.render.resolution_y = 600
    bpy.ops.mesh.primitive_plane_add(size=6)
    ground = bpy.context.active_object
    bpy.ops.object.camera_add(location=(3.0, -0.9, 0.42))
    cam = bpy.context.active_object
    target = Vector((0, 0, 0.18))
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    scene.render.filepath = str(PREVIEW / f"{name}.png")
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam)
    bpy.data.objects.remove(ground)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for avatar, code, pose, name, shroud in BODIES:
        build(avatar, code, pose, shroud)
        if PREVIEW:
            preview(name)
        bpy.ops.export_scene.gltf(
            filepath=str(OUT / f"{name}.glb"),
            export_format="GLB",
            export_yup=True,
            export_apply=True,
            export_image_format="JPEG",
            export_jpeg_quality=86,
            export_animations=False,
            export_skins=False,
        )
        print("EXPORTED", name)


main()
