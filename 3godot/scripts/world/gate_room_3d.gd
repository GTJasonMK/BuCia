extends BuchaSliceBase
## 镇门（gate）。
## 核心构图：东欧老镇石砌门垛入口（宽 26m）：
## - 地面自西向东由压实雪坡平滑抬升至社区铺石路（Y=0.0 → 1.15）
## - 核心地标：厚重双砖石门垛（石基、砖身、石帽、雪顶）+ 半开锻铁大门（large_iron_gate）+ 两侧木篱与砖矮墙
## - 第一盏真正照亮道路的暖黄路灯聚焦门洞与脚下石面，不照亮坡后暗林
## - 门内东侧露出社区首排屋脊与主街西起始墙体；严禁做成现代收费站或检查站。

const X_MIN := 0.0
const X_MAX := 26.0
const GATE_X := 13.4


func _ready() -> void:
	_boot_slice(&"gate", "BUCHA_GATE_SHOT")
	setup_outdoor_env(
		"cobblestone_street_night",
		Color(0.11, 0.15, 0.22), 8.5, 29.0,
		Color(0.28, 0.34, 0.44), 0.70, 0.24, Vector3(-34.0, -22.0, 8.0), 0.017)

	_build_slope_and_cobble()
	_build_town_gate_piers()
	_build_inner_town_preview()
	_build_backdrop_and_foreground()
	_setup_exits_and_spawn()

	_shot_points = [
		[4.6, _terrain_y(4.6) + 0.2, "gate_01_approach.png"],
		[GATE_X, _terrain_y(GATE_X) + 0.2, "gate_02_arch_lamp.png"],
		[21.8, _terrain_y(21.8) + 0.2, "gate_03_inner_road.png"],
	]
	_finish_slice(Rect2(-1.0, -0.5, X_MAX + 2.0, 10.8))


func _terrain_y(x: float) -> float:
	# 坡道：X=2.0..14.0 平滑抬升 1.15m 到镇门石台，门内保持社区街道平整高度
	var t := smoothstep(2.0, 14.0, x)
	return 1.15 * t


func _build_slope_and_cobble() -> void:
	# 门外雪土坡道 + 门内石板街路
	Kit3D.terrain_ribbon(self, -2.0, GATE_X - 0.6, Callable(self, "_terrain_y"), -4.2, 1.18, -2.6, _mat["asphalt"], _mat["rock_cliff"], 7801, 0.24, 0.18, false, &"OuterSlope")
	Kit3D.terrain_ribbon(self, GATE_X - 0.8, X_MAX + 2.5, Callable(self, "_terrain_y"), -4.2, 1.18, -2.6, _mat["cobble"], _mat["stone_wall"], 7802, 0.24, 0.16, false, &"InnerCobble")
	Kit3D.terrain_collision(self, -2.0, X_MAX + 2.5, Callable(self, "_terrain_y"), -3.8, 1.25, 0.70, 0.72, &"GateGroundCol")
	add_block(-6.0, X_MAX + 10.0, -1.6, 0.0, -24.0, -3.9, "snow_solid", &"GateBackField", false, 0.0)


func _build_town_gate_piers() -> void:
	var gy := _terrain_y(GATE_X)
	# 后侧厚重砖石主门垛（石基座 + 风化红砖柱身 + 双层石帽 + 铁艺灯托）
	add_block(GATE_X - 1.15, GATE_X + 0.15, gy - 0.3, gy + 0.85, -2.55, -1.25, "stone_wall", &"GateBaseBack", false, 0.03)
	add_block(GATE_X - 1.02, GATE_X + 0.02, gy + 0.85, gy + 3.45, -2.42, -1.38, "brick_red", &"GatePierBack", false, 0.028)
	add_block(GATE_X - 1.16, GATE_X + 0.16, gy + 3.42, gy + 3.74, -2.56, -1.24, "stone_wall", &"GateCapBack", false, 0.025)
	add_mound(Vector3(GATE_X - 0.50, gy + 3.72, -1.90), 0.72, 0.18, "snow_solid", &"GateSnowBack")
	# 前景侧呼应门垛（退到 Z=+1.55 处，只框出下沿与侧缘，不挡住人物走过门洞！）
	add_block(GATE_X - 0.95, GATE_X - 0.05, gy - 0.6, gy + 1.05, 1.55, 2.35, "stone_wall", &"GatePierFrontLow", false, 0.03)
	add_mound(Vector3(GATE_X - 0.50, gy + 1.02, 1.92), 0.52, 0.15, "snow_solid", &"GateSnowFront")
	# 半开铁艺大门（斜向门内侧打开，人畅通无阻）
	Kit3D.prop_piece(self, "large_iron_gate", "large_iron_gate_left_door", Vector3(GATE_X + 0.18, gy, -1.68), 38.0, 0.92, "GateIronLeaf")
	# 门外西侧延伸老木篱 + 门内东侧延伸石基铁艺围墙
	Kit3D.wooden_fence_run(self, 2.8, GATE_X - 1.2, Callable(self, "_terrain_y"), -1.95, 1.18, _mat["wood_grey"], 7821, &"GateOuterFence")
	add_block(GATE_X + 0.15, 19.6, gy - 0.1, gy + 0.62, -2.12, -1.62, "stone_wall", &"InnerLowWall", false, 0.02)
	Kit3D.iron_fence_run(self, GATE_X + 0.25, 19.5, func(_v: float) -> float: return gy + 0.62, -1.86, 1.25, _mat["iron_dark"], _mat["brick_old"], 3.0, &"GateInnerIronFence")
	# 门洞旁第一盏真正照路的暖光复古路灯（强对比光池，只照亮门洞与脚下石面）
	add_street_lamp(Vector3(GATE_X + 1.15, gy, -1.05), 1, 2.95, 9.6, Color(1.18, 0.86, 0.48), "GateHeroLamp")
	Kit3D.dust_particles(self, Vector3(GATE_X + 1.15, gy + 2.8, -0.5), Vector3(2.2, 1.6, 1.4), 38, Color(1.0, 0.84, 0.56, 0.36))
	# 门垛边半埋石块与木桶细节
	Kit3D.prop(self, "wooden_lantern_01", Vector3(GATE_X - 0.5, gy + 3.74, -1.85), 15.0, 1.1, "PierTopLantern")
	Kit3D.omni(self, Vector3(GATE_X - 0.5, gy + 4.10, -1.65), Color(1.16, 0.80, 0.44), 1.1, 4.2)
	add_rock(Vector3(GATE_X - 2.1, gy - 0.08, -1.55), Vector3(0.95, 0.62, 0.72), "rock", 7831, false, 0.36, false, &"GateRockW")


func _build_inner_town_preview() -> void:
	var gy := _terrain_y(21.0)
	# 门内东端第一栋社区民居（预示主街西的东欧建筑风格）
	Kit3D.east_euro_building(self, {
		"name": "GateInnerHouse",
		"x0": 19.6, "x1": 26.8, "y0": gy, "zf": -1.85, "zb": -5.4,
		"plinth_h": 0.56, "floor1_h": 2.82, "floor2_h": 0.0, "ridge_h": 1.95,
		"front_gable": false,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["plaster_beige"],
		"mat_wall2": _mat["siding"],
		"mat_trim": _mat["dark_wood"],
		"mat_roof": _mat["roof_clay"],
		"mat_door": _mat["dark_wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_soft"],
		"mat_shutter": _mat["wood_grey"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["rust_pipe"],
		"chimney": true, "chimney_x_rel": -0.20,
		"windows": [
			{"x": 21.4, "y": 1.85, "size": Vector2(1.02, 1.28), "lit": false, "shutters": true, "mx": 1, "my": 1},
			{"x": 23.8, "y": 1.85, "size": Vector2(1.02, 1.28), "lit": true, "shutters": true, "light_energy": 0.95, "light_range": 4.2, "mx": 1, "my": 1},
		],
	})
	Kit3D.prop_group(self, "modular_electricity_poles", "preset_02_", Vector3(-4.5, 0, 0), Vector3(18.6, gy, -2.55), 0.0, 1.0, "GatePoleInner")
	Kit3D.catenary_cable(self, Vector3(18.6, gy + 6.0, -2.55), Vector3(28.0, gy + 5.9, -2.55), 0.015, 0.62, _mat["iron_dark"], &"GateCableEast")
	Kit3D.prop_piece(self, "metal_trash_can", "metal_trash_can_rust", Vector3(16.8, gy, -1.22), 20.0, 1.0, "GateTrashCan")
	Kit3D.prop(self, "painted_wooden_bench", Vector3(15.6, gy, -1.32), 0.0, 0.92, "GateBench")


func _build_backdrop_and_foreground() -> void:
	# 坡后西侧仍是冷杉暗林，门内东侧展开城镇屋脊剪影
	Kit3D.far_forest_band(self, _pines, -8.0, 14.5, 0.0, -10.8, -5.8, 10, 8.8, 14.2, Color(0.28, 0.34, 0.42), true, _mat["snow_solid"], 7861)
	Kit3D.far_town_silhouettes(self, 12.0, X_MAX + 14.0, 1.0, -12.6, Color(0.15, 0.19, 0.26), 7862, &"GateTownSkyline")
	Kit3D.far_forest_band(self, _pines, -10.0, X_MAX + 12.0, 0.2, -19.0, -14.5, 14, 13.0, 18.5, Color(0.17, 0.22, 0.30), false, null, 7863)
	add_far_ridges(-16.0, X_MAX + 20.0, 0.4, 7870, 4)
	Kit3D.grad_quad(self, Vector3(13.0, 3.0, -9.8), Vector2(40.0, 8.4), Color(0.12, 0.16, 0.23), 0.28, false)
	# 前景画框
	Kit3D.dead_tree(self, Vector3(3.4, _terrain_y(3.4), -2.85), 6.2, _mat["bark"], _mat["snow_solid"], 7881, &"GateOuterTree")
	Kit3D.fg_overhang_branch(self, Vector3(-0.6, 6.4, 2.25), 5.0, 1.0, _mat["bark_fg"], 7882, &"FgBranchGateL")
	Kit3D.fg_overhang_branch(self, Vector3(X_MAX + 0.6, 7.6, 2.25), 4.6, -1.0, _mat["bark_fg"], 7883, &"FgBranchGateR")
	Kit3D.winter_shrub(self, Vector3(6.8, _terrain_y(6.8) - 0.06, 1.88), _mat["bark_fg"], _mat["snow_solid"], 7884, 0.92, &"FgShrubGate")
	Kit3D.snow_particles(self, Vector3(13.0, 5.2, 0.2), Vector3(16.0, 3.2, 4.4), 95)


func _setup_exits_and_spawn() -> void:
	register_edge_exit("left", X_MIN + 0.55, &"fringe", &"from_gate")
	register_edge_exit("right", X_MAX - 0.55, &"west", &"from_gate")

	var sx := 2.2
	var face := 1
	match Game.spawn_id:
		&"from_west", &"east":
			sx = X_MAX - 2.2
			face = -1
		&"from_fringe", &"default":
			sx = 2.2
			face = 1
		_:
			sx = 2.2
			face = 1

	set_player_spawn(
		Vector3(sx, _terrain_y(sx) + 0.18, DEPTH),
		[
			[Vector3(GATE_X + 1.15, _terrain_y(GATE_X) + 3.2, -0.4), Color(1.16, 0.88, 0.52), 6.4],
			[Vector3(23.8, _terrain_y(23.8) + 1.8, -1.4), Color(1.08, 0.84, 0.56), 4.0],
		],
		-3.2, -3.0, X_MAX + 3.0, Color(0.75, 0.78, 0.84), face)
