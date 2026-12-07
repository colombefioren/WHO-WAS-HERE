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
        width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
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


# The torso's vertical axis in model space, slightly behind the sternum.
AXIS_Z = -0.01


def polar(points):
    return (
        np.arctan2(points[:, 0], points[:, 2] - AXIS_Z),
        np.hypot(points[:, 0], points[:, 2] - AXIS_Z),
    )


def upper_hull(xs, ys):
    """The least concave function over the points, sampled back at xs."""
    hull = []
    for point in zip(xs, ys):
        while len(hull) >= 2:
            (x0, y0), (x1, y1) = hull[-2], hull[-1]
            if (x1 - x0) * (point[1] - y0) - (y1 - y0) * (point[0] - x0) >= 0:
                hull.pop()
            else:
                break
        hull.append(point)
    hx, hy = np.array(hull).T
    return np.interp(xs, hx, hy)


class Drape:
    """Where loose cotton settles around the torso.

    Cotton hangs from the widest point above it, the bust in front, the shoulder
    blades behind and the hips at the sides, and spans the hollows in between
    instead of clinging to the waist like the source avatar's fitted shirt.
    """

    ANGLES, FLOOR, STEP, ROWS = 36, 0.70, 0.02, 33

    def __init__(self, points):
        theta, radius = polar(points)
        a = np.floor((theta + np.pi) / (2 * np.pi) * self.ANGLES).astype(int)
        a %= self.ANGLES
        h = np.clip(((points[:, 1] - self.FLOOR) / self.STEP).astype(int), 0, self.ROWS - 1)
        body = np.zeros((self.ANGLES, self.ROWS))
        np.maximum.at(body, (a, h), radius)
        rows = np.arange(self.ROWS)
        for column in body:
            filled = column > 0
            column[:] = np.interp(rows, rows[filled], column[filled])
        heights = self.FLOOR + (rows + 0.5) * self.STEP
        centres = (np.arange(self.ANGLES) + 0.5) / self.ANGLES * 2 * np.pi - np.pi
        # Below the armpits only: the sleeves are not something the hem falls from.
        side = np.abs(np.sin(centres))[:, None]
        top = 1.29 - 0.08 * side
        supported = np.where(heights[None, :] <= top, body, 0)
        hang = np.maximum.accumulate(supported[:, ::-1], axis=1)[:, ::-1]
        # Between two supports, such as the ribs and the hips, cotton spans the
        # waist in a straight line rather than following it in.
        for column, limit, spanned in zip(supported, top[:, 0], hang):
            inside = heights <= limit
            spanned[inside] = np.maximum(
                spanned[inside], upper_hull(heights[inside], column[inside])
            )
        # Cloth also bridges sideways, from each breast to the other for instance.
        spans = np.zeros_like(hang)
        for step in range(-3, 4):
            spans = np.maximum(
                spans, np.roll(hang, step, axis=0) * np.cos(np.radians(10 * step))
            )
        self.body, self.hang = body, np.maximum(hang, spans)

    def sample(self, grid, theta, y):
        u = (theta + np.pi) / (2 * np.pi) * self.ANGLES - 0.5
        v = np.clip((y - self.FLOOR) / self.STEP - 0.5, 0, self.ROWS - 1.001)
        a0 = np.floor(u).astype(int)
        h0 = v.astype(int)
        du, dv = u - a0, v - h0
        a0 %= self.ANGLES
        a1 = (a0 + 1) % self.ANGLES
        lower = grid[a0, h0] * (1 - du) + grid[a1, h0] * du
        upper = grid[a0, h0 + 1] * (1 - du) + grid[a1, h0 + 1] * du
        return lower * (1 - dv) + upper * dv

    def radius(self, theta, y):
        body = self.sample(self.body, theta, y)
        hang = self.sample(self.hang, theta, y)
        # Soft cotton sags a little way back into each hollow, and gains ease
        # toward the hem so it swings clear of the hips.
        allowance = 0.007 + 0.017 * ease((1.1 - y) / 0.3)
        return body + 0.8 * (hang - body) + allowance


def fit_cut(avatar):
    points = avatar.attribute("POSITION")
    old = points.copy()
    uv = avatar.attribute("TEXCOORD_0")
    cloth = shirt_vertices(uv)
    x, y, z = old.T
    hem = np.clip((1.18 - y) / 0.26, 0, 1) * cloth
    # The back panel falls below the front, and the sides rise to a short vent.
    flank = np.abs(x) / 0.17
    front = ease((z + 0.035) / 0.09)
    lowered = y - hem * (0.137 - 0.085 * front - 0.025 * np.clip(flank, 0, 1) ** 4)
    torso = (abs(x) < 0.23) & (y > 0.72) & (y < 1.34)
    torso &= ~(cloth & (np.abs(x) > 0.175) & (y > 1.2))
    drape = Drape(old[torso])
    theta, radius = polar(old)
    # Above the bust the yoke keeps the original fit over the shoulders.
    loose = ease((1.22 - lowered) / 0.1) * cloth
    target = drape.radius(theta, lowered)
    radius = radius + loose * np.maximum(target - radius, 0)
    points[:, 0] = radius * np.sin(theta)
    points[:, 1] = lowered
    points[:, 2] = AXIS_Z + radius * np.cos(theta)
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


def weld(points):
    _, groups = np.unique(points.round(5), axis=0, return_inverse=True)
    return groups.ravel()


def merge_influences(joints, weights, pairs):
    """Average the skin influences of each vertex pair, keeping the strongest four."""
    joined = np.concatenate([joints[pairs[:, 0]], joints[pairs[:, 1]]], axis=1)
    halves = 0.5 * np.concatenate([weights[pairs[:, 0]], weights[pairs[:, 1]]], axis=1)
    merged_joints = np.zeros((len(pairs), 4), joints.dtype)
    merged_weights = np.zeros((len(pairs), 4), weights.dtype)
    for row, (ids, amounts) in enumerate(zip(joined, halves)):
        total = {}
        for joint, amount in zip(ids, amounts):
            if amount > 0:
                total[int(joint)] = total.get(int(joint), 0.0) + float(amount)
        chosen = sorted(total, key=total.get, reverse=True)[:4]
        merged_joints[row, : len(chosen)] = chosen
        kept = np.array([total[j] for j in chosen])
        merged_weights[row, : len(chosen)] = kept / kept.sum()
    return merged_joints, merged_weights


def subdivide(attributes, faces, frozen):
    """One Loop subdivision step over the tunic.

    Positions are smoothed over the welded surface so the UV seams stay closed;
    the other attributes are interpolated inside their own UV island. Frozen
    border vertices, where the cotton meets bare skin, keep their place so no gap
    opens at the neck or the cuffs. The free hem follows the curve rule.
    """
    points = attributes["POSITION"].astype(float)
    groups = weld(points)
    welded = np.zeros((groups.max() + 1, 3))
    welded[groups] = points
    first, second, third = faces.T
    tail = np.concatenate([first, second, third])
    head = np.concatenate([second, third, first])
    across = np.concatenate([third, first, second])
    keys = np.sort(np.stack([groups[tail], groups[head]], axis=1), axis=1)
    edges, edge_of, counts = np.unique(
        keys, axis=0, return_inverse=True, return_counts=True
    )
    edge_of = edge_of.ravel()
    opposite = np.zeros((len(edges), 3))
    np.add.at(opposite, edge_of, welded[groups[across]])
    ends = welded[edges[:, 0]] + welded[edges[:, 1]]
    edge_points = np.where(
        (counts == 2)[:, None], 0.375 * ends + 0.125 * opposite, 0.5 * ends
    )
    neighbours = np.zeros_like(welded)
    np.add.at(neighbours, edges[:, 0], welded[edges[:, 1]])
    np.add.at(neighbours, edges[:, 1], welded[edges[:, 0]])
    valence = np.bincount(edges.ravel(), minlength=len(welded)).astype(float)
    beta = (0.625 - (0.375 + 0.25 * np.cos(2 * np.pi / valence)) ** 2) / valence
    vertex_points = (1 - valence * beta)[:, None] * welded + beta[:, None] * neighbours
    border = edges[counts == 1]
    border_valence = np.bincount(border.ravel(), minlength=len(welded))
    border_sum = np.zeros_like(welded)
    np.add.at(border_sum, border[:, 0], welded[border[:, 1]])
    np.add.at(border_sum, border[:, 1], welded[border[:, 0]])
    curve = border_valence == 2
    vertex_points[curve] = 0.75 * welded[curve] + 0.125 * border_sum[curve]
    pinned = np.zeros(len(welded), bool)
    pinned[groups[frozen]] = True
    still = (pinned & (border_valence > 0)) | (border_valence > 2)
    vertex_points[still] = welded[still]

    original = np.sort(np.stack([tail, head], axis=1), axis=1)
    pairs, pair_of = np.unique(original, axis=0, return_inverse=True)
    pair_of = pair_of.ravel()
    welded_edge = np.zeros(len(pairs), int)
    welded_edge[pair_of] = edge_of
    result = {}
    for name, values in attributes.items():
        if name == "POSITION":
            result[name] = np.vstack(
                [vertex_points[groups], edge_points[welded_edge]]
            ).astype(values.dtype)
        elif name in ("JOINTS_0", "WEIGHTS_0"):
            continue
        else:
            middle = 0.5 * (
                values[pairs[:, 0]].astype(float) + values[pairs[:, 1]].astype(float)
            )
            if values.dtype.kind == "u":
                middle = np.rint(middle)
            result[name] = np.vstack([values, middle.astype(values.dtype)])
    joints, weights = merge_influences(
        attributes["JOINTS_0"], attributes["WEIGHTS_0"], pairs
    )
    result["JOINTS_0"] = np.vstack([attributes["JOINTS_0"], joints])
    result["WEIGHTS_0"] = np.vstack([attributes["WEIGHTS_0"], weights])
    count = len(points)
    split = count + pair_of.reshape(3, -1)
    near, mid, far = split
    refined = np.concatenate(
        [
            np.stack([first, near, far], axis=1),
            np.stack([second, mid, near], axis=1),
            np.stack([third, far, mid], axis=1),
            np.stack([near, mid, far], axis=1),
        ]
    )
    return result, refined


def fold(points):
    """Soft vertical folds that open toward the hem, irregular around the body."""
    theta, radius = polar(points)
    depth = 0.0055 * ease((0.99 - points[:, 1]) / 0.17)
    wave = np.cos(11 * theta + 0.9 * np.sin(2 * theta + 0.4) + 0.5 * np.sin(5 * theta + 1.3))
    radius = radius + depth * wave
    points[:, 0] = radius * np.sin(theta)
    points[:, 2] = AXIS_Z + radius * np.cos(theta)


def smooth_normals(points, faces):
    groups = weld(points)
    corners = points[faces]
    face_normals = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
    total = np.zeros((groups.max() + 1, 3))
    for corner in faces.T:
        np.add.at(total, groups[corner], face_normals)
    normals = total[groups]
    return normals / np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-12)


# Spring chains hang around the hem so it can swing; Godot simulates them.
HEM_CHAINS = 12


def hem_line(points, faces):
    """Heights of the free hem, as a function of the angle around the body."""
    groups = weld(points)
    welded = np.zeros((groups.max() + 1, 3))
    welded[groups] = points
    keys = np.sort(
        np.stack([groups[faces], groups[np.roll(faces, -1, axis=1)]], axis=2).reshape(
            -1, 2
        ),
        axis=1,
    )
    edges, counts = np.unique(keys, axis=0, return_counts=True)
    border = welded[np.unique(edges[counts == 1])]
    border = border[border[:, 1] < 1.0]
    theta, _ = polar(border)
    order = np.argsort(theta)
    return lambda angle: np.interp(
        angle, theta[order], border[order, 1], period=2 * np.pi
    )


def surface_radius(points, theta, y):
    angles, radii = polar(points)
    near = (
        np.abs(np.angle(np.exp(1j * (angles - theta)))) / 0.12
    ) ** 2 + ((points[:, 1] - y) / 0.012) ** 2
    closest = np.argsort(near)[:6]
    return radii[closest].mean()


def hang_hem(avatar, arrays, faces, append_accessor):
    """Rig short spring chains around the hem and weight the free cotton to them.

    Each chain pivots just below where the cloth leaves the body, so the cotton
    above it stays on her pelvis and the hem below it is free to swing.
    """
    doc = avatar.doc
    nodes = doc["nodes"]
    skin = doc["skins"][0]
    pelvis = next(i for i, node in enumerate(nodes) if node.get("name") == "Bip01 Pelvis")
    binds = np.array(avatar.values(skin["inverseBindMatrices"])).reshape(-1, 4, 4)
    binds = binds.transpose(0, 2, 1)
    to_pelvis = binds[skin["joints"].index(pelvis)]
    points = arrays["POSITION"].astype(float)
    hem_height = hem_line(points, faces)
    angles = np.arange(HEM_CHAINS) * 2 * np.pi / HEM_CHAINS
    angles = np.angle(np.exp(1j * angles))
    tips = hem_height(angles)
    # The front hangs from the bust over the belly, the rest from the hips.
    pivots = tips + 0.10 + 0.03 * (1 - np.clip(np.cos(angles), 0, 1) ** 2)
    first = len(skin["joints"])
    new_binds = []
    for chain, (angle, pivot, tip) in enumerate(zip(angles, pivots, tips)):
        parent, offset = pelvis, np.zeros(3)
        for part, height in (("Upper", pivot), ("Lower", 0.5 * (pivot + tip))):
            reach = surface_radius(points, angle, height) - 0.006
            at = np.array(
                [reach * np.sin(angle), height, AXIS_Z + reach * np.cos(angle), 1.0]
            )
            local = (to_pelvis @ at)[:3]
            node = {"name": f"Hem {chain:02d} {part}", "translation": (local - offset).tolist()}
            nodes.append(node)
            nodes[parent].setdefault("children", []).append(len(nodes) - 1)
            skin["joints"].append(len(nodes) - 1)
            shift = np.eye(4)
            shift[:3, 3] = -local
            new_binds.append(shift @ to_pelvis)
            parent, offset = len(nodes) - 1, local
    every = np.concatenate([binds, np.array(new_binds)]).transpose(0, 2, 1)
    template = doc["accessors"][skin["inverseBindMatrices"]]
    skin["inverseBindMatrices"] = append_accessor(
        every.reshape(len(every), 16).astype(np.float32), template
    )

    theta, _ = polar(points)
    step = 2 * np.pi / HEM_CHAINS
    turn = np.mod(theta, 2 * np.pi) / step
    left = np.floor(turn).astype(int) % HEM_CHAINS
    right = (left + 1) % HEM_CHAINS
    mix = turn - np.floor(turn)
    pivot = pivots[left] * (1 - mix) + pivots[right] * mix
    tip = tips[left] * (1 - mix) + tips[right] * mix
    down = (pivot - points[:, 1]) / (pivot - tip)
    free = ease((down + 0.1) / 0.35)
    lower = ease((down - 0.3) / 0.4)
    joints, weights = arrays["JOINTS_0"], arrays["WEIGHTS_0"]
    for i in np.flatnonzero(free > 0):
        total = {}
        for joint, weight in zip(joints[i], weights[i]):
            if weight > 0:
                total[int(joint)] = total.get(int(joint), 0.0) + (1 - free[i]) * float(weight)
        for chain, share in ((left[i], 1 - mix[i]), (right[i], mix[i])):
            upper, below = first + 2 * chain, first + 2 * chain + 1
            total[upper] = total.get(upper, 0.0) + free[i] * share * (1 - lower[i])
            total[below] = total.get(below, 0.0) + free[i] * share * lower[i]
        chosen = sorted(total, key=total.get, reverse=True)[:4]
        kept = np.array([total[j] for j in chosen])
        joints[i] = 0
        weights[i] = 0
        joints[i, : len(chosen)] = chosen
        weights[i, : len(chosen)] = kept / kept.sum()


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

    arrays = {}
    for name, original in avatar.body["attributes"].items():
        values = np.array(avatar.values(original)[vertices])
        if name == "TEXCOORD_0":
            values = ((values * (atlas_size - 1) - origin + 0.5) / extent).astype(
                values.dtype
            )
        arrays[name] = values
    # The fitted shirt was cut for a tight torso. Refine it so the loose cotton
    # reads as a continuous drape, with folds finer than the source polygons.
    tunic_faces = new_indices.reshape(-1, 3)
    frozen = arrays["POSITION"][:, 1] > 1.2
    arrays, tunic_faces = subdivide(arrays, tunic_faces, frozen)
    fold(arrays["POSITION"])
    arrays["NORMAL"] = smooth_normals(arrays["POSITION"], tunic_faces).astype(
        arrays["NORMAL"].dtype
    )
    hang_hem(avatar, arrays, tunic_faces, append_accessor)
    attrs = {
        name: append_accessor(values, doc["accessors"][avatar.body["attributes"][name]])
        for name, values in arrays.items()
    }
    indices = append_accessor(
        tunic_faces.astype(faces.dtype).reshape(-1, 1), body_index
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
