"""Adapt Mint's CC0 Realistic Woman GLB for the ward. Requires numpy, Pillow and OpenCV."""

import argparse
import io
import json
import struct
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw


def smooth(lo, hi, a):
    t = np.clip((a - lo) / (hi - lo), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def dye(image, positions, uv, faces):
    # Map atlas texels back to the garment so seams, the serial and skin keep
    # their place across the many UV islands of the original full-body mesh.
    rgb = np.asarray(image.convert("RGB"), dtype=np.float32)
    height, width = rgb.shape[:2]
    coords = np.zeros((height, width, 3), np.float32)
    covered = np.zeros((height, width), np.uint8)
    uv_px = uv * [width - 1, height - 1]
    for face in faces:
        pts = uv_px[face]
        x0, y0, w, h = cv2.boundingRect(np.rint(pts).astype(np.int32))
        if w < 1 or h < 1:
            continue
        local = pts - [x0, y0]
        mask = np.zeros((h, w), np.uint8)
        cv2.fillConvexPoly(mask, np.rint(local).astype(np.int32), 1)
        yy, xx = np.nonzero(mask)
        transform = cv2.getAffineTransform(
            local.astype(np.float32), positions[face, :2].astype(np.float32)
        )
        loc = np.column_stack((xx, yy, np.ones(len(xx))))
        coords[yy + y0, xx + x0, :2] = loc @ transform.T
        z = cv2.getAffineTransform(
            local.astype(np.float32), positions[face, 1:].astype(np.float32)
        )
        coords[yy + y0, xx + x0, 2] = loc @ z[1]
        covered[yy + y0, xx + x0] = 255
    x, y, z = coords.transpose(2, 0, 1)
    r, _, b = rgb.transpose(2, 0, 1)
    lum = rgb @ np.array([0.25, 0.59, 0.16], np.float32)
    # Navy jersey, khaki cotton, auburn hair, and skin have distinct dyes.
    shirt = (
        smooth(1.0, 8.0, b - r) * smooth(0.93, 1.01, y) * (1 - smooth(1.58, 1.63, y))
    )
    trousers = (
        (1 - smooth(0.19, 0.225, abs(x)))
        * smooth(0.23, 0.30, y)
        * (1 - smooth(0.98, 1.09, y))
        * smooth(50.0, 100.0, lum)
    )
    head = smooth(1.33, 1.42, y)
    face = (
        smooth(0.025, 0.09, z)
        * (1 - smooth(0.077, 0.111, abs(x)))
        * smooth(1.57, 1.65, y)
        * (1 - smooth(1.82, 1.855, y))
    )
    neck = (
        smooth(1.45, 1.55, y)
        * (1 - smooth(1.61, 1.67, y))
        * (1 - smooth(0.065, 0.105, abs(x)))
        * smooth(-0.006, 0.046, z)
    )
    exposed = np.maximum(face, neck)
    # Pale skin at the temples remains skin. The crown and back of the head
    # remain hair, including the warm highlights in the source albedo.
    temples = (
        smooth(0.035, 0.085, z) * (1 - smooth(1.80, 1.845, y)) * smooth(1.58, 1.65, y)
    )
    exposed = np.maximum(exposed, temples * smooth(123.0, 165.0, lum))
    hair = head * (1 - shirt) * (1 - exposed)
    hands = (
        smooth(0.19, 0.226, abs(x)) * (1 - smooth(0.99, 1.08, y)) * smooth(0.73, 0.8, y)
    )
    skin = np.maximum(exposed, hands) * (1 - shirt)
    out = rgb.copy()

    def apply(amount, value):
        nonlocal out
        out = out * (1 - amount[:, :, None]) + value * amount[:, :, None]

    apply(skin, rgb * [0.90, 0.73, 0.61])
    apply(hair, rgb * [0.25, 0.32, 0.38] + [3.0, 3.0, 4.0])
    apply(trousers, rgb * [0.34, 0.41, 0.43] + [11.0, 12.0, 12.0])
    cloth = lum[:, :, None] * [1.31, 1.49, 1.48] + [28.0, 34.0, 33.0]
    apply(shirt, cloth)
    # An ink transfer on cotton, aligned in model space rather than on the UV atlas.
    serial = Image.new("L", (80, 36))
    pen = ImageDraw.Draw(serial)
    pen.text((4, 1), "WARD 04", fill=215, font_size=18)
    serial_x = ((x - 0.035) * 80 / 0.087).astype(int)
    serial_y = ((1.395 - y) * 36 / 0.039).astype(int)
    within = (
        (serial_x >= 0)
        & (serial_x < 80)
        & (serial_y >= 0)
        & (serial_y < 36)
        & (z > 0.016)
    )
    stamp = (
        np.asarray(serial)[np.clip(serial_y, 0, 35), np.clip(serial_x, 0, 79)] / 255.0
    )
    apply(shirt * within * 0.74, cloth * 0.44 + [106.0, 97.0, 79.0])
    apply(shirt * within * stamp * 0.83, np.full_like(rgb, 41.0))
    out = np.clip(out, 0, 255).astype(np.uint8)
    # Extend modified colors beyond island edges for bilinear and mip sampling.
    for _ in range(4):
        border = (cv2.dilate(covered, None) > 0) & (covered == 0)
        for channel in range(3):
            padded = cv2.dilate(
                np.where(covered, out[:, :, channel], 0).astype(np.uint8), None
            )
            out[:, :, channel][border] = padded[border]
        covered[border] = 255
    return Image.fromarray(out)


def rig(vertices):
    # Joint centres are measured on this source's relaxed pose, in source units.
    names, parents, centres = [], [], []

    def joint(name, parent, xyz):
        parents.append(names.index(parent) if parent else -1)
        names.append(name)
        centres.append(xyz)

    joint("root", None, (0, 0.93, -0.015))
    joint("spine04", "root", (0, 1.10, -0.024))
    joint("spine02", "spine04", (0, 1.33, -0.032))
    joint("neck01", "spine02", (0, 1.58, -0.024))
    joint("head", "neck01", (0, 1.65, -0.015))
    for side, sign in [("_L", 1), ("_R", -1)]:
        joint("upperarm01" + side, "spine02", (sign * 0.192, 1.51, -0.055))
        joint("lowerarm01" + side, "upperarm01" + side, (sign * 0.231, 1.24, -0.047))
        joint("wrist" + side, "lowerarm01" + side, (sign * 0.265, 1.01, 0.007))
        joint("upperleg01" + side, "root", (sign * 0.113, 0.94, 0.002))
        joint("lowerleg01" + side, "upperleg01" + side, (sign * 0.118, 0.53, -0.016))
        joint("foot" + side, "lowerleg01" + side, (sign * 0.112, 0.135, -0.055))
    x, y, _ = vertices.T
    # Each region is a smooth partition of unity. Hands beside the hips stay
    # with their own arms while the upper sleeve blends into the shoulder.
    arm_edge = np.interp(
        y,
        [0.74, 1.0, 1.19, 1.33, 1.45, 1.56],
        [0.222, 0.215, 0.179, 0.172, 0.149, 0.148],
    )
    arms = (
        smooth(arm_edge - 0.009, arm_edge + 0.011, abs(x))
        * smooth(0.74, 0.79, y)
        * (1 - smooth(1.49, 1.58, y))
    )
    legs = (1 - arms) * (1 - smooth(0.85, 1.025, y))
    trunk = 1 - arms - legs
    weights = np.zeros((len(y), len(names)))

    def chain(ids, mask, ramps):
        stops = [np.ones_like(y), *ramps, np.zeros_like(y)]
        for i, name in enumerate(ids):
            weights[:, names.index(name)] += mask * (stops[i] - stops[i + 1])

    chain(
        names[:5],
        trunk,
        [
            smooth(0.985, 1.16, y),
            smooth(1.20, 1.40, y),
            smooth(1.54, 1.61, y),
            smooth(1.60, 1.68, y),
        ],
    )
    left = smooth(-0.026, 0.026, x)
    for suffix, half in [("_L", left), ("_R", 1 - left)]:
        chain(
            [n + suffix for n in ("wrist", "lowerarm01", "upperarm01")],
            arms * half,
            [smooth(0.98, 1.045, y), smooth(1.19, 1.29, y)],
        )
        chain(
            [n + suffix for n in ("foot", "lowerleg01", "upperleg01")],
            legs * half,
            [smooth(0.10, 0.18, y), smooth(0.465, 0.59, y)],
        )
    indices = np.argsort(-weights, axis=1)[:, :4]
    weights = np.take_along_axis(weights, indices, axis=1)
    weights /= weights.sum(axis=1)[:, None]
    return names, parents, np.asarray(centres), indices, weights


def fit(source, target):
    raw = source.read_bytes()
    js_length = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20 : 20 + js_length])
    old = raw[28 + js_length :]

    def blob(i):
        view = doc["bufferViews"][i]
        start = view.get("byteOffset", 0)
        return old[start : start + view["byteLength"]]

    def read(i):
        a = doc["accessors"][i]
        dims = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        dtype = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]]
        return (
            np.frombuffer(
                blob(a["bufferView"]),
                dtype,
                count=a["count"] * dims,
                offset=a.get("byteOffset", 0),
            )
            .reshape(-1, dims)
            .copy()
        )

    prim = doc["meshes"][0]["primitives"][0]
    attr = prim["attributes"]
    points = read(attr["POSITION"])
    points[:, 1] -= points[:, 1].min()
    faces = read(prim["indices"]).reshape(-1, 3)
    uv = read(attr["TEXCOORD_0"])
    normals = read(attr["NORMAL"])
    source_image = doc["images"][doc["textures"][0]["source"]]
    color = dye(
        Image.open(io.BytesIO(blob(source_image["bufferView"]))), points, uv, faces
    )
    names, parents, centres, joints, weights = rig(points)
    # Allow loose cotton to hang farther from the waist than the original jersey.
    x, y, z = points.T
    torso = (
        (1 - smooth(0.151, 0.21, abs(x)))
        * smooth(1.005, 1.085, y)
        * (1 - smooth(1.28, 1.41, y))
    )
    points[:, 0] += np.clip(x / 0.12, -1, 1) * 0.015 * torso
    points[:, 2] += np.clip(z / 0.09, -1, 1) * 0.014 * torso
    # The game's forward axis is -Z. A half-turn keeps triangle winding intact.
    basis = np.array([-1, 1, -1]) * (1.68 / points[:, 1].max())
    points *= basis
    centres *= basis
    normals *= np.sign(basis)
    buffer = bytearray()
    views = []

    def append(data):
        while len(buffer) % 4:
            buffer.append(0)
        idx = len(views)
        views.append({"buffer": 0, "byteOffset": len(buffer), "byteLength": len(data)})
        buffer.extend(data)
        return idx

    def put(arr, kind, dtype, component, bounds=False):
        a = {
            "bufferView": append(arr.astype(dtype).tobytes()),
            "type": kind,
            "componentType": component,
            "count": len(arr),
        }
        if bounds:
            a.update(min=arr.min(0).tolist(), max=arr.max(0).tolist())
        doc["accessors"].append(a)
        return len(doc["accessors"]) - 1

    doc["accessors"] = []
    attr.update(
        POSITION=put(points, "VEC3", "<f4", 5126, True),
        NORMAL=put(normals, "VEC3", "<f4", 5126),
        TEXCOORD_0=put(uv, "VEC2", "<f4", 5126),
        JOINTS_0=put(joints, "VEC4", "<u2", 5123),
        WEIGHTS_0=put(weights, "VEC4", "<f4", 5126),
    )
    prim["indices"] = put(faces.ravel(), "SCALAR", "<u2", 5123)
    for i, im in enumerate(doc["images"]):
        if i == 0:
            out = io.BytesIO()
            color.save(out, "JPEG", quality=95, subsampling=0)
            data = out.getvalue()
        else:
            data = blob(im["bufferView"])
        im.update(
            name=["ward_albedo", "ward_roughness", "ward_normal"][i],
            bufferView=append(data),
        )
    nodes = []
    for i, name in enumerate(names):
        p = parents[i]
        nodes.append(
            {
                "name": name,
                "translation": (centres[i] - (centres[p] if p >= 0 else 0)).tolist(),
            }
        )
        if p >= 0:
            nodes[p].setdefault("children", []).append(i)
    nodes.append({"name": "Paloma", "mesh": 0, "skin": 0})
    doc["nodes"] = nodes
    doc["scenes"] = [{"nodes": [0, len(names)]}]
    bind = np.tile(np.eye(4), (len(names), 1, 1))
    bind[:, 3, :3] = -centres
    doc["skins"] = [
        {
            "skeleton": 0,
            "joints": list(range(len(names))),
            "inverseBindMatrices": put(bind, "MAT4", "<f4", 5126),
        }
    ]
    material = doc["materials"][0]
    material["name"] = "Saltworn cotton"
    material["pbrMetallicRoughness"].update(metallicFactor=0.0, roughnessFactor=0.94)
    doc["asset"]["copyright"] = "Adapted from Realistic Woman, Mint, CC0 1.0"
    doc["bufferViews"] = views
    buffer.extend(b"\0" * (-len(buffer) % 4))
    doc["buffers"] = [{"byteLength": len(buffer)}]
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    target.write_bytes(
        struct.pack("<4sII", b"glTF", 2, 28 + len(header) + len(buffer))
        + struct.pack("<I4s", len(header), b"JSON")
        + header
        + struct.pack("<I4s", len(buffer), b"BIN\0")
        + buffer
    )


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("target", type=Path)
    args = cli.parse_args()
    fit(args.source, args.target)
