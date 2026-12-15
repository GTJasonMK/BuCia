extends BuchaSliceBase
## 锈管东口（mouth）。
## 核心构图：从地下潮湿黑暗涵洞重返地面冬夜的强光影过渡切片（宽 24m）：
## - 西段（0..7.8m）：厚重混凝土拱形涵洞口、半破锈铁防鼠格栅、洞顶冰柱与土坡挡墙（无暖光）
## - 东段（7.8..24.0m）：水泥底面无缝过渡到覆雪上坡（Y=0.0 → Y=2.35m），开阔冷蓝夜空、高大松林、远山剪影与飘雪迎面而来
## - 西连 pipe（街底锈管），东上坡连 night（夜路东段），绝不传送回广场。

const X_MIN := 0.0
const X_MAX := 24.0
const MOUTH_X := 7.6


func _ready() -> void:
	_boot_slice(&"mouth", "BUCHA_MOUTH_SHOT")
	setup_outdoor_env(
		"satara_night",
		Color(0.09, 0.14, 0.22), 8.5, 30.0,
		Color(0.26, 0.34, 0.46), 0.70, 0.32, Vector3(-28.0, 192.0, 0.0), 0.018)

	_build_mouth_slope_and_culvert()
	_build_concrete_pipe_exit_headwall()
	_build_outdoor_pine_emergence()
	_build_foreground_and_lighting()
	_setup_interactions_and_spawn()

	_shot_points = [
		[3.2, _terrain_y(3.2) + 0.2, "mouth_01_inside_culvert.png"],
		[MOUTH_X + 1.8, _terrain_y(MOUTH_X + 1.8) + 0.2, "mouth_02_pipe_exit.png"],
		[19.2, _terrain_y(19.2) + 0.2, "mouth_03_snow_climb.png"],
	]
	_finish_slice(Rect2(-1.0, -0.8, X_MAX + 2.0, 12.2))


func _terrain_y(x: float) -> float:
	# 管内平缓低洼(0..8.4m)，出管后平滑爬坡 2.35m 回到夜路地面高度
	return 2.35 * smoothstep(8.4, 21.8, x)


func _build_mouth_slope_and_culvert() -> void:
	# 管内潮湿混凝土底 + 管外连续雪坡地形
	Kit3D.terrain_ribbon(self, -2.0, MOUTH_X + 1.4, Callable(self, "_terrain_y"), -3.8, 1.15, -2.8, _mat["concrete_crack"], _mat["concrete"], 9301, 0.25, 0.16, false, &"CulvertFloor")
	Kit3D.terrain_ribbon(self, MOUTH_X + 1.0, X_MAX + 2.5, Callable(self, "_terrain_y"), -4.2, 1.15, -2.8, _mat["snow"], _mat["rock_cliff"], 9302, 0.25, 0.22, false, &"ExitSnowSlope")
	Kit3D.terrain_collision(self, -2.0, X_MAX + 2.5, Callable(self, "_terrain_y"), -3.6, 1.25, 0.72, 0.72, &"MouthGroundCol")
	# 涵洞口浅积水融冰
	var pm := PlaneMesh.new()
	pm.size = Vector2(7.6, 2.2)
	Kit3D.put_mesh(self, pm, Vector3(4.6, 0.015, -0.45), _mat["puddle"], &"CulvertOutflowIce", false)
	add_block(-5.0, X_MAX + 10.0, -2.0, -0.05, -24.0, -3.9, "snow_solid", &"MouthBackField", false, 0.0)


func _build_concrete_pipe_exit_headwall() -> void:
	# 西段幽暗混凝土拱洞（X=-1..MOUTH_X）+ 洞口厚重混凝土挡土翼墙与上方覆雪土坡
	Kit3D.tunnel_vault_run(self, -1.5, MOUTH_X, 0.0, 2.25, 1.25, -3.15, 1.25, _mat["concrete_crack"], _mat["brick_moss"], 2.8, &"MouthCulvertShell")
	# 洞口上方压顶厚重混凝土端墙与覆雪土坎
	add_block(-2.2, MOUTH_X + 0.45, 3.35, 6.45, -4.4, 1.45, "rock_cliff", &"OverCulvertEarth", false, 0.03)
	add_block(MOUTH_X - 0.35, MOUTH_X + 0.55, 2.75, 4.15, -3.6, 1.48, "concrete", &"CulvertHeadwall", false, 0.025)
	add_mound(Vector3(MOUTH_X - 1.2, 6.38, -0.8), 2.6, 0.65, "snow_solid", &"OverCulvertSnowA")
	add_mound(Vector3(MOUTH_X - 4.2, 6.35, -1.0), 2.8, 0.72, "snow_solid", &"OverCulvertSnowB")
	# 混凝土斜翼墙（Wing wall，挡住后侧冻土）
	add_block(MOUTH_X + 0.4, MOUTH_X + 3.4, -0.2, 2.45, -3.45, -2.75, "concrete_crack", &"WingWallBack", false, 0.025)
	# 洞口半破锈铁防鼠格栅（斜掀在一边，玩家畅通钻出）
	var broken_grate := add_block(MOUTH_X + 0.15, MOUTH_X + 0.32, 0.15, 2.35, -2.65, -1.25, "grate", &"BrokenExitGrate", false, 0.01)
	broken_grate.rotation_degrees = Vector3(8.0, 28.0, -10.0)
	# 洞口檐下垂挂数根冷冰柱（用 lathe_mesh 制作）
	var ice_mat := Kit3D.window_glass_mat(Color(0.76, 0.88, 1.0), Color(0.28, 0.42, 0.60), 0.35, 0.12)
	var ice_prof := PackedVector2Array([Vector2(0.004, -0.58), Vector2(0.028, -0.28), Vector2(0.052, 0.0)])
	for ix in [MOUTH_X + 0.15, MOUTH_X + 0.28, MOUTH_X + 0.40]:
		Kit3D.put_mesh(self, Kit3D.lathe_mesh(ice_prof, 7, int(ix * 31), 0.15), Vector3(ix, 3.05, -0.65 + fmod(ix * 3.0, 1.2)), ice_mat, StringName("Icicle_%d" % int(ix * 100)), false)
	# 管口外露出一段废弃锈管残端
	Kit3D.rust_pipe_segment(self, Vector3(MOUTH_X - 0.8, 1.25, -2.25), Vector3(MOUTH_X + 2.4, 1.12, -2.25), 0.24, _mat["rust_pipe"], _mat["iron_dark"], true, &"OutfallSidePipe")


func _build_outdoor_pine_emergence() -> void:
	# 管口之外骤然展开的冬夜松林、枯树、积雪巨石与雪坡灌木（绝无暖光）
	Kit3D.dead_tree(self, Vector3(12.2, _terrain_y(12.2), -2.65), 7.8, _mat["bark"], _mat["snow_solid"], 9321, &"MouthTreeA")
	Kit3D.dead_tree(self, Vector3(18.6, _terrain_y(18.6), -3.15), 8.6, _mat["bark"], _mat["snow_solid"], 9322, &"MouthTreeB")
	for rx in [10.4, 14.8, 20.6]:
		add_rock(Vector3(rx, _terrain_y(rx) + 0.22, -2.15), Vector3(1.25, 0.88, 0.92), "rock", 9330 + int(rx), false, 0.40, false, StringName("MouthRock_%d" % int(rx)))
	for sx in [9.6, 13.4, 16.8, 21.4]:
		Kit3D.winter_shrub(self, Vector3(sx, _terrain_y(sx), -1.95), _mat["bark"], _mat["snow_solid"], 9340 + int(sx), 1.0, StringName("MouthShrub_%d" % int(sx)))
	# 多层冷杉林与远山脊（与洞内幽闭黑暗形成剧烈反差！）
	Kit3D.far_forest_band(self, _pines, 6.0, X_MAX + 10.0, 0.6, -12.5, -5.8, 14, 9.5, 16.5, Color(0.24, 0.31, 0.40), true, _mat["snow_solid"], 9351)
	Kit3D.far_forest_band(self, _pines, -4.0, X_MAX + 12.0, 0.4, -20.5, -13.5, 16, 14.0, 21.0, Color(0.16, 0.22, 0.31), false, null, 9352)
	add_far_ridges(-14.0, X_MAX + 20.0, 0.8, 9360, 4)
	Kit3D.grad_quad(self, Vector3(15.0, 3.6, -9.8), Vector2(34.0, 9.4), Color(0.11, 0.16, 0.25), 0.32, false)


func _build_foreground_and_lighting() -> void:
	# 前景画框：东侧雪坡垂枝与近景暗岩
	Kit3D.fg_overhang_branch(self, Vector3(X_MAX + 0.6, 8.6, 2.28), 5.2, -1.0, _mat["bark_fg"], 9371, &"FgBranchMouthR")
	add_rock(Vector3(13.8, _terrain_y(13.8) - 0.50, 2.02), Vector3(1.9, 1.35, 0.58), "rock", 9381, false, 0.36, false, &"FgMouthRock")
	# 强烈地下→地面光照对比：管内阴暗，管口处斜射入冷蓝清澈月光，无任何暖灯！
	Kit3D.omni(self, Vector3(2.8, 1.85, -1.2), Color(0.40, 0.48, 0.58), 0.55, 5.2)
	Kit3D.omni(self, Vector3(MOUTH_X + 2.2, 2.6, -0.4), Color(0.62, 0.80, 1.04), 1.95, 9.8)
	Kit3D.snow_particles(self, Vector3(16.5, 6.2, 0.0), Vector3(11.0, 3.8, 4.6), 115)
	Kit3D.dust_particles(self, Vector3(MOUTH_X + 0.8, 1.8, -0.6), Vector3(2.8, 1.4, 1.2), 34, Color(0.68, 0.84, 1.0, 0.34))


func _setup_interactions_and_spawn() -> void:
	register_edge_exit("left", X_MIN + 0.55, &"pipe", &"from_mouth")
	register_edge_exit("right", X_MAX - 0.55, &"night", &"from_mouth")
	add_door(Vector3(1.6, _terrain_y(1.6) + 0.9, DEPTH), "退回街底锈管", &"pipe", &"from_mouth", 1.55)

	var sx := 2.4
	var face := 1
	match Game.spawn_id:
		&"from_night", &"east":
			sx = X_MAX - 2.4
			face = -1
		&"from_pipe", &"default":
			sx = 2.4
			face = 1
		_:
			sx = 2.4
			face = 1

	set_player_spawn(
		Vector3(sx, _terrain_y(sx) + 0.18, DEPTH),
		[
			[Vector3(2.8, 1.8, -0.8), Color(0.56, 0.64, 0.76), 4.6],
			[Vector3(MOUTH_X + 2.2, 2.4, -0.2), Color(0.72, 0.86, 1.04), 7.8],
		],
		-3.6, -3.0, X_MAX + 3.0, Color(0.70, 0.78, 0.88), face)
