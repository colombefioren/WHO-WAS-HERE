"""Fit the observation tunic and bake hand motion into Paloma's existing skin.

Usage: python tools/fit_observation.py SOURCE.glb assets/models/paloma.glb
The clean fitted Rocketbox source is available from git revision cf15c0c at
assets/models/paloma.glb. Run from the repository root with NumPy, Pillow and OpenCV installed.
"""

import argparse
import json
import struct
from pathlib import Path

import numpy as np

from sew_observation import paint_panels, shirt_vertices


class Avatar:
    def __init__(self, path):
        data = Path(path).read_bytes()
        size = struct.unpack_from("<I", data, 12)[0]
        self.doc = json.loads(data[20 : 20 + size])
        self.binary = bytearray(data[28 + size :])
        self.body = next(
            p
            for p in self.doc["meshes"][0]["primitives"]
            if self.doc["materials"][p["material"]]["name"] == "f008_body"
        )

    def values(self, index):
        a = self.doc["accessors"][index]
        view = self.doc["bufferViews"][a["bufferView"]]
        dtype = np.dtype(
            {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]
        )
        width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.ndarray(
            (a["count"], width),
            dtype,
            self.binary,
            view.get("byteOffset", 0) + a.get("byteOffset", 0),
            (view.get("byteStride", width * dtype.itemsize), dtype.itemsize),
        )

    def attribute(self, name):
        return self.values(self.body["attributes"][name])

    def save(self, path):
        header = json.dumps(self.doc, separators=(",", ":")).encode()
        header += b" " * (-len(header) % 4)
        binary = self.binary
        Path(path).write_bytes(
            b"glTF"
            + struct.pack(
                "<IIII", 2, 28 + len(header) + len(binary), len(header), 0x4E4F534A
            )
            + header
            + struct.pack("<II", len(binary), 0x004E4942)
            + binary
        )


def ease(value):
    t = np.clip(value, 0, 1)
    return t * t * (3 - 2 * t)


def fit_cut(avatar):
    points = avatar.attribute("POSITION")
    old = points.copy()
    uv = avatar.attribute("TEXCOORD_0")
    cloth = shirt_vertices(uv)
    x, y, z = old.T
    hem = np.clip((1.18 - y) / 0.26, 0, 1) * cloth
    belly = np.exp(-(((y - 1.08) / 0.15) ** 2)) * cloth
    # Ease around the waist, with clearance over each thigh and a higher side vent.
    flank = np.abs(x) / 0.17
    points[:, 0] += x * (0.16 * belly + 0.16 * hem)
    points[:, 2] += (z + 0.026) * (0.14 * belly + 0.31 * hem)
    front = ease((z + 0.035) / 0.09)
    points[:, 1] -= hem * (0.137 - 0.085 * front - 0.025 * np.clip(flank, 0, 1) ** 4)
    points[:, 2] += 0.018 * front * hem
    points[:, 2] += hem * 0.005 * np.cos(x * 90)
    # Keep the original cap-to-arm seam seated through the folded crouch pose.
    # The torso opens at the hem and the back panel falls below the front.
    # Let the lower side panels follow their nearest trouser surface when crouching.
    joints, weights = avatar.attribute("JOINTS_0"), avatar.attribute("WEIGHTS_0")
    trousers = np.flatnonzero((~cloth) & (y > 0.70) & (y < 0.96) & (abs(x) < 0.21))
    for i in np.flatnonzero(hem > 0.42):
        closest = trousers[np.argmin(np.sum((old[trousers] - points[i]) ** 2, axis=1))]
        amt = 0.9 * ease((hem[i] - 0.42) / 0.58)
        influences = {}
        for vertex, factor in ((i, 1 - amt), (closest, amt)):
            for joint, weight in zip(joints[vertex], weights[vertex]):
                influences[int(joint)] = (
                    influences.get(int(joint), 0) + float(weight) * factor
                )
        chosen = sorted(influences, key=influences.get, reverse=True)[:4]
        joints[i, : len(chosen)] = chosen
        result = np.array([influences[j] for j in chosen])
        weights[i] = 0
        weights[i, : len(chosen)] = result / result.sum()

    kept = avatar.values(avatar.body["indices"]).reshape(-1, 3)
    normals = avatar.attribute("NORMAL")
    sewn = kept[np.all(cloth[kept], axis=1)]
    face_normals = np.cross(
        points[sewn[:, 1]] - points[sewn[:, 0]], points[sewn[:, 2]] - points[sewn[:, 0]]
    )
    # Weld normals across UV seams while keeping the cloth independent from skin.
    _, groups = np.unique(np.round(old, 5), axis=0, return_inverse=True)
    smooth = np.zeros((groups.max() + 1, 3))
    for corner in sewn.T:
        np.add.at(smooth, groups[corner], face_normals)
    result = smooth[groups[cloth]]
    good = np.linalg.norm(result, axis=1) > 1e-9
    normals[np.flatnonzero(cloth)[good]] = (
        result[good] / np.linalg.norm(result[good], axis=1)[:, None]
    )
    bounds = avatar.doc["accessors"][avatar.body["attributes"]["POSITION"]]
    bounds.update(min=points.min(0).tolist(), max=points.max(0).tolist())


def refit_wrist(avatar):
    # The watch was part of the left forearm sculpt. Fit the bare opposite arm
    # into its slots, preserving the original cuff seam and left-hand bone names.
    points = avatar.attribute("POSITION")
    triangles = avatar.values(avatar.body["indices"]).reshape(-1, 3)
    centres = points[triangles].mean(axis=1)
    fabric = shirt_vertices(avatar.attribute("TEXCOORD_0"))[triangles].any(axis=1)

    def arm_faces(side):
        reach = centres[:, 0] * side
        return (~fabric) & (reach > 0.16) & ((reach > 0.30) | (centres[:, 1] > 1.19))

    left, right = arm_faces(1), arm_faces(-1)
    source = np.unique(triangles[right])
    free = np.setdiff1d(np.unique(triangles[left]), np.unique(triangles[~left]))
    slots = free[: len(source)]
    if len(slots) != len(source):
        raise ValueError("Source wrist topology has changed")
    joint_names = [
        avatar.doc["nodes"][i]["name"] for i in avatar.doc["skins"][0]["joints"]
    ]
    mirrored = np.array(
        [joint_names.index(n.replace("Bip01 R ", "Bip01 L ")) for n in joint_names]
    )
    for name in avatar.body["attributes"]:
        values = avatar.attribute(name)
        copy = values[source].copy()
        if name in ("POSITION", "NORMAL"):
            copy[:, 0] *= -1
        if name == "JOINTS_0":
            copy = mirrored[copy]
        values[slots] = copy
    remap = np.zeros(len(points), dtype=int)
    remap[source] = slots
    finished = np.concatenate((triangles[~left], remap[triangles[right]][:, ::-1]))
    triangles[: len(finished)] = finished
    avatar.doc["accessors"][avatar.body["indices"]]["count"] = finished.size


def separate_tunic(avatar, output_dir):
    # Keep the skin, trousers and footwear on their existing wardrobe material.
    origin, extent, atlas_size = paint_panels(avatar, output_dir)
    doc = avatar.doc
    cloth = shirt_vertices(avatar.attribute("TEXCOORD_0"))
    faces = avatar.values(avatar.body["indices"]).reshape(-1, 3)
    is_cloth = cloth[faces].all(axis=1)
    vertices, new_indices = np.unique(faces[is_cloth], return_inverse=True)
    remaining = faces[~is_cloth]
    faces[: len(remaining)] = remaining
    body_index = doc["accessors"][avatar.body["indices"]]
    body_index.update(
        count=remaining.size, min=[int(remaining.min())], max=[int(remaining.max())]
    )
    extra = bytearray()

    def append_accessor(values, original):
        blob = np.ascontiguousarray(values).tobytes()
        view_id = len(doc["bufferViews"])
        doc["bufferViews"].append(
            {
                "buffer": 0,
                "byteOffset": len(avatar.binary) + len(extra),
                "byteLength": len(blob),
            }
        )
        extra.extend(blob)
        extra.extend(bytes(-len(extra) % 4))
        settings = {
            k: original[k]
            for k in ("type", "componentType", "normalized")
            if k in original
        }
        accessor = dict(settings, bufferView=view_id, count=len(values))
        if "min" in original or "max" in original:
            accessor.update(
                min=values.min(axis=0).tolist(), max=values.max(axis=0).tolist()
            )
        doc["accessors"].append(accessor)
        return len(doc["accessors"]) - 1

    attrs = {}
    for name, original in avatar.body["attributes"].items():
        values = avatar.values(original)[vertices]
        if name == "TEXCOORD_0":
            values = ((values * (atlas_size - 1) - origin + 0.5) / extent).astype(
                values.dtype
            )
        attrs[name] = append_accessor(values, doc["accessors"][original])
    indices = append_accessor(
        new_indices.astype(faces.dtype).reshape(-1, 1), body_index
    )

    def texture(filename):
        doc["images"].append({"uri": filename})
        doc["textures"].append({"source": len(doc["images"]) - 1})
        return len(doc["textures"]) - 1

    material = {
        "name": "Observation cotton",
        "doubleSided": True,
        "pbrMetallicRoughness": {
            "baseColorTexture": {"index": texture("observation_cotton.jpg")},
            "metallicFactor": 0.0,
            "roughnessFactor": 0.94,
        },
        "normalTexture": {
            "index": texture("observation_cotton_normal.jpg"),
            "scale": 0.7,
        },
    }
    doc["materials"].append(material)
    doc["meshes"][0]["primitives"].append(
        {"attributes": attrs, "indices": indices, "material": len(doc["materials"]) - 1}
    )
    avatar.binary = avatar.binary + extra
    doc["buffers"][0]["byteLength"] = len(avatar.binary)


def blend(q, target, weight):
    target = np.broadcast_to(target, q.shape)
    target = np.where((q * target).sum(axis=1, keepdims=True) < 0, -target, target)
    mixed = q + np.asarray(weight).reshape(-1, 1) * (target - q)
    return mixed / np.linalg.norm(mixed, axis=1, keepdims=True)


def relax_hands(avatar):
    clips = {}
    for animation in avatar.doc["animations"]:
        rotations = {}
        for channel in animation["channels"]:
            key = channel["target"]
            if key["path"] == "rotation":
                bone = avatar.doc["nodes"][key["node"]]["name"]
                rotations[bone] = avatar.values(
                    animation["samplers"][channel["sampler"]]["output"]
                )
        clips[animation["name"]] = rotations
    for side in ("L", "R"):
        prefix = f"Bip01 {side} "
        for bone in [name for name in clips["Walk"] if name.startswith(prefix)]:
            joint = bone[len(prefix) :]
            if joint not in ("UpperArm", "Forearm", "Hand") and not joint.startswith(
                "Finger"
            ):
                continue
            rest = clips["Idle"][bone][0].copy()
            open_hand = clips["Walk"][bone][0].copy()
            fist = clips["Run"][bone][0].copy()
            for name in ("Walk", "Sneak", "Run"):
                track = clips[name][bone]
                if joint.startswith("Finger"):
                    finger = int(joint[6])
                    # The little finger is the most closed in a relaxed hand.
                    amount = [0.12, 0.16, 0.24, 0.31, 0.38][finger]
                    if name == "Run":
                        amount = min(0.65, amount + 0.24)
                    phase = np.linspace(0, 2 * np.pi, len(track)) + (
                        np.pi if side == "R" else 0
                    )
                    flex = amount + 0.035 * np.sin(
                        phase - 0.1 * len(joint) - 0.13 * finger
                    )
                    target = blend(np.tile(open_hand, (len(track), 1)), fist, flex)
                    track[:] = blend(track, target, 0.90)
                elif joint == "Hand":
                    # The wrist follows the arm by roughly one capture frame.
                    previous = np.roll(track, 1, axis=0)
                    previous[0] = track[-2]
                    track[:] = blend(blend(track, previous, 0.66), rest, 0.28)
                else:
                    reduction = 0.21 if joint == "UpperArm" else 0.24
                    track[:] = blend(track, rest, reduction if name != "Run" else 0.10)
                track[-1] = track[0]  # Identical orientation across the loop seam.


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("output", type=Path)
    args = cli.parse_args()
    avatar = Avatar(args.source)
    extras = avatar.doc["meshes"][0].setdefault("extras", {})
    if extras.get("observation_fit"):
        cli.error("Supply the clean source avatar, before the observation fit.")
    fit_cut(avatar)
    refit_wrist(avatar)
    relax_hands(avatar)
    separate_tunic(avatar, args.output.parent)
    extras["observation_fit"] = 1
    avatar.save(args.output)
