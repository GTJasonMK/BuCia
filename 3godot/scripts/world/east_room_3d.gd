extends BuchaSliceBase
## 主街东（east）+ 诊所外景（clinic）。
## 核心构图：比西街更冷清、破败的东侧老街（宽 38m）：
## - 西中段（7.2..16.8）：极具独立辨识度的社区诊所外景（clinic）——对称灰白抹灰+红砖台基+黑窗+双开深色大门+雨棚，
##   第一夜紧闭不可进入，不挂违和现代红十字招牌，靠近记录 clinic 逻辑区并可 F 查门提示
## - 中东段（18.8..26.0）：半塌的波纹铁皮棚（歪斜钢柱、塌落铁皮顶、杂物堆）+ 路面地下井口（X=22.4，F 下 shaft）
## - 东段：灯光稀落，老砖房渐隐，街面微微抬起衔接路灯坡（lamp）。

const FLOOR := 0.0
const X_MIN := 0.0
const X_MAX := 38.0
const CLINIC_DOOR_X := 12.0
const SHAFT_WELL_X := 22.4


func _ready() -> void:
	_boot_slice(&"east", "BUCHA_EAST_SHOT")
	setup_outdoor_env(
		"cobblestone_street_night",
		Color(0.10, 0.14, 0.21), 8.5, 29.0,
		Color(0.25, 0.31, 0.40), 0.66, 0.22, Vector3(-36.0, -24.0, 8.0), 0.017)

	_build_east_street()
	_build_west_old_rowhouse()
	_build_clinic_facade()
	_build_collapsed_iron_shed_and_well()
	_build_east_slope_houses()
	_build_street_dressing()
	_build_backdrop_and_foreground()
	_setup_interactions_and_spawn()

	_shot_points = [
		[11.6, _terrain_y(11.6) + 0.2, "east_01_clinic.png"],
		[22.4, _terrain_y(22.4) + 0.2, "east_02_shed_well.png"],
		[33.2, _terrain_y(33.2) + 0.2, "east_03_to_lamp.png"],
	]
	_finish_slice(Rect2(-1.0, -0.5, X_MAX + 2.0, 10.0))


func _terrain_y(x: float) -> float:
	# 主街东基本平坦，最东端 30..38m 微抬 0.72m 衔接路灯坡
	return 0.72 * smoothstep(30.0, 38.0, x)


func _build_east_street() -> void:
	Kit3D.terrain_ribbon(self, -2.0, X_MAX + 2.5, Callable(self, "_terrain_y"), -3.8, 1.15, -2.6, _mat["cobble"], _mat["soil"], 8101, 0.25, 0.16, true, &"EastStreetRoad")
	add_block(-4.0, X_MAX + 4.0, -1.6, -0.02, -12.0, -3.5, "snow_solid", &"EastBackSnow", false, 0.0)
	for sx in [3.2, 17.5, 27.6, 35.2]:
		add_mound(Vector3(sx, _terrain_y(sx) - 0.01, -1.55), 0.95, 0.18, "snow_solid", StringName("EastSnow_%d" % int(sx * 10)))


func _build_west_old_rowhouse() -> void:
	Kit3D.east_euro_building(self, {
		"name": "EastOldBrickRow",
		"x0": 0.4, "x1": 6.4, "y0": FLOOR, "zf": -1.95, "zb": -5.5,
		"plinth_h": 0.56, "floor1_h": 2.80, "floor2_h": 2.35, "ridge_h": 1.45,
		"front_gable": false,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["brick_old"],
		"mat_wall2": _mat["plaster_worn"],
		"mat_trim": _mat["dark_wood"],
		"mat_roof": _mat["roof_grey"],
		"mat_door": _mat["dark_wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["rust_pipe"],
		"chimney": true, "chimney_x_rel": -0.25,
		"door_x": 2.2, "door_steps": 2, "door_awning": false,
		"windows": [
			{"x": 4.6, "y": 1.92, "size": Vector2(1.02, 1.30), "lit": false, "mx": 1, "my": 1},
			{"x": 2.2, "y": 4.65, "size": Vector2(1.02, 1.28), "lit": false, "mx": 1, "my": 1},
			{"x": 4.6, "y": 4.65, "size": Vector2(1.02, 1.28), "lit": false, "mx": 1, "my": 1},
		],
	})


func _build_clinic_facade() -> void:
	# 社区诊所外景（clinic）：灰白抹灰公共建筑 + 红砖台基 + 对称漆黑高窗 + 石阶与深色铁皮雨棚
	# 第一夜全窗漆黑、不开放，且不放现代文字/红十字标志
	Kit3D.east_euro_building(self, {
		"name": "CommunityClinicFacade",
		"x0": 7.4, "x1": 16.6, "y0": FLOOR, "zf": -1.85, "zb": -5.8,
		"plinth_h": 0.72, "floor1_h": 3.15, "floor2_h": 2.75, "ridge_h": 1.35,
		"flat_parapet": true,
		"mat_plinth": _mat["brick_red"],
		"mat_wall1": _mat["plaster_grey"],
		"mat_wall2": _mat["plaster_grey"],
		"mat_trim": _mat["concrete"],
		"mat_roof": _mat["roof_slate"],
		"mat_door": _mat["siding_teal"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["iron_dark"],
		"chimney": true, "chimney_x_rel": 0.34,
		"door_x": CLINIC_DOOR_X, "door_size": Vector2(1.38, 2.38), "door_steps": 3, "door_awning": true,
		"windows": [
			{"x": 9.1, "y": 2.15, "size": Vector2(1.24, 1.56), "lit": false, "mx": 2, "my": 2},
			{"x": 14.9, "y": 2.15, "size": Vector2(1.24, 1.56), "lit": false, "mx": 2, "my": 2},
			{"x": 9.1, "y": 5.15, "size": Vector2(1.24, 1.48), "lit": false, "mx": 2, "my": 2},
			{"x": 12.0, "y": 5.15, "size": Vector2(1.36, 1.48), "lit": false, "mx": 2, "my": 2},
			{"x": 14.9, "y": 5.15, "size": Vector2(1.24, 1.48), "lit": false, "mx": 2, "my": 2},
		],
		"downspout": true, "downspout_left": false,
	})
	# 诊所门前低锻铁栏杆与熄灭门灯罩（强化行政/医疗立面辨识度）
	Kit3D.iron_fence_run(self, 7.4, 10.6, Callable(self, "_terrain_y"), -1.15, 0.92, _mat["iron_dark"], _mat["brick_red"], 3.2, &"ClinicRailL")
	Kit3D.iron_fence_run(self, 13.4, 16.6, Callable(self, "_terrain_y"), -1.15, 0.92, _mat["iron_dark"], _mat["brick_red"], 3.2, &"ClinicRailR")
	Kit3D.prop(self, "security_light", Vector3(CLINIC_DOOR_X, FLOOR + 3.10, -1.78), 0.0, 0.95, "ClinicDeadLight")
	Kit3D.prop(self, "painted_wooden_bench", Vector3(9.4, FLOOR, -1.48), 0.0, 0.92, "ClinicWaitBench")


func _build_collapsed_iron_shed_and_well() -> void:
	# 半塌的波纹铁皮棚（东街核心环境叙事地标：歪斜锈铁柱 + 倾斜塌落的波纹铁皮顶 + 杂物残骸）
	var sy := _terrain_y(21.2)
	add_block(18.6, 18.80, sy, sy + 2.45, -2.95, -2.75, "rust_pipe", &"ShedPostBL", false, 0.01)
	add_block(24.4, 24.60, sy, sy + 1.55, -2.95, -2.75, "rust_pipe", &"ShedPostBR", false, 0.01)
	var bent_post := add_block(24.2, 24.38, sy, sy + 1.68, -1.45, -1.27, "rust_pipe", &"ShedPostFRBent", false, 0.01)
	bent_post.rotation_degrees = Vector3(0.0, 0.0, -24.0)
	add_block(18.6, 18.78, sy, sy + 2.22, -1.45, -1.27, "rust_pipe", &"ShedPostFL", false, 0.01)
	# 塌落倾斜的波纹铁皮顶棚
	var roof_a := Kit3D.put_mesh(self, Kit3D.shed_roof_mesh(3.8, 2.2, 0.35, 0.0, 0.08), Vector3(20.4, sy + 2.15, -2.12), _mat["iron_corrugated"], &"ShedRoofGood", true)
	roof_a.rotation_degrees = Vector3(4.0, 0.0, -6.0)
	var roof_b := Kit3D.put_mesh(self, Kit3D.shed_roof_mesh(3.4, 2.1, 0.25, 0.0, 0.08), Vector3(23.4, sy + 1.18, -2.05), _mat["rust_sheet"], &"ShedRoofCollapsed", true)
	roof_b.rotation_degrees = Vector3(12.0, -5.0, -29.0)
	# 棚下散落杂物与破损围网
	Kit3D.prop(self, "Barrel_02", Vector3(19.6, sy, -2.15), 14.0, 0.96, "ShedBarrelA")
	Kit3D.prop(self, "wooden_crate_01", Vector3(20.5, sy, -2.25), -24.0, 0.88, "ShedCrateA")
	Kit3D.prop(self, "wooden_ladder", Vector3(23.8, sy + 0.12, -2.65), 12.0, 0.95, "ShedLadder")
	Kit3D.prop_piece(self, "modular_chainlink_fence", "modular_chainlink_fence_end_02", Vector3(25.8, sy, -2.35), 12.0, 1.0, "ShedBrokenFence")
	add_mound(Vector3(23.6, sy - 0.01, -1.55), 1.15, 0.26, "snow_solid", &"ShedCollapseSnow")

	# 东街地下井口（与广场共享地下井道 shaft）
	var wy := _terrain_y(SHAFT_WELL_X)
	add_block(SHAFT_WELL_X - 0.72, SHAFT_WELL_X + 0.72, wy - 0.02, wy + 0.14, -1.35, -0.45, "concrete", &"EastWellCollar", false, 0.02)
	Kit3D.prop(self, "water_manhole_cover", Vector3(SHAFT_WELL_X, wy + 0.14, -0.90), 22.0, 1.08, "EastShaftManhole")
	Kit3D.omni(self, Vector3(SHAFT_WELL_X, wy + 0.45, -0.90), Color(0.55, 0.72, 0.92), 0.50, 3.0)


func _build_east_slope_houses() -> void:
	# 东端衔接路灯坡的老砖民居与工业砖墙
	var y_e := _terrain_y(31.5)
	Kit3D.east_euro_building(self, {
		"name": "EastEndWarehouse",
		"x0": 27.4, "x1": 35.6, "y0": y_e - 0.18, "zf": -2.15, "zb": -5.8,
		"plinth_h": 0.65, "floor1_h": 2.90, "floor2_h": 0.0, "ridge_h": 1.80,
		"front_gable": false,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["brick_moss"],
		"mat_wall2": _mat["wood_grey"],
		"mat_trim": _mat["dark_wood"],
		"mat_roof": _mat["roof_grey"],
		"mat_door": _mat["dark_wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_soft"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["rust_pipe"],
		"chimney": true, "chimney_x_rel": 0.25,
		"windows": [
			{"x": 29.6, "y": 1.95, "size": Vector2(1.04, 1.28), "lit": false, "mx": 1, "my": 1},
			{"x": 33.0, "y": 1.95, "size": Vector2(1.04, 1.28), "lit": true, "light_energy": 0.75, "light_range": 3.8, "mx": 1, "my": 1},
		],
	})


func _build_street_dressing() -> void:
	# 东街路灯明显比西街稀少（仅两盏，中段铁皮棚处刻意留暗）
	add_street_lamp(Vector3(5.8, _terrain_y(5.8), -0.95), 2, 2.25, 8.8, Color(1.10, 0.84, 0.50), "EastLampA")
	add_street_lamp(Vector3(28.6, _terrain_y(28.6), -0.98), 1, 2.15, 8.6, Color(1.10, 0.84, 0.50), "EastLampB")
	# 电线杆与长跨距垂线
	Kit3D.prop_group(self, "modular_electricity_poles", "preset_01_", Vector3(-2.5, 0, 0), Vector3(6.6, FLOOR, -2.95), 0.0, 1.0, "EastPoleA")
	Kit3D.prop_group(self, "modular_electricity_poles", "preset_03_", Vector3(-6.5, 0, 0), Vector3(26.8, _terrain_y(26.8), -2.95), 0.0, 1.0, "EastPoleB")
	Kit3D.catenary_cable(self, Vector3(6.6, 6.0, -2.95), Vector3(26.8, 6.2, -2.95), 0.015, 0.92, _mat["iron_dark"], &"EastCableMain")
	Kit3D.prop_piece(self, "metal_trash_can", "metal_trash_can_rust", Vector3(17.4, FLOOR, -1.18), 25.0, 1.0, "EastTrashA")
	Kit3D.prop(self, "power_box_01", Vector3(27.2, _terrain_y(27.2) + 1.2, -2.05), 0.0, 1.0, "EastPowerBox")


func _build_backdrop_and_foreground() -> void:
	Kit3D.far_town_silhouettes(self, -8.0, X_MAX + 12.0, FLOOR + 0.1, -13.2, Color(0.13, 0.17, 0.24), 8151, &"EastFarTown")
	Kit3D.far_forest_band(self, _pines, -8.0, X_MAX + 10.0, FLOOR - 0.2, -18.5, -11.0, 15, 10.0, 16.5, Color(0.20, 0.25, 0.33), false, null, 8152)
	add_far_ridges(-18.0, X_MAX + 22.0, FLOOR + 0.2, 8160, 4)
	Kit3D.grad_quad(self, Vector3(X_MAX * 0.5, FLOOR + 2.8, -9.5), Vector2(52.0, 8.6), Color(0.11, 0.15, 0.22), 0.30, false)
	# 前景画框
	Kit3D.fg_overhang_branch(self, Vector3(-0.6, FLOOR + 6.5, 2.25), 4.4, 1.0, _mat["bark_fg"], 8171, &"FgBranchEastL")
	Kit3D.fg_overhang_branch(self, Vector3(22.0, FLOOR + 6.8, 2.32), 4.6, -1.0, _mat["bark_fg"], 8172, &"FgBranchEastMid")
	Kit3D.fg_overhang_branch(self, Vector3(X_MAX + 0.6, FLOOR + 7.2, 2.25), 4.2, -1.0, _mat["bark_fg"], 8173, &"FgBranchEastR")
	for fx in [4.5, 19.2, 31.8]:
		add_rock(Vector3(fx, _terrain_y(fx) - 0.45, 2.02), Vector3(1.5, 1.08, 0.52), "rock", 8180 + int(fx), false, 0.32, false, StringName("FgEastRock_%d" % int(fx)))
	Kit3D.snow_particles(self, Vector3(X_MAX * 0.5, 4.8, 0.2), Vector3(20.0, 3.4, 4.6), 100)


func _setup_interactions_and_spawn() -> void:
	# 逻辑分区：诊所门前区记为 clinic，其余为 east
	register_zone_room(7.4, 16.6, -2.0, 8.0, &"clinic")
	register_zone_room(0.0, 7.4, -2.0, 8.0, &"east")
	register_zone_room(16.6, X_MAX, -2.0, 8.0, &"east")
	register_edge_exit("left", X_MIN + 0.55, &"square", &"from_east")
	register_edge_exit("right", X_MAX - 0.55, &"lamp", &"from_east")
	add_locked_door(Vector3(CLINIC_DOOR_X, FLOOR + 0.9, DEPTH), "检查诊所大门", "诊所今晚已经歇业，门锁着，窗内一片漆黑。", 1.55, &"clinic")
	add_door(Vector3(SHAFT_WELL_X, _terrain_y(SHAFT_WELL_X) + 0.9, DEPTH), "掀开井盖下入井道", &"shaft", &"from_east", 1.55)

	var sx := 2.2
	var face := 1
	match Game.spawn_id:
		&"from_lamp", &"east":
			sx = X_MAX - 2.2
			face = -1
		&"from_shaft":
			sx = SHAFT_WELL_X
			face = 1
		&"from_square", &"default":
			sx = 2.2
			face = 1
		_:
			sx = 2.2
			face = 1

	set_player_spawn(
		Vector3(sx, _terrain_y(sx) + 0.18, DEPTH),
		[
			[Vector3(5.8, 3.2, -0.4), Color(1.08, 0.86, 0.54), 5.4],
			[Vector3(28.6, 3.6, -0.4), Color(1.08, 0.86, 0.54), 5.4],
		],
		-3.2, -3.0, X_MAX + 3.0, Color(0.73, 0.77, 0.84), face)
