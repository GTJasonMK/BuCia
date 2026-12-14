extends BuchaSliceBase
## 夜路（night）+ 博莱斯家和管口（boles）。
## 核心氛围场景（宽 54m，显著长于普通街道）：
## - 由西向东呈现「远离小镇灯火 → 陷入寒雾林道 → 路旁荒凉博莱斯锈管口 → 锈管东口斜坡岔道 → 遥见双屋孤灯」的完整节奏
## - 覆雪龟裂沥青过渡至冻土乡道，绝不机械重复相同树木与路灯
## - 博莱斯家（boles）：后景仅留漆黑住宅剪影，路侧突出粗大无暖光锈蚀管道入口（F 直通 pipe）
## - 东侧坡口（X=43.8）下接 mouth（锈管东口），实现地下与地面的自然立交汇合。

const X_MIN := 0.0
const X_MAX := 54.0
const BOLES_PIPE_X := 32.8
const MOUTH_DROP_X := 44.2


func _ready() -> void:
	_boot_slice(&"night", "BUCHA_NIGHT_SHOT")
	setup_outdoor_env(
		"dikhololo_night",
		Color(0.08, 0.11, 0.18), 7.5, 27.0,
		Color(0.20, 0.26, 0.36), 0.56, 0.26, Vector3(-28.0, 192.0, 0.0), 0.022)

	_build_long_night_road()
	_build_west_fading_town_edge()
	_build_dark_woodland_midsection()
	_build_boles_rust_pipe_station()
	_build_east_mouth_junction()
	_build_backdrop_and_foreground()
	_setup_interactions_and_spawn()

	_shot_points = [
		[6.5, _terrain_y(6.5) + 0.2, "night_01_fading_lamps.png"],
		[BOLES_PIPE_X, _terrain_y(BOLES_PIPE_X) + 0.2, "night_02_boles_pipe.png"],
		[47.5, _terrain_y(47.5) + 0.2, "night_03_to_twin.png"],
	]
	_finish_slice(Rect2(-1.0, -1.2, X_MAX + 2.0, 11.4))


func _terrain_y(x: float) -> float:
	# 长夜路自然缓起伏：西段平缓略降，中段博莱斯处微凹，东段缓升向双屋
	var wave := -0.45 * sin(clampf((x - 8.0) / 36.0, 0.0, 1.0) * PI)
	var micro := 0.08 * sin(x * 0.32) + 0.05 * cos(x * 0.67)
	return wave + micro


func _build_long_night_road() -> void:
	# 西段覆雪龟裂沥青 → 中东段冻土雪路
	Kit3D.terrain_ribbon(self, -2.0, 24.5, Callable(self, "_terrain_y"), -4.2, 1.15, -3.2, _mat["asphalt"], _mat["soil"], 8701, 0.28, 0.16, false, &"NightAsphalt")
	Kit3D.terrain_ribbon(self, 24.0, X_MAX + 2.5, Callable(self, "_terrain_y"), -4.2, 1.15, -3.2, _mat["snow"], _mat["rock_cliff"], 8702, 0.28, 0.18, false, &"NightSnowTrack")
	Kit3D.terrain_collision(self, -2.0, X_MAX + 2.5, Callable(self, "_terrain_y"), -3.8, 1.25, 0.85, 0.72, &"NightRoadCol")
	add_block(-6.0, X_MAX + 12.0, -2.4, -0.3, -24.0, -3.9, "snow_solid", &"NightBackSnow", false, 0.0)
	# 路面冷湿浅水洼（折射仅存的月光与远处微灯，呼应 street_night.png）
	for px in [5.4, 15.8, 26.4]:
		var pm := PlaneMesh.new()
		pm.size = Vector2(3.6, 1.25)
		Kit3D.put_mesh(self, pm, Vector3(px, _terrain_y(px) + 0.012, 0.12), _mat["puddle"], StringName("NightPuddle_%d" % int(px)), false)


func _build_west_fading_town_edge() -> void:
	# 离开办事处后门的最后两盏逐渐变暗的路灯，随后彻底步入荒暗
	add_street_lamp(Vector3(3.4, _terrain_y(3.4), -1.15), 2, 2.10, 8.2, Color(1.08, 0.82, 0.48), "NightLastLampA")
	add_street_lamp(Vector3(12.8, _terrain_y(12.8), -1.25), 2, 1.15, 5.8, Color(0.95, 0.72, 0.42), "NightDimLampB")
	# 一根斜歪熄灭的老电杆与断裂垂地电线，视觉上宣告“灯火到此为止”
	Kit3D.prop_group(self, "modular_electricity_poles", "preset_01_", Vector3(-2.5, 0, 0), Vector3(4.6, _terrain_y(4.6), -2.75), 0.0, 1.0, "NightPoleA")
	Kit3D.prop_group(self, "modular_electricity_poles", "preset_02_", Vector3(-4.5, 0, 0), Vector3(17.4, _terrain_y(17.4), -2.95), -8.0, 1.0, "NightPoleB")
	Kit3D.catenary_cable(self, Vector3(4.6, _terrain_y(4.6) + 5.9, -2.75), Vector3(17.4, _terrain_y(17.4) + 5.7, -2.95), 0.015, 0.95, _mat["iron_dark"], &"NightWireLast")
	Kit3D.catenary_cable(self, Vector3(17.4, _terrain_y(17.4) + 5.5, -2.95), Vector3(21.2, _terrain_y(21.2) + 0.08, -2.15), 0.014, 0.42, _mat["iron_dark"], &"NightWireSnapped")
	# 荒废木棚小剪影与残破木篱
	Kit3D.wooden_fence_run(self, 1.2, 11.4, Callable(self, "_terrain_y"), -2.05, 1.02, _mat["wood_grey"], 8711, &"NightWestFence")
	Kit3D.prop(self, "Barrel_02", Vector3(8.2, _terrain_y(8.2), -1.78), 14.0, 0.94, "NightEdgeBarrel")


func _build_dark_woodland_midsection() -> void:
	# 中段无灯深林区：非均匀节奏的枯树、倒木、冻岩与灌木，营造幽深孤寂感
	var tree_specs := [
		[15.2, -3.1, 8.2, 8721],
		[20.4, -2.4, 6.4, 8722],
		[24.8, -3.8, 9.0, 8723],
		[39.2, -2.8, 7.6, 8724],
		[48.4, -3.4, 6.8, 8725],
	]
	for ts in tree_specs:
		var tx: float = ts[0]
		Kit3D.dead_tree(self, Vector3(tx, _terrain_y(tx), float(ts[1])), float(ts[2]), _mat["bark"], _mat["snow_solid"], int(ts[3]), StringName("NightDeadTree_%d" % int(tx)))
	# 横倒在路边的风折枯干与覆雪孤岩
	var fy := _terrain_y(22.2)
	Kit3D.put_mesh(self, Kit3D.tapered_limb_mesh(
		PackedVector3Array([Vector3(21.0, fy + 0.16, -1.88), Vector3(22.6, fy + 0.22, -1.72), Vector3(24.2, fy + 0.10, -1.96)]),
		PackedFloat32Array([0.19, 0.15, 0.09]), 8, 8731, 0.16), Vector3.ZERO, _mat["bark"], &"NightFallenTrunk", true)
	for rx in [16.8, 26.2, 37.8, 46.5]:
		add_rock(Vector3(rx, _terrain_y(rx) + 0.18, -1.95), Vector3(1.15, 0.78, 0.85), "rock", 8740 + int(rx), false, 0.42, false, StringName("NightRock_%d" % int(rx)))
	for sx in [14.2, 18.8, 25.4, 29.2, 36.6, 41.2, 49.6]:
		Kit3D.winter_shrub(self, Vector3(sx, _terrain_y(sx), -1.85), _mat["bark"], _mat["snow_solid"], 8750 + int(sx), 0.96, StringName("NightShrub_%d" % int(sx)))


func _build_boles_rust_pipe_station() -> void:
	# 博莱斯家和管口（boles）：后景仅留漆黑住宅剪影，路侧核心是无暖光的粗大锈蚀管道入口！
	var by := _terrain_y(BOLES_PIPE_X)
	# 混凝土护基与挡土墙（托起粗锈管道）
	add_block(BOLES_PIPE_X - 2.4, BOLES_PIPE_X + 2.4, by - 0.4, by + 1.95, -3.45, -1.85, "concrete_crack", &"BolesConcreteHeadwall", false, 0.03)
	add_block(BOLES_PIPE_X - 2.6, BOLES_PIPE_X + 2.6, by + 1.90, by + 2.15, -3.55, -1.75, "concrete", &"BolesHeadwallCap", false, 0.02)
	# 粗大锈蚀管道主体（直径约 1.56m）+ 厚重法兰环 + 幽暗深邃管口内腔 + 旁侧锈铁阀门与支管
	Kit3D.rust_pipe_segment(self, Vector3(BOLES_PIPE_X, by + 0.88, -3.85), Vector3(BOLES_PIPE_X, by + 0.88, -1.42), 0.82, _mat["rust_pipe"], _mat["iron_dark"], true, &"BolesMainPipe")
	Kit3D.put_mesh(self, Kit3D.tapered_limb_mesh(PackedVector3Array([Vector3(BOLES_PIPE_X, by + 0.88, -1.52), Vector3(BOLES_PIPE_X, by + 0.88, -1.36)]), PackedFloat32Array([0.68, 0.68]), 14, 8761, 0.0), Vector3.ZERO, _mat["void"], &"BolesPipeBore", false)
	Kit3D.rust_pipe_segment(self, Vector3(BOLES_PIPE_X - 2.2, by + 0.45, -1.95), Vector3(BOLES_PIPE_X - 0.8, by + 0.65, -1.85), 0.24, _mat["rust_pipe"], _mat["iron_dark"], true, &"BolesSidePipe")
	Kit3D.prop_piece(self, "modular_pipes", "pipe_valve_large_metal", Vector3(BOLES_PIPE_X + 1.42, by + 0.85, -1.68), 0.0, 1.35, "BolesValve")
	Kit3D.prop_piece(self, "modular_chainlink_fence", "modular_chainlink_fence_end_01", Vector3(BOLES_PIPE_X + 2.65, by, -1.85), 14.0, 1.0, "BolesFence")
	add_mound(Vector3(BOLES_PIPE_X - 1.5, by - 0.01, -1.45), 0.95, 0.22, "snow_solid", &"BolesSnowL")
	add_mound(Vector3(BOLES_PIPE_X + 1.7, by - 0.01, -1.45), 0.88, 0.20, "snow_solid", &"BolesSnowR")
	# 后景遥远的博莱斯家暗影剪影（绝不开放室内，无暖光）
	Kit3D.east_euro_building(self, {
		"name": "BolesHouseSilhouette",
		"x0": BOLES_PIPE_X - 4.2, "x1": BOLES_PIPE_X + 3.2, "y0": by + 0.2, "zf": -8.8, "zb": -12.6,
		"plinth_h": 0.55, "floor1_h": 2.95, "floor2_h": 0.0, "ridge_h": 2.15,
		"front_gable": true,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["wood_grey"],
		"mat_wall2": _mat["dark_wood"],
		"mat_trim": _mat["dark_wood"],
		"mat_roof": _mat["roof_slate"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_snow": _mat["snow_solid"],
		"chimney": true, "chimney_x_rel": -0.25,
		"windows": [
			{"x": BOLES_PIPE_X - 1.8, "y": 2.0, "size": Vector2(0.95, 1.25), "lit": false, "mx": 1, "my": 1},
			{"x": BOLES_PIPE_X + 0.8, "y": 2.0, "size": Vector2(0.95, 1.25), "lit": false, "mx": 1, "my": 1},
		],
	})
	# 管口仅有一点极冷湿气微光，严禁暖光
	Kit3D.omni(self, Vector3(BOLES_PIPE_X, by + 1.05, -1.25), Color(0.46, 0.58, 0.74), 0.55, 3.8)


func _build_east_mouth_junction() -> void:
	# 东段路下通往锈管东口（mouth）的混凝土排水斜坡与老木护桩
	var my := _terrain_y(MOUTH_DROP_X)
	add_block(MOUTH_DROP_X - 1.45, MOUTH_DROP_X + 1.45, my - 0.15, my + 0.55, -2.65, -1.55, "concrete", &"MouthPathCurb", false, 0.025)
	Kit3D.prop(self, "wooden_ladder", Vector3(MOUTH_DROP_X + 0.85, my - 0.05, -1.65), -18.0, 0.90, "MouthMarkerLadder")
	Kit3D.wooden_fence_run(self, MOUTH_DROP_X + 1.8, X_MAX - 1.0, Callable(self, "_terrain_y"), -2.15, 0.98, _mat["wood_grey"], 8771, &"NightEastFence")
	# 东端隐约可见双屋方向的温暖光晕预告
	Kit3D.omni(self, Vector3(X_MAX + 1.2, _terrain_y(X_MAX) + 2.2, -2.4), Color(1.08, 0.78, 0.44), 1.35, 8.5)


func _build_backdrop_and_foreground() -> void:
	# 越往东越密集的多层冷杉林与厚重寒雾
	Kit3D.far_forest_band(self, _pines, -8.0, 20.0, -0.5, -11.5, -5.8, 10, 9.0, 15.0, Color(0.24, 0.30, 0.38), true, _mat["snow_solid"], 8781)
	Kit3D.far_forest_band(self, _pines, 16.0, X_MAX + 10.0, -0.6, -11.8, -5.2, 22, 10.0, 17.5, Color(0.20, 0.26, 0.35), true, _mat["snow_solid"], 8782)
	Kit3D.far_forest_band(self, _pines, -10.0, X_MAX + 14.0, -0.8, -21.0, -14.0, 26, 14.0, 22.0, Color(0.14, 0.19, 0.27), false, null, 8783)
	add_far_ridges(-20.0, X_MAX + 22.0, -0.4, 8790, 4)
	Kit3D.grad_quad(self, Vector3(X_MAX * 0.5, 2.4, -8.8), Vector2(72.0, 9.2), Color(0.09, 0.13, 0.20), 0.38, false)
	# 前景暗影垂枝画框（多处错落分布，呼应《终焉之莉莉丝》幽暗林道）
	Kit3D.fg_overhang_branch(self, Vector3(-0.6, 6.4, 2.25), 5.0, 1.0, _mat["bark_fg"], 8801, &"FgNightBrA")
	Kit3D.fg_overhang_branch(self, Vector3(19.5, 6.2, 2.28), 5.6, -1.0, _mat["bark_fg"], 8802, &"FgNightBrB")
	Kit3D.fg_overhang_branch(self, Vector3(31.0, 6.3, 2.30), 5.2, 1.0, _mat["bark_fg"], 8803, &"FgNightBrC")
	Kit3D.fg_overhang_branch(self, Vector3(X_MAX + 0.6, 6.5, 2.25), 4.8, -1.0, _mat["bark_fg"], 8804, &"FgNightBrD")
	for fx in [8.5, 23.8, 38.6, 50.2]:
		add_rock(Vector3(fx, _terrain_y(fx) - 0.52, 2.02), Vector3(1.85, 1.28, 0.56), "rock", 8810 + int(fx), false, 0.36, false, StringName("FgNightRock_%d" % int(fx)))
	Kit3D.snow_particles(self, Vector3(18.0, 4.8, 0.0), Vector3(20.0, 3.4, 4.6), 115)
	Kit3D.snow_particles(self, Vector3(42.0, 4.8, 0.0), Vector3(18.0, 3.4, 4.6), 115)


func _setup_interactions_and_spawn() -> void:
	# 逻辑分区：博莱斯管口段自动记录 boles，其余为 night
	register_zone_room(28.5, 37.2, -3.0, 8.0, &"boles")
	register_zone_room(0.0, 28.5, -3.0, 8.0, &"night")
	register_zone_room(37.2, X_MAX, -3.0, 8.0, &"night")
	register_edge_exit("left", X_MIN + 0.55, &"office", &"from_night")
	register_edge_exit("right", X_MAX - 0.55, &"twin", &"from_night")
	add_door(Vector3(BOLES_PIPE_X, _terrain_y(BOLES_PIPE_X) + 0.9, DEPTH), "钻入博莱斯家锈管", &"pipe", &"from_boles", 1.65, 1.5, &"boles")
	add_door(Vector3(MOUTH_DROP_X, _terrain_y(MOUTH_DROP_X) + 0.9, DEPTH), "下坡前往锈管东口", &"mouth", &"from_night", 1.65)

	var sx := 2.2
	var face := 1
	match Game.spawn_id:
		&"from_twin", &"east":
			sx = X_MAX - 2.2
			face = -1
		&"from_pipe_boles", &"from_boles":
			sx = BOLES_PIPE_X
			face = 1
		&"from_mouth":
			sx = MOUTH_DROP_X
			face = 1
		&"from_office", &"default":
			sx = 2.2
			face = 1
		_:
			sx = 2.2
			face = 1

	set_player_spawn(
		Vector3(sx, _terrain_y(sx) + 0.18, DEPTH),
		[
			[Vector3(3.4, 3.2, -0.6), Color(1.06, 0.84, 0.52), 5.6],
			[Vector3(12.8, 3.2, -0.6), Color(0.96, 0.78, 0.54), 4.4],
			[Vector3(BOLES_PIPE_X, 1.0, -1.0), Color(0.56, 0.68, 0.84), 4.0],
			[Vector3(X_MAX, 2.2, -1.2), Color(1.06, 0.82, 0.52), 5.8],
		],
		-4.2, -3.5, X_MAX + 3.5, Color(0.66, 0.72, 0.82), face)
