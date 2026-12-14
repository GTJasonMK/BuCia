extends BuchaSliceBase
## 井道（shaft）。
## 真正的竖向 Y 轴下降空间切片（X 窄仅 5.8m，Y 从顶口 +0.4m 深降到井底 -11.4m）：
## - 砖砌青苔井壁（带弧面收口与加固石圈）、纵向锈铁立管、锈蚀铁栅支架与木梯踏步
## - 11 级交错稳固的木踏板与金属平台（每级垂直高差 ≤ 1.02m，人物跳跃高度约 1.24m，轻松下井且可一步步顺畅返回井口！）
## - 井口缝隙射入清冷月光与湿尘，井底幽暗潮湿并露出通往横向街底锈管（pipe）的拱形管口
## - 顶部根据来路（square/east）智能返回对应街道井口，底部东口进入 pipe。

const X0 := 0.0
const X1 := 5.8
const TOP_Y := 0.0
const BOT_Y := -11.4
const CX := 2.9


func _ready() -> void:
	_boot_slice(&"shaft", "BUCHA_SHAFT_SHOT")
	setup_indoor_env(
		Color(0.015, 0.020, 0.028),
		Color(0.16, 0.21, 0.28), 0.42,
		Color(0.05, 0.08, 0.12), 16.0, 0.018)

	_build_vertical_brick_shaft()
	_build_climbable_platforms_and_ladders()
	_build_vertical_pipes_and_bottom_arch()
	_build_shaft_lighting()
	_setup_interactions_and_spawn()

	_shot_points = [
		[CX, TOP_Y - 1.4, "shaft_01_top_mouth.png"],
		[CX, -5.8, "shaft_02_mid_ladders.png"],
		[CX, BOT_Y + 0.4, "shaft_03_bottom_arch.png"],
	]
	_finish_slice(Rect2(-2.2, BOT_Y - 1.4, X1 + 4.4, 15.8), 1.65, 15.2)


func _build_vertical_brick_shaft() -> void:
	# 砖砌苔藓竖井主壁（左右厚实井壁 + 弧角折壁营造圆形竖井纵深 + 井底积水地面）
	add_block(X0 - 2.4, X0 + 0.35, BOT_Y - 1.6, TOP_Y + 1.8, -3.4, 1.4, "brick_moss", &"ShaftWallL", true, 0.02)
	add_block(X1 - 0.35, X1 + 2.4, BOT_Y - 1.6, TOP_Y + 1.8, -3.4, 1.4, "brick_moss", &"ShaftWallR", true, 0.02)
	add_block(X0, X1, BOT_Y - 1.6, TOP_Y + 1.8, -3.6, -2.55, "brick_moss", &"ShaftWallBack", true, 0.02)
	# 左右斜角砌砖柱模拟圆井曲率，打破方盒竖筒感
	for sy in [-1.5, -4.5, -7.5, -10.2]:
		add_block(X0 + 0.25, X1 - 0.25, sy - 0.18, sy + 0.18, -2.65, -2.30, "stone_wall", StringName("ShaftRing_%d" % int(absf(sy) * 10)), false, 0.02)
	add_block(X0 + 0.25, X0 + 0.85, BOT_Y, TOP_Y + 1.4, -2.65, -1.85, "brick_old", &"CornerBevelL", false, 0.03)
	add_block(X1 - 0.85, X1 - 0.25, BOT_Y, TOP_Y + 1.4, -2.65, -1.85, "brick_old", &"CornerBevelR", false, 0.03)
	# 顶部井盖封顶（中间留出透光圆/方井缝）
	add_block(X0 - 1.8, CX - 0.85, TOP_Y + 1.25, TOP_Y + 2.1, -3.2, 1.5, "concrete", &"TopCapL", true, 0.02)
	add_block(CX + 0.85, X1 + 1.8, TOP_Y + 1.25, TOP_Y + 2.1, -3.2, 1.5, "concrete", &"TopCapR", true, 0.02)
	Kit3D.prop(self, "water_manhole_cover", Vector3(CX + 0.45, TOP_Y + 1.62, -0.45), 14.0, 1.15, "TopIronLid")
	# 井底厚水泥地板 + 浅积水反光
	add_block(X0 - 1.2, X1 + 1.8, BOT_Y - 1.2, BOT_Y, -3.4, 1.4, "concrete_crack", &"ShaftBottomFloor", true, 0.02)
	var pm := PlaneMesh.new()
	pm.size = Vector2(4.8, 2.8)
	Kit3D.put_mesh(self, pm, Vector3(CX, BOT_Y + 0.015, -0.55), _mat["puddle"], &"ShaftBottomPuddle", false)
	# 外围深土剖切暗壳
	add_block(X0 - 7.5, X0 - 2.4, BOT_Y - 3.0, TOP_Y + 3.0, -3.6, 1.8, "void", &"EarthDarkL", false, 0.0)
	add_block(X1 + 2.4, X1 + 7.5, BOT_Y - 3.0, TOP_Y + 3.0, -3.6, 1.8, "void", &"EarthDarkR", false, 0.0)
	add_block(X0 - 7.5, X1 + 7.5, BOT_Y - 4.2, BOT_Y - 1.2, -3.6, 1.8, "void", &"EarthDarkB", false, 0.0)


func _build_climbable_platforms_and_ladders() -> void:
	# 11 级交错踏步平台（从井底 BOT_Y=-11.4 一直通到井顶平台 Y=-1.15，每级高差仅 0.93~1.02m！）
	# 玩家既可以直接逐层跳下，也能轻松左右交替跳上返回地面！
	var steps := [
		# [x0, x1, y, mat_key]
		[0.45, 2.55, -10.42, "grate"],
		[3.25, 5.35, -9.42, "wood"],
		[0.45, 2.65, -8.40, "wood"],
		[3.15, 5.35, -7.38, "grate"],
		[0.45, 2.60, -6.36, "wood"],
		[3.20, 5.35, -5.34, "wood"],
		[0.45, 2.65, -4.32, "grate"],
		[3.15, 5.35, -3.30, "wood"],
		[0.45, 2.65, -2.28, "wood"],
		[2.95, 5.35, -1.25, "grate"],
	]
	for i in steps.size():
		var s: Array = steps[i]
		var xa: float = s[0]
		var xb: float = s[1]
		var py: float = s[2]
		var mkey: String = s[3]
		add_block(xa, xb, py - 0.14, py, -0.35, 1.05, mkey, StringName("ShaftStep_%d" % i), true, 0.012)
		# 下方斜铁角支撑托架
		add_block(xa + 0.15, xa + 0.25, py - 0.58, py - 0.14, -0.25, 0.95, "rust_pipe", StringName("StepBracketA_%d" % i), false, 0.008)
		add_block(xb - 0.25, xb - 0.15, py - 0.58, py - 0.14, -0.25, 0.95, "rust_pipe", StringName("StepBracketB_%d" % i), false, 0.008)
	# 后井壁竖贯通木梯与金属爬梯（视觉叙事：真正的维修井梯！）
	for ly in [-10.8, -7.6, -4.4, -1.8]:
		Kit3D.prop(self, "wooden_ladder", Vector3(CX - 0.15, ly, -2.18), 0.0, 1.05, "ShaftWallLadder_%d" % int(absf(ly) * 10))


func _build_vertical_pipes_and_bottom_arch() -> void:
	# 纵贯井壁的粗细锈蚀排水管与阀门
	Kit3D.rust_pipe_segment(self, Vector3(0.95, BOT_Y + 0.2, -2.05), Vector3(0.95, TOP_Y + 1.2, -2.05), 0.22, _mat["rust_pipe"], _mat["iron_dark"], true, &"ShaftVertPipeL")
	Kit3D.rust_pipe_segment(self, Vector3(4.85, BOT_Y + 0.2, -2.05), Vector3(4.85, TOP_Y + 1.2, -2.05), 0.14, _mat["rust_pipe"], _mat["iron_dark"], true, &"ShaftVertPipeR")
	Kit3D.prop_piece(self, "modular_pipes", "pipe_valve_large_metal", Vector3(1.15, -5.8, -1.85), 0.0, 1.15, "ShaftMidValve")
	Kit3D.prop_piece(self, "modular_pipes", "pipe_valve_small_1_metal", Vector3(4.70, -8.8, -1.85), 0.0, 1.20, "ShaftLowValve")
	# 井底东侧拱形入口（通向横向街底锈管 pipe）
	Kit3D.put_mesh(self, Kit3D.arch_segment_mesh(1.85, 0.95, 0.85, 0.26, 12), Vector3(X1 - 0.45, BOT_Y + 1.45, -1.25), _mat["concrete_crack"], &"PipeEntryArch", true)
	add_block(X1 - 0.55, X1 - 0.15, BOT_Y, BOT_Y + 2.35, -2.15, -0.35, "void", &"PipeEntryVoid", false, 0.0)
	Kit3D.prop(self, "Barrel_02", Vector3(1.25, BOT_Y, -1.65), 24.0, 0.85, "ShaftBottomBarrel")
	# 前景井壁暗影竖框（压出幽闭竖井构图）
	add_block(X0 - 0.2, X0 + 0.36, BOT_Y - 0.8, TOP_Y + 1.8, 1.35, 1.85, "brick_moss", &"FgShaftL", false, 0.015)
	add_block(X1 - 0.36, X1 + 0.2, BOT_Y - 0.8, TOP_Y + 1.8, 1.35, 1.85, "brick_moss", &"FgShaftR", false, 0.015)


func _build_shaft_lighting() -> void:
	# 顶部井口冷青缝隙光束（强方向性聚光）+ 井中弱冷反光 + 井底幽暗管口微光
	var beam := SpotLight3D.new()
	beam.name = "TopShaftMoonbeam"
	beam.position = Vector3(CX, TOP_Y + 2.2, -0.4)
	add_child(beam)
	beam.look_at(Vector3(CX, BOT_Y + 2.0, -0.6), Vector3.BACK)
	beam.light_color = Color(0.58, 0.76, 1.0)
	beam.light_energy = 5.4
	beam.spot_range = 15.5
	beam.spot_angle = 26.0
	beam.shadow_enabled = true
	beam.light_volumetric_fog_energy = 1.4
	Kit3D.omni(self, Vector3(CX, TOP_Y + 0.4, -0.5), Color(0.62, 0.78, 0.98), 1.45, 6.2)
	Kit3D.omni(self, Vector3(CX, -5.6, -0.8), Color(0.42, 0.54, 0.70), 0.75, 5.4)
	Kit3D.omni(self, Vector3(CX + 1.2, BOT_Y + 1.4, -0.8), Color(0.46, 0.56, 0.68), 0.85, 5.2)
	Kit3D.dust_particles(self, Vector3(CX, -4.8, -0.8), Vector3(1.8, 5.2, 1.0), 56, Color(0.66, 0.82, 0.98, 0.32))


func _setup_interactions_and_spawn() -> void:
	# 记录从哪条街下井，爬回井顶时精准返回原街口（默认回 east，支持 square/east 双向）
	if Game.spawn_id == &"from_square":
		Game.set_flag(&"shaft_entry_square", true)
	elif Game.spawn_id == &"from_east":
		Game.set_flag(&"shaft_entry_square", false)
	var surface_room: StringName = &"square" if Game.has_flag(&"shaft_entry_square") else &"east"
	var surface_label := "爬出井口返回广场" if surface_room == &"square" else "爬出井口返回主街东"
	add_door(Vector3(4.15, -1.25 + 0.9, DEPTH), surface_label, surface_room, &"from_shaft", 1.55, 1.6)
	add_door(Vector3(4.65, BOT_Y + 0.9, DEPTH), "钻入街底锈管", &"pipe", &"from_shaft", 1.55, 1.6)

	var sp := Vector3(4.15, -1.25 + 0.18, DEPTH)
	var face := -1
	if Game.spawn_id == &"from_pipe":
		sp = Vector3(4.45, BOT_Y + 0.18, DEPTH)
		face = -1

	set_player_spawn(
		sp,
		[
			[Vector3(CX, TOP_Y - 0.4, 0.0), Color(0.72, 0.86, 1.02), 5.0],
			[Vector3(CX, -5.6, -0.4), Color(0.56, 0.68, 0.84), 4.6],
			[Vector3(CX + 1.0, BOT_Y + 1.4, -0.4), Color(0.58, 0.68, 0.82), 4.6],
		],
		BOT_Y - 3.5, -2.0, X1 + 2.0, Color(0.66, 0.74, 0.84), face)
