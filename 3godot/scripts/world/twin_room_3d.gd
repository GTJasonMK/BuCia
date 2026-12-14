extends BuchaSliceBase
## 双屋（twin）+ 远景伊蕾娜公寓（flat）+ 远景巴德别特院子（yard）。
## 深度参考原作手绘背景 `assets/art/reference/backgrounds/twin_houses.png`（宽 32m）：
## - 西栋（X=4.6..12.8）：青灰/青绿刷漆单层带正面山墙与侧门廊的老木屋（空屋，门 F 进 attic）
## - 东栋（X=16.2..24.8）：深褐双层带二楼外挑阳台与暖光窗格的安德莉娅木屋（暖炉，门 F 进 kiln）
## - 两栋建筑轮廓、层数、色彩、灯光截然不同，绝不复制粘贴同款模板
## - 后景左（Z=-10.6）：多层分格窗户的伊蕾娜公寓楼（flat，几格微光，不可进入）
## - 后景右（Z=-8.4）：扫雪木篱笆与冬树的巴德别特院子（yard，远景层次，不可进入）。

const FLOOR := 0.0
const X_MIN := 0.0
const X_MAX := 32.0
const ATTIC_DOOR_X := 11.2
const KILN_DOOR_X := 20.5


func _ready() -> void:
	_boot_slice(&"twin", "BUCHA_TWIN_SHOT")
	setup_outdoor_env(
		"winter_evening",
		Color(0.10, 0.14, 0.21), 9.0, 34.0,
		Color(0.26, 0.32, 0.42), 0.68, 0.26, Vector3(-34.0, -18.0, 6.0), 0.015)

	_build_twin_lane_ground()
	_build_west_empty_house_facade()
	_build_east_kiln_house_facade()
	_build_far_flat_and_yard()
	_build_lane_props_and_foreground()
	_setup_interactions_and_spawn()

	_shot_points = [
		[8.6, _terrain_y(8.6) + 0.2, "twin_01_empty_house.png"],
		[15.4, _terrain_y(15.4) + 0.2, "twin_02_both_and_flat.png"],
		[22.4, _terrain_y(22.4) + 0.2, "twin_03_kiln_yard.png"],
	]
	_finish_slice(Rect2(-1.0, -0.6, X_MAX + 2.0, 12.2), 2.75, 15.8)


func _terrain_y(x: float) -> float:
	return 0.12 * sin(x * 0.28)


func _build_twin_lane_ground() -> void:
	Kit3D.terrain_ribbon(self, -2.0, X_MAX + 2.5, Callable(self, "_terrain_y"), -4.4, 1.15, -2.8, _mat["snow"], _mat["soil"], 8901, 0.26, 0.18, true, &"TwinSnowLane")
	# 压实的住宅巷道雪砾路带
	add_block(-1.5, X_MAX - 1.5, -0.06, 0.04, -0.85, 0.92, "asphalt", &"TwinTrack", false, 0.01)
	add_block(-6.0, X_MAX + 12.0, -1.8, -0.08, -24.0, -4.2, "snow_solid", &"TwinBackSnow", false, 0.0)
	add_invisible_wall(X_MAX - 0.8, -1.0, 8.0, &"TwinEastStop")


func _build_west_empty_house_facade() -> void:
	# 西栋：青灰/褪色青绿单层木屋（参考 twin_houses.png 左栋）——空置冷清，仅阁楼小窗微泛冷灰
	var y0 := _terrain_y(8.6)
	Kit3D.east_euro_building(self, {
		"name": "TwinEmptyHouseWest",
		"x0": 4.4, "x1": 12.6, "y0": y0, "zf": -1.75, "zb": -5.4,
		"plinth_h": 0.54, "floor1_h": 2.78, "floor2_h": 0.0, "ridge_h": 2.35,
		"front_gable": true,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["siding_teal"],
		"mat_wall2": _mat["plaster_blue"],
		"mat_trim": _mat["wood_grey"],
		"mat_roof": _mat["roof_grey"],
		"mat_door": _mat["wood_grey"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_cold"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["rust_pipe"],
		"chimney": true, "chimney_x_rel": 0.20,
		"door_x": ATTIC_DOOR_X, "door_steps": 2, "door_awning": false,
		"porch": true, "porch_x0": 9.8, "porch_x1": 12.5, "porch_depth": 1.05, "porch_h": 2.48,
		"windows": [
			{"x": 6.0, "y": 1.85, "size": Vector2(1.04, 1.32), "lit": false, "mx": 1, "my": 2},
			{"x": 8.2, "y": 1.85, "size": Vector2(1.04, 1.32), "lit": false, "mx": 1, "my": 2},
		],
		"downspout": true, "downspout_left": true,
	})
	Kit3D.wooden_fence_run(self, 2.2, 9.4, Callable(self, "_terrain_y"), -1.18, 0.96, _mat["wood_grey"], 8911, &"TwinWestFence")


func _build_east_kiln_house_facade() -> void:
	# 东栋：深褐老木双层住宅 + 二楼外挑木阳台（参考 twin_houses.png 右栋）——安德莉娅家暖炉，温暖亮窗！
	var y0 := _terrain_y(20.5)
	Kit3D.east_euro_building(self, {
		"name": "TwinKilnHouseEast",
		"x0": 16.4, "x1": 24.8, "y0": y0, "zf": -1.85, "zb": -5.6,
		"plinth_h": 0.58, "floor1_h": 2.75, "floor2_h": 2.55, "ridge_h": 2.05,
		"front_gable": false,
		"mat_plinth": _mat["brick_old"],
		"mat_wall1": _mat["wood"],
		"mat_wall2": _mat["dark_wood"],
		"mat_trim": _mat["dark_wood"],
		"mat_roof": _mat["roof_clay"],
		"mat_door": _mat["wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_warm"],
		"mat_shutter": _mat["dark_wood"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["rust_pipe"],
		"chimney": true, "chimney_x_rel": -0.22,
		"door_x": KILN_DOOR_X, "door_steps": 3, "door_awning": false,
		"porch": true, "porch_x0": 18.8, "porch_x1": 22.2, "porch_depth": 1.12, "porch_h": 2.68,
		"windows": [
			{"x": 17.8, "y": 1.88, "size": Vector2(1.06, 1.28), "lit": true, "shutters": true, "light_energy": 1.45, "light_range": 5.2, "mx": 1, "my": 1},
			{"x": 23.2, "y": 1.88, "size": Vector2(1.06, 1.28), "lit": true, "shutters": true, "light_energy": 1.35, "light_range": 4.8, "mx": 1, "my": 1},
			{"x": 18.0, "y": 4.72, "size": Vector2(1.02, 1.24), "lit": false, "mx": 1, "my": 1},
			{"x": 20.5, "y": 4.72, "size": Vector2(1.12, 1.42), "lit": true, "light_energy": 1.05, "light_range": 4.6, "mx": 2, "my": 1},
			{"x": 23.0, "y": 4.72, "size": Vector2(1.02, 1.24), "lit": false, "mx": 1, "my": 1},
		],
		"downspout": true, "downspout_left": false,
	})
	# 二楼外挑木阳台栏杆（强化与西栋单层木屋的轮廓差异！）
	add_block(18.7, 22.3, y0 + 3.22, y0 + 3.40, -1.85, -0.78, "dark_wood", &"KilnBalconyDeck", false, 0.015)
	Kit3D.wooden_fence_run(self, 18.75, 22.25, func(_v: float) -> float: return y0 + 3.40, -0.82, 0.92, _mat["dark_wood"], 8915, &"KilnBalconyRail")
	Kit3D.prop(self, "wooden_lantern_01", Vector3(KILN_DOOR_X - 1.15, y0 + 0.24, -1.02), 10.0, 1.0, "KilnPorchLantern")
	Kit3D.omni(self, Vector3(KILN_DOOR_X, y0 + 2.25, -0.95), Color(1.22, 0.84, 0.44), 1.9, 5.8)
	Kit3D.prop(self, "wooden_crate_01", Vector3(17.1, y0, -1.42), 18.0, 0.85, "KilnWoodBox")


func _build_far_flat_and_yard() -> void:
	# 远景逻辑房间 1：伊蕾娜的公寓（flat）——四层多层窗格立面 + 混凝土阳台 + 两扇微光窗（不可进入）
	var fx := 14.5
	var fz := -11.4
	add_block(fx - 5.2, fx + 5.2, -0.4, 11.4, fz - 4.2, fz, "concrete", &"IrenaFlatBody", false, 0.03)
	add_block(fx - 5.35, fx + 5.35, 11.35, 11.95, fz - 4.35, fz + 0.15, "stone_wall", &"IrenaFlatParapet", false, 0.025)
	for fl in 4:
		var wy := 1.85 + float(fl) * 2.55
		# 楼层横线脚
		add_block(fx - 5.3, fx + 5.3, wy - 1.05, wy - 0.90, fz - 0.1, fz + 0.14, "stone_wall", StringName("FlatBand_%d" % fl), false, 0.015)
		for col in 4:
			var wx := lerpf(fx - 3.6, fx + 3.6, float(col) / 3.0)
			var is_lit := (fl == 2 and col == 1) or (fl == 1 and col == 3)
			var gmat: Material = _mat["glass_soft"] if is_lit else _mat["glass_dark"]
			Kit3D.window_assembly(self, Vector3(wx, wy, fz + 0.04), Vector2(1.18, 1.38), _mat["dark_wood"], gmat, 1, 1, null, StringName("FlatWin_%d_%d" % [fl, col]))
			if col == 1 or col == 2:
				# 混凝土小阳台挑板
				add_block(wx - 0.82, wx + 0.82, wy - 0.86, wy - 0.72, fz, fz + 0.65, "concrete", StringName("FlatBalc_%d_%d" % [fl, col]), false, 0.012)
	Kit3D.omni(self, Vector3(fx - 1.2, 7.0, fz + 1.2), Color(1.06, 0.80, 0.48), 1.4, 7.5)

	# 远景逻辑房间 2：巴德别特的院子（yard）——东后方扫雪木篱院落、冬季枯树与远景矮棚（不可进入）
	add_block(25.2, 33.4, -0.2, 0.06, -12.0, -5.0, "cobble_wet", &"BadbetSweptYard", false, 0.0)
	Kit3D.wooden_fence_run(self, 25.0, 32.8, func(_v: float) -> float: return 0.0, -5.4, 1.48, _mat["wood_grey"], 8941, &"BadbetYardFence")
	Kit3D.dead_tree(self, Vector3(28.4, 0.0, -7.8), 7.8, _mat["bark"], _mat["snow_solid"], 8942, &"BadbetYardTree")
	add_block(29.8, 33.8, 0.0, 3.1, -11.4, -8.8, "siding", &"BadbetYardShed", false, 0.02)
	Kit3D.put_mesh(self, Kit3D.gable_roof_mesh(4.2, 2.8, 1.35, 0.25, 0.25, 0.10), Vector3(31.8, 3.08, -10.1), _mat["roof_grey"], &"BadbetShedRoof", false)
	# 东端不可越过的低木篱边界
	Kit3D.wooden_fence_run(self, 25.6, X_MAX - 0.5, Callable(self, "_terrain_y"), -1.45, 1.15, _mat["wood_grey"], 8948, &"TwinEastFence")


func _build_lane_props_and_foreground() -> void:
	add_street_lamp(Vector3(14.5, _terrain_y(14.5), -1.18), 1, 2.15, 8.8, Color(1.12, 0.84, 0.48), "TwinCenterLamp")
	Kit3D.prop(self, "painted_wooden_bench", Vector3(13.8, _terrain_y(13.8), -1.52), 0.0, 0.92, "TwinBench")
	Kit3D.prop(self, "Barrel_02", Vector3(25.8, _terrain_y(25.8), -1.65), -14.0, 0.94, "TwinEastBarrel")
	Kit3D.dead_tree(self, Vector3(2.4, _terrain_y(2.4), -2.85), 6.8, _mat["bark"], _mat["snow_solid"], 8951, &"TwinWestTree")
	Kit3D.dead_tree(self, Vector3(27.2, _terrain_y(27.2), -2.65), 7.4, _mat["bark"], _mat["snow_solid"], 8952, &"TwinEastTree")
	# 远林与山脊
	Kit3D.far_forest_band(self, _pines, -8.0, X_MAX + 12.0, -0.3, -21.0, -13.5, 18, 12.0, 19.5, Color(0.17, 0.22, 0.30), false, null, 8961)
	add_far_ridges(-18.0, X_MAX + 22.0, 0.0, 8970, 4)
	Kit3D.grad_quad(self, Vector3(X_MAX * 0.5, 3.2, -9.6), Vector2(46.0, 9.6), Color(0.11, 0.15, 0.22), 0.28, false)
	# 前景画框
	Kit3D.fg_overhang_branch(self, Vector3(-0.6, 6.8, 2.28), 4.8, 1.0, _mat["bark_fg"], 8981, &"FgTwinBrL")
	Kit3D.fg_overhang_branch(self, Vector3(X_MAX + 0.6, 6.8, 2.28), 4.8, -1.0, _mat["bark_fg"], 8982, &"FgTwinBrR")
	Kit3D.winter_shrub(self, Vector3(7.4, _terrain_y(7.4) - 0.10, 1.92), _mat["bark_fg"], _mat["snow_solid"], 8991, 0.90, &"FgTwinShrubL")
	Kit3D.winter_shrub(self, Vector3(23.6, _terrain_y(23.6) - 0.10, 1.92), _mat["bark_fg"], _mat["snow_solid"], 8992, 0.92, &"FgTwinShrubR")
	Kit3D.snow_particles(self, Vector3(X_MAX * 0.5, 5.2, 0.2), Vector3(18.0, 3.6, 4.6), 95)


func _setup_interactions_and_spawn() -> void:
	# 远景逻辑房间 flat / yard 不可进入，但在双屋东望/中望时同步标记可辨识的远景记录
	Game.reveal_room(&"flat")
	Game.reveal_room(&"yard")
	register_edge_exit("left", X_MIN + 0.55, &"night", &"from_twin")
	add_door(Vector3(ATTIC_DOOR_X, _terrain_y(ATTIC_DOOR_X) + 0.9, DEPTH), "进入空屋", &"attic", &"default", 1.45)
	add_door(Vector3(KILN_DOOR_X, _terrain_y(KILN_DOOR_X) + 0.9, DEPTH), "进入安德莉娅家（暖炉）", &"kiln", &"default", 1.45)
	add_locked_door(Vector3(27.8, _terrain_y(27.8) + 0.9, DEPTH), "远望巴德别特的院子", "木篱笆后面是巴德别特家的院子与伊蕾娜的公寓楼，今晚过不去。", 1.85, &"yard")

	var sx := 2.2
	var face := 1
	match Game.spawn_id:
		&"from_attic":
			sx = ATTIC_DOOR_X
			face = 1
		&"from_kiln":
			sx = KILN_DOOR_X
			face = -1
		&"from_night", &"default":
			sx = 2.2
			face = 1
		_:
			sx = 2.2
			face = 1

	set_player_spawn(
		Vector3(sx, _terrain_y(sx) + 0.18, DEPTH),
		[
			[Vector3(14.5, 3.2, -0.6), Color(1.10, 0.86, 0.52), 5.6],
			[Vector3(KILN_DOOR_X, 2.0, -0.8), Color(1.20, 0.84, 0.46), 5.8],
		],
		-3.2, -3.0, X_MAX + 3.0, Color(0.74, 0.78, 0.84), face)
