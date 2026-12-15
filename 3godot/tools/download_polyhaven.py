#!/usr/bin/env python3
"""Download Poly Haven CC0 models (glTF 1k) and extra interior/street textures."""
from __future__ import annotations

import json
import os
import sys
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "assets" / "3d" / "polyhaven"
API = "https://api.polyhaven.com/files/{id}"
UA = "BuchaFetch/1.0 (Godot; CC0 Poly Haven)"

MODELS = [
    # 东欧农村室内：掉漆木家具
    "painted_wooden_table",
    "painted_wooden_chair_01",
    "painted_wooden_chair_02",
    "painted_wooden_cabinet",
    "painted_wooden_cabinet_02",
    "painted_wooden_sofa",
    "painted_wooden_nightstand",
    "painted_wooden_shelves",
    "painted_wooden_stool",
    "painted_wooden_bench",
    "dining_table",
    "dining_chair_02",
    "wooden_table_02",
    "wooden_stool_01",
    "wooden_bookshelf_worn",
    "vintage_cabinet_01",
    "vintage_wooden_drawer_01",
    "vintage_day_bed",
    "old_bed_frame",
    "sofa_02",
    "ArmChair_01",
    "Rockingchair_01",
    "ClassicNightstand_01",
    "folding_wooden_stool",
    "round_wooden_table_01",
    "scandinavian_masonry_heater",
    "wooden_display_shelves_01",
    "side_table_01",
    # 灯 / 摆设
    "vintage_oil_lamp",
    "wooden_lantern_01",
    "desk_lamp_arm_01",
    "hanging_picture_frame_01",
    "hanging_picture_frame_02",
    "ornate_mirror_01",
    "wall_clock",
    "mantel_clock_01",
    "tea_set_01",
    "wine_bottles_01",
    "pot_enamel_01",
    "wooden_bowl_01",
    "wicker_basket_01",
    "throw_pillows_01",
    "book_encyclopedia_set_01",
    "Television_01",
    "vintage_radio_transceiver",
    "electric_stove",
    "wooden_crate_01",
    "wooden_bucket_01",
    "wooden_ladder",
    "Barrel_02",
    "barrel_stove",
    "cardboard_box_01",
    # 街景 / 立面 / 市政
    "modular_urban_apartments_facade",
    "modular_factory_facade",
    "modular_chainlink_fence",
    "modular_electricity_poles",
    "modular_fire_escape",
    "modular_metal_gutter",
    "rollershutter_door",
    "rollershutter_window_01",
    "large_iron_gate",
    "street_lamp_01",
    "street_lamp_02",
    "fire_hydrant",
    "water_manhole_cover",
    "exterior_aircon_unit",
    "modular_street_seating",
    "utility_box_01",
    "covered_car",
    "wooden_picnic_table",
    "planter_box_01",
    "ladder_sectioned_01",
    "rusted_spade_01",
    "metal_trash_can",
    "power_box_01",
    "security_light",
    "modular_pipes",
]

TEXTURES = [
    "herringbone_parquet",
    "diagonal_parquet",
    "rectangular_parquet",
    "plank_flooring",
    "plank_flooring_02",
    "laminate_floor_02",
    "terracotta_floor_tiles",
    "ceiling_interior",
    "brick_wall_13",
    "patterned_plaster_wall",
    "plastered_wall_04",
    "worn_plaster_wall",
    "grey_plaster_02",
    "asphalt_snow",
    "clay_roof_tiles_02",
    "fabric_pattern_07",
    "floral_jacquard",
    "rough_linen",
    "brown_planks_03",
    "old_wood_floor",
    "herringbone_pavement",
    "brick_pavement",
    "cobblestone_floor_01",
    "beige_wall_002",
    "blue_plaster_weathered",
]

TEX_MAPS = ("diff", "nor_gl", "rough", "ao", "arm")


def get_json(url: str) -> dict:
    req = urllib.request.Request(url, headers={"User-Agent": UA, "Accept": "application/json"})
    with urllib.request.urlopen(req, timeout=45) as r:
        return json.loads(r.read().decode("utf-8"))


def save(url: str, dest: Path, expected: int | None = None) -> str:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists() and dest.stat().st_size > 64:
        if expected is None or dest.stat().st_size == expected:
            return "skip"
    tmp = dest.with_suffix(dest.suffix + ".part")
    req = urllib.request.Request(url, headers={"User-Agent": UA, "Referer": "https://polyhaven.com/"})
    last_err = None
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=90) as r, open(tmp, "wb") as f:
                while True:
                    chunk = r.read(1 << 16)
                    if not chunk:
                        break
                    f.write(chunk)
            tmp.replace(dest)
            return "ok"
        except (urllib.error.URLError, TimeoutError, OSError) as e:
            last_err = e
            time.sleep(0.6 * (attempt + 1))
    if tmp.exists():
        tmp.unlink(missing_ok=True)
    raise RuntimeError(f"{url} -> {dest}: {last_err}")


def pick_gltf(files: dict) -> dict | None:
    gltf = files.get("gltf") or {}
    for res in ("1k", "2k"):
        pack = gltf.get(res) or {}
        entry = pack.get("gltf")
        if isinstance(entry, dict) and entry.get("url"):
            return entry
    return None


def download_model(aid: str) -> str:
    files = get_json(API.format(id=aid))
    entry = pick_gltf(files)
    if entry is None:
        return f"FAIL {aid} no gltf"
    dest_dir = ROOT / "models" / aid
    gltf_name = f"{aid}_1k.gltf"
    n_ok = 0
    n_skip = 0
    st = save(entry["url"], dest_dir / gltf_name, entry.get("size"))
    n_ok += st == "ok"
    n_skip += st == "skip"
    for rel, info in (entry.get("include") or {}).items():
        if not isinstance(info, dict) or not info.get("url"):
            continue
        st = save(info["url"], dest_dir / rel, info.get("size"))
        n_ok += st == "ok"
        n_skip += st == "skip"
    return f"MODEL {aid} ok={n_ok} skip={n_skip}"


def _map_url(files: dict, key: str) -> tuple[str, int] | None:
    node = files.get(key)
    if not isinstance(node, dict):
        return None
    res = node.get("1k") or node.get("2k") or {}
    jpg = res.get("jpg") if isinstance(res, dict) else None
    if isinstance(jpg, dict) and jpg.get("url"):
        return jpg["url"], int(jpg.get("size") or 0)
    return None


def download_texture(aid: str) -> str:
    files = get_json(API.format(id=aid))
    aliases = {
        "diff": ("diff", "Diffuse", "col", "Col"),
        "nor_gl": ("nor_gl", "Nor_gl", "nor-gl"),
        "rough": ("rough", "Rough"),
        "ao": ("ao", "AO"),
        "arm": ("arm", "ARM"),
    }
    dest_dir = ROOT / "textures" / aid
    n_ok = n_skip = 0
    found = 0
    for canon, keys in aliases.items():
        hit = None
        for k in keys:
            hit = _map_url(files, k)
            if hit:
                break
        if not hit:
            continue
        url, size = hit
        name = Path(url.split("?")[0]).name
        if canon not in name:
            name = f"{aid}_{canon}_1k.jpg"
        st = save(url, dest_dir / name, size or None)
        n_ok += st == "ok"
        n_skip += st == "skip"
        found += 1
    if found == 0:
        return f"FAIL {aid} no maps"
    return f"TEX {aid} ok={n_ok} skip={n_skip}"


def main() -> int:
    jobs = [("model", m) for m in MODELS] + [("tex", t) for t in TEXTURES]
    print(f"jobs {len(jobs)} -> {ROOT}", flush=True)
    fails = []
    with ThreadPoolExecutor(max_workers=8) as pool:
        futs = {}
        for kind, aid in jobs:
            fn = download_model if kind == "model" else download_texture
            futs[pool.submit(fn, aid)] = (kind, aid)
        for fut in as_completed(futs):
            kind, aid = futs[fut]
            try:
                msg = fut.result()
                print(msg, flush=True)
                if msg.startswith("FAIL"):
                    fails.append(aid)
            except Exception as e:
                print(f"FAIL {aid} {e}", flush=True)
                fails.append(aid)
    print(f"done fails={len(fails)} {fails}", flush=True)
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
