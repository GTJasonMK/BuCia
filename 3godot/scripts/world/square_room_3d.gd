extends BuchaSliceBase
## 社区广场（square）。
## 核心构图：比主街更开阔的东欧社区公共横版空间（宽 32m，严禁做成俯视角）：
## - 广场石板铺装、中心石砌老井台与半掩铁井盖（X=16.8，按 F 下 shaft 地下井道）
## - 北侧岔道口（X=11.6，F 进 market 超市外景）可望见远景超市抹灰山墙与紧闭铁皮卷帘轮廓
## - 周边围合高低错落的东欧砖砌/灰泥公共建筑立面、东端预示主街东诊所外墙
## - 广场双灯、街区长椅、老邮筒/垃圾桶、电杆悬链与前景框景。

const FLOOR := 0.0
const X_MIN := 0.0
const X_MAX := 32.0
const MARKET_PASS_X := 11.4
const WELL_X := 17.2


func _ready() -> void:
	_boot_slice(&"square", "BUCHA_SQUARE_SHOT")
	setup_outdoor_env(
		"cobblestone_street_night",
		Color(0.11, 0.15, 0.23), 9.5, 32.0,
		Color(0.29, 0.35, 0.45), 0.74, 0.26, Vector3(-36.0, -20.0, 6.0), 0.015)

	_build_plaza_ground()
	_build_surrounding_facades()
	_build_market_alley_vista()
	_build_central_well_and_plaza_furniture()
	_build_backdrop_and_foreground()
	_setup_interactions_and_spawn()

	_shot_points = [
		[5.0, FLOOR + 0.2, "square_01_west.png"],
		[15.4, FLOOR + 0.2, "square_02_well_market.png"],
		[26.8, FLOOR + 0.2, "square_03_east_outlook.png"],
	]
	_finish_slice(Rect2(-1.0, -0.5, X_MAX + 2.0, 10.2))


func _ground_y(_x: float) -> float:
	return FLOOR


func _build_plaza_ground() -> void:
	# 较宽阔的石板广场（Z 进深往后退到 -5.4，制造社区广场开阔空间感）
	add_block(X_MIN - 3.0, X_MAX + 3.0, -2.6, FLOOR - 0.06, -6.5, 1.6, "soil", &"PlazaSub", true, 0.0)
	add_block(X_MIN - 2.0, X_MAX + 2.0, FLOOR - 0.08, FLOOR, -2.6, 0.96, "pave", &"PlazaWalk", true, 0.012)
	add_block(X_MIN - 2.0, X_MAX + 2.0, FLOOR - 0.06, FLOOR + 0.045, 0.96, 1.54, "cobble", &"PlazaFrontCurb", true, 0.012)
	add_block(X_MIN - 2.0, X_MAX + 2.0, FLOOR - 0.05, FLOOR + 0.02, -6.4, -2.55, "cobble_wet", &"PlazaInnerCourt", false, 0.01)
	# 广场中央略微抬高的石砌环台（井台基座区，不挡人走带）
	add_block(WELL_X - 2.8, WELL_X + 2.8, FLOOR, FLOOR + 0.14, -3.45, -1.35, "stone_wall", &"WellPlazaDais", false, 0.024)
	for sx in [2.4, 8.2, 21.8, 29.4]:
		add_mound(Vector3(sx, FLOOR - 0.01, -2.15), 1.05, 0.18, "snow_solid", StringName("PlazaSnow_%d" % int(sx * 10)))


func _build_surrounding_facades() -> void:
	# 西侧双层老砖住宅楼（退至 Z=-3.8 围合广场）
	Kit3D.east_euro_building(self, {
		"name": "SquareWestBuilding",
		"x0": 0.4, "x1": 8.4, "y0": FLOOR, "zf": -3.6, "zb": -7.4,
		"plinth_h": 0.68, "floor1_h": 2.95, "floor2_h": 2.80, "ridge_h": 1.85,
		"front_gable": false,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["brick_red"],
		"mat_wall2": _mat["plaster_beige"],
		"mat_trim": _mat["concrete"],
		"mat_roof": _mat["roof_clay"],
		"mat_door": _mat["dark_wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_soft"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["iron_dark"],
		"chimney": true, "chimney_x_rel": -0.25,
		"door_x": 3.4, "door_steps": 2, "door_awning": true,
		"windows": [
			{"x": 5.8, "y": 2.02, "size": Vector2(1.16, 1.42), "lit": false, "mx": 2, "my": 1},
			{"x": 2.6, "y": 4.95, "size": Vector2(1.12, 1.38), "lit": true, "light_energy": 0.90, "light_range": 4.0, "mx": 1, "my": 1},
			{"x": 5.8, "y": 4.95, "size": Vector2(1.12, 1.38), "lit": false, "mx": 1, "my": 1},
		],
	})
	# 中东段精装东欧公寓立面群（拉开与走带的距离，突出广场体量）
	add_apartment_bay(19.6, FLOOR, -5.65, 2, "SqAptA")
	add_apartment_bay(23.6, FLOOR, -5.65, 1, "SqAptB")
	# 东端衔接头：预示东街诊所与老街转角
	Kit3D.east_euro_building(self, {
		"name": "SquareEastCorner",
		"x0": 26.2, "x1": 32.4, "y0": FLOOR, "zf": -3.1, "zb": -6.8,
		"plinth_h": 0.65, "floor1_h": 3.05, "floor2_h": 2.65, "ridge_h": 1.60,
		"front_gable": true,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["plaster_grey"],
		"mat_wall2": _mat["plaster_worn"],
		"mat_trim": _mat["concrete"],
		"mat_roof": _mat["roof_slate"],
		"mat_door": _mat["dark_wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["rust_pipe"],
		"chimney": true, "chimney_x_rel": 0.22,
		"windows": [
			{"x": 28.0, "y": 2.05, "size": Vector2(1.10, 1.42), "lit": false, "mx": 1, "my": 2},
			{"x": 30.4, "y": 2.05, "size": Vector2(1.10, 1.42), "lit": false, "mx": 1, "my": 2},
			{"x": 29.2, "y": 4.90, "size": Vector2(1.30, 1.40), "lit": false, "mx": 2, "my": 1},
		],
	})


func _build_market_alley_vista() -> void:
	# 北侧通往超市（market）的开敞岔口：两侧石砌门垛 + 后景可见关闭的超市卷帘门外立面剪影！
	add_block(MARKET_PASS_X - 2.35, MARKET_PASS_X - 1.85, FLOOR, FLOOR + 2.35, -3.45, -2.95, "brick_old", &"MarketGateL", false, 0.025)
	add_block(MARKET_PASS_X + 1.85, MARKET_PASS_X + 2.35, FLOOR, FLOOR + 2.35, -3.45, -2.95, "brick_old", &"MarketGateR", false, 0.025)
	add_block(MARKET_PASS_X - 2.45, MARKET_PASS_X - 1.75, FLOOR + 2.32, FLOOR + 2.52, -3.55, -2.85, "stone_wall", &"MarketCapL", false, 0.02)
	add_block(MARKET_PASS_X + 1.75, MARKET_PASS_X + 2.45, FLOOR + 2.32, FLOOR + 2.52, -3.55, -2.85, "stone_wall", &"MarketCapR", false, 0.02)
	# 岔道深处远景超市建筑（让玩家在广场就能一眼认出超市方向！）
	Kit3D.east_euro_building(self, {
		"name": "MarketVistaFacade",
		"x0": MARKET_PASS_X - 3.6, "x1": MARKET_PASS_X + 3.6, "y0": FLOOR, "zf": -8.2, "zb": -11.6,
		"plinth_h": 0.45, "floor1_h": 3.40, "floor2_h": 0.0, "ridge_h": 0.55,
		"flat_parapet": true,
		"mat_plinth": _mat["concrete"],
		"mat_wall1": _mat["plaster_beige"],
		"mat_trim": _mat["concrete"],
		"mat_roof": _mat["iron_corrugated"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_snow": _mat["snow_solid"],
		"chimney": false, "downspout": false,
	})
	Kit3D.prop(self, "rollershutter_door", Vector3(MARKET_PASS_X, FLOOR + 0.08, -8.12), 0.0, 1.05, "VistaMarketShutter")
	Kit3D.omni(self, Vector3(MARKET_PASS_X, FLOOR + 3.25, -7.45), Color(0.84, 0.90, 1.02), 1.15, 6.0)


func _build_central_well_and_plaza_furniture() -> void:
	# 社区老石井台（连接地下井道 shaft）：厚实石砌井圈 + 覆雪双木柱人字小井棚 + 铁井盖
	add_block(WELL_X - 0.92, WELL_X + 0.92, FLOOR + 0.14, FLOOR + 0.98, -2.72, -1.68, "stone_wall", &"WellRim", false, 0.03)
	add_block(WELL_X - 0.64, WELL_X + 0.64, FLOOR + 0.16, FLOOR + 0.99, -2.54, -1.86, "void", &"WellMouthDark", false, 0.0)
	Kit3D.prop(self, "water_manhole_cover", Vector3(WELL_X, FLOOR + 0.99, -2.20), 18.0, 1.15, "WellIronCover")
	# 井棚双木柱与覆雪小坡顶
	add_block(WELL_X - 0.84, WELL_X - 0.70, FLOOR + 0.96, FLOOR + 2.45, -2.28, -2.12, "dark_wood", &"WellPostL", false, 0.015)
	add_block(WELL_X + 0.70, WELL_X + 0.84, FLOOR + 0.96, FLOOR + 2.45, -2.28, -2.12, "dark_wood", &"WellPostR", false, 0.015)
	Kit3D.put_mesh(self, Kit3D.gable_roof_mesh(1.86, 1.18, 0.62, 0.24, 0.20, 0.08), Vector3(WELL_X, FLOOR + 2.38, -2.20), _mat["roof_clay"], &"WellRoof", true)
	Kit3D.prop(self, "wooden_bucket_01", Vector3(WELL_X + 1.18, FLOOR + 0.14, -1.88), 24.0, 1.0, "WellBucket")
	# 井旁与广场公共设施
	add_street_lamp(Vector3(6.8, FLOOR, -1.25), 1, 2.75, 10.4, Color(1.16, 0.88, 0.52), "PlazaLampA")
	add_street_lamp(Vector3(14.6, FLOOR, -1.35), 2, 2.65, 10.2, Color(1.16, 0.86, 0.50), "PlazaLampB")
	add_street_lamp(Vector3(24.8, FLOOR, -1.25), 1, 2.55, 9.8, Color(1.12, 0.84, 0.50), "PlazaLampC")
	Kit3D.prop(self, "painted_wooden_bench", Vector3(5.2, FLOOR, -2.25), 4.0, 1.0, "PlazaBenchA")
	Kit3D.prop(self, "painted_wooden_bench", Vector3(21.4, FLOOR, -2.45), -6.0, 1.0, "PlazaBenchB")
	Kit3D.prop_piece(self, "metal_trash_can", "metal_trash_can_rust", Vector3(7.9, FLOOR, -1.65), 12.0, 1.0, "PlazaTrashA")
	Kit3D.prop_piece(self, "fire_hydrant", "fire_hydrant_aged", Vector3(26.2, FLOOR, -1.45), -18.0, 1.0, "PlazaHydrant")
	Kit3D.prop(self, "planter_box_01", Vector3(2.8, FLOOR, -2.55), 0.0, 1.15, "PlazaPlanter")
	Kit3D.prop(self, "utility_box_01", Vector3(25.2, FLOOR, -2.95), 0.0, 1.0, "PlazaUtilBox")
	# 电线杆与横跨广场的架空悬链
	Kit3D.prop_group(self, "modular_electricity_poles", "preset_02_", Vector3(-4.5, 0, 0), Vector3(8.6, FLOOR, -3.55), 0.0, 1.0, "PlazaPoleW")
	Kit3D.prop_group(self, "modular_electricity_poles", "preset_01_", Vector3(-2.5, 0, 0), Vector3(25.8, FLOOR, -3.45), 0.0, 1.0, "PlazaPoleE")
	Kit3D.catenary_cable(self, Vector3(8.6, 6.0, -3.55), Vector3(25.8, 6.0, -3.45), 0.016, 0.85, _mat["iron_dark"], &"PlazaCableA")
	Kit3D.catenary_cable(self, Vector3(8.6, 5.55, -3.55), Vector3(25.8, 5.55, -3.45), 0.014, 1.02, _mat["iron_dark"], &"PlazaCableB")
	# 井口微弱冷蓝上升雾气提示地下空间
	Kit3D.omni(self, Vector3(WELL_X, FLOOR + 1.35, -2.20), Color(0.56, 0.72, 0.90), 0.65, 3.6)


func _build_backdrop_and_foreground() -> void:
	Kit3D.far_town_silhouettes(self, -10.0, X_MAX + 12.0, FLOOR + 0.1, -14.8, Color(0.14, 0.18, 0.25), 7901, &"SquareFarTown")
	Kit3D.far_forest_band(self, _pines, -8.0, X_MAX + 10.0, FLOOR - 0.2, -19.5, -13.5, 14, 11.0, 17.0, Color(0.19, 0.24, 0.31), false, null, 7902)
	add_far_ridges(-18.0, X_MAX + 22.0, FLOOR, 7910, 4)
	Kit3D.grad_quad(self, Vector3(X_MAX * 0.5, FLOOR + 2.8, -10.8), Vector2(46.0, 8.6), Color(0.12, 0.16, 0.23), 0.28, false)
	# 前景画框（不挡人物通道）
	Kit3D.fg_overhang_branch(self, Vector3(-0.6, FLOOR + 6.6, 2.28), 4.6, 1.0, _mat["bark_fg"], 7921, &"FgBranchSqL")
	Kit3D.fg_overhang_branch(self, Vector3(X_MAX + 0.6, FLOOR + 6.7, 2.28), 4.8, -1.0, _mat["bark_fg"], 7922, &"FgBranchSqR")
	add_rock(Vector3(9.6, FLOOR - 0.45, 2.04), Vector3(1.5, 1.05, 0.52), "rock", 7931, false, 0.30, false, &"FgSqRockA")
	Kit3D.winter_shrub(self, Vector3(23.2, FLOOR - 0.10, 1.94), _mat["bark_fg"], _mat["snow_solid"], 7932, 0.88, &"FgSqShrubB")
	Kit3D.snow_particles(self, Vector3(X_MAX * 0.5, 4.8, 0.2), Vector3(18.0, 3.4, 4.6), 100)


func _setup_interactions_and_spawn() -> void:
	register_edge_exit("left", X_MIN + 0.55, &"west", &"from_square")
	register_edge_exit("right", X_MAX - 0.55, &"east", &"from_square")
	add_door(Vector3(MARKET_PASS_X, FLOOR + 0.9, DEPTH), "前往社区超市", &"market", &"from_square", 1.55)
	add_door(Vector3(WELL_X, FLOOR + 0.9, DEPTH), "掀开井盖下入井道", &"shaft", &"from_square", 1.55)

	var sx := 2.2
	var face := 1
	match Game.spawn_id:
		&"from_east", &"east":
			sx = X_MAX - 2.2
			face = -1
		&"from_market":
			sx = MARKET_PASS_X
			face = 1
		&"from_shaft":
			sx = WELL_X
			face = 1
		&"from_west", &"default":
			sx = 2.2
			face = 1
		_:
			sx = 2.2
			face = 1

	set_player_spawn(
		Vector3(sx, FLOOR + 0.16, DEPTH),
		[
			[Vector3(6.8, 3.2, -0.4), Color(1.14, 0.90, 0.56), 6.2],
			[Vector3(14.6, 3.2, -0.4), Color(1.14, 0.88, 0.54), 6.0],
			[Vector3(24.8, 3.2, -0.4), Color(1.10, 0.86, 0.54), 5.8],
		],
		-3.2, -3.0, X_MAX + 3.0, Color(0.76, 0.78, 0.85), face)
