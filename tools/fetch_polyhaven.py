"""Download the ward's CC0 Poly Haven surfaces and models and record their authors.

Run from the repository root:
    python3 tools/fetch_polyhaven.py

Surfaces land in assets/surfaces/<id>/ as Diffuse.jpg, nor_gl.jpg and Rough.jpg (1K).
Models land in assets/props/<id>/<id>.gltf with their 1K textures. Author credits are
written to assets/polyhaven_credits.json for ASSET_LICENSES.md.
"""

import json
import pathlib
import urllib.request

SURFACES = [
    "long_white_tiles",
    "white_plaster_rough_01",
    "decrepit_wallpaper",
    "old_wood_floor",
    "painted_plaster_wall",
    "old_linoleum_flooring_01",
    "concrete_wall_006",
    "concrete_floor_damaged_01",
    "precast_concrete_wall",
    "worn_plaster_wall",
    "terrazzo_tiles",
    "concrete_debris",
]
MODELS = [
    "cardboard_box_01",
    "medical_box",
    "WetFloorSign_01",
    "SchoolChair_01",
    "rubber_duck_toy",
    "clipboard",
    "fire_alarm",
    "korean_fire_extinguisher_01",
    "chemistry_set",
    "vintage_microscope",
    "wall_clock",
    "trashbag",
    "plastic_crate_01",
    "vintage_crutches_01",
    # The island crossing: the harbour pier, the night office, recovery and the laboratory.
    "lifebuoy",
    "ocean_buoy",
    "wooden_crate_01",
    "Lantern_01",
    "metal_toolbox",
    "wooden_bucket_01",
    "desk_lamp_arm_01",
    "vintage_radio_transceiver",
    "wooden_bookshelf_worn",
    "drawer_cabinet",
    "binder_notebook",
    "old_bed_frame",
    "side_table_01",
    "industrial_storage_cart",
    "bleach_bottle",
    "metal_stool_01",
    "tool_cart",
    "metal_tool_chest",
    "hanging_industrial_lamp",
]
API = "https://api.polyhaven.com"
AGENT = {"User-Agent": "who-was-here-asset-fetch"}


def get(url: str) -> bytes:
    with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT)) as reply:
        return reply.read()


def save(url: str, dest: pathlib.Path) -> None:
    if dest.exists():
        return
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(get(url))


def main() -> None:
    credits = {}
    for asset in SURFACES:
        files = json.loads(get(f"{API}/files/{asset}"))
        for kind, name in [("Diffuse", "Diffuse.jpg"), ("nor_gl", "nor_gl.jpg"), ("Rough", "Rough.jpg")]:
            save(files[kind]["1k"]["jpg"]["url"], pathlib.Path("assets/surfaces") / asset / name)
        credits[asset] = list(json.loads(get(f"{API}/info/{asset}"))["authors"])
    for asset in MODELS:
        files = json.loads(get(f"{API}/files/{asset}"))
        gltf = files["gltf"]["1k"]["gltf"]
        folder = pathlib.Path("assets/props") / asset
        save(gltf["url"], folder / f"{asset}.gltf")
        for rel, entry in gltf["include"].items():
            save(entry["url"], folder / rel)
        credits[asset] = list(json.loads(get(f"{API}/info/{asset}"))["authors"])
        print("model", asset)
    pathlib.Path("assets/polyhaven_credits.json").write_text(json.dumps(credits, indent=1, sort_keys=True))


if __name__ == "__main__":
    main()
