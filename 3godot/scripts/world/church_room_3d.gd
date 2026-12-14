extends BuchaSliceBase
## 教堂坡（church）。
## 核心构图：安静寒冷的长雪坡尽头矗立着东欧石砖老教堂（宽 32m，高差 0→3.4m）：
## - 长雪坡、石砖矮墙、锻铁围栏、稀落孤灯与冬季枯树
## - 坡顶教堂正立面：石基台阶、尖拱大门（第一夜锁定！）、细长高拱黑窗、陡坡灰瓦屋顶、高耸石砖钟楼与十字架剪影
## - 教堂门前几丛枯萎的百合植物（环境道具，非角色）
## - 东侧以高大锻铁栅栏与浓雾封锁（通往大块二松林，第一章严禁制作大块二松林！）。

const X_MIN := 0.0
const X_MAX := 32.0
const CHURCH_DOOR_X := 24.4


func _ready() -> void:
	_boot_slice(&"church", "BUCHA_CHURCH_SHOT")
	setup_outdoor_env(
		"moonless_golf",
		Color(0.09, 0.13, 0.21), 8.0, 28.0,
		Color(0.24, 0.30, 0.40), 0.64, 0.30, Vector3(-30.0, 194.0, 0.0), 0.020)

	_build_church_snow_slope()
	_build_church_architecture()
	_build_withered_lilies_and_fence()
	_build_backdrop_and_foreground()
	_setup_interactions_and_spawn()

	_shot_points = [
		[5.6, _terrain_y(5.6) + 0.2, "church_01_snow_slope.png"],
		[16.2, _terrain_y(16.2) + 0.2, "church_02_approach.png"],
		[CHURCH_DOOR_X - 1.0, _terrain_y(CHURCH_DOOR_X) + 0.2, "church_03_sanctuary.png"],
	]
	_finish_slice(Rect2(-1.0, -0.6, X_MAX + 2.0, 16.0), 2.85, 15.8)


func _terrain_y(x: float) -> float:
	# 长缓安静雪坡：0..20.5 缓升至 3.4m，20.5..32.0 为教堂前石坪
	return 3.40 * smoothstep(1.5, 20.5, x)


func _build_church_snow_slope() -> void:
	Kit3D.terrain_ribbon(self, -2.0, 20.8, Callable(self, "_terrain_y"), -4.4, 1.15, -2.8, _mat["snow"], _mat["rock_cliff"], 8401, 0.25, 0.22, false, &"ChurchSnowSlope")
	Kit3D.terrain_ribbon(self, 20.4, X_MAX + 2.5, Callable(self, "_terrain_y"), -4.4, 1.15, -2.8, _mat["cobble"], _mat["stone_wall"], 8402, 0.25, 0.16, false, &"ChurchPlazaStone")
	Kit3D.terrain_collision(self, -2.0, X_MAX + 2.5, Callable(self, "_terrain_y"), -4.0, 1.25, 0.72, 0.72, &"ChurchGroundCol")
	add_block(-6.0, X_MAX + 10.0, -2.4, 0.2, -22.0, -4.0, "snow_solid", &"ChurchHillMass", false, 0.0)
	add_invisible_wall(X_MAX - 1.4, 2.0, 12.0, &"ChurchEastSeal")


func _build_church_architecture() -> void:
	var cy := _terrain_y(CHURCH_DOOR_X)
	var cx := CHURCH_DOOR_X
	# 教堂宏伟石砖立面：高台基 + 主殿石墙 + 两侧扶壁 + 陡坡屋顶 + 石砖钟楼塔尖
	add_block(cx - 4.8, cx + 4.8, cy - 0.2, cy + 0.75, -6.8, -1.75, "stone_wall", &"ChurchPlinth", false, 0.03)
	add_block(cx - 4.4, cx + 4.4, cy + 0.75, cy + 6.45, -6.5, -2.05, "stone_wall", &"ChurchNaveWall", false, 0.025)
	# 4 根突出石砌扶壁（Buttresses）
	for bx in [cx - 4.3, cx - 1.65, cx + 1.65, cx + 4.3]:
		add_block(bx - 0.34, bx + 0.34, cy + 0.75, cy + 6.65, -2.18, -1.68, "brick_moss", StringName("Buttress_%d" % int(bx * 10)), false, 0.025)
	# 教堂主殿陡坡正面山墙与灰瓦顶
	Kit3D.put_mesh(self, Kit3D.gable_wall_mesh(8.8, 3.6, 4.4, true), Vector3(cx, cy + 6.45, -4.25), _mat["stone_wall"], &"ChurchGable", true)
	Kit3D.put_mesh(self, Kit3D.front_gable_roof_mesh(8.8, 4.4, 3.6, 0.45, 0.45, 0.16), Vector3(cx, cy + 6.40, -4.25), _mat["roof_slate"], &"ChurchRoof", true)
	# 居中石砖钟楼 + 尖顶塔帽 + 铁十字架剪影
	add_block(cx - 1.45, cx + 1.45, cy + 8.6, cy + 12.4, -5.6, -2.8, "stone_wall", &"BellTower", false, 0.025)
	Kit3D.put_mesh(self, Kit3D.front_gable_roof_mesh(3.1, 3.0, 2.8, 0.20, 0.20, 0.12), Vector3(cx, cy + 12.35, -4.2), _mat["roof_slate"], &"BellSpire", true)
	add_block(cx - 0.06, cx + 0.06, cy + 14.9, cy + 16.3, -4.26, -4.14, "iron_dark", &"CrossV", false, 0.008)
	add_block(cx - 0.42, cx + 0.42, cy + 15.65, cy + 15.77, -4.26, -4.14, "iron_dark", &"CrossH", false, 0.008)
	# 石拱大门洞（拱券 + 沉重深色双扇木门 + 宽石阶，门内漆黑锁定）
	Kit3D.put_mesh(self, Kit3D.arch_segment_mesh(2.2, 1.05, 0.65, 0.34, 14), Vector3(cx, cy + 2.65, -2.02), _mat["brick_old"], &"ChurchPortalArch", true)
	Kit3D.door_assembly(self, Vector3(cx, cy + 0.75, -2.02), Vector2(1.96, 2.85), _mat["stone_wall"], _mat["dark_wood"], _mat["stone_wall"], null, 4, &"ChurchLockedDoor")
	# 两侧窄高拱形暗窗 + 玫瑰窗框（全灭，突出冷寂）
	Kit3D.window_assembly(self, Vector3(cx - 2.95, cy + 3.55, -2.02), Vector2(0.92, 2.35), _mat["stone_wall"], _mat["glass_dark"], 1, 3, null, &"ChurchWinL")
	Kit3D.window_assembly(self, Vector3(cx + 2.95, cy + 3.55, -2.02), Vector2(0.92, 2.35), _mat["stone_wall"], _mat["glass_dark"], 1, 3, null, &"ChurchWinR")
	Kit3D.window_assembly(self, Vector3(cx, cy + 5.65, -2.02), Vector2(1.35, 1.35), _mat["stone_wall"], _mat["glass_dark"], 2, 2, null, &"ChurchRoseWin")
	# 东侧封锁大块二松林口的锻铁高栅门（严禁建出松林）
	Kit3D.iron_fence_run(self, cx + 4.8, X_MAX + 0.5, func(_v: float) -> float: return cy, -1.2, 2.55, _mat["iron_dark"], _mat["stone_wall"], 2.4, &"BlockOutskirtsFence")
	Kit3D.prop(self, "large_iron_gate", Vector3(X_MAX - 1.2, cy, 0.2), 90.0, 1.05, "LockedPineGate")


func _build_withered_lilies_and_fence() -> void:
	# 沿坡矮石墙与锻铁护栏
	Kit3D.iron_fence_run(self, 1.4, 19.6, Callable(self, "_terrain_y"), -2.18, 1.28, _mat["iron_dark"], _mat["stone_wall"], 3.6, &"ChurchSlopeRail")
	# 仅一盏静谧清冷的孤灯在坡中段，保持教堂坡寂静寒冷
	add_street_lamp(Vector3(12.2, _terrain_y(12.2), -1.18), 1, 1.85, 8.2, Color(0.98, 0.82, 0.58), "ChurchLoneLamp")
	Kit3D.dead_tree(self, Vector3(6.4, _terrain_y(6.4), -3.15), 7.6, _mat["bark"], _mat["snow_solid"], 8421, &"ChurchDeadTreeA")
	Kit3D.dead_tree(self, Vector3(17.4, _terrain_y(17.4), -3.35), 6.8, _mat["bark"], _mat["snow_solid"], 8422, &"ChurchDeadTreeB")
	# 教堂石阶两侧几丛枯萎百合（细垂干茎+淡灰残苞植物道具，呼应《地图.md》）
	var petal_mat := Kit3D.silhouette_mat(Color(0.72, 0.75, 0.80))
	var cy := _terrain_y(CHURCH_DOOR_X)
	for lx in [CHURCH_DOOR_X - 2.15, CHURCH_DOOR_X + 2.15]:
		Kit3D.winter_shrub(self, Vector3(lx, cy, -1.35), _mat["bark"], _mat["snow_solid"], 8440 + int(lx), 0.72, StringName("WitheredLilyStems_%d" % int(lx)))
		for fi in 3:
			var bud := Vector3(lx + (float(fi) - 1.0) * 0.22, cy + 0.48 + 0.08 * float(fi % 2), -1.28)
			Kit3D.put_mesh(self, Kit3D.rock_mesh(8450 + fi + int(lx), Vector3(0.11, 0.14, 0.11), 0.22), bud, petal_mat, StringName("LilyBud_%d_%d" % [int(lx), fi]), false)
	Kit3D.prop(self, "painted_wooden_bench", Vector3(15.2, _terrain_y(15.2), -1.55), 0.0, 0.94, "ChurchSlopeBench")


func _build_backdrop_and_foreground() -> void:
	Kit3D.far_forest_band(self, _pines, -8.0, 22.0, 0.5, -16.5, -7.8, 12, 10.0, 16.5, Color(0.20, 0.26, 0.34), true, _mat["snow_solid"], 8461)
	add_far_ridges(-18.0, X_MAX + 20.0, 1.4, 8470, 4)
	Kit3D.grad_quad(self, Vector3(X_MAX * 0.5, 4.8, -9.8), Vector2(46.0, 11.0), Color(0.10, 0.14, 0.22), 0.36, false)
	# 前景暗影画框
	Kit3D.fg_overhang_branch(self, Vector3(-0.6, 6.8, 2.28), 5.0, 1.0, _mat["bark_fg"], 8481, &"FgBranchChL")
	Kit3D.fg_overhang_branch(self, Vector3(18.5, 9.8, 2.32), 4.6, -1.0, _mat["bark_fg"], 8482, &"FgBranchChM")
	add_rock(Vector3(9.2, _terrain_y(9.2) - 0.48, 2.02), Vector3(1.8, 1.35, 0.56), "rock", 8491, false, 0.34, false, &"FgChRockA")
	Kit3D.snow_particles(self, Vector3(X_MAX * 0.5, 6.8, 0.2), Vector3(18.0, 4.8, 4.8), 115)


func _setup_interactions_and_spawn() -> void:
	register_edge_exit("left", X_MIN + 0.55, &"office", &"from_church")
	add_door(Vector3(1.8, _terrain_y(1.8) + 0.9, DEPTH), "返回社区办事处", &"office", &"from_church", 1.45)
	add_locked_door(Vector3(CHURCH_DOOR_X, _terrain_y(CHURCH_DOOR_X) + 0.9, DEPTH), "推开教堂大门", "厚重的教堂大门紧锁着，第一夜无法进入。", 1.75, &"church")
	add_locked_door(Vector3(X_MAX - 2.2, _terrain_y(X_MAX - 2.2) + 0.9, DEPTH), "查看铁栅门", "铁栅门用粗铁链锁死了，外面是一片看不清的浓雾。", 1.65)

	set_player_spawn(
		Vector3(2.4, _terrain_y(2.4) + 0.18, DEPTH),
		[
			[Vector3(12.2, _terrain_y(12.2) + 3.2, -0.6), Color(1.02, 0.86, 0.62), 5.8],
		],
		-3.2, -3.0, X_MAX + 3.0, Color(0.70, 0.76, 0.86), 1)
