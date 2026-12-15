extends BuchaSliceBase
## 宅邸后园（garden）。
## 核心构图：寂静清冷的冬季住宅后院（宽 22m，绝无花坛或春夏季鲜花）：
## - 薄雪碎石园路、冬日枯树与冷杉、砖砌老围墙与旧木篱、覆雪长椅与闲置农具木桶
## - 西端可回望罗琳达宅邸的红砖侧后墙与暖色窗格，建立真实空间联系
## - 东端为覆雪锁闭的后园石拱铁门（第一章不越界），西端返回 manor。

const X_MIN := 0.0
const X_MAX := 22.0


func _ready() -> void:
	_boot_slice(&"garden", "BUCHA_GARDEN_SHOT")
	setup_outdoor_env(
		"moonlit_golf",
		Color(0.10, 0.14, 0.21), 8.5, 29.0,
		Color(0.26, 0.32, 0.42), 0.66, 0.26, Vector3(-32.0, 190.0, 0.0), 0.017)

	_build_garden_terrain()
	_build_manor_rear_wall_and_fences()
	_build_winter_trees_and_yard_props()
	_build_backdrop_and_foreground()
	_setup_interactions_and_spawn()

	_shot_points = [
		[3.6, _terrain_y(3.6) + 0.2, "garden_01_manor_side.png"],
		[11.2, _terrain_y(11.2) + 0.2, "garden_02_winter_path.png"],
		[18.4, _terrain_y(18.4) + 0.2, "garden_03_back_wall.png"],
	]
	_finish_slice(Rect2(-0.8, -0.5, X_MAX + 1.6, 9.8))


func _terrain_y(x: float) -> float:
	return 0.16 * sin(x * 0.34)


func _build_garden_terrain() -> void:
	Kit3D.terrain_ribbon(self, -2.0, X_MAX + 2.0, Callable(self, "_terrain_y"), -4.6, 1.15, -2.6, _mat["snow"], _mat["soil"], 8601, 0.25, 0.18, true, &"GardenSnowGround")
	# 中央压实薄雪石板小径（嵌于雪地之上）
	add_block(-1.0, X_MAX - 1.2, -0.08, 0.04, -0.65, 0.92, "pave", &"GardenStonePath", false, 0.012)
	add_block(-5.0, X_MAX + 8.0, -1.8, -0.05, -20.0, -4.4, "snow_solid", &"GardenBackField", false, 0.0)
	add_invisible_wall(X_MAX - 0.8, -1.0, 7.0, &"GardenEastEndCol")


func _build_manor_rear_wall_and_fences() -> void:
	# 西端回望罗琳达宅邸后侧建筑（建立与 manor 的紧密空间连续性）
	Kit3D.east_euro_building(self, {
		"name": "ManorRearWingView",
		"x0": -1.8, "x1": 4.4, "y0": _terrain_y(1.5), "zf": -2.35, "zb": -6.2,
		"plinth_h": 0.72, "floor1_h": 3.00, "floor2_h": 2.55, "ridge_h": 1.80,
		"front_gable": false,
		"mat_plinth": _mat["stone_wall"],
		"mat_wall1": _mat["brick_red"],
		"mat_wall2": _mat["plaster_beige"],
		"mat_trim": _mat["stone_wall"],
		"mat_roof": _mat["roof_clay"],
		"mat_door": _mat["dark_wood"],
		"mat_glass_dark": _mat["glass_dark"],
		"mat_glass_warm": _mat["glass_soft"],
		"mat_snow": _mat["snow_solid"],
		"chimney": true, "chimney_x_rel": -0.15,
		"windows": [
			{"x": 2.2, "y": 2.15, "size": Vector2(1.06, 1.38), "lit": true, "light_energy": 0.95, "light_range": 4.4, "mx": 1, "my": 2},
			{"x": 2.2, "y": 4.95, "size": Vector2(1.02, 1.32), "lit": false, "mx": 1, "my": 1},
		],
	})
	# 后园北侧砖石围墙与老木篱交替延伸
	add_block(4.5, 13.8, -0.2, 2.05, -4.15, -3.72, "brick_moss", &"GardenNorthBrickWall", false, 0.025)
	add_block(4.4, 13.9, 2.02, 2.20, -4.22, -3.65, "stone_wall", &"GardenWallCoping", false, 0.02)
	Kit3D.wooden_fence_run(self, 13.8, X_MAX - 0.6, Callable(self, "_terrain_y"), -3.88, 1.72, _mat["wood_grey"], 8611, &"GardenEastWoodFence")
	# 东端尽头石墙与锁闭后园铁门
	add_block(X_MAX - 0.9, X_MAX + 0.6, -0.2, 2.85, -4.2, 1.3, "brick_moss", &"GardenEndWall", true, 0.025)
	Kit3D.prop(self, "large_iron_gate", Vector3(X_MAX - 1.05, _terrain_y(X_MAX - 1.0), -0.45), 90.0, 0.78, "GardenLockedRearGate")


func _build_winter_trees_and_yard_props() -> void:
	# 冬季树木与枯灌木（绝无春夏花卉）
	Kit3D.dead_tree(self, Vector3(8.2, _terrain_y(8.2), -2.55), 7.8, _mat["bark"], _mat["snow_solid"], 8621, &"GardenTreeA")
	Kit3D.dead_tree(self, Vector3(15.6, _terrain_y(15.6), -2.75), 6.9, _mat["bark"], _mat["snow_solid"], 8622, &"GardenTreeB")
	for sx in [5.6, 10.8, 13.4, 18.2]:
		Kit3D.winter_shrub(self, Vector3(sx, _terrain_y(sx), -2.18), _mat["bark"], _mat["snow_solid"], 8630 + int(sx), 1.02, StringName("GardenShrub_%d" % int(sx)))
	# 冬季庭院生活痕迹：覆雪木长椅、木野餐桌、铁锹、水桶、闲置储物箱、微弱挂灯
	Kit3D.prop(self, "painted_wooden_bench", Vector3(10.2, _terrain_y(10.2), -1.65), 6.0, 0.95, "GardenBench")
	Kit3D.prop(self, "wooden_picnic_table", Vector3(13.8, _terrain_y(13.8), -2.25), -10.0, 0.88, "GardenWinterTable")
	Kit3D.prop(self, "rusted_spade_01", Vector3(5.2, _terrain_y(5.2), -2.28), 26.0, 1.0, "GardenSpade")
	Kit3D.prop(self, "wooden_bucket_01", Vector3(5.75, _terrain_y(5.75), -2.15), 14.0, 1.0, "GardenBucket")
	Kit3D.prop(self, "Barrel_02", Vector3(18.8, _terrain_y(18.8), -2.45), -18.0, 0.94, "RainBarrel")
	Kit3D.prop(self, "wooden_lantern_01", Vector3(6.4, _terrain_y(6.4), -1.55), 12.0, 1.0, "GardenLantern")
	Kit3D.omni(self, Vector3(6.4, _terrain_y(6.4) + 0.72, -1.45), Color(1.08, 0.82, 0.48), 0.95, 4.8)


func _build_backdrop_and_foreground() -> void:
	Kit3D.far_forest_band(self, _pines, -6.0, X_MAX + 10.0, -0.2, -16.0, -6.8, 15, 9.5, 16.0, Color(0.22, 0.28, 0.36), true, _mat["snow_solid"], 8651)
	add_far_ridges(-14.0, X_MAX + 18.0, 0.0, 8660, 3)
	Kit3D.grad_quad(self, Vector3(X_MAX * 0.5, 2.4, -8.5), Vector2(36.0, 7.8), Color(0.11, 0.15, 0.22), 0.30, false)
	# 前景画框
	Kit3D.fg_overhang_branch(self, Vector3(-0.6, 6.4, 2.25), 5.0, 1.0, _mat["bark_fg"], 8671, &"FgBranchGdL")
	Kit3D.fg_overhang_branch(self, Vector3(X_MAX + 0.6, 6.4, 2.25), 4.6, -1.0, _mat["bark_fg"], 8672, &"FgBranchGdR")
	add_rock(Vector3(12.2, _terrain_y(12.2) - 0.45, 2.02), Vector3(1.65, 1.15, 0.52), "rock", 8681, false, 0.32, false, &"FgGdRock")
	Kit3D.snow_particles(self, Vector3(X_MAX * 0.5, 4.6, 0.2), Vector3(14.0, 3.2, 4.2), 85)


func _setup_interactions_and_spawn() -> void:
	register_edge_exit("left", X_MIN + 0.55, &"manor", &"from_garden")
	add_door(Vector3(1.8, _terrain_y(1.8) + 0.9, DEPTH), "返回罗琳达宅邸前院", &"manor", &"from_garden", 1.45)
	add_locked_door(Vector3(X_MAX - 1.6, _terrain_y(X_MAX - 1.6) + 0.9, DEPTH), "检查后园铁门", "后园尽头的老铁门早已锈死上锁，外面只有冻雪荒林。", 1.65, &"garden")

	set_player_spawn(
		Vector3(2.4, _terrain_y(2.4) + 0.18, DEPTH),
		[
			[Vector3(2.2, 2.2, -1.6), Color(1.06, 0.84, 0.56), 4.2],
			[Vector3(6.4, 1.0, -1.2), Color(1.08, 0.84, 0.52), 4.2],
		],
		-3.0, -2.5, X_MAX + 2.5, Color(0.72, 0.77, 0.85), 1)
