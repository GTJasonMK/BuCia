extends BuchaSliceBase
## 街底锈管（pipe）。
## 核心构图：小镇地下超长、压迫感极强的老旧供水/排水管道廊（宽 58m）：
## - 通过四段差异化空间打破长距离重复感：
##   1) 西段汇流阀室（0..15m）：高拱混凝土室、大型阀门组与浅积水
##   2) 中西段检修栈道（15..30m）：铁格栅高差台面、交错法兰粗锈管、弯头支管与渗水滴雾
##   3) 中东博莱斯交汇室（30..44m）：上方斜贯入巨型垂直/斜向锈管（F 爬出至 boles / night），形成地下立体枢纽
##   4) 东段破损涵管（44..58m）：混凝土剥落、管腔放宽、冷蓝风雪微光从东口渗透进来（接 mouth）
## - 冷白检修微光与深邃暗部交替，严禁把整条通道照亮成现代地铁站。

const X_MIN := 0.0
const X_MAX := 58.0
const SHAFT_X := 2.0
const BOLES_JOIN_X := 35.4
const MOUTH_EXIT_X := 56.2


func _ready() -> void:
	_boot_slice(&"pipe", "BUCHA_PIPE_SHOT")
	setup_indoor_env(
		Color(0.012, 0.016, 0.022),
		Color(0.14, 0.18, 0.24), 0.38,
		Color(0.05, 0.07, 0.11), 22.0, 0.020)

	_build_tunnel_floor_and_puddles()
	_build_four_distinct_pipe_sections()
	_build_boles_branch_shaft()
	_build_valves_pipes_and_foreground()
	_build_pipe_lighting()
	_setup_interactions_and_spawn()

	_shot_points = [
		[6.4, _floor_y(6.4) + 0.2, "pipe_01_west_valves.png"],
		[BOLES_JOIN_X, _floor_y(BOLES_JOIN_X) + 0.2, "pipe_02_boles_junction.png"],
		[50.5, _floor_y(50.5) + 0.2, "pipe_03_east_approach.png"],
	]
	_finish_slice(Rect2(-1.0, -1.2, X_MAX + 2.0, 8.8), 2.10, 14.6)


func _floor_y(x: float) -> float:
	# 中西检修台略抬高 0.45m，中东博莱斯汇流处下沉 0.22m 积水，打破笔直走廊单调感
	var catwalk := 0.45 * smoothstep(14.5, 16.5, x) * (1.0 - smoothstep(28.5, 30.5, x))
	var sump := -0.22 * smoothstep(31.0, 33.5, x) * (1.0 - smoothstep(39.0, 41.5, x))
	return catwalk + sump


func _build_tunnel_floor_and_puddles() -> void:
	Kit3D.terrain_ribbon(self, -1.5, X_MAX + 1.5, Callable(self, "_floor_y"), -3.4, 1.15, -2.6, _mat["concrete_crack"], _mat["concrete"], 9201, 0.35, 0.14, true, &"PipeFloor")
	# 地下积水反光带（汇流井室、博莱斯洼地与东段）
	for spec in [[6.5, 7.2, 0.02], [35.4, 8.6, -0.18], [48.2, 6.4, 0.02]]:
		var pm := PlaneMesh.new()
		pm.size = Vector2(float(spec[1]), 2.6)
		Kit3D.put_mesh(self, pm, Vector3(float(spec[0]), float(spec[2]), -0.45), _mat["puddle"], StringName("PipePuddle_%d" % int(spec[0])), false)
	# 上下外围深土暗壳
	add_block(-4.0, X_MAX + 4.0, -4.0, -1.8, -3.8, 1.8, "void", &"PipeUnderVoid", false, 0.0)
	add_block(-4.0, X_MAX + 4.0, 4.4, 9.0, -3.8, 1.8, "void", &"PipeOverVoid", false, 0.0)
	add_block(-2.2, 0.1, -2.0, 5.2, -3.6, 1.4, "brick_moss", &"PipeWestEndWall", true, 0.02)
	add_block(X_MAX - 0.1, X_MAX + 2.2, -2.0, 5.2, -3.6, 1.4, "concrete_crack", &"PipeEastEndWall", true, 0.02)


func _build_four_distinct_pipe_sections() -> void:
	# 第 1 段（0..15m）：砖混汇流拱廊
	Kit3D.tunnel_vault_run(self, 0.0, 15.0, 0.0, 2.35, 1.35, -3.15, 1.25, _mat["brick_moss"], _mat["concrete"], 3.6, &"PipeSec1Vault")
	# 第 2 段（15..30m）：低矮压迫混凝土检修管廊 + 铁格栅高台
	Kit3D.tunnel_vault_run(self, 15.0, 30.0, 0.35, 2.05, 1.10, -3.05, 1.20, _mat["concrete_crack"], _mat["iron_dark"], 3.0, &"PipeSec2Vault")
	add_block(16.2, 28.8, 0.36, 0.46, -1.2, 0.95, "grate", &"CatwalkGrateDeck", false, 0.008)
	# 第 3 段（30..44m）：高大博莱斯交汇阀室
	Kit3D.tunnel_vault_run(self, 30.0, 44.0, -0.25, 2.95, 1.45, -3.35, 1.30, _mat["concrete"], _mat["brick_old"], 4.4, &"PipeSec3Vault")
	# 第 4 段（44..58m）：老旧破损排水涵洞，逐步趋向东口
	Kit3D.tunnel_vault_run(self, 44.0, 58.0, 0.0, 2.55, 1.30, -3.20, 1.25, _mat["concrete_crack"], _mat["stone_wall"], 3.8, &"PipeSec4Vault")


func _build_boles_branch_shaft() -> void:
	# 博莱斯家接入主锈管的巨型斜竖铁管（强烈视觉地标，清晰标出向上返回地面 boles 的通道）
	var by := _floor_y(BOLES_JOIN_X)
	Kit3D.rust_pipe_segment(self, Vector3(BOLES_JOIN_X, by + 0.95, -2.05), Vector3(BOLES_JOIN_X - 0.85, by + 4.45, -2.45), 0.78, _mat["rust_pipe"], _mat["iron_dark"], true, &"BolesJoinPipe")
	Kit3D.put_mesh(self, Kit3D.tapered_limb_mesh(PackedVector3Array([Vector3(BOLES_JOIN_X, by + 0.92, -1.92), Vector3(BOLES_JOIN_X, by + 0.92, -1.78)]), PackedFloat32Array([0.62, 0.62]), 14, 9221, 0.0), Vector3.ZERO, _mat["void"], &"BolesJoinMouth", false)
	Kit3D.prop(self, "wooden_ladder", Vector3(BOLES_JOIN_X + 1.05, by, -1.95), 0.0, 1.05, "BolesClimbLadder")
	Kit3D.prop_piece(self, "modular_pipes", "pipe_chamber_large_metal", Vector3(BOLES_JOIN_X - 2.4, by + 1.15, -2.35), 0.0, 1.4, "BolesChamber")


func _build_valves_pipes_and_foreground() -> void:
	# 贯穿全段的高低错落粗大锈铁主管道与支管弯头（避免直线单一）
	Kit3D.rust_pipe_segment(self, Vector3(0.4, 2.25, -2.45), Vector3(15.2, 2.25, -2.45), 0.36, _mat["rust_pipe"], _mat["iron_dark"], true, &"MainPipeW")
	Kit3D.rust_pipe_segment(self, Vector3(15.2, 2.25, -2.45), Vector3(16.6, 1.72, -2.35), 0.36, _mat["rust_pipe"], _mat["iron_dark"], true, &"MainPipeJogA")
	Kit3D.rust_pipe_segment(self, Vector3(16.6, 1.72, -2.35), Vector3(31.2, 1.72, -2.35), 0.34, _mat["rust_pipe"], _mat["iron_dark"], true, &"MainPipeMid")
	Kit3D.rust_pipe_segment(self, Vector3(31.2, 1.72, -2.35), Vector3(33.2, 2.55, -2.55), 0.34, _mat["rust_pipe"], _mat["iron_dark"], true, &"MainPipeJogB")
	Kit3D.rust_pipe_segment(self, Vector3(33.2, 2.55, -2.55), Vector3(57.4, 2.40, -2.45), 0.42, _mat["rust_pipe"], _mat["iron_dark"], true, &"MainPipeE")
	# 下层并行细支管与排水槽
	Kit3D.rust_pipe_segment(self, Vector3(1.2, 0.72, -2.62), Vector3(29.8, 0.95, -2.62), 0.16, _mat["iron_dark"], _mat["rust_pipe"], true, &"LowPipeW")
	Kit3D.rust_pipe_segment(self, Vector3(37.2, 0.82, -2.62), Vector3(56.8, 0.82, -2.62), 0.18, _mat["iron_dark"], _mat["rust_pipe"], true, &"LowPipeE")
	# 沿途分布多组 Poly Haven 管道三通、阀门手轮、S 弯管、锈桶与破栅
	var valve_xs := [4.8, 12.2, 19.6, 26.8, 33.4, 41.8, 49.6]
	for i in valve_xs.size():
		var vx: float = valve_xs[i]
		var vy := _floor_y(vx)
		var pname := "pipe_valve_large_metal" if i % 2 == 0 else "pipe_junction_t_metal"
		Kit3D.prop_piece(self, "modular_pipes", pname, Vector3(vx, vy + 1.35 + 0.25 * float(i % 2), -2.25), 0.0, 1.35, "PipeNode_%d" % i)
	Kit3D.prop_piece(self, "modular_pipes", "pipe_s_curve_1_metal", Vector3(23.2, 1.45, -2.18), 0.0, 1.45, "PipeSCurveA")
	Kit3D.prop_piece(self, "modular_pipes", "pipe_turn_long_metal", Vector3(45.5, 1.55, -2.22), 0.0, 1.45, "PipeTurnB")
	Kit3D.prop(self, "Barrel_02", Vector3(8.6, _floor_y(8.6), -1.85), 14.0, 0.88, "PipeBarrelA")
	Kit3D.prop(self, "wooden_crate_01", Vector3(43.2, _floor_y(43.2), -1.82), -18.0, 0.86, "PipeCrateB")
	# 西端回井道拱口 & 东端通向锈管东口拱口
	Kit3D.put_mesh(self, Kit3D.arch_segment_mesh(1.75, 0.90, 0.65, 0.24, 12), Vector3(SHAFT_X - 0.8, 1.45, -1.2), _mat["brick_moss"], &"WestShaftArch", true)
	Kit3D.put_mesh(self, Kit3D.arch_segment_mesh(2.10, 1.05, 0.75, 0.26, 12), Vector3(MOUTH_EXIT_X + 0.6, 1.55, -1.2), _mat["concrete_crack"], &"EastMouthArch", true)
	# 前景暗影管道肋柱（强化幽闭压迫感，贴在 Z=+1.5 边角且只压顶部/极低处，不挡人）
	for fx in [9.5, 22.0, 38.5, 51.0]:
		add_block(fx - 0.16, fx + 0.16, 3.05, 4.4, 1.35, 1.72, "concrete", StringName("FgRibTop_%d" % int(fx)), false, 0.015)
	Kit3D.rust_pipe_segment(self, Vector3(-1.0, 3.38, 1.48), Vector3(X_MAX + 1.0, 3.38, 1.48), 0.11, _mat["iron_dark"], _mat["rust_pipe"], false, &"FgTopPipe")


func _build_pipe_lighting() -> void:
	# 极克制的冷白工业检修微光（间隔拉大，中间大片幽暗）+ 东端透进微弱夜空冷蓝光
	var light_xs := [4.2, 18.4, 35.4, 46.8]
	for i in light_xs.size():
		var lx: float = light_xs[i]
		var ly := _floor_y(lx)
		Kit3D.prop(self, "security_light", Vector3(lx, ly + 2.85, -2.65), 0.0, 0.85, "PipeBulb_%d" % i)
		Kit3D.omni(self, Vector3(lx, ly + 2.52, -1.95), Color(0.68, 0.78, 0.90), 1.05 if i != 2 else 1.25, 7.6)
	# 东端透进来的冷蓝雪夜外光，引导出口方向
	Kit3D.omni(self, Vector3(X_MAX - 0.8, 1.85, -0.6), Color(0.56, 0.74, 0.98), 1.85, 8.8)
	Kit3D.dust_particles(self, Vector3(16.0, 1.6, -1.0), Vector3(14.0, 1.2, 1.2), 45, Color(0.64, 0.76, 0.88, 0.24))
	Kit3D.dust_particles(self, Vector3(44.0, 1.6, -1.0), Vector3(14.0, 1.2, 1.2), 45, Color(0.64, 0.76, 0.88, 0.24))


func _setup_interactions_and_spawn() -> void:
	register_edge_exit("left", X_MIN + 0.65, &"shaft", &"from_pipe")
	register_edge_exit("right", X_MAX - 0.65, &"mouth", &"from_pipe")
	add_door(Vector3(SHAFT_X, _floor_y(SHAFT_X) + 0.9, DEPTH), "返回井道", &"shaft", &"from_pipe", 1.55)
	add_door(Vector3(BOLES_JOIN_X, _floor_y(BOLES_JOIN_X) + 0.9, DEPTH), "沿支管爬回博莱斯家管口", &"night", &"from_pipe_boles", 1.65, 1.5, &"boles")
	add_door(Vector3(MOUTH_EXIT_X, _floor_y(MOUTH_EXIT_X) + 0.9, DEPTH), "走出锈管东口", &"mouth", &"from_pipe", 1.55)

	var sx := 2.4
	var face := 1
	match Game.spawn_id:
		&"from_boles":
			sx = BOLES_JOIN_X
			face = 1
		&"from_mouth", &"east":
			sx = X_MAX - 2.4
			face = -1
		&"from_shaft", &"default":
			sx = 2.4
			face = 1
		_:
			sx = 2.4
			face = 1

	set_player_spawn(
		Vector3(sx, _floor_y(sx) + 0.18, DEPTH),
		[
			[Vector3(4.2, 2.2, -1.2), Color(0.72, 0.80, 0.92), 5.6],
			[Vector3(18.4, 2.5, -1.2), Color(0.70, 0.78, 0.90), 5.6],
			[Vector3(35.4, 2.2, -1.2), Color(0.70, 0.80, 0.92), 6.0],
			[Vector3(X_MAX - 1.0, 1.8, -0.6), Color(0.66, 0.80, 0.98), 6.2],
		],
		-3.8, -3.0, X_MAX + 3.0, Color(0.60, 0.68, 0.78), face)
