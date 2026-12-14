extends BuchaSliceBase
## 罗琳达宅邸（manor）。
## 核心构图：社区中最完整、体量宏大、富有生活气息的东欧大家宅（宽 28m）：
## - 高规格双层大宅：厚重石砌台基、红砖与暖灰抹灰立面分区、中轴正面山墙门廊+双侧翼楼、双对称砖石烟囱
## - 宽阔庭院前道、整排砖柱锻铁围栏、温暖明亮的门灯与二层透暖窗光（明显有人居住，区别于办事处的冷白）
## - 西端返回主街西（west），东端经侧院锻铁园门通往宅邸后园（garden）。

const FLOOR := 0.0
const X_MIN := 0.0
const X_MAX := 28.0
const MANOR_DOOR_X := 14.0
const GARDEN_GATE_X := 25.4


func _ready() -> void:
	_boot_slice(&"manor", "BUCHA_MANOR_SHOT")
	setup_outdoor_env(
		"winter_evening",
		Color(0.11, 0.14, 0.21), 9.0, 32.0,
		Color(0.28, 0.33, 0.42), 0.72, 0.26, Vector3(-34.0, -18.0, 6.0), 0.015)

	_build_courtyard_ground()
	_build_lorinda_mansion()
	_build_iron_perimeter_and_yard()
	_build_backdrop_and_foreground()
	_setup_interactions_and_spawn()

	_shot_points = [
		[4.6, FLOOR + 0.2, "manor_01_west_gate.png"],
		[MANOR_DOOR_X, FLOOR + 0.2, "manor_02_grand_facade.png"],
		[23.2, FLOOR + 0.2, "manor_03_garden_path.png"],
	]
	_finish_slice(Rect2(-1.0, -0.5, X_MAX + 2.0, 11.4), 2.75, 15.6)


func _ground_y(_x: float) -> float:
	return FLOOR


func _build_courtyard_ground() -> void:
	add_block(X_MIN - 3.0, X_MAX + 3.0, -2.5, FLOOR - 0.06, -6.5, 1.6, "soil", &"ManorSub", true, 0.0)
	add_block(X_MIN - 2.0, X_MAX + 2.0, FLOOR - 0.08, FLOOR, -2.4, 0.96, "pave", &"ManorDriveway", true, 0.012)
	add_block(X_MIN - 2.0, X_MAX + 2.0, FLOOR - 0.06, FLOOR + 0.045, 0.96, 1.54, "stone_wall", &"ManorFrontCurb", true, 0.014)
	add_block(X_MIN - 2.0, X_MAX + 2.0, FLOOR - 0.04, FLOOR + 0.03, -6.2, -2.4, "snow_solid", &"ManorLawnSnow", false, 0.0)
	# 通往大门的石板小径
	add_block(MANOR_DOOR_X - 1.45, MANOR_DOOR_X + 1.45, FLOOR - 0.02, FLOOR + 0.05, -2.85, 0.65, "cobble", &"DoorStonePath", false, 0.012)


func _build_lorinda_mansion() -> void:
	# 宅邸主建筑由“中轴三层凸出山墙主楼 + 左右两翼双层厢房”组成，气势远超普通木屋！
	# 左翼厢房
	Kit3D.east_euro_building(self, {
		"name": "ManorWingWest",
		"x0": 6.4, "x1": 11.4, "y0": FLOOR, "zf": -2.75, "zb": -6.8,
		"plinth_h": 0.78, "floor1_h": 3.05, "floor2_h": 2.65, "ridge_h": 1.85,
		"front_gable": false,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["brick_red"],
		"mat_wall2": _mat["plaster_beige"],
		"mat_trim": _mat["stone_wall"],
		"mat_roof": _mat["roof_clay"],
		"mat_door": _mat["dark_wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_warm"],
		"mat_shutter": _mat["dark_wood"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["iron_dark"],
		"chimney": true, "chimney_x_rel": -0.25,
		"windows": [
			{"x": 8.9, "y": 2.25, "size": Vector2(1.24, 1.52), "lit": true, "shutters": true, "light_energy": 1.15, "light_range": 4.8, "mx": 2, "my": 2},
			{"x": 8.9, "y": 5.10, "size": Vector2(1.18, 1.44), "lit": false, "shutters": true, "mx": 2, "my": 1},
		],
		"downspout": true, "downspout_left": true,
	})
	# 右翼厢房
	Kit3D.east_euro_building(self, {
		"name": "ManorWingEast",
		"x0": 16.6, "x1": 21.6, "y0": FLOOR, "zf": -2.75, "zb": -6.8,
		"plinth_h": 0.78, "floor1_h": 3.05, "floor2_h": 2.65, "ridge_h": 1.85,
		"front_gable": false,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["brick_red"],
		"mat_wall2": _mat["plaster_beige"],
		"mat_trim": _mat["stone_wall"],
		"mat_roof": _mat["roof_clay"],
		"mat_door": _mat["dark_wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_soft"],
		"mat_shutter": _mat["dark_wood"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["iron_dark"],
		"chimney": true, "chimney_x_rel": 0.25,
		"windows": [
			{"x": 19.1, "y": 2.25, "size": Vector2(1.24, 1.52), "lit": false, "shutters": true, "mx": 2, "my": 2},
			{"x": 19.1, "y": 5.10, "size": Vector2(1.18, 1.44), "lit": true, "shutters": true, "light_energy": 1.05, "light_range": 4.6, "mx": 2, "my": 1},
		],
		"downspout": true, "downspout_left": false,
	})
	# 居中凸出正面山墙主门楼（含石砌柱廊门厅与高挑大门）
	Kit3D.east_euro_building(self, {
		"name": "ManorCenterPavilion",
		"x0": 11.2, "x1": 16.8, "y0": FLOOR, "zf": -2.25, "zb": -7.0,
		"plinth_h": 0.82, "floor1_h": 3.25, "floor2_h": 2.85, "ridge_h": 2.55,
		"front_gable": true,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["plaster_beige"],
		"mat_wall2": _mat["brick_red"],
		"mat_trim": _mat["stone_wall"],
		"mat_roof": _mat["roof_clay"],
		"mat_door": _mat["dark_wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_warm"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["iron_dark"],
		"chimney": false,
		"door_x": MANOR_DOOR_X, "door_size": Vector2(1.52, 2.58), "door_steps": 3, "door_awning": false,
		"porch": true, "porch_x0": 12.2, "porch_x1": 15.8, "porch_depth": 1.15, "porch_h": 3.25,
		"windows": [
			{"x": MANOR_DOOR_X, "y": 5.35, "size": Vector2(1.48, 1.62), "lit": true, "light_energy": 1.25, "light_range": 5.2, "mx": 2, "my": 2},
		],
		"downspout": false,
	})
	# 门廊双侧暖光门灯（清晰传达有人居住的温暖宅邸感）
	Kit3D.prop(self, "wooden_lantern_01", Vector3(MANOR_DOOR_X - 1.35, FLOOR + 0.24, -1.28), 8.0, 1.05, "ManorPorchLampL")
	Kit3D.prop(self, "wooden_lantern_01", Vector3(MANOR_DOOR_X + 1.35, FLOOR + 0.24, -1.28), -8.0, 1.05, "ManorPorchLampR")
	Kit3D.omni(self, Vector3(MANOR_DOOR_X, FLOOR + 2.65, -1.25), Color(1.22, 0.86, 0.46), 2.5, 7.6)
	Kit3D.dust_particles(self, Vector3(MANOR_DOOR_X, FLOOR + 2.2, -1.1), Vector3(2.2, 1.2, 1.1), 28, Color(1.0, 0.84, 0.56, 0.34))


func _build_iron_perimeter_and_yard() -> void:
	# 整排低石墙 + 锻铁尖顶围栏，只在主门径与东侧园门留口
	add_block(0.8, 12.0, FLOOR, 0.58, -1.65, -1.25, "stone_wall", &"ManorWallW", false, 0.02)
	Kit3D.iron_fence_run(self, 0.9, 11.9, func(_v: float) -> float: return FLOOR + 0.58, -1.45, 1.32, _mat["iron_dark"], _mat["brick_red"], 3.6, &"ManorIronW")
	add_block(16.0, 23.6, FLOOR, 0.58, -1.65, -1.25, "stone_wall", &"ManorWallE", false, 0.02)
	Kit3D.iron_fence_run(self, 16.1, 23.5, func(_v: float) -> float: return FLOOR + 0.58, -1.45, 1.32, _mat["iron_dark"], _mat["brick_red"], 3.6, &"ManorIronE")
	# 庭院主道入口大门柱 + 东侧通往后园的拱门柱
	for gx in [12.1, 15.9, 23.8, 26.8]:
		add_block(gx - 0.32, gx + 0.32, FLOOR, 2.38, -1.78, -1.12, "brick_red", StringName("YardPier_%d" % int(gx * 10)), false, 0.024)
		add_block(gx - 0.40, gx + 0.40, 2.35, 2.56, -1.86, -1.04, "stone_wall", StringName("YardCap_%d" % int(gx * 10)), false, 0.02)
	Kit3D.prop(self, "large_iron_gate", Vector3(GARDEN_GATE_X, FLOOR, -1.45), 14.0, 0.72, "GardenSideGate")
	# 庭院冬季树木与考究设施
	add_street_lamp(Vector3(4.8, FLOOR, -0.92), 1, 2.35, 9.0, Color(1.16, 0.86, 0.50), "ManorLampW")
	add_street_lamp(Vector3(22.6, FLOOR, -0.92), 1, 2.15, 8.6, Color(1.14, 0.84, 0.48), "ManorLampE")
	Kit3D.dead_tree(self, Vector3(3.4, FLOOR, -3.25), 7.2, _mat["bark"], _mat["snow_solid"], 8501, &"ManorTreeW")
	Kit3D.dead_tree(self, Vector3(24.4, FLOOR, -3.65), 6.8, _mat["bark"], _mat["snow_solid"], 8502, &"ManorTreeE")
	Kit3D.prop(self, "painted_wooden_bench", Vector3(8.4, FLOOR, -1.02), 0.0, 0.96, "ManorBench")
	Kit3D.prop(self, "planter_box_01", Vector3(11.4, FLOOR, -1.05), 0.0, 1.05, "ManorPlanterL")
	Kit3D.prop(self, "planter_box_01", Vector3(16.6, FLOOR, -1.05), 0.0, 1.05, "ManorPlanterR")
	Kit3D.prop(self, "covered_car", Vector3(3.6, FLOOR, -2.55), 82.0, 0.92, "ManorParkedCar")


func _build_backdrop_and_foreground() -> void:
	Kit3D.far_forest_band(self, _pines, -8.0, X_MAX + 10.0, FLOOR - 0.2, -16.5, -9.2, 14, 10.5, 16.5, Color(0.24, 0.30, 0.38), true, _mat["snow_solid"], 8521)
	Kit3D.far_town_silhouettes(self, -10.0, 10.0, FLOOR, -14.2, Color(0.14, 0.18, 0.25), 8522, &"ManorTownWest")
	add_far_ridges(-18.0, X_MAX + 20.0, FLOOR, 8530, 4)
	Kit3D.grad_quad(self, Vector3(X_MAX * 0.5, FLOOR + 2.8, -9.8), Vector2(44.0, 8.6), Color(0.11, 0.15, 0.22), 0.28, false)
	# 前景画框
	Kit3D.fg_overhang_branch(self, Vector3(-0.6, 6.8, 2.28), 4.8, 1.0, _mat["bark_fg"], 8541, &"FgBranchMnL")
	Kit3D.fg_overhang_branch(self, Vector3(X_MAX + 0.6, 6.8, 2.28), 4.8, -1.0, _mat["bark_fg"], 8542, &"FgBranchMnR")
	Kit3D.winter_shrub(self, Vector3(6.8, FLOOR - 0.10, 1.94), _mat["bark_fg"], _mat["snow_solid"], 8551, 0.95, &"FgMnShrubL")
	Kit3D.winter_shrub(self, Vector3(20.6, FLOOR - 0.10, 1.94), _mat["bark_fg"], _mat["snow_solid"], 8552, 0.92, &"FgMnShrubR")
	Kit3D.snow_particles(self, Vector3(X_MAX * 0.5, 5.0, 0.2), Vector3(16.0, 3.6, 4.4), 95)


func _setup_interactions_and_spawn() -> void:
	register_edge_exit("left", X_MIN + 0.55, &"west", &"from_manor")
	register_edge_exit("right", X_MAX - 0.55, &"garden", &"from_manor")
	add_locked_door(Vector3(MANOR_DOOR_X, FLOOR + 0.9, DEPTH), "叩响罗琳达宅邸大门", "门廊暖灯亮着，宅邸大门紧闭，夜深不便贸然打扰。", 1.65, &"manor")
	add_door(Vector3(GARDEN_GATE_X, FLOOR + 0.9, DEPTH), "前往宅邸后园", &"garden", &"from_manor", 1.55)

	var sx := 2.2
	var face := 1
	match Game.spawn_id:
		&"from_garden", &"east":
			sx = X_MAX - 2.2
			face = -1
		&"from_west", &"default":
			sx = 2.2
			face = 1
		_:
			sx = 2.2
			face = 1

	set_player_spawn(
		Vector3(sx, FLOOR + 0.16, DEPTH),
		[
			[Vector3(4.8, 3.2, -0.4), Color(1.12, 0.88, 0.54), 5.6],
			[Vector3(MANOR_DOOR_X, 2.4, -0.8), Color(1.20, 0.88, 0.50), 6.2],
			[Vector3(22.6, 3.2, -0.4), Color(1.10, 0.86, 0.52), 5.4],
		],
		-3.2, -3.0, X_MAX + 3.0, Color(0.76, 0.78, 0.84), face)
