"""Paint the fitted cotton panels in body space, continuous across the UV seams."""

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter


def shirt_vertices(uv):
    u, v = uv.T
    return (u > 0.34) & (u < 0.665) & (v < 0.765)


def pattern_coordinates(avatar, size):
    uv = avatar.attribute("TEXCOORD_0")
    points = avatar.attribute("POSITION")
    tris = avatar.values(avatar.body["indices"]).reshape(-1, 3)
    cloth = shirt_vertices(uv)
    pixels = np.rint(uv * (size - 1)).astype(np.int32)
    corners = pixels[cloth]
    origin = np.maximum(corners.min(0) - 8, 0)
    extent = np.minimum(corners.max(0) + 9, size) - origin
    coords = np.zeros((extent[1], extent[0], 3), np.float32)
    filled = np.zeros(coords.shape[:2], np.uint8)
    for tri in tris[cloth[tris].all(axis=1)]:
        t = pixels[tri] - origin
        lo = t.min(0)
        hi = t.max(0) + 1
        local = t - lo
        mask = np.zeros(tuple((hi - lo)[::-1]), np.uint8)
        cv2.fillConvexPoly(mask, local, 1)
        yy, xx = np.where(mask)
        basis = np.stack([local[1] - local[0], local[2] - local[0]])
        if abs(np.linalg.det(basis)) < 0.5:
            continue
        mix = (np.column_stack([xx, yy]) - local[0]) @ np.linalg.inv(basis)
        xyz = points[tri[0]] + mix @ (points[tri[1:]] - points[tri[0]])
        coords[yy + lo[1], xx + lo[0]] = xyz
        filled[yy + lo[1], xx + lo[0]] = 1
    # Paint a gutter around every island so distant mip levels do not bleed skin.
    distance, labels = cv2.distanceTransformWithLabels(
        1 - filled, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL
    )
    lookup = np.zeros((labels.max() + 1, 3), np.float32)
    lookup[labels[filled > 0]] = coords[filled > 0]
    region = np.s_[origin[1] : origin[1] + extent[1], origin[0] : origin[0] + extent[0]]
    return region, lookup[labels], distance < 6.0


def collar_distance(avatar, xyz):
    # Pair edges by physical position so a UV cut is never mistaken for the neck.
    positions = avatar.attribute("POSITION")
    tris = avatar.values(avatar.body["indices"]).reshape(-1, 3)
    cloth = shirt_vertices(avatar.attribute("TEXCOORD_0"))
    welded, inverse = np.unique(positions.round(5), axis=0, return_inverse=True)
    triangles = inverse[tris[cloth[tris].all(axis=1)]]
    edges = np.sort(
        np.vstack([triangles[:, [0, 1]], triangles[:, [1, 2]], triangles[:, [2, 0]]]),
        axis=1,
    )
    unique, counts = np.unique(edges, axis=0, return_counts=True)
    edge_points = welded[unique[counts == 1]]
    neck = (np.abs(edge_points[:, :, 0]).max(axis=1) < 0.11) & (
        edge_points[:, :, 1].min(axis=1) > 1.30
    )
    nearby = (np.abs(xyz[..., 0]) < 0.12) & (xyz[..., 1] > 1.30)
    points = xyz[nearby]
    distance = np.full(len(points), 0.1, dtype=np.float32)
    for start, end in edge_points[neck]:
        line = end - start
        delta = points - start
        t = np.clip(np.sum(delta * line, axis=1) / max(1e-10, line @ line), 0, 1)
        distance = np.minimum(
            distance, np.linalg.norm(delta - t[:, None] * line, axis=1)
        )
    result = np.full(xyz.shape[:2], 0.1, dtype=np.float32)
    result[nearby] = distance
    return result


def laundry_label():
    label = Image.new("RGB", (540, 208), (192, 186, 160))
    ink = ImageDraw.Draw(label)
    ink.rectangle((9, 9, 530, 198), outline=(142, 139, 118), width=3)
    title = ImageFont.truetype("assets/fonts/BarlowCondensed-SemiBold.ttf", 140)
    small = ImageFont.truetype("assets/fonts/IBMPlexMono-Regular.ttf", 41)
    ink.text((18, 31), "OBS.", font=small, fill=(66, 75, 68))
    ink.text((18, 98), "WARD", font=small, fill=(69, 76, 68))
    ink.line((198, 25, 198, 180), fill=(123, 125, 108), width=3)
    ink.text((235, 3), "04", font=title, fill=(58, 70, 63))
    return np.asarray(label)


def paint_panels(avatar, output_dir):
    source = Image.open("assets/models/paloma_ward08_body.jpg").convert("L")
    size = source.width
    # Lift the previous ward number before sampling the underlying folds.
    x0, y0, x1, y1 = [int(t * size) for t in (0.515, 0.495, 0.575, 0.535)]
    source.paste(source.crop((x0, 2 * y0 - y1, x1, y0)), (x0, y0))
    source_luma = np.asarray(source.filter(ImageFilter.GaussianBlur(1.6)), float) / 255
    area, xyz, mask = pattern_coordinates(avatar, size)
    x, y, z = xyz.transpose(2, 0, 1)
    yy, xx = np.indices(x.shape)
    back = z < -0.045
    yoke_edge = 1.315 + 0.105 * x - 0.015 * np.cos(12 * x)
    yoke = np.clip((y - yoke_edge) / 0.003, 0, 1)
    cotton = np.array([143, 161, 153.0]) + yoke[..., None] * np.array(
        [54.0, 38.0, 27.0]
    )
    sleeve_end = np.abs(x) + 0.58 * (1.36 - y)
    cuff = (np.abs(x) > 0.175) & (y > 1.23) & (sleeve_end > 0.24)
    cotton[cuff] = [169, 179, 163]
    # Keep only the source's broad occlusion under the bust and arms. Its creases
    # belong to a tight shirt and would print stiff bands across the loose tunic.
    broad = cv2.GaussianBlur(source_luma[area], (0, 0), 24)
    shade = np.clip(0.84 + 0.16 * broad / np.median(broad[mask]), 0.9, 1.05)
    weave = 0.012 * np.sin(xx * 2.37 + yy * 0.25) + 0.009 * np.cos(
        yy * 2.87 - xx * 0.32
    )
    dye = np.random.default_rng(404).normal(0, 0.009, x.shape)
    shade += weave + dye
    height = np.zeros_like(x)

    def seam(offset, keep, width=0.0015):
        ridge = np.exp(-((offset / width) ** 2)) * keep
        height[:] += 1.9 * ridge
        shade[:] -= 0.14 * np.exp(-(((offset - width) / (width * 1.7)) ** 2)) * keep

    seam(y - yoke_edge, True)
    seam(y - yoke_edge - 0.005, True, 0.0009)
    seam(sleeve_end - 0.24, (np.abs(x) > 0.175) & (y > 1.23))
    # The overlapped back closes off-centre so access snaps sit beside the spine.
    opening = 0.067 + 0.058 * (y - 0.82) + 0.004 * np.sin(14 * y)
    dx = x - opening
    overlap = (dx > -0.015) & (dx < 0.012) & back
    cotton[overlap] = [174, 183, 166]
    seam(dx + 0.015, back, 0.002)
    seam(dx - 0.012, back)
    seam(dx + 0.0105, back, 0.0008)
    for sy in [0.935, 1.085, 1.235, 1.359]:
        r = np.hypot(dx, y - sy)
        snap = (r < 0.0068) & back
        cotton[snap] = [111, 120, 105]
        cotton[(r < 0.0054) & back] = [184, 184, 160]
        height[:] += 4 * np.exp(-((r / 0.0048) ** 2)) * back
        shade[:] -= 0.10 * np.exp(-(((r - 0.0055) / 0.0012) ** 2)) * back

    # A bound neckline and overlapping shoulder let the yoke fold away from leads.
    collar = collar_distance(avatar, xyz)
    cotton[collar < 0.008] = [147, 159, 145]
    seam(collar - 0.008, True)
    shoulder_line = 1.408 - 0.37 * x
    shoulder = (x > 0.053) & (x < 0.180) & ~back & (y > 1.326)
    seam(y - shoulder_line, shoulder, 0.002)
    seam(y - shoulder_line - 0.009, shoulder, 0.0009)
    for px in [0.091, 0.152]:
        r = np.hypot(x - px, y - (1.414 - 0.37 * px))
        cotton[(r < 0.006) & shoulder] = [113, 124, 112]
        cotton[(r < 0.0048) & shoulder] = [177, 179, 156]
        height[:] += 3 * np.exp(-((r / 0.0046) ** 2)) * shoulder
    # A narrow keeper for the recording cable is stitched to the front yoke.
    keeper = (abs(x + 0.085) < 0.023) & (abs(y - 1.328) < 0.0075) & ~back
    cotton[keeper] = [117, 141, 133]
    height[keeper] += 2
    for end in [-0.105, -0.065]:
        stitched = keeper & (abs(x - end) < 0.002)
        cotton[stitched] = [168, 169, 144]
    # Place the laundry mark below her hair where the rear camera can read it.
    lx = (0.019 - x) / 0.083
    ly = (1.19 - y) / 0.034
    inside = (lx >= 0) & (lx < 1) & (ly >= 0) & (ly < 1) & back
    label = laundry_label()
    cotton[inside] = label[
        (ly[inside] * 208).astype(int), (lx[inside] * 540).astype(int)
    ]
    height[inside] += 0.85
    rust_tab = (lx > -0.080) & (lx < 0) & (ly > 0.08) & (ly < 0.92) & back
    cotton[rust_tab] = [134, 88, 73]
    rgb = np.full((*x.shape, 3), [147, 159, 149], dtype=np.uint8)
    rgb[mask] = np.clip(cotton * shade[..., None], 0, 255)[mask]
    normal_pixels = np.full((*x.shape, 3), [128, 128, 255], dtype=np.uint8)
    # The drape now comes from the tunic's own geometry, so the map carries only
    # the plain weave and the stitched details.
    n = np.zeros((*x.shape, 3))
    n[..., 2] = 1.0
    height += 0.32 * np.sin(xx * 2.37 + yy * 0.25) + 0.24 * np.cos(yy * 2.87 - xx * 0.32)
    # The detail field is in texture space, including the mirrored back island.
    dy, dx_tex = np.gradient(cv2.GaussianBlur(height, (0, 0), 0.85))
    n[..., 0] -= dx_tex * 0.21
    n[..., 1] += dy * 0.21
    n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-5)
    normal_pixels[mask] = np.uint8(np.clip((n + 1.0) * 127.5, 0, 255))[mask]
    for filename, pixels in (
        ("observation_cotton.jpg", rgb),
        ("observation_cotton_normal.jpg", normal_pixels),
    ):
        Image.fromarray(pixels).save(output_dir / filename, quality=94)
    origin = np.array([area[1].start, area[0].start])
    extent = np.array([x.shape[1], x.shape[0]])
    return origin, extent, size
