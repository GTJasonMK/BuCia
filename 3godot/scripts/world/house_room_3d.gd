extends BuchaSliceBase
## 主街西（west）+ 废屋外景（ruin）。
## 全面重制：东欧小镇主街西段（宽 36m），融合完整四层景深与差异化建筑群：
## - 西段：第一夜完整但关闭的旧屋（ruin 外景，绝不提前烧毁），门口锁门提示
## - 中段：东欧砖石与灰泥老街建筑群、覆布轿车、电杆悬链、路灯暖池、北向通往罗琳达宅邸（manor）的锻铁拱门
## - 东段：重制的特莉娜木屋外观（真实人字坡陶瓦顶、山墙、椽木、石基座、暖窗、烟囱、落水管与门廊），F 进 telina 室内
## - 连通：西边边界 → gate，东边边界 → square，北门 → manor，木屋门 → telina。

const FLOOR := 0.0
const X_MIN := 0.0
const X_MAX := 36.0
const RUIN_DOOR_X := 4.4
const MANOR_GATE_X := 14.8
const TELINA_DOOR_X := 24.4


func _ready() -> void:
	_boot_slice(&"west", "BUCHA_HOUSE_SHOT")
	setup_outdoor_env(
		"cobblestone_street_night",
		Color(0.11, 0.15, 0.22), 8.5, 29.0,
		Color(0.28, 0.34, 0.44), 0.72, 0.24, Vector3(-36.0, -24.0, 8.0), 0.015)

	_build_street_ground()
	_build_ruin_house_intact()
	_build_mid_street_facades()
	_build_manor_branch_gate()
	_build_telina_cottage_facade()
	_build_east_corner_house()
	_build_street_props_and_cables()
	_build_backdrop_and_foreground()
	_build_lights_and_particles()
	_setup_interactions_and_spawn()

	_shot_points = [
		[4.6, FLOOR + 0.2, "west_01_ruin.png"],
		[15.0, FLOOR + 0.2, "west_02_midstreet.png"],
		[25.2, FLOOR + 0.2, "west_03_telina.png"],
	]
	_finish_slice(Rect2(-1.0, -0.5, X_MAX + 2.0, 9.6))


func _ground_y(_x: float) -> float:
	return FLOOR


func _build_street_ground() -> void:
	# 底层剖切岩土（不挡人）+ 覆雪石板主路 + 路沿石 + 后排薄雪带
	add_block(X_MIN - 3.0, X_MAX + 3.0, -2.5, FLOOR - 0.06, Z_IN - 2.0, Z_FRONT + 0.65, "soil", &"StreetSubBed", true, 0.0)
	add_block(X_MIN - 2.0, X_MAX + 2.0, FLOOR - 0.08, FLOOR, -2.35, 0.92, "cobble", &"StreetCobble", true, 0.012)
	add_block(X_MIN - 2.0, X_MAX + 2.0, FLOOR - 0.06, FLOOR + 0.045, 0.92, 1.48, "pave", &"FrontCurb", true, 0.014)
	add_block(X_MIN - 2.0, X_MAX + 2.0, FLOOR - 0.04, FLOOR + 0.03, -4.6, -1.95, "pave", &"BackSidewalk", false, 0.01)
	# 路边薄雪起伏堆（贴在走带后沿，打破僵硬直线）
	for sx in [1.4, 7.6, 12.2, 18.4, 21.8, 29.8, 34.0]:
		add_mound(Vector3(sx, FLOOR - 0.01, -1.42), 0.95, 0.16, "snow_solid", StringName("RoadSnow_%d" % int(sx * 10)))
	# 微弱湿冷浅积水反光带
	Kit3D.put_mesh(self, _flat_quad(3.2, 1.1), Vector3(11.4, FLOOR + 0.008, 0.15), _mat["puddle"], &"PuddleA", false)
	Kit3D.put_mesh(self, _flat_quad(2.8, 0.95), Vector3(28.2, FLOOR + 0.008, 0.25), _mat["puddle"], &"PuddleB", false)


func _flat_quad(w: float, d: float) -> PlaneMesh:
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	return pm


func _build_ruin_house_intact() -> void:
	# 第一夜废屋（ruin）：保持完整但荒废紧闭的东欧老住宅，严禁提前做成火灾焦黑废墟！
	Kit3D.east_euro_building(self, {
		"name": "RuinHouseIntact",
		"x0": 1.0, "x1": 8.0, "y0": FLOOR, "zf": -1.65, "zb": -5.1,
		"plinth_h": 0.62, "floor1_h": 2.90, "floor2_h": 0.0, "ridge_h": 2.15,
		"front_gable": true,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["plaster_blue"],
		"mat_wall2": _mat["peel"],
		"mat_trim": _mat["wood_grey"],
		"mat_roof": _mat["roof_grey"],
		"mat_door": _mat["dark_wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_shutter": _mat["dark_wood"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["rust_sheet"],
		"chimney": true, "chimney_x_rel": -0.26,
		"door_x": RUIN_DOOR_X, "door_steps": 2, "door_awning": true,
		"windows": [
			{"x": 2.55, "y": 1.88, "size": Vector2(1.06, 1.32), "lit": false, "shutters": true, "mx": 1, "my": 2},
			{"x": 6.35, "y": 1.88, "size": Vector2(1.06, 1.32), "lit": false, "shutters": true, "mx": 1, "my": 2},
		],
		"downspout": true, "downspout_left": true,
	})
	Kit3D.wooden_fence_run(self, 0.2, 3.2, Callable(self, "_ground_y"), -1.25, 0.96, _mat["wood_grey"], 2101, &"RuinFenceL")
	Kit3D.wooden_fence_run(self, 5.6, 8.6, Callable(self, "_ground_y"), -1.25, 0.96, _mat["wood_grey"], 2102, &"RuinFenceR")
	Kit3D.prop(self, "wooden_crate_01", Vector3(2.2, FLOOR, -1.42), 18.0, 0.95, "RuinCrate")
	Kit3D.prop(self, "Barrel_02", Vector3(6.9, FLOOR, -1.48), -12.0, 0.92, "RuinBarrel")


func _build_mid_street_facades() -> void:
	# 西中段双层砖混公寓与街面商住楼（高低错落，告别平直方盒）
	Kit3D.east_euro_building(self, {
		"name": "WestBrickHouse",
		"x0": 8.6, "x1": 13.4, "y0": FLOOR, "zf": -2.45, "zb": -6.0,
		"plinth_h": 0.65, "floor1_h": 2.85, "floor2_h": 2.65, "ridge_h": 1.65,
		"front_gable": false,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["brick_old"],
		"mat_wall2": _mat["plaster_grey"],
		"mat_trim": _mat["concrete"],
		"mat_roof": _mat["roof_slate"],
		"mat_door": _mat["dark_wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_soft"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["iron_dark"],
		"chimney": true, "chimney_x_rel": 0.28,
		"door_x": 10.1, "door_steps": 1, "door_awning": false,
		"windows": [
			{"x": 12.0, "y": 1.95, "size": Vector2(1.08, 1.38), "lit": false, "mx": 1, "my": 1},
			{"x": 10.1, "y": 4.75, "size": Vector2(1.02, 1.32), "lit": true, "light_energy": 0.75, "light_range": 3.5, "mx": 1, "my": 1},
			{"x": 12.0, "y": 4.75, "size": Vector2(1.02, 1.32), "lit": false, "mx": 1, "my": 1},
		],
		"downspout": true, "downspout_left": false,
	})
	# 后排精装公寓立面（退后形成巷道纵深）
	add_apartment_bay(17.8, FLOOR, -4.65, 1, "WestAptA")
	add_apartment_bay(21.4, FLOOR, -4.75, 0, "WestAptB")
	Kit3D.prop_piece(self, "modular_fire_escape", "modular_fire_escape_stairs", Vector3(17.6, FLOOR + 0.15, -4.25), 0.0, 1.0, "WestFireEscape")
	Kit3D.prop(self, "exterior_aircon_unit", Vector3(11.4, FLOOR + 3.15, -2.35), 0.0, 1.0, "WestAC")


func _build_manor_branch_gate() -> void:
	# 通往罗琳达宅邸（manor）的北向石柱锻铁巷口
	for sx in [-1.55, 1.55]:
		add_block(MANOR_GATE_X + sx - 0.34, MANOR_GATE_X + sx + 0.34, FLOOR, FLOOR + 2.85, -2.15, -1.45, "brick_red", StringName("ManorPillar_%d" % int((sx + 2.0) * 10)), false, 0.025)
		add_block(MANOR_GATE_X + sx - 0.42, MANOR_GATE_X + sx + 0.42, FLOOR + 2.82, FLOOR + 3.04, -2.23, -1.37, "stone_wall", StringName("ManorCap_%d" % int((sx + 2.0) * 10)), false, 0.02)
	Kit3D.prop(self, "large_iron_gate", Vector3(MANOR_GATE_X, FLOOR, -1.80), 0.0, 0.78, "ManorAlleyGate")
	Kit3D.iron_fence_run(self, 16.4, 21.0, Callable(self, "_ground_y"), -1.82, 1.75, _mat["iron_dark"], _mat["brick_red"], 2.3, &"ManorWallFence")
	# 门柱顶小暖灯，引导玩家发现宅邸岔路
	Kit3D.omni(self, Vector3(MANOR_GATE_X - 1.55, FLOOR + 3.25, -1.75), Color(1.15, 0.86, 0.52), 1.45, 5.8)
	Kit3D.wall_wash(self, Vector3(MANOR_GATE_X - 1.55, FLOOR + 3.22, -1.55), Vector2(0.85, 0.85), Color(1.15, 0.86, 0.52), 0.32)
	# 巷内通往宅邸的远景石径与冬树
	add_block(MANOR_GATE_X - 1.3, MANOR_GATE_X + 1.3, FLOOR - 0.04, FLOOR + 0.02, -8.5, -1.8, "pave", &"ManorAlleyPath", false, 0.01)


func _build_telina_cottage_facade() -> void:
	# 特莉娜家木屋外景（重制：石基 + 披叠木板 + 陶瓦人字坡顶 + 门廊 + 砖烟囱 + 暖光十字窗）
	Kit3D.east_euro_building(self, {
		"name": "TelinaCottage",
		"x0": 21.6, "x1": 29.4, "y0": FLOOR, "zf": -1.35, "zb": -4.65,
		"plinth_h": 0.55, "floor1_h": 2.75, "floor2_h": 0.0, "ridge_h": 1.95,
		"front_gable": false,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["siding"],
		"mat_wall2": _mat["peel"],
		"mat_trim": _mat["dark_wood"],
		"mat_roof": _mat["roof_clay"],
		"mat_door": _mat["wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_warm"],
		"mat_shutter": _mat["siding_teal"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["rust_pipe"],
		"chimney": true, "chimney_x_rel": 0.30,
		"door_x": TELINA_DOOR_X, "door_steps": 2, "door_awning": false,
		"porch": true, "porch_x0": 23.2, "porch_x1": 25.8, "porch_depth": 0.95, "porch_h": 2.48,
		"windows": [
			{"x": 22.45, "y": 1.78, "size": Vector2(0.95, 1.22), "lit": false, "shutters": true, "mx": 1, "my": 1},
			{"x": 26.85, "y": 1.78, "size": Vector2(1.12, 1.26), "lit": true, "shutters": true, "light_energy": 1.45, "light_range": 4.8, "mx": 1, "my": 1},
			{"x": 28.45, "y": 1.78, "size": Vector2(1.12, 1.26), "lit": true, "shutters": true, "light_energy": 1.35, "light_range": 4.6, "mx": 1, "my": 1},
		],
		"downspout": true, "downspout_left": false,
	})
	# 特莉娜门廊细节：木提灯、花箱、斜靠旧铲、柴火垛
	Kit3D.prop(self, "wooden_lantern_01", Vector3(TELINA_DOOR_X - 0.92, FLOOR + 0.22, -0.78), 16.0, 1.0, "TelinaLantern")
	Kit3D.prop(self, "planter_box_01", Vector3(27.6, FLOOR, -1.02), 6.0, 1.0, "TelinaPlanter")
	Kit3D.prop(self, "rusted_spade_01", Vector3(22.15, FLOOR, -1.08), 32.0, 1.0, "TelinaSpade")
	Kit3D.omni(self, Vector3(TELINA_DOOR_X, FLOOR + 2.15, -0.72), Color(1.18, 0.82, 0.46), 1.35, 4.6)


func _build_east_corner_house() -> void:
	# 东端衔接广场的抹灰砖角屋
	Kit3D.east_euro_building(self, {
		"name": "WestEndCorner",
		"x0": 30.6, "x1": 36.2, "y0": FLOOR, "zf": -1.85, "zb": -5.3,
		"plinth_h": 0.58, "floor1_h": 2.85, "floor2_h": 2.40, "ridge_h": 1.50,
		"front_gable": false,
		"mat_plinth": _mat["concrete"],
		"mat_wall1": _mat["plaster_beige"],
		"mat_wall2": _mat["brick_red"],
		"mat_trim": _mat["wood_grey"],
		"mat_roof": _mat["roof_grey"],
		"mat_door": _mat["dark_wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_soft"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["iron_dark"],
		"chimney": true, "chimney_x_rel": -0.22,
		"windows": [
			{"x": 32.2, "y": 1.92, "size": Vector2(1.06, 1.34), "lit": false, "mx": 1, "my": 1},
			{"x": 34.4, "y": 1.92, "size": Vector2(1.06, 1.34), "lit": false, "mx": 1, "my": 1},
			{"x": 32.2, "y": 4.65, "size": Vector2(1.04, 1.28), "lit": false, "mx": 1, "my": 1},
			{"x": 34.4, "y": 4.65, "size": Vector2(1.04, 1.28), "lit": true, "light_energy": 0.85, "light_range": 3.8, "mx": 1, "my": 1},
		],
	})


func _build_street_props_and_cables() -> void:
	# 三盏不同节奏的路灯（照亮局部，中间留冷暗过渡）
	add_street_lamp(Vector3(7.9, FLOOR, -0.78), 1, 2.5, 9.2, Color(1.14, 0.86, 0.50), "LampWestA")
	add_street_lamp(Vector3(19.6, FLOOR, -0.82), 2, 2.3, 9.0, Color(1.12, 0.84, 0.48), "LampWestB")
	add_street_lamp(Vector3(31.2, FLOOR, -0.78), 1, 2.2, 8.8, Color(1.10, 0.82, 0.48), "LampWestC")
	# 电线杆 + 真实悬链线电缆
	Kit3D.prop_group(self, "modular_electricity_poles", "preset_01_", Vector3(-2.5, 0, 0), Vector3(1.2, FLOOR, -2.55), 0.0, 1.0, "PoleW1")
	Kit3D.prop_group(self, "modular_electricity_poles", "preset_02_", Vector3(-4.5, 0, 0), Vector3(16.8, FLOOR, -2.75), 0.0, 1.0, "PoleW2")
	Kit3D.prop_group(self, "modular_electricity_poles", "preset_03_", Vector3(-6.5, 0, 0), Vector3(31.8, FLOOR, -2.65), 0.0, 1.0, "PoleW3")
	Kit3D.catenary_cable(self, Vector3(1.2, 6.2, -2.55), Vector3(16.8, 6.1, -2.75), 0.016, 0.72, _mat["iron_dark"], &"CableW1")
	Kit3D.catenary_cable(self, Vector3(1.2, 5.75, -2.55), Vector3(16.8, 5.65, -2.75), 0.014, 0.86, _mat["iron_dark"], &"CableW2")
	Kit3D.catenary_cable(self, Vector3(16.8, 6.1, -2.75), Vector3(31.8, 6.0, -2.65), 0.016, 0.68, _mat["iron_dark"], &"CableW3")
	# 街道生活道具（贴在后侧，绝不阻挡走带）
	Kit3D.prop(self, "covered_car", Vector3(11.5, FLOOR, -1.22), 86.0, 0.90, "WestCoveredCar")
	Kit3D.prop_piece(self, "fire_hydrant", "fire_hydrant_aged", Vector3(13.8, FLOOR, -0.82), 18.0, 1.0, "WestHydrant")
	Kit3D.prop(self, "water_manhole_cover", Vector3(18.2, FLOOR + 0.01, -0.15), 0.0, 1.0, "WestManhole")
	Kit3D.prop_piece(self, "metal_trash_can", "metal_trash_can_rust", Vector3(20.6, FLOOR, -1.05), -14.0, 1.0, "WestTrash")
	Kit3D.prop(self, "utility_box_01", Vector3(16.6, FLOOR, -1.55), 90.0, 1.0, "WestUtilBox")
	Kit3D.prop(self, "painted_wooden_bench", Vector3(29.8, FLOOR, -1.18), 0.0, 0.95, "WestBench")


func _build_backdrop_and_foreground() -> void:
	# 主体远景：城镇屋脊剪影 + 多层冷杉林带 + 寒雾层 + 远山脊
	Kit3D.far_town_silhouettes(self, -8.0, X_MAX + 12.0, FLOOR + 0.2, -11.8, Color(0.14, 0.18, 0.25), 3101, &"WestFarTown")
	Kit3D.far_forest_band(self, _pines, -6.0, X_MAX + 8.0, FLOOR - 0.15, -10.8, -7.8, 12, 8.2, 13.0, Color(0.32, 0.38, 0.44), true, _mat["snow_solid"], 3201)
	Kit3D.far_forest_band(self, _pines, -10.0, X_MAX + 14.0, FLOOR - 0.30, -17.5, -14.0, 14, 12.0, 17.5, Color(0.18, 0.23, 0.30), false, null, 3251)
	add_far_ridges(-18.0, X_MAX + 22.0, FLOOR, 3301, 4)
	Kit3D.grad_quad(self, Vector3(X_MAX * 0.5, FLOOR + 2.6, -8.6), Vector2(X_MAX + 18.0, 7.6), Color(0.12, 0.16, 0.23), 0.28, false)
	# 前景画框（压住边角，制造《银松镇》与《终焉之莉莉丝》纵深，绝不遮挡玩家头部与通道）
	Kit3D.fg_overhang_branch(self, Vector3(-0.6, FLOOR + 6.4, 2.25), 4.6, 1.0, _mat["bark_fg"], 3401, &"FgBranchL")
	Kit3D.fg_overhang_branch(self, Vector3(X_MAX + 0.8, FLOOR + 6.5, 2.25), 4.4, -1.0, _mat["bark_fg"], 3402, &"FgBranchR")
	Kit3D.fg_overhang_branch(self, Vector3(17.5, FLOOR + 6.7, 2.35), 3.6, 1.0, _mat["bark_fg"], 3403, &"FgBranchMid")
	for fx in [3.2, 16.4, 29.0]:
		add_rock(Vector3(fx, FLOOR - 0.42, 2.02), Vector3(1.55, 1.12, 0.52), "rock", 3450 + int(fx), false, 0.32, false, StringName("FgRock_%d" % int(fx)))
	Kit3D.winter_shrub(self, Vector3(9.4, FLOOR - 0.12, 1.88), _mat["bark_fg"], _mat["snow_solid"], 3471, 0.88, &"FgShrubA")
	Kit3D.winter_shrub(self, Vector3(26.8, FLOOR - 0.12, 1.92), _mat["bark_fg"], _mat["snow_solid"], 3472, 0.92, &"FgShrubB")
	# 屏幕下沿暗影渐变，增强层次对比
	Kit3D.grad_quad(self, Vector3(X_MAX * 0.5, FLOOR + 0.25, 2.15), Vector2(X_MAX + 12.0, 1.35), Color(0.03, 0.04, 0.06), 0.34, false)


func _build_lights_and_particles() -> void:
	Kit3D.snow_particles(self, Vector3(X_MAX * 0.5, 4.6, 0.4), Vector3(X_MAX * 0.55, 3.2, 4.4), 105)


func _setup_interactions_and_spawn() -> void:
	# 逻辑房间分区（西段靠近废屋记入 ruin，其余为 west）
	register_zone_room(0.0, 8.2, -2.0, 8.0, &"ruin")
	register_zone_room(8.2, X_MAX, -2.0, 8.0, &"west")
	# 边缘无缝切图
	register_edge_exit("left", X_MIN + 0.55, &"gate", &"from_west")
	register_edge_exit("right", X_MAX - 0.55, &"square", &"from_west")
	# 可交互门与第一夜锁门
	add_locked_door(Vector3(RUIN_DOOR_X, FLOOR + 0.9, DEPTH), "检查旧屋木门", "旧屋门窗紧锁，屋内沉寂漆黑，第一夜无法进入。", 1.45, &"ruin")
	add_door(Vector3(MANOR_GATE_X, FLOOR + 0.9, DEPTH), "前往罗琳达宅邸", &"manor", &"from_west", 1.55)
	add_door(Vector3(TELINA_DOOR_X, FLOOR + 0.9, DEPTH), "进入特莉娜家", &"telina", &"default", 1.45)

	var sx := 2.6
	var face := 1
	match Game.spawn_id:
		&"from_gate":
			sx = 1.8
			face = 1
		&"telina_door":
			sx = TELINA_DOOR_X
			face = 1
		&"from_manor":
			sx = MANOR_GATE_X
			face = 1
		&"from_square", &"east":
			sx = X_MAX - 2.0
			face = -1
		_:
			sx = 2.6
			face = 1

	set_player_spawn(
		Vector3(sx, FLOOR + 0.16, DEPTH),
		[
			[Vector3(7.9, 3.2, 0.2), Color(1.12, 0.90, 0.58), 5.6],
			[Vector3(MANOR_GATE_X, 2.4, -0.5), Color(1.08, 0.86, 0.56), 4.0],
			[Vector3(19.6, 3.2, 0.2), Color(1.10, 0.88, 0.56), 5.4],
			[Vector3(TELINA_DOOR_X, 1.8, -0.4), Color(1.16, 0.84, 0.50), 4.4],
			[Vector3(31.2, 3.2, 0.2), Color(1.08, 0.86, 0.54), 5.2],
		],
		-3.2, -3.0, X_MAX + 3.0, Color(0.76, 0.78, 0.84), face)
