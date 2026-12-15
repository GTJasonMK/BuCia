#!/usr/bin/env python3
"""
大块一（布恰社区）全量静态审计与一致性校验脚本。
无需启动 Godot 实机，即可对全部 23 张 3D 场景、30 个逻辑房间、资产引用、
门与出生点连通性、贴图/HDRI/glTF 节点名、第一夜锁门状态做零容忍静态验证。
"""

from __future__ import annotations

import json
import re
import sys
from collections import deque
from pathlib import Path
from typing import Dict, List, Set, Tuple

ROOT: Path = Path(__file__).resolve().parent.parent
WORLD_DIR: Path = ROOT / "scripts" / "world"
SCENES_DIR: Path = ROOT / "scenes"
MODELS_DIR: Path = ROOT / "assets" / "3d" / "polyhaven" / "models"
TEXTURES_DIR: Path = ROOT / "assets" / "3d" / "polyhaven" / "textures"
HDRI_DIR: Path = ROOT / "assets" / "3d" / "polyhaven" / "hdri"

EXPECTED_30: List[str] = [
    "cellar", "gallery", "snow", "bridge", "fringe", "gate", "telina", "west",
    "square", "east", "market", "clinic", "lamp", "studio", "office", "loft",
    "church", "night", "twin", "attic", "kiln", "flat", "yard", "boles",
    "manor", "garden", "ruin", "shaft", "pipe", "mouth",
]

PLAYABLE_23_SCENES: List[str] = [
    "cellar_3d.tscn", "snow_3d.tscn", "bridge_3d.tscn", "fringe_3d.tscn",
    "gate_3d.tscn", "house_3d.tscn", "telina_3d.tscn", "manor_3d.tscn",
    "garden_3d.tscn", "square_3d.tscn", "market_3d.tscn", "east_3d.tscn",
    "lamp_3d.tscn", "studio_3d.tscn", "office_3d.tscn", "church_3d.tscn",
    "night_3d.tscn", "twin_3d.tscn", "attic_3d.tscn", "kiln_3d.tscn",
    "shaft_3d.tscn", "pipe_3d.tscn", "mouth_3d.tscn",
]


def load_gltf_nodes() -> Dict[str, Set[str]]:
    catalog: Dict[str, Set[str]] = {}
    for model_dir in MODELS_DIR.iterdir():
        if not model_dir.is_dir():
            continue
        gltf_path = model_dir / f"{model_dir.name}_1k.gltf"
        if not gltf_path.exists():
            continue
        data = json.loads(gltf_path.read_text(encoding="utf-8"))
        nodes: Set[str] = {str(n.get("name", "")) for n in data.get("nodes", [])}
        catalog[model_dir.name] = nodes
    return catalog


def verify_catalog_and_chart(errors: List[str]) -> Dict[str, str]:
    rc_text: str = (ROOT / "scripts" / "core" / "room_catalog.gd").read_text(encoding="utf-8")
    sc_text: str = (ROOT / "scripts" / "core" / "story_chart.gd").read_text(encoding="utf-8")

    const_map: Dict[str, str] = {}
    for m in re.finditer(r'const\s+([A-Z0-9_]+)\s*:=\s*"(res://[^"]+)"', rc_text):
        const_map[m.group(1)] = m.group(2)

    rc_rooms: Dict[str, Tuple[str, str]] = {}
    for m in re.finditer(r'&"([a-z0-9_]+)":\s*\{"path":\s*([A-Z0-9_]+),\s*"name":\s*"([^"]+)"', rc_text):
        rid, cname, rname = m.group(1), m.group(2), m.group(3)
        rc_rooms[rid] = (const_map.get(cname, ""), rname)

    sc_rooms: Dict[str, str] = {}
    for m in re.finditer(r'\{"id":\s*"([a-z0-9_]+)",\s*"name":\s*"([^"]+)"', sc_text):
        sc_rooms[m.group(1)] = m.group(2)

    room_to_scene: Dict[str, str] = {}
    for rid in EXPECTED_30:
        if rid not in rc_rooms:
            errors.append(f"[RoomCatalog] 缺少逻辑房间: {rid}")
            continue
        scene_res, rc_name = rc_rooms[rid]
        if not scene_res:
            errors.append(f"[RoomCatalog] 房间 {rid} 未解析到有效场景路径")
            continue
        rel = scene_res.replace("res://", "")
        if not (ROOT / rel).exists():
            errors.append(f"[RoomCatalog] 房间 {rid} 指向的场景不存在: {scene_res}")
        room_to_scene[rid] = rel
        sc_name = sc_rooms.get(rid, "")
        if not sc_name:
            errors.append(f"[StoryChart] 缺少逻辑房间: {rid}")
        elif sc_name != rc_name:
            errors.append(f"[名称不一致] {rid}: RoomCatalog='{rc_name}' vs StoryChart='{sc_name}'")

    return room_to_scene


def verify_scenes(errors: List[str]) -> Dict[str, Path]:
    uids: Dict[str, str] = {}
    scene_to_script: Dict[str, Path] = {}
    for fname in PLAYABLE_23_SCENES:
        p = SCENES_DIR / fname
        if not p.exists():
            errors.append(f"[Scene] 场景文件缺失: scenes/{fname}")
            continue
        txt = p.read_text(encoding="utf-8")
        m_uid = re.search(r'uid="(uid://[^"]+)"', txt)
        if m_uid:
            u = m_uid.group(1)
            if u in uids:
                errors.append(f"[Scene] 重复 UID {u}: {fname} 与 {uids[u]}")
            uids[u] = fname
        for m_ext in re.finditer(r'path="(res://[^"]+)"', txt):
            res_rel = m_ext.group(1).replace("res://", "")
            if not (ROOT / res_rel).exists():
                errors.append(f"[Scene] {fname} 引用的资源不存在: {m_ext.group(1)}")
        for req_node in ('name="Player"', 'name="HUD"', 'name="Pause"'):
            if req_node not in txt:
                errors.append(f"[Scene] {fname} 缺少必需节点: {req_node}")
        m_room = re.search(r'path="res://(scripts/world/[^"]+)"\s+id="1_room"', txt)
        if m_room:
            scene_to_script[f"scenes/{fname}"] = ROOT / m_room.group(1)
        else:
            errors.append(f"[Scene] {fname} 未找到 id=1_room 的房间脚本引用")
    return scene_to_script


def verify_assets_and_syntax(errors: List[str], gltf_catalog: Dict[str, Set[str]]) -> None:
    base_txt: str = (WORLD_DIR / "bucha_slice_base.gd").read_text(encoding="utf-8")
    common_mats: Set[str] = set(re.findall(r'_mat\["([^"]+)"\]\s*=', base_txt))
    valid_tex_dirs: Set[str] = {d.name for d in TEXTURES_DIR.iterdir() if d.is_dir()}

    # 检查 bucha_slice_base.gd 中的贴图目录
    for m in re.finditer(r'_(?:pbr|capped|weathered|metal)\("([^"]+)"', base_txt):
        stem = m.group(1)
        if stem not in valid_tex_dirs:
            errors.append(f"[Texture] bucha_slice_base.gd 引用了不存在的贴图目录: {stem}")

    gd_files: List[Path] = sorted(WORLD_DIR.glob("*.gd"))
    for gd in gd_files:
        txt = gd.read_text(encoding="utf-8")
        # 1. 基础括号平衡检查（剔除字符串与注释）
        cleaned_lines: List[str] = []
        in_triple = False
        for line in txt.splitlines():
            if '"""' in line:
                if line.count('"""') % 2 == 1:
                    in_triple = not in_triple
                continue
            if in_triple:
                continue
            no_str = re.sub(r'"(?:\\.|[^"\\])*"', '""', line)
            no_cmt = no_str.split("#", 1)[0]
            cleaned_lines.append(no_cmt)
        cleaned = "\n".join(cleaned_lines)
        for o, c in (("(", ")"), ("[", "]"), ("{", "}")):
            if cleaned.count(o) != cleaned.count(c):
                errors.append(f"[Syntax] {gd.name} 括号不匹配: '{o}'={cleaned.count(o)} vs '{c}'={cleaned.count(c)}")

        # 2. Kit3D.prop / prop_piece / prop_group 验证
        for m in re.finditer(r'Kit3D\.prop\(\s*[^,]+,\s*"([^"]+)"', txt):
            mid = m.group(1)
            if mid not in gltf_catalog:
                errors.append(f"[GLTF] {gd.name} 引用不存在的模型: {mid}")

        for m in re.finditer(r'Kit3D\.prop_piece\(\s*[^,]+,\s*"([^"]+)",\s*"([^"]+)"', txt):
            mid, piece = m.group(1), m.group(2)
            if mid not in gltf_catalog:
                errors.append(f"[GLTF] {gd.name} prop_piece 模型不存在: {mid}")
            elif piece not in gltf_catalog[mid]:
                errors.append(f"[GLTF] {gd.name} prop_piece 零件 '{piece}' 不在 {mid} 中")

        for m in re.finditer(r'Kit3D\.prop_group\(\s*[^,]+,\s*"([^"]+)",\s*"([^"]+)"', txt):
            mid, prefix = m.group(1), m.group(2)
            if mid not in gltf_catalog:
                errors.append(f"[GLTF] {gd.name} prop_group 模型不存在: {mid}")
            elif not any(n.startswith(prefix) for n in gltf_catalog[mid]):
                errors.append(f"[GLTF] {gd.name} prop_group 前缀 '{prefix}' 在 {mid} 中无匹配节点")

        # 3. HDRI 验证
        for m in re.finditer(r'setup_outdoor_env\(\s*"([^"]+)"', txt):
            hdri = m.group(1)
            if not (HDRI_DIR / hdri / f"{hdri}_1k.hdr").exists():
                errors.append(f"[HDRI] {gd.name} 引用不存在的 HDRI: {hdri}")

        # 4. _mat["key"] 校验（仅限继承 BuchaSliceBase 的脚本）
        if "extends BuchaSliceBase" in txt:
            local_mats: Set[str] = common_mats | set(re.findall(r'_mat\["([^"]+)"\]\s*=', txt))
            for m in re.finditer(r'_mat\["([^"]+)"\]', txt):
                k = m.group(1)
                if k not in local_mats:
                    errors.append(f"[Material] {gd.name} 引用了未定义材质键: _mat[\"{k}\"]")
            # 检查 add_block 材质键
            for m in re.finditer(r'add_block\([^,]+,[^,]+,[^,]+,[^,]+,[^,]+,[^,]+,\s*"([^"]+)"', txt):
                k = m.group(1)
                if k not in local_mats:
                    errors.append(f"[Material] {gd.name} add_block 引用了未定义材质键: {k}")

        # 5. 检查 Godot 4 常见 Variant `:=` 类型推断错误（如 `var x := [...][i]` 或 `var x := dict["k"]` 未写显式类型）
        for lineno, raw_line in enumerate(txt.splitlines(), 1):
            stripped = raw_line.split("#", 1)[0].strip()
            if not stripped.startswith("var ") or " := " not in stripped:
                continue
            rhs = stripped.split(" := ", 1)[1].strip()
            if re.match(r'^\[.*\]\[', rhs):
                errors.append(f"[TypeInfer] {gd.name}:{lineno} 未标类型数组字面量下标不能用 := : {stripped}")
            elif re.match(r'^(?:_mat|cfg|wdef|room|DATA)\[', rhs) or re.match(r'^(?:cfg|wdef|room)\.get\(', rhs):
                errors.append(f"[TypeInfer] {gd.name}:{lineno} 字典取值不能直接用 := : {stripped}")


def verify_connectivity(
    errors: List[str],
    room_to_scene: Dict[str, str],
    scene_to_script: Dict[str, Path],
) -> Tuple[Dict[str, Set[str]], Set[str]]:
    # 构建有向连接图（场景级 & 逻辑房间级）
    adj: Dict[str, Set[str]] = {r: set() for r in EXPECTED_30}
    scene_to_rooms: Dict[str, List[str]] = {}
    for rid, spath in room_to_scene.items():
        scene_to_rooms.setdefault(spath, []).append(rid)

    # 同场景内的合并逻辑房间默认互连
    for spath, rids in scene_to_rooms.items():
        for a in rids:
            for b in rids:
                if a != b:
                    adj[a].add(b)

    for spath, script_path in scene_to_script.items():
        txt = script_path.read_text(encoding="utf-8")
        host_rooms = scene_to_rooms.get(spath, [])
        targets: List[Tuple[str, str]] = []
        for m in re.finditer(r'register_edge_exit\([^,]+,[^,]+,\s*&"([a-z0-9_]+)",\s*&"([a-z0-9_]+)"', txt):
            targets.append((m.group(1), m.group(2)))
        for m in re.finditer(r'add_door\([^\n]*?,\s*&"([a-z0-9_]+)",\s*&"([a-z0-9_]+)"', txt):
            targets.append((m.group(1), m.group(2)))
        for m in re.finditer(r'Game\.go_to\(\s*&"([a-z0-9_]+)",\s*&"([a-z0-9_]+)"', txt):
            targets.append((m.group(1), m.group(2)))
        # shaft 的动态返回分支
        if script_path.name == "shaft_room_3d.gd":
            targets.append(("square", "from_shaft"))
            targets.append(("east", "from_shaft"))

        for tgt_room, tgt_spawn in targets:
            if tgt_room not in room_to_scene:
                errors.append(f"[Route] {script_path.name} 跳转到未注册房间: {tgt_room}")
                continue
            for hr in host_rooms:
                adj[hr].add(tgt_room)
            # 校验目标场景脚本是否包含该 spawn_id 或有默认兜底
            tgt_script = scene_to_script.get(room_to_scene[tgt_room])
            if tgt_script is not None:
                tgt_txt = tgt_script.read_text(encoding="utf-8")
                if tgt_spawn != "default" and f'&"{tgt_spawn}"' not in tgt_txt and "match Game.spawn_id" in tgt_txt:
                    errors.append(f"[Spawn] {script_path.name} -> {tgt_room} 使用的 spawn '&\"{tgt_spawn}\"' 未在 {tgt_script.name} 的 spawn 分支中显式处理")

    # 从 cellar 做 BFS 验证全部 30 个逻辑房间可达（含同场景承载的远景/锁门逻辑房间）
    visited: Set[str] = {"cellar"}
    q: deque[str] = deque(["cellar"])
    while q:
        cur = q.popleft()
        for nxt in adj.get(cur, set()):
            if nxt not in visited:
                visited.add(nxt)
                q.append(nxt)

    unreachable = set(EXPECTED_30) - visited
    if unreachable:
        errors.append(f"[Connectivity] 从 cellar 出发不可达的逻辑房间: {sorted(unreachable)}")

    # 验证第一夜核心锁门存在
    lock_checks: List[Tuple[str, str]] = [
        ("market_room_3d.gd", "add_locked_door"),
        ("east_room_3d.gd", "add_locked_door"),
        ("office_room_3d.gd", "add_locked_door"),
        ("church_room_3d.gd", "add_locked_door"),
        ("house_room_3d.gd", "add_locked_door"),
        ("manor_room_3d.gd", "add_locked_door"),
    ]
    for fname, token in lock_checks:
        if token not in (WORLD_DIR / fname).read_text(encoding="utf-8"):
            errors.append(f"[FirstNight] {fname} 缺少第一夜锁门交互 ({token})")

    return adj, visited


def main() -> int:
    errors: List[str] = []
    gltf_catalog = load_gltf_nodes()
    room_to_scene = verify_catalog_and_chart(errors)
    scene_to_script = verify_scenes(errors)
    verify_assets_and_syntax(errors, gltf_catalog)
    _, visited = verify_connectivity(errors, room_to_scene, scene_to_script)

    print(f"已校验 glTF 模型库: {len(gltf_catalog)} 套")
    print(f"已校验 3D 切片场景: {len(scene_to_script)} / {len(PLAYABLE_23_SCENES)} 张")
    print(f"已校验大块一逻辑房间可达性: {len(visited)} / {len(EXPECTED_30)} 间")

    if errors:
        print(f"\n发现 {len(errors)} 处错误：", file=sys.stderr)
        for err in errors:
            print("  -", err, file=sys.stderr)
        return 1
    print("\n[PASS] 全部静态审计、资产引用、房间注册、出生点与拓扑连通性校验 100% 通过！")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
