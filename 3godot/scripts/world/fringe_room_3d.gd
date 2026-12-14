extends BuchaSliceBase
## 林缘（fringe）。
## 核心构图：荒野松林收到东欧小镇边缘的过渡切片（宽 26m）：
## - 西段：厚雪林缘、密集枯树与针叶林、雪中残桩
## - 中段：积雪逐渐压实过渡为带车辙的冻土乡道，出现半埋木篱、歪斜旧电线杆
## - 东段：林木稀疏散开，远景首次浮现小镇第一批坡顶民居剪影与远处昏黄孤灯微光

const X_MIN := 0.0
const X_MAX := 26.0


func _ready() -> void:
	_boot_slice(&"fringe", "BUCHA_FRINGE_SHOT")
	setup_outdoor_env(
		"moonlit_golf",
		Color(0.11, 0.15, 0.22), 9.0, 30.0,
		Color(0.30, 0.36, 0.46), 0.74, 0.28, Vector3(-32.0, -18.0, 6.0), 0.015)

	_build_transition_ground()
	_build_forest_to_road_dressing()
	_build_first_town_glimpse()
	_build_foreground_and_sky()
	_setup_exits_and_spawn()

	_shot_points = [
		[4.2, _terrain_y(4.2) + 0.2, "fringe_01_woods.png"],
		[13.0, _terrain_y(13.0) + 0.2, "fringe_02_road_transition.png"],
		[21.6, _terrain_y(21.6) + 0.2, "fringe_03_town_glimpse.png"],
	]
	_finish_slice(Rect2(-1.0, -0.55, X_MAX + 2.0, 10.6))


func _terrain_y(x: float) -> float:
	# 西段厚雪微丘，东段平顺收敛为压实进镇路
	var fade := 1.0 - smoothstep(10.0, 22.0, x)
	return 0.32 * fade * (0.5 + 0.5 * sin(x * 0.45)) + 0.06 * sin(x * 0.9) * fade


func _build_transition_ground() -> void:
	# 西半段厚雪地形带 + 东半段压实冻土/雪砾过渡路面
	Kit3D.terrain_ribbon(self, -2.0, 13.8, Callable(self, "_terrain_y"), -4.2, 1.15, -2.8, _mat["snow"], _mat["rock_cliff"], 7601, 0.25, 0.22, false, &"SnowWestStrip")
	Kit3D.terrain_ribbon(self, 13.4, X_MAX + 2.5, Callable(self, "_terrain_y"), -4.2, 1.15, -2.8, _mat["asphalt"], _mat["soil"], 7602, 0.25, 0.14, false, &"PackedRoadStrip")
	Kit3D.terrain_collision(self, -2.0, X_MAX + 2.5, Callable(self, "_terrain_y"), -3.8, 1.25, 0.75, 0.70, &"FringeGroundCol")
	# 后排延展雪原底板
	add_block(-6.0, X_MAX + 12.0, -1.6, -0.05, -26.0, -3.9, "snow_solid", &"BackSnowField", false, 0.0)


func _build_forest_to_road_dressing() -> void:
	# 西密东疏的林缘节奏
	Kit3D.dead_tree(self, Vector3(2.8, _terrain_y(2.8), -2.4), 7.8, _mat["bark"], _mat["snow_solid"], 7611, &"FringeDeadA")
	Kit3D.dead_tree(self, Vector3(7.4, _terrain_y(7.4), -3.2), 6.4, _mat["bark"], _mat["snow_solid"], 7612, &"FringeDeadB")
	Kit3D.dead_tree(self, Vector3(13.8, _terrain_y(13.8), -3.6), 5.6, _mat["bark"], _mat["snow_solid"], 7613, &"FringeDeadC")
	# 树苗与雪堆沿西段分布
	if not _saplings.is_empty():
		for sx in [1.4, 4.9, 9.2, 12.0, 16.2]:
			Kit3D.pine(self, _saplings[int(sx) % _saplings.size()], Vector3(sx, _terrain_y(sx), -2.35), 1.65 + 0.35 * fmod(sx, 2.0), true, Color(0.42, 0.50, 0.54), true, _mat["snow_solid"], 0.35, 0.06, 0.45)
	for bx in [3.8, 8.6, 15.4, 20.6]:
		Kit3D.winter_shrub(self, Vector3(bx, _terrain_y(bx), -1.95), _mat["bark"], _mat["snow_solid"], 7630 + int(bx), 0.95, StringName("FringeShrub_%d" % int(bx)))
	# 中段开始出现人工痕迹：残破木篱、旧木界桩、歪斜电杆与向镇内延伸的电线
	Kit3D.wooden_fence_run(self, 12.6, 21.8, Callable(self, "_terrain_y"), -1.92, 0.98, _mat["wood_grey"], 7641, &"FringeWoodFence")
	Kit3D.prop_group(self, "modular_electricity_poles", "preset_01_", Vector3(-2.5, 0, 0), Vector3(17.2, _terrain_y(17.2), -2.85), 6.0, 1.0, "FringePoleA")
	Kit3D.catenary_cable(self, Vector3(17.2, 6.0, -2.85), Vector3(28.0, 5.9, -2.75), 0.015, 0.70, _mat["iron_dark"], &"FringeCableToTown")
	# 路边半埋木桶与界石
	add_rock(Vector3(10.6, _terrain_y(10.6) + 0.32, -1.85), Vector3(0.55, 1.12, 0.48), "rock", 7651, false, 0.32, false, &"BoundaryStone")
	Kit3D.prop(self, "Barrel_02", Vector3(18.8, _terrain_y(18.8) - 0.04, -1.65), 14.0, 0.92, "FringeBarrel")
	Kit3D.prop(self, "wooden_crate_01", Vector3(19.6, _terrain_y(19.6) - 0.04, -1.78), -22.0, 0.85, "FringeCrate")


func _build_first_town_glimpse() -> void:
	# 东侧远景出现第一栋东欧镇缘老屋剪影（关着的外景，退在 Z=-7.8 之外，只露轮廓与远处孤灯微光）
	Kit3D.east_euro_building(self, {
		"name": "FirstTownHouseSilhouette",
		"x0": 21.5, "x1": 28.4, "y0": -0.05, "zf": -6.8, "zb": -10.4,
		"plinth_h": 0.55, "floor1_h": 2.75, "floor2_h": 0.0, "ridge_h": 2.05,
		"front_gable": true,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["siding"],
		"mat_wall2": _mat["peel"],
		"mat_trim": _mat["dark_wood"],
		"mat_roof": _mat["roof_grey"],
		"mat_door": _mat["dark_wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_soft"],
		"mat_snow": _mat["snow_solid"],
		"chimney": true, "chimney_x_rel": 0.25,
		"windows": [
			{"x": 24.4, "y": 1.85, "size": Vector2(0.95, 1.18), "lit": true, "light_energy": 0.65, "light_range": 4.2, "mx": 1, "my": 1},
		],
	})
	# 东端远处第一盏暖光提示（只照亮极近处，指向镇门方向）
	add_street_lamp(Vector3(24.2, _terrain_y(24.2), -1.75), 2, 1.65, 6.8, Color(1.12, 0.84, 0.48), "FringeFirstLamp")
	# 东方城镇屋脊远景剪影，逐渐接替西侧荒野松林
	Kit3D.far_town_silhouettes(self, 17.0, X_MAX + 16.0, 0.0, -14.5, Color(0.15, 0.19, 0.27), 7681, &"FringeTownHorizon")


func _build_foreground_and_sky() -> void:
	# 西段密林 → 东段疏林
	Kit3D.far_forest_band(self, _pines, -8.0, 14.5, -0.25, -10.5, -5.2, 13, 8.8, 14.5, Color(0.30, 0.37, 0.43), true, _mat["snow_solid"], 7701)
	Kit3D.far_forest_band(self, _pines, 14.5, X_MAX + 8.0, -0.25, -13.5, -8.8, 5, 9.0, 13.5, Color(0.24, 0.30, 0.38), true, _mat["snow_solid"], 7702)
	Kit3D.far_forest_band(self, _pines, -10.0, 20.0, -0.40, -19.5, -14.0, 14, 13.0, 19.5, Color(0.17, 0.22, 0.29), false, null, 7703)
	add_far_ridges(-16.0, X_MAX + 20.0, 0.0, 7720, 4)
	Kit3D.grad_quad(self, Vector3(13.0, 2.4, -10.2), Vector2(40.0, 8.2), Color(0.13, 0.17, 0.24), 0.30, false)
	# 前景画框：西侧垂枝 + 低雪岩
	Kit3D.fg_overhang_branch(self, Vector3(-0.6, 6.4, 2.25), 5.4, 1.0, _mat["bark_fg"], 7741, &"FgBranchW")
	Kit3D.fg_overhang_branch(self, Vector3(11.5, 6.8, 2.32), 4.0, -1.0, _mat["bark_fg"], 7742, &"FgBranchMid")
	add_rock(Vector3(6.2, -0.48, 2.02), Vector3(1.8, 1.35, 0.60), "rock", 7751, false, 0.32, false, &"FgRockA")
	Kit3D.winter_shrub(self, Vector3(17.8, -0.10, 1.92), _mat["bark_fg"], _mat["snow_solid"], 7752, 0.90, &"FgShrubE")
	Kit3D.snow_particles(self, Vector3(13.0, 4.6, 0.0), Vector3(16.0, 3.2, 4.4), 95)


func _setup_exits_and_spawn() -> void:
	register_edge_exit("left", X_MIN + 0.55, &"bridge", &"from_fringe")
	register_edge_exit("right", X_MAX - 0.55, &"gate", &"from_fringe")

	var sx := 2.2
	var face := 1
	match Game.spawn_id:
		&"from_gate", &"east":
			sx = X_MAX - 2.2
			face = -1
		&"from_bridge", &"default":
			sx = 2.2
			face = 1
		_:
			sx = 2.2
			face = 1

	set_player_spawn(
		Vector3(sx, _terrain_y(sx) + 0.18, DEPTH),
		[
			[Vector3(24.2, 3.2, -1.0), Color(1.10, 0.86, 0.54), 5.8],
		],
		-3.8, -3.0, X_MAX + 3.0, Color(0.74, 0.78, 0.85), face)
