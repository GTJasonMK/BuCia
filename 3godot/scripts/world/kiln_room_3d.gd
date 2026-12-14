extends BuchaSliceBase
## 暖炉（kiln，安德莉娅家室内）。
## 与空屋（attic）形成强烈氛围与格局反差：完全独立的中轴壁炉温馨起居室（宽 13.0m，高 3.35m）：
## - 居中宏大砖石壁炉与炽热炭火明焰为核心暖源，左右不对称展开温馨沙发阅读区与餐桌厨房角
## - 织花厚地毯、布艺沙发与抱枕、茶几茶具、暖色台灯、挂画、书架、餐桌锅具、复古电视与丰富日常痕迹
## - 暖橘金氛围光与微尘，绝不复用 attic 结构换皮；门口 F 回 twin。

const FLOOR := 0.0
const CEIL := 3.35
const X0 := 0.0
const X1 := 13.0
const DOOR_X := 11.35
const KILN_X := 5.65


func _ready() -> void:
	_boot_slice(&"kiln", "BUCHA_KILN_SHOT")
	setup_indoor_env(
		Color(0.055, 0.042, 0.036),
		Color(0.48, 0.36, 0.26), 0.66,
		Color(0.16, 0.11, 0.08), 15.0, 0.011)

	_build_warm_room_shell()
	_build_central_kiln_hearth()
	_build_lived_in_furniture()
	_build_foreground_and_lights()
	_setup_interactions_and_spawn()

	_shot_points = [
		[2.8, FLOOR + 0.2, "kiln_01_dining_corner.png"],
		[KILN_X, FLOOR + 0.2, "kiln_02_hearth_sofa.png"],
		[DOOR_X - 0.8, FLOOR + 0.2, "kiln_03_east_entry.png"],
	]
	_finish_slice(Rect2(-0.6, -0.4, X1 + 1.2, 6.8), 2.32, 14.0)


func _build_warm_room_shell() -> void:
	# 温润人字拼花木地板 + 暖米灰泥墙 + 实木墙裙与暖木拱门套
	add_block(X0 - 0.4, X1 + 0.4, FLOOR - 0.18, FLOOR, Z_IN - 0.1, 1.05, "parquet", &"KilnFloor", true, 0.01)
	add_block(X0 - 3.2, X1 + 3.2, -2.8, FLOOR - 0.18, Z_IN - 0.2, 1.2, "void", &"UnderVoid", false, 0.0)
	add_block(X0, X1, FLOOR, CEIL, Z_OUT, Z_IN, "plaster_beige", &"BackWarmWall", true, 0.01)
	add_block(X0 + 0.12, X1 - 0.12, FLOOR, 1.05, Z_IN, Z_IN + 0.055, "wainscot", &"WarmWainscot", false, 0.008)
	add_block(X0 + 0.12, X1 - 0.12, 1.03, 1.10, Z_IN, Z_IN + 0.09, "wood", &"WarmRail", false, 0.01)
	# 左右墙与温暖天花木梁
	add_block(X0, X0 + 0.24, FLOOR, CEIL, Z_IN, 1.05, "wood", &"LeftWall", true, 0.012)
	add_block(X1 - 0.24, X1, FLOOR, CEIL, Z_IN, 1.05, "wood", &"RightWall", true, 0.012)
	add_block(X0 - 2.0, X0, FLOOR - 0.4, CEIL + 0.8, Z_OUT, 1.2, "void", &"VoidL", true, 0.0)
	add_block(X1, X1 + 2.0, FLOOR - 0.4, CEIL + 0.8, Z_OUT, 1.2, "void", &"VoidR", true, 0.0)
	add_block(X0, X1, CEIL, CEIL + 0.18, Z_OUT, 1.05, "ceil", &"KilnCeil", false, 0.0)
	for bx in [2.1, 4.4, 6.9, 9.4, 11.4]:
		add_block(bx - 0.10, bx + 0.10, CEIL - 0.18, CEIL + 0.01, Z_IN, 1.02, "wood", StringName("WarmBeam_%d" % int(bx * 10)), false, 0.014)
	# 左右两扇带暖帘的小后窗（窗外微冷夜色反衬屋内极强暖意）
	for wx in [2.35, 9.25]:
		Kit3D.window_assembly(self, Vector3(wx, 1.85, Z_IN + 0.03), Vector2(1.22, 1.26), _mat["wood"], _mat["glass_dark"], 1, 1, null, StringName("KilnWin_%d" % int(wx * 10)))
		add_block(wx - 0.90, wx - 0.62, 1.05, 2.55, Z_IN + 0.05, Z_IN + 0.16, "carpet_warm", StringName("WarmCurtL_%d" % int(wx * 10)), false, 0.015)
		add_block(wx + 0.62, wx + 0.90, 1.05, 2.55, Z_IN + 0.05, Z_IN + 0.16, "carpet_warm", StringName("WarmCurtR_%d" % int(wx * 10)), false, 0.015)
	# 东侧入户门（与 attic 左开门完全不同布局！）
	Kit3D.door_assembly(self, Vector3(DOOR_X, FLOOR, Z_IN + 0.05), Vector2(1.06, 2.26), _mat["dark_wood"], _mat["wood"], null, null, 0, &"KilnExitDoor")
	# 大面积织花暖毯
	add_block(3.4, 9.2, FLOOR + 0.002, FLOOR + 0.024, -2.35, -0.15, "carpet_warm", &"KilnCarpet", false, 0.005)


func _build_central_kiln_hearth() -> void:
	# 居中砖石大暖炉（红砖砌体 + 拱形柴火壁龛 + 炽热炭火炉膛 + 砖砌暖炕台 + 壁炉钟）
	add_block(KILN_X - 1.35, KILN_X + 1.35, FLOOR, 0.22, -3.02, -1.48, "stone_wall", &"KilnHearthBase", false, 0.024)
	add_block(KILN_X - 1.15, KILN_X + 1.15, 0.22, 1.98, -3.02, -2.08, "brick_red", &"KilnBody", false, 0.022)
	add_block(KILN_X - 0.82, KILN_X + 0.82, 1.98, CEIL, -3.02, -2.30, "brick_red", &"KilnFlue", false, 0.02)
	add_block(KILN_X - 1.24, KILN_X + 1.24, 1.92, 2.08, -3.02, -1.94, "wood", &"KilnMantel", false, 0.018)
	add_block(KILN_X - 0.56, KILN_X + 0.56, 0.24, 1.22, -2.20, -2.04, "void", &"KilnFirebox", false, 0.0)
	var fire_mat := Kit3D.window_glass_mat(Color(1.0, 0.58, 0.16), Color(1.0, 0.52, 0.12), 3.8, 0.55)
	Kit3D.put_mesh(self, Kit3D.mound_mesh(0.44, 0.28, 9101), Vector3(KILN_X, 0.26, -2.06), fire_mat, &"KilnFlames", false)
	Kit3D.prop(self, "mantel_clock_01", Vector3(KILN_X, 2.08, -2.14), 0.0, 1.05, "KilnClock")
	Kit3D.prop(self, "wicker_basket_01", Vector3(KILN_X - 1.55, FLOOR, -2.25), 22.0, 1.02, "KilnLogBasket")
	Kit3D.prop(self, "pot_enamel_01", Vector3(KILN_X + 0.92, 0.22, -1.68), 10.0, 1.05, "KilnKettle")
	Kit3D.prop(self, "scandinavian_masonry_heater", Vector3(0.95, FLOOR, -2.28), 28.0, 0.92, "AuxCeramicStove")


func _build_lived_in_furniture() -> void:
	# 炉前温馨客厅区（沙发、靠枕、矮茶几、茶具、单人扶手椅、老电视）
	Kit3D.prop(self, "sofa_02", Vector3(7.75, FLOOR, -2.12), -14.0, 0.94, "KilnWarmSofa")
	Kit3D.prop(self, "throw_pillows_01", Vector3(7.55, 0.44, -1.94), 10.0, 1.05, "KilnPillows")
	Kit3D.prop(self, "round_wooden_table_01", Vector3(7.25, FLOOR, -1.18), 0.0, 0.72, "KilnCoffeeTable")
	Kit3D.prop(self, "tea_set_01", Vector3(7.15, 0.56, -1.14), 24.0, 1.0, "KilnTeaSet")
	Kit3D.prop(self, "ArmChair_01", Vector3(3.95, FLOOR, -1.28), 42.0, 0.90, "KilnReadingChair")
	Kit3D.prop(self, "side_table_01", Vector3(3.25, FLOOR, -1.65), 10.0, 0.92, "KilnSideTable")
	Kit3D.prop(self, "vintage_oil_lamp", Vector3(3.25, 0.66, -1.62), 18.0, 1.0, "KilnReadingLamp")
	# 西侧餐桌与居家生活角
	Kit3D.prop(self, "dining_table", Vector3(2.15, FLOOR, -2.02), 0.0, 0.76, "KilnDiningTable")
	Kit3D.prop(self, "dining_chair_02", Vector3(1.55, FLOOR, -1.85), 84.0, 0.95, "KilnChairA")
	Kit3D.prop(self, "wooden_bowl_01", Vector3(2.15, 0.76, -1.96), 0.0, 1.0, "KilnBowl")
	Kit3D.prop(self, "wine_bottles_01", Vector3(2.48, 0.76, -2.10), 18.0, 1.0, "KilnBottles")
	# 东侧书架、老电视、挂画与雕花镜
	Kit3D.prop(self, "wooden_bookshelf_worn", Vector3(9.45, FLOOR, -2.56), 0.0, 0.95, "KilnBookcase")
	Kit3D.prop(self, "Television_01", Vector3(10.35, FLOOR, -2.35), -16.0, 0.88, "KilnVintageTV")
	Kit3D.prop(self, "hanging_picture_frame_01", Vector3(3.75, 2.02, Z_IN + 0.08), 0.0, 1.02, "KilnArtA")
	Kit3D.prop(self, "hanging_picture_frame_02", Vector3(7.65, 2.04, Z_IN + 0.08), 0.0, 1.02, "KilnArtB")
	Kit3D.prop(self, "ornate_mirror_01", Vector3(10.45, 1.88, Z_IN + 0.07), 0.0, 0.85, "KilnMirror")


func _build_foreground_and_lights() -> void:
	add_block(X0 - 0.15, X0 + 0.30, FLOOR - 0.2, CEIL + 0.2, 1.24, 1.62, "dark_wood", &"FgColL", false, 0.014)
	add_block(X1 - 0.30, X1 + 0.15, FLOOR - 0.2, CEIL + 0.2, 1.24, 1.62, "dark_wood", &"FgColR", false, 0.014)
	add_block(X0 - 0.2, X1 + 0.2, CEIL - 0.10, CEIL + 0.32, 1.20, 1.62, "dark_wood", &"FgBeamT", false, 0.014)
	# 浓郁壁炉暖光 + 阅读角台灯暖光 + 门口柔和过渡
	Kit3D.omni(self, Vector3(KILN_X, 0.95, -1.62), Color(1.28, 0.72, 0.30), 3.6, 8.6)
	Kit3D.omni(self, Vector3(KILN_X + 1.4, 2.15, -1.35), Color(1.18, 0.80, 0.44), 1.6, 6.4)
	Kit3D.omni(self, Vector3(3.25, 1.28, -1.48), Color(1.16, 0.82, 0.46), 1.75, 5.6)
	Kit3D.omni(self, Vector3(DOOR_X, 1.85, -0.7), Color(0.84, 0.84, 0.94), 0.55, 3.2)
	Kit3D.dust_particles(self, Vector3(KILN_X + 0.6, 1.65, -1.3), Vector3(4.6, 1.2, 1.2), 48, Color(1.0, 0.80, 0.46, 0.38))


func _setup_interactions_and_spawn() -> void:
	add_door(Vector3(DOOR_X, FLOOR + 0.9, DEPTH), "离开暖炉回到双屋", &"twin", &"from_kiln", 1.45)

	set_player_spawn(
		Vector3(DOOR_X - 0.75, FLOOR + 0.16, DEPTH),
		[
			[Vector3(KILN_X, 1.3, -1.6), Color(1.24, 0.76, 0.38), 6.8],
			[Vector3(3.25, 1.3, -1.4), Color(1.16, 0.84, 0.50), 4.6],
			[Vector3(DOOR_X, 1.7, 0.0), Color(0.86, 0.84, 0.92), 3.0],
		],
		-3.0, -2.0, X1 + 2.0, Color(0.88, 0.80, 0.72), -1)
