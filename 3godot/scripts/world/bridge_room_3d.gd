extends BuchaSliceBase
## 雪原断桥（bridge）。
## 核心构图：深切冰雪峡谷 + 断裂木板桥，桥上路线与沟底路线在同一切片内完全连通：
## - 上层路线：西岸(0..9.8) → 西侧残桥(9.8..14.8) → 2.6m 断裂缺口（可跃过）→ 东侧残桥(17.4..23.6) → 东岸(23.6..34.0)
## - 下层路线：从缺口跌落或西崖步阶进入深谷(Y=-5.4)，沿乱石冻溪与桥墩废墟向东，经东岸阶梯岩坡(20.6..27.6)重新爬回东岸汇合
## - 保持雪原荒野冷寂夜色，严禁出现小镇建筑。

const X_MIN := 0.0
const X_MAX := 34.0
const DECK_Y := 0.0
const GORGE_Y := -5.4
const GAP_X0 := 14.8
const GAP_X1 := 17.4


func _ready() -> void:
	_boot_slice(&"bridge", "BUCHA_BRIDGE_SHOT")
	setup_outdoor_env(
		"satara_night",
		Color(0.11, 0.16, 0.24), 9.0, 32.0,
		Color(0.30, 0.37, 0.48), 0.78, 0.32, Vector3(-28.0, 188.0, 0.0), 0.018)

	_build_banks_and_gorge()
	_build_broken_bridge_structure()
	_build_gorge_climb_route()
	_build_wilderness_props()
	_build_backdrop_and_foreground()
	_build_atmosphere()
	_setup_exits_and_spawn()

	_shot_points = [
		[5.2, DECK_Y + 0.2, "bridge_01_west_bank.png"],
		[16.0, DECK_Y - 1.2, "bridge_02_gap_gorge.png"],
		[27.8, DECK_Y + 0.2, "bridge_03_east_bank.png"],
	]
	_finish_slice(Rect2(-1.2, GORGE_Y - 1.4, X_MAX + 2.4, 15.2), 2.55, 15.6)


func _west_bank_y(x: float) -> float:
	return DECK_Y + sin(x * 0.42) * 0.12


func _east_bank_y(x: float) -> float:
	return DECK_Y + cos((x - 23.6) * 0.38) * 0.14


func _gorge_y(x: float) -> float:
	var t := clampf((x - 9.0) / 14.5, 0.0, 1.0)
	var dip := -0.35 * sin(t * PI)
	return GORGE_Y + dip + sin(x * 0.9) * 0.08


func _build_banks_and_gorge() -> void:
	# 西岸与东岸连续雪面地形 + 陡峭峡谷崖壁
	Kit3D.terrain_ribbon(self, -2.5, 9.9, Callable(self, "_west_bank_y"), -4.2, 1.15, GORGE_Y - 3.0, _mat["snow"], _mat["rock_cliff"], 7101, 0.26, 0.24, true, &"WestBank")
	Kit3D.terrain_ribbon(self, 23.5, X_MAX + 2.5, Callable(self, "_east_bank_y"), -4.2, 1.15, GORGE_Y - 3.0, _mat["snow"], _mat["rock_cliff"], 7102, 0.26, 0.24, true, &"EastBank")
	# 沟底连续碎石雪谷地面
	Kit3D.terrain_ribbon(self, 8.2, 24.4, Callable(self, "_gorge_y"), -5.4, 1.35, GORGE_Y - 3.2, _mat["rock"], _mat["rock_cliff"], 7103, 0.30, 0.18, true, &"GorgeFloor")
	# 沟底结冰浅溪反光带
	var stream := PlaneMesh.new()
	stream.size = Vector2(12.8, 3.8)
	Kit3D.put_mesh(self, stream, Vector3(15.6, GORGE_Y - 0.12, -1.6), _mat["puddle"], &"FrozenStream", false)

	# 峡谷两侧参差有机岩壁（消除垂直方墙感）
	for i in 7:
		var wy := lerpf(GORGE_Y + 0.4, DECK_Y - 0.6, float(i) / 6.0)
		add_rock(Vector3(9.45 - float(i % 2) * 0.35, wy, -1.15), Vector3(2.2, 1.55, 4.4), "rock_cliff", 7120 + i, false, 0.38, false, StringName("WestCliffRock%d" % i))
		add_rock(Vector3(24.05 + float(i % 2) * 0.35, wy, -1.35), Vector3(2.3, 1.55, 4.4), "rock_cliff", 7140 + i, false, 0.38, false, StringName("EastCliffRock%d" % i))
	# 峡谷深处后景崖墙（衬出沟谷垂直深度）
	add_block(-4.0, 9.2, GORGE_Y - 2.0, DECK_Y - 0.1, -14.0, -4.0, "rock_cliff", &"WestCliffMass", false, 0.0)
	add_block(24.2, X_MAX + 6.0, GORGE_Y - 2.0, DECK_Y - 0.1, -14.0, -4.0, "rock_cliff", &"EastCliffMass", false, 0.0)


func _build_broken_bridge_structure() -> void:
	# 东西石砌桥台（带翼墙与压顶石）
	add_block(8.8, 10.2, GORGE_Y - 1.0, DECK_Y - 0.04, -1.9, 1.15, "stone_wall", &"WestAbutment", true, 0.03)
	add_block(23.1, 24.5, GORGE_Y - 1.0, DECK_Y - 0.04, -1.9, 1.15, "stone_wall", &"EastAbutment", true, 0.03)
	# 两根主纵木梁（在缺口处折断下垂）
	for bz in [-1.05, 0.92]:
		add_block(9.8, GAP_X0 + 0.18, DECK_Y - 0.42, DECK_Y - 0.14, bz - 0.11, bz + 0.11, "dark_wood", StringName("WestGirder_%d" % int((bz + 2.0) * 10)), false, 0.015)
		add_block(GAP_X1 - 0.15, 23.6, DECK_Y - 0.42, DECK_Y - 0.14, bz - 0.11, bz + 0.11, "dark_wood", StringName("EastGirder_%d" % int((bz + 2.0) * 10)), false, 0.015)

	# 桥面碰撞（与视觉木板严格一致，中间留 2.6m 真实断裂缺口）
	add_block(9.7, GAP_X0, DECK_Y - 0.22, DECK_Y, -1.25, 1.15, "wood", &"WestDeckCol", true, 0.0)
	add_block(GAP_X1, 23.7, DECK_Y - 0.22, DECK_Y, -1.25, 1.15, "wood", &"EastDeckCol", true, 0.0)

	# 逐块铺设微歪、缺损的真实桥面木板（彻底告别平滑长方体桥面）
	var rng := RandomNumberGenerator.new()
	rng.seed = 7201
	var x := 9.95
	while x < 23.4:
		if x > GAP_X0 - 0.15 and x < GAP_X1 + 0.15:
			x += 0.34
			continue
		var pw := rng.randf_range(0.24, 0.30)
		var pz := rng.randf_range(2.25, 2.55)
		var plank := add_block(x, x + pw, DECK_Y - 0.12, DECK_Y + 0.015, -pz * 0.5 + 0.05, pz * 0.5 + 0.05, "wood" if rng.randf() > 0.35 else "wood_grey", StringName("Plank_%d" % int(x * 100)), false, 0.01)
		plank.rotation_degrees = Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(-2.2, 2.2), rng.randf_range(-1.8, 1.8))
		x += 0.34

	# 断口处折断垂落的残梁与木板、垂挂断铁索
	var broken_l := add_block(GAP_X0 - 0.15, GAP_X0 + 1.05, DECK_Y - 0.72, DECK_Y - 0.58, -0.95, 0.85, "wood", &"SnapPlankL", false, 0.012)
	broken_l.rotation_degrees = Vector3(0.0, 0.0, -38.0)
	var broken_r := add_block(GAP_X1 - 0.95, GAP_X1 + 0.12, DECK_Y - 0.65, DECK_Y - 0.52, -0.88, 0.88, "wood_grey", &"SnapPlankR", false, 0.012)
	broken_r.rotation_degrees = Vector3(0.0, 0.0, 32.0)
	Kit3D.catenary_cable(self, Vector3(GAP_X0 - 0.4, DECK_Y + 1.05, -1.15), Vector3(GAP_X0 + 0.5, DECK_Y - 1.85, -1.10), 0.022, 0.35, _mat["rust_pipe"], &"SnapCableL")
	Kit3D.catenary_cable(self, Vector3(GAP_X1 + 0.4, DECK_Y + 1.05, -1.15), Vector3(GAP_X1 - 0.4, DECK_Y - 1.65, -1.10), 0.022, 0.32, _mat["rust_pipe"], &"SnapCableR")

	# 木桁架桥墩与斜撑（扎根于沟底岩石）
	for px in [12.4, 20.6]:
		for pz in [-1.05, 0.85]:
			add_block(px - 0.16, px + 0.16, GORGE_Y - 0.4, DECK_Y - 0.18, pz - 0.16, pz + 0.16, "dark_wood", StringName("Pier_%d_%d" % [int(px * 10), int((pz + 2) * 10)]), false, 0.018)
		# X 形斜撑
		var b1 := add_block(px - 0.09, px + 0.09, GORGE_Y + 0.8, DECK_Y - 0.6, -1.02, -0.86, "dark_wood", StringName("BraceA_%d" % int(px * 10)), false, 0.012)
		b1.rotation_degrees = Vector3(0.0, 0.0, 22.0)
		var b2 := add_block(px - 0.09, px + 0.09, GORGE_Y + 0.8, DECK_Y - 0.6, -1.02, -0.86, "dark_wood", StringName("BraceB_%d" % int(px * 10)), false, 0.012)
		b2.rotation_degrees = Vector3(0.0, 0.0, -22.0)
		# 后侧破损木护栏
		var r_end := GAP_X0 - 0.1 if px < 16.0 else 23.4
		var r_start := 9.8 if px < 16.0 else GAP_X1 + 0.1
		Kit3D.wooden_fence_run(self, r_start, r_end, func(_v: float) -> float: return DECK_Y, -1.18, 1.08, _mat["dark_wood"], 7250 + int(px), StringName("BridgeRail_%d" % int(px)))

	# 沟底坠落的桥板残骸与折断木梁
	var debris := add_block(14.8, 17.6, GORGE_Y + 0.04, GORGE_Y + 0.24, -1.25, 0.45, "wood", &"FallenBridgeDebris", false, 0.016)
	debris.rotation_degrees = Vector3(6.0, 14.0, -8.0)


func _build_gorge_climb_route() -> void:
	# 东岸阶梯式天然石台 + 废弃维修木栈阶（每级高差 ≤ 1.15m，人物跳跃 7.4/g22≈1.24m 轻松跳上，也可顺斜板走回东岸！）
	var ledges := [
		[19.2, 21.4, -4.35, -4.15],
		[20.8, 22.8, -3.25, -3.05],
		[22.0, 23.8, -2.15, -1.95],
		[22.6, 24.4, -1.08, -0.88],
	]
	for i in ledges.size():
		var L: Array = ledges[i]
		var x0: float = L[0]
		var x1: float = L[1]
		var y0: float = L[2]
		var y1: float = L[3]
		add_block(x0, x1, y0, y1, -0.55, 1.08, "rock", StringName("ClimbLedge_%d" % i), true, 0.03)
		add_mound(Vector3((x0 + x1) * 0.5, y1 - 0.02, -0.35), 0.55, 0.12, "snow_solid", StringName("ClimbSnow_%d" % i))
	# 西岸辅助落脚石台（便于玩家安全主动下谷探索或返回）
	add_block(9.8, 11.4, -2.85, -2.65, -0.45, 1.05, "rock", &"WestDropLedge", true, 0.03)


func _build_wilderness_props() -> void:
	# 两岸枯树、石堆、灌木、倒木与沟底孤岩
	Kit3D.dead_tree(self, Vector3(3.6, _west_bank_y(3.6), -2.55), 6.8, _mat["bark"], _mat["snow_solid"], 7301, &"WestDeadTree")
	Kit3D.dead_tree(self, Vector3(28.8, _east_bank_y(28.8), -2.45), 7.6, _mat["bark"], _mat["snow_solid"], 7302, &"EastDeadTree")
	for x in [1.8, 6.8, 26.2, 31.4]:
		var gy := _west_bank_y(x) if x < 15.0 else _east_bank_y(x)
		Kit3D.winter_shrub(self, Vector3(x, gy, -2.15), _mat["bark"], _mat["snow_solid"], 7320 + int(x), 1.05, StringName("BankShrub_%d" % int(x)))
	for gx in [11.2, 13.8, 16.5, 18.6]:
		add_rock(Vector3(gx, _gorge_y(gx) + 0.18, -2.15), Vector3(1.15, 0.85, 0.95), "rock", 7350 + int(gx), false, 0.42, false, StringName("GorgeRock_%d" % int(gx)))
	# 桥头老木桩与半埋木箱
	Kit3D.prop(self, "wooden_crate_01", Vector3(7.6, _west_bank_y(7.6) - 0.06, -1.75), 24.0, 0.90, "BridgeWestCrate")
	Kit3D.prop(self, "wooden_lantern_01", Vector3(9.45, _west_bank_y(9.45), -1.35), 10.0, 1.0, "BridgePostLantern")


func _build_backdrop_and_foreground() -> void:
	# 多层荒野冷杉林与远景山脊（绝无镇屋）
	Kit3D.far_forest_band(self, _pines, -8.0, 11.0, DECK_Y - 0.3, -11.5, -5.8, 9, 8.5, 14.0, Color(0.32, 0.38, 0.45), true, _mat["snow_solid"], 7401)
	Kit3D.far_forest_band(self, _pines, 22.0, X_MAX + 10.0, DECK_Y - 0.3, -11.5, -5.8, 9, 8.5, 14.0, Color(0.32, 0.38, 0.45), true, _mat["snow_solid"], 7402)
	Kit3D.far_forest_band(self, _pines, -12.0, X_MAX + 14.0, DECK_Y - 1.2, -20.5, -14.5, 18, 14.0, 21.0, Color(0.18, 0.24, 0.31), false, null, 7403)
	add_far_ridges(-20.0, X_MAX + 22.0, DECK_Y - 0.6, 7450, 4)
	# 峡谷深处的厚重冷雾带（强化深度层次）
	Kit3D.grad_quad(self, Vector3(16.0, GORGE_Y + 1.8, -4.8), Vector2(22.0, 6.2), Color(0.14, 0.19, 0.27), 0.48, false)
	Kit3D.grad_quad(self, Vector3(16.0, DECK_Y + 1.8, -11.5), Vector2(46.0, 10.0), Color(0.12, 0.17, 0.24), 0.32, false)
	# 前景画框：两侧高悬枯枝 + 近景峡谷暗岩（不挡桥面走带）
	Kit3D.fg_overhang_branch(self, Vector3(-0.8, DECK_Y + 6.4, 2.25), 5.2, 1.0, _mat["bark_fg"], 7501, &"FgBranchL")
	Kit3D.fg_overhang_branch(self, Vector3(X_MAX + 0.8, DECK_Y + 6.5, 2.25), 5.0, -1.0, _mat["bark_fg"], 7502, &"FgBranchR")
	add_rock(Vector3(4.2, DECK_Y - 0.55, 2.05), Vector3(2.2, 1.65, 0.68), "rock", 7511, false, 0.34, false, &"FgRockW")
	add_rock(Vector3(29.4, DECK_Y - 0.55, 2.05), Vector3(2.4, 1.70, 0.70), "rock", 7512, false, 0.34, false, &"FgRockE")


func _build_atmosphere() -> void:
	# 荒野极寒月光，桥头残灯留极微弱熄灭前余温路标
	Kit3D.omni(self, Vector3(16.0, GORGE_Y + 2.2, -1.8), Color(0.46, 0.58, 0.78), 0.85, 11.0)
	Kit3D.omni(self, Vector3(9.45, DECK_Y + 0.65, -1.15), Color(0.96, 0.74, 0.48), 0.55, 3.6)
	Kit3D.snow_particles(self, Vector3(17.0, 4.8, -0.5), Vector3(20.0, 3.8, 5.0), 130)
	Kit3D.dust_particles(self, Vector3(16.0, GORGE_Y + 1.8, -1.2), Vector3(8.0, 2.2, 2.5), 34, Color(0.66, 0.78, 0.94, 0.30))


func _setup_exits_and_spawn() -> void:
	register_edge_exit("left", X_MIN + 0.55, &"snow", &"from_bridge")
	register_edge_exit("right", X_MAX - 0.55, &"fringe", &"from_bridge")

	var sx := 2.2
	var sy := _west_bank_y(2.2) + 0.18
	var face := 1
	match Game.spawn_id:
		&"from_fringe", &"east":
			sx = X_MAX - 2.2
			sy = _east_bank_y(sx) + 0.18
			face = -1
		&"from_snow", &"default":
			sx = 2.2
			sy = _west_bank_y(sx) + 0.18
			face = 1
		_:
			sx = 2.2
			sy = _west_bank_y(sx) + 0.18
			face = 1

	set_player_spawn(
		Vector3(sx, sy, DEPTH),
		[
			[Vector3(9.45, 0.8, -1.1), Color(0.96, 0.82, 0.64), 3.6],
			[Vector3(16.0, GORGE_Y + 1.4, -1.0), Color(0.58, 0.68, 0.84), 7.0],
		],
		GORGE_Y - 3.8, -3.5, X_MAX + 3.5, Color(0.72, 0.77, 0.86), face)
