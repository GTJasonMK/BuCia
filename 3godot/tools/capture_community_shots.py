#!/usr/bin/env python3
"""
为 Bucha《不查小镇》大块一（布恰社区）全部 23 张 3D 场景一键生成三视角实机运行验收截图。
默认输出目录：artifacts/community_map/screenshots/<room>/

用法示例（在安装 Godot 4.7.2+ 的机器上运行）：
    python3 tools/capture_community_shots.py --godot /path/to/godot
或通过环境变量：
    GODOT_BIN=/path/to/godot python3 tools/capture_community_shots.py
仅截取指定场景：
    python3 tools/capture_community_shots.py --rooms bridge gate square
"""

from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path
from typing import List, Optional, Tuple

ROOT: Path = Path(__file__).resolve().parent.parent

SCENES: List[Tuple[str, str, str]] = [
    ("cellar", "scenes/cellar_3d.tscn", "BUCHA_CELLAR_SHOT"),
    ("snow", "scenes/snow_3d.tscn", "BUCHA_SNOW_SHOT"),
    ("bridge", "scenes/bridge_3d.tscn", "BUCHA_BRIDGE_SHOT"),
    ("fringe", "scenes/fringe_3d.tscn", "BUCHA_FRINGE_SHOT"),
    ("gate", "scenes/gate_3d.tscn", "BUCHA_GATE_SHOT"),
    ("west", "scenes/house_3d.tscn", "BUCHA_HOUSE_SHOT"),
    ("telina", "scenes/telina_3d.tscn", "BUCHA_TELINA_SHOT"),
    ("manor", "scenes/manor_3d.tscn", "BUCHA_MANOR_SHOT"),
    ("garden", "scenes/garden_3d.tscn", "BUCHA_GARDEN_SHOT"),
    ("square", "scenes/square_3d.tscn", "BUCHA_SQUARE_SHOT"),
    ("market", "scenes/market_3d.tscn", "BUCHA_MARKET_SHOT"),
    ("east", "scenes/east_3d.tscn", "BUCHA_EAST_SHOT"),
    ("lamp", "scenes/lamp_3d.tscn", "BUCHA_LAMP_SHOT"),
    ("studio", "scenes/studio_3d.tscn", "BUCHA_STUDIO_SHOT"),
    ("office", "scenes/office_3d.tscn", "BUCHA_OFFICE_SHOT"),
    ("church", "scenes/church_3d.tscn", "BUCHA_CHURCH_SHOT"),
    ("night", "scenes/night_3d.tscn", "BUCHA_NIGHT_SHOT"),
    ("twin", "scenes/twin_3d.tscn", "BUCHA_TWIN_SHOT"),
    ("attic", "scenes/attic_3d.tscn", "BUCHA_ATTIC_SHOT"),
    ("kiln", "scenes/kiln_3d.tscn", "BUCHA_KILN_SHOT"),
    ("shaft", "scenes/shaft_3d.tscn", "BUCHA_SHAFT_SHOT"),
    ("pipe", "scenes/pipe_3d.tscn", "BUCHA_PIPE_SHOT"),
    ("mouth", "scenes/mouth_3d.tscn", "BUCHA_MOUTH_SHOT"),
]


def find_godot(explicit: Optional[str]) -> str:
    if explicit:
        return explicit
    env_bin: Optional[str] = os.environ.get("GODOT_BIN")
    if env_bin:
        return env_bin
    for cand in ("godot4", "godot", "Godot_v4.7.2-stable_linux.x86_64", "Godot_v4.7.2-stable_win64.exe"):
        found: Optional[str] = shutil.which(cand)
        if found:
            return found
    raise SystemExit("未找到 Godot 4.7.2+ 可执行文件，请通过 --godot 或 GODOT_BIN 指定路径。")


def main() -> int:
    parser = argparse.ArgumentParser(description="批量截取布恰社区全部 23 张 3D 场景三视角验收图")
    parser.add_argument("--godot", type=str, default=None, help="Godot 4.7.2+ 可执行文件路径")
    parser.add_argument("--rooms", nargs="*", type=str, default=None, help="仅截取指定房间 id（留空截取全部）")
    args = parser.parse_args()

    godot_bin: str = find_godot(args.godot)
    shots_root: Path = ROOT / "artifacts" / "community_map" / "screenshots"
    shots_root.mkdir(parents=True, exist_ok=True)

    wanted = set(args.rooms) if args.rooms else None
    failed: List[str] = []

    for room_id, scene_rel, env_key in SCENES:
        if wanted and room_id not in wanted:
            continue
        env = os.environ.copy()
        env[env_key] = "1"
        env["BUCHA_SHOT_ROOM"] = room_id
        cmd: List[str] = [godot_bin, "--path", str(ROOT), f"res://{scene_rel}"]
        print(f"[SHOT] {room_id:8s} -> {scene_rel}", flush=True)
        proc = subprocess.run(cmd, env=env, cwd=str(ROOT))
        if proc.returncode != 0:
            print(f"  [FAIL] {room_id} exited with code {proc.returncode}", file=sys.stderr)
            failed.append(room_id)

    print(f"\n截图完成，目录：{shots_root}")
    if failed:
        print("失败场景：", ", ".join(failed), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
