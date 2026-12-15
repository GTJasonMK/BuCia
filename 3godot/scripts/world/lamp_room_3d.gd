extends BuchaSliceBase
## 路灯坡（lamp）。
## 核心构图：哈夫修灯的那条高差长坡（宽 34m，Y=0.0 抬升至 Y=4.2m）：
## - 平滑斜板碰撞 + 实体石阶与压雪坡道（保证顺滑行走与跳跃，绝非垂直爬梯）
## - 沿坡错落布置 4 盏温暖明亮的复古路灯 + 体积雾光尘 + 架空电线与检修梯
## - 坡中段平缓处：砖木电工维修小屋（F 进 studio）
## - 坡顶宽阔平台：砖石社区办事处庄重正立面（F 进 office）
## - 西/下接主街东（east）。

const X_MIN := 0.0
const X_MAX := 34.0
const STUDIO_DOOR_X := 16.4
const OFFICE_DOOR_X := 29.2


func _ready() -> void:
	_boot_slice(&"lamp", "BUCHA_LAMP_SHOT")
	setup_outdoor_env(
		"cobblestone_street_night",
		Color(0.11, 0.15, 0.23), 8.5, 30.0,
		Color(0.28, 0.34, 0.44), 0.72, 0.24, Vector3(-34.0, -20.0, 8.0), 0.020)

	_build_sloped_road_and_steps()
	_build_studio_exterior()
	_build_office_exterior()
	_build_lamps_poles_and_retaining_wall()
	_build_backdrop_and_foreground()
	_setup_interactions_and_spawn()

	_shot_points = [
		[6.4, _terrain_y(6.4) + 0.2, "lamp_01_lower_slope.png"],
		[STUDIO_DOOR_X, _terrain_y(STUDIO_DOOR_X) + 0.2, "lamp_02_mid_studio.png"],
		[OFFICE_DOOR_X - 1.2, _terrain_y(OFFICE_DOOR_X) + 0.2, "lamp_03_top_office.png"],
	]
	_finish_slice(Rect2(-1.0, -0.6, X_MAX + 2.0, 14.5))


func _terrain_y(x: float) -> float:
	# 分两段缓坡：0..13.5 爬升 2.1m，13.5..19.0 工作室平缓台，19.0..26.5 再爬升 2.1m 到办事处坡顶(4.2m)
	var s1 := 2.10 * smoothstep(2.0, 13.5, x)
	var s2 := 2.10 * smoothstep(19.0, 26.5, x)
	return s1 + s2


func _build_sloped_road_and_steps() -> void:
	# 连续压雪石坡 + 平滑斜板碰撞
	Kit3D.terrain_ribbon(self, -2.0, X_MAX + 2.5, Callable(self, "_terrain_y"), -4.0, 1.15, -2.8, _mat["cobble"], _mat["stone_wall"], 8201, 0.24, 0.16, true, &"LampSlopeRoad")
	# 两段可见实体石阶镶嵌在坡道后半边（视觉有石阶台阶韵律，碰撞仍由平顺斜板负责，不磕脚）
	Kit3D.put_mesh(self, Kit3D.steps_mesh(3.2, _terrain_y(3.2) - 0.02, 12.6, _terrain_y(12.6) - 0.02, 1.85, 14), Vector3(0.0, 0.0, -1.05), _mat["stone_wall"], &"LowerStepsVis", true)
	Kit3D.put_mesh(self, Kit3D.steps_mesh(19.6, _terrain_y(19.6) - 0.02, 26.0, _terrain_y(26.0) - 0.02, 1.85, 12), Vector3(0.0, 0.0, -1.05), _mat["stone_wall"], &"UpperStepsVis", true)
	# 东端办事处旁封闭边界墙
	add_invisible_wall(X_MAX - 0.35, 3.0, 11.0, &"LampEastStop")
	add_block(-5.0, X_MAX + 8.0, -2.6, 0.2, -20.0, -3.8, "snow_solid", &"LampBackHill", false, 0.0)


func _build_studio_exterior() -> void:
	var sy := _terrain_y(STUDIO_DOOR_X)
	# 哈夫电工维修小屋（坡中平台，砖木混筑，门旁配电箱、梯子与一盏亮着的检修暖灯）
	Kit3D.east_euro_building(self, {
		"name": "ElectricianStudioFacade",
		"x0": 13.8, "x1": 19.4, "y0": sy, "zf": -1.75, "zb": -5.0,
		"plinth_h": 0.48, "floor1_h": 2.68, "floor2_h": 0.0, "ridge_h": 1.35,
		"front_gable": false,
		"mat_plinth": _mat["concrete"],
		"mat_wall1": _mat["brick_old"],
		"mat_wall2": _mat["siding"],
		"mat_trim": _mat["dark_wood"],
		"mat_roof": _mat["iron_corrugated"],
		"mat_door": _mat["wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_warm"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["rust_pipe"],
		"chimney": true, "chimney_x_rel": -0.28,
		"door_x": STUDIO_DOOR_X, "door_steps": 1, "door_awning": true,
		"windows": [
			{"x": 14.95, "y": 1.75, "size": Vector2(0.95, 1.05), "lit": true, "light_energy": 1.25, "light_range": 4.5, "mx": 2, "my": 1},
			{"x": 18.15, "y": 1.75, "size": Vector2(0.95, 1.05), "lit": false, "mx": 2, "my": 1},
		],
	})
	Kit3D.prop(self, "power_box_01", Vector3(17.7, sy + 1.25, -1.68), 0.0, 1.0, "StudioPowerBox")
	Kit3D.prop(self, "utility_box_01", Vector3(19.6, sy, -1.85), 0.0, 1.0, "StudioUtilBox")
	Kit3D.prop(self, "ladder_sectioned_01", Vector3(13.5, sy, -1.55), 14.0, 0.96, "HafLadder")
	Kit3D.prop(self, "wooden_crate_01", Vector3(18.6, sy, -1.42), -12.0, 0.88, "StudioToolCrate")


func _build_office_exterior() -> void:
	var oy := _terrain_y(OFFICE_DOOR_X)
	# 坡顶社区办事处砖砌庄重正立面（双层红砖+灰石饰柱+冷白行政窗光+双步宽石阶）
	Kit3D.east_euro_building(self, {
		"name": "CommunityOfficeFacade",
		"x0": 25.4, "x1": 34.0, "y0": oy, "zf": -1.85, "zb": -6.0,
		"plinth_h": 0.72, "floor1_h": 3.25, "floor2_h": 2.95, "ridge_h": 1.85,
		"front_gable": false,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["brick_red"],
		"mat_wall2": _mat["brick_red"],
		"mat_trim": _mat["concrete"],
		"mat_roof": _mat["roof_slate"],
		"mat_door": _mat["dark_wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_cold"],
		"mat_snow": _mat["snow_solid"],
		"mat_metal": _mat["iron_dark"],
		"chimney": true, "chimney_x_rel": 0.32,
		"door_x": OFFICE_DOOR_X, "door_size": Vector2(1.42, 2.48), "door_steps": 3, "door_awning": true,
		"windows": [
			{"x": 27.0, "y": 2.15, "size": Vector2(1.22, 1.62), "lit": true, "light_color": Color(0.84, 0.90, 1.02), "light_energy": 1.15, "light_range": 4.8, "mx": 2, "my": 2},
			{"x": 31.4, "y": 2.15, "size": Vector2(1.22, 1.62), "lit": true, "light_color": Color(0.84, 0.90, 1.02), "light_energy": 1.15, "light_range": 4.8, "mx": 2, "my": 2},
			{"x": 27.0, "y": 5.35, "size": Vector2(1.18, 1.48), "lit": false, "mx": 2, "my": 2},
			{"x": 29.2, "y": 5.35, "size": Vector2(1.18, 1.48), "lit": false, "mx": 2, "my": 2},
			{"x": 31.4, "y": 5.35, "size": Vector2(1.18, 1.48), "lit": false, "mx": 2, "my": 2},
		],
	})
	Kit3D.prop(self, "security_light", Vector3(OFFICE_DOOR_X, oy + 3.18, -1.76), 0.0, 1.0, "OfficeEntryLight")
	Kit3D.omni(self, Vector3(OFFICE_DOOR_X, oy + 2.85, -1.15), Color(0.86, 0.92, 1.05), 1.6, 5.8)


func _build_lamps_poles_and_retaining_wall() -> void:
	# 沿坡四盏主角路灯（暖光加体积雾尘埃，高差层叠形成标志性视觉纵深）
	var lamp_xs := [4.2, 11.4, 21.4, 26.0]
	for i in lamp_xs.size():
		var lx: float = lamp_xs[i]
		var ly := _terrain_y(lx)
		add_street_lamp(Vector3(lx, ly, -1.08), 1 if i % 2 == 0 else 2, 2.85, 10.2, Color(1.18, 0.88, 0.50), "SlopeLamp_%d" % i)
		Kit3D.dust_particles(self, Vector3(lx, ly + 3.1, -0.7), Vector3(1.8, 1.4, 1.2), 26, Color(1.0, 0.84, 0.54, 0.36))
	# 坡道后侧石砌护坡矮墙与铁艺栏杆
	Kit3D.iron_fence_run(self, 1.0, 13.5, Callable(self, "_terrain_y"), -2.28, 1.12, _mat["iron_dark"], _mat["stone_wall"], 3.1, &"LowerSlopeFence")
	Kit3D.iron_fence_run(self, 19.5, 25.2, Callable(self, "_terrain_y"), -2.28, 1.12, _mat["iron_dark"], _mat["stone_wall"], 2.8, &"UpperSlopeFence")
	# 沿坡电线杆与斜升悬链电线
	Kit3D.prop_group(self, "modular_electricity_poles", "preset_01_", Vector3(-2.5, 0, 0), Vector3(6.2, _terrain_y(6.2), -2.95), 0.0, 1.0, "SlopePoleA")
	Kit3D.prop_group(self, "modular_electricity_poles", "preset_02_", Vector3(-4.5, 0, 0), Vector3(22.8, _terrain_y(22.8), -2.95), 0.0, 1.0, "SlopePoleB")
	Kit3D.catenary_cable(self, Vector3(6.2, _terrain_y(6.2) + 6.0, -2.95), Vector3(22.8, _terrain_y(22.8) + 6.0, -2.95), 0.016, 0.78, _mat["iron_dark"], &"SlopeCableA")
	Kit3D.catenary_cable(self, Vector3(6.2, _terrain_y(6.2) + 5.55, -2.95), Vector3(22.8, _terrain_y(22.8) + 5.55, -2.95), 0.014, 0.92, _mat["iron_dark"], &"SlopeCableB")
	# 路边老树与冬灌
	Kit3D.dead_tree(self, Vector3(8.4, _terrain_y(8.4), -3.25), 6.8, _mat["bark"], _mat["snow_solid"], 8221, &"SlopeTreeA")
	Kit3D.dead_tree(self, Vector3(23.2, _terrain_y(23.2), -3.45), 6.4, _mat["bark"], _mat["snow_solid"], 8222, &"SlopeTreeB")
	Kit3D.prop(self, "painted_wooden_bench", Vector3(9.6, _terrain_y(9.6), -1.65), 0.0, 0.92, "SlopeBench")


func _build_backdrop_and_foreground() -> void:
	Kit3D.far_town_silhouettes(self, -10.0, X_MAX + 12.0, 1.2, -13.5, Color(0.14, 0.18, 0.25), 8241, &"LampFarTown")
	Kit3D.far_forest_band(self, _pines, -8.0, X_MAX + 10.0, 0.8, -19.0, -10.0, 15, 10.0, 16.5, Color(0.22, 0.28, 0.36), true, _mat["snow_solid"], 8242)
	add_far_ridges(-18.0, X_MAX + 22.0, 1.2, 8250, 4)
	Kit3D.grad_quad(self, Vector3(X_MAX * 0.5, 4.4, -9.8), Vector2(46.0, 10.2), Color(0.12, 0.16, 0.23), 0.28, false)
	# 前景画框
	Kit3D.fg_overhang_branch(self, Vector3(-0.6, 6.6, 2.28), 4.6, 1.0, _mat["bark_fg"], 8261, &"FgBranchLampL")
	Kit3D.fg_overhang_branch(self, Vector3(X_MAX + 0.6, 10.4, 2.28), 4.6, -1.0, _mat["bark_fg"], 8262, &"FgBranchLampR")
	for fx in [7.2, 20.5]:
		add_rock(Vector3(fx, _terrain_y(fx) - 0.45, 2.02), Vector3(1.6, 1.15, 0.54), "rock", 8270 + int(fx), false, 0.32, false, StringName("FgLampRock_%d" % int(fx)))
	Kit3D.snow_particles(self, Vector3(X_MAX * 0.5, 6.4, 0.2), Vector3(18.0, 4.4, 4.6), 105)


func _setup_interactions_and_spawn() -> void:
	register_edge_exit("left", X_MIN + 0.55, &"east", &"from_lamp")
	add_door(Vector3(STUDIO_DOOR_X, _terrain_y(STUDIO_DOOR_X) + 0.9, DEPTH), "进入电工工作室", &"studio", &"default", 1.45)
	add_door(Vector3(OFFICE_DOOR_X, _terrain_y(OFFICE_DOOR_X) + 0.9, DEPTH), "进入社区办事处", &"office", &"from_lamp", 1.55)

	var sx := 2.2
	var face := 1
	match Game.spawn_id:
		&"from_studio":
			sx = STUDIO_DOOR_X
			face = 1
		&"from_office":
			sx = OFFICE_DOOR_X
			face = -1
		&"from_east", &"default":
			sx = 2.2
			face = 1
		_:
			sx = 2.2
			face = 1

	set_player_spawn(
		Vector3(sx, _terrain_y(sx) + 0.18, DEPTH),
		[
			[Vector3(4.2, _terrain_y(4.2) + 3.2, -0.4), Color(1.16, 0.88, 0.52), 6.2],
			[Vector3(11.4, _terrain_y(11.4) + 3.2, -0.4), Color(1.16, 0.88, 0.52), 6.2],
			[Vector3(STUDIO_DOOR_X, _terrain_y(STUDIO_DOOR_X) + 1.8, -0.8), Color(1.12, 0.86, 0.54), 4.6],
			[Vector3(21.4, _terrain_y(21.4) + 3.2, -0.4), Color(1.16, 0.88, 0.52), 6.2],
			[Vector3(OFFICE_DOOR_X, _terrain_y(OFFICE_DOOR_X) + 2.2, -0.8), Color(0.86, 0.92, 1.04), 5.4],
		],
		-3.2, -3.0, X_MAX + 3.0, Color(0.76, 0.78, 0.85), face)
