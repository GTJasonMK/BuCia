extends BuchaSliceBase
## 空屋与阁楼（attic，室内）。
## 参考原作背景 `assets/art/reference/backgrounds/empty_house_night.png`：
## 宽 14.4m、总高 5.15m 的双层冷清临时安置屋：
## - 一层：破损剥落墙纸、老旧灰木地板、简陋铁架床、磨损旧地毯、角落一盏微弱台灯，冷清缺乏生活气息
## - 真实高差阁楼：右侧实木扶手楼梯（平顺斜板碰撞 + 实体台阶）直达 Y=2.45m 上层阁楼平台，斜屋顶木桁架、积灰木箱与小气窗
## - 与安德莉娅家暖炉（kiln）形成强烈冷暖对比；门口 F 回 twin。

const FLOOR := 0.0
const LOFT_Y := 2.45
const CEIL := 5.15
const X0 := 0.0
const X1 := 14.4
const DOOR_X := 1.65


func _ready() -> void:
	_boot_slice(&"attic", "BUCHA_ATTIC_SHOT")
	setup_indoor_env(
		Color(0.022, 0.030, 0.042),
		Color(0.22, 0.28, 0.36), 0.48,
		Color(0.07, 0.10, 0.15), 15.0, 0.013)

	_build_empty_house_shell()
	_build_attic_staircase_and_loft()
	_build_sparse_furniture()
	_build_foreground_and_lights()
	_setup_interactions_and_spawn()

	_shot_points = [
		[DOOR_X + 0.8, FLOOR + 0.2, "attic_01_door_bed.png"],
		[6.8, FLOOR + 0.2, "attic_02_stairs.png"],
		[11.6, LOFT_Y + 0.2, "attic_03_upper_loft.png"],
	]
	_finish_slice(Rect2(-0.6, -0.4, X1 + 1.2, 8.6), 2.45, 15.0)


func _build_empty_house_shell() -> void:
	# 灰木地板与底部暗壳
	add_block(X0 - 0.4, X1 + 0.4, FLOOR - 0.18, FLOOR, Z_IN - 0.1, 1.05, "wood_floor", &"AtticFloor", true, 0.01)
	add_block(X0 - 3.5, X1 + 3.5, -2.8, FLOOR - 0.18, Z_IN - 0.2, 1.2, "void", &"UnderVoid", false, 0.0)
	# 后墙：老旧破损墙纸 + 局部剥落灰泥与暗木踢脚线
	add_block(X0, X1, FLOOR, CEIL, Z_OUT, Z_IN, "wallpaper_old", &"BackWallpaper", true, 0.01)
	add_block(X0 + 0.12, X1 - 0.12, FLOOR, 0.16, Z_IN, Z_IN + 0.06, "wood_grey", &"Baseboard", false, 0.008)
	# 左右墙 + 斜坡屋顶木桁架天花
	add_block(X0, X0 + 0.24, FLOOR, CEIL, Z_IN, 1.05, "wood_grey", &"LeftWall", true, 0.012)
	add_block(X1 - 0.24, X1, FLOOR, CEIL, Z_IN, 1.05, "wood_grey", &"RightWall", true, 0.012)
	add_block(X0 - 2.2, X0, FLOOR - 0.4, CEIL + 1.0, Z_OUT, 1.2, "void", &"VoidL", true, 0.0)
	add_block(X1, X1 + 2.2, FLOOR - 0.4, CEIL + 1.0, Z_OUT, 1.2, "void", &"VoidR", true, 0.0)
	add_block(X0, X1, CEIL, CEIL + 0.20, Z_OUT, 1.05, "dark_wood", &"AtticRoofDeck", false, 0.0)
	for bx in [2.4, 5.4, 8.4, 11.4]:
		add_block(bx - 0.10, bx + 0.10, CEIL - 0.22, CEIL + 0.02, Z_IN, 1.0, "dark_wood", StringName("Rafter_%d" % int(bx * 10)), false, 0.014)
	# 一层冷窗与阁楼小圆/方气窗
	Kit3D.window_assembly(self, Vector3(4.2, 1.82, Z_IN + 0.04), Vector2(1.24, 1.44), _mat["wood_grey"], _mat["glass_cold"], 1, 2, null, &"DownstairsColdWin")
	Kit3D.window_assembly(self, Vector3(12.2, LOFT_Y + 1.48, Z_IN + 0.04), Vector2(0.88, 0.92), _mat["wood_grey"], _mat["glass_cold"], 1, 1, null, &"LoftSmallWin")
	Kit3D.door_assembly(self, Vector3(DOOR_X, FLOOR, Z_IN + 0.05), Vector2(1.04, 2.24), _mat["wood_grey"], _mat["dark_wood"], null, null, 0, &"AtticExitDoor")


func _build_attic_staircase_and_loft() -> void:
	# 真实可走上的木质阁楼楼梯（X=6.2..9.6，从 Y=0.0 上升至 LOFT_Y=2.45）
	# 可见实体木台阶 + 平滑斜板碰撞（既美观又不卡脚，复现 empty_house_night.png 的楼梯氛围）
	Kit3D.put_mesh(self, Kit3D.steps_mesh(6.2, FLOOR, 9.6, LOFT_Y, 1.65, 11), Vector3(0.0, 0.0, 0.15), _mat["dark_wood"], &"AtticStairsVis", true)
	Kit3D.terrain_collision(self, 6.1, 9.7, func(x: float) -> float: return lerpf(FLOOR, LOFT_Y, clampf((x - 6.2) / 3.4, 0.0, 1.0)), -0.8, 1.05, 0.8, 0.22, &"AtticStairsCol")
	# 上层阁楼平台（X=9.5..X1，真实站立平面 + 支撑木柱 + 精致栏杆）
	add_block(9.55, X1 - 0.22, LOFT_Y - 0.18, LOFT_Y, Z_IN, 1.02, "wood_floor", &"LoftPlatform", true, 0.012)
	add_block(9.62, 9.80, FLOOR, LOFT_Y - 0.18, -0.72, -0.54, "dark_wood", &"LoftPostBack", false, 0.012)
	# 楼梯扶手柱与细木栏杆（置在走带后沿，不遮挡人物）
	add_block(6.15, 6.29, FLOOR, 1.08, -0.72, -0.58, "dark_wood", &"NewelLow", false, 0.014)
	add_block(9.55, 9.69, LOFT_Y, LOFT_Y + 0.98, -0.72, -0.58, "dark_wood", &"NewelHigh", false, 0.014)
	var handrail := add_block(6.2, 9.65, 1.02, 1.12, -0.70, -0.60, "dark_wood", &"StairHandrail", false, 0.01)
	handrail.rotation_degrees = Vector3(0.0, 0.0, 35.8)
	Kit3D.wooden_fence_run(self, 9.7, 13.8, func(_v: float) -> float: return LOFT_Y, -0.66, 0.88, _mat["dark_wood"], 9011, &"LoftGuardRail")


func _build_sparse_furniture() -> void:
	# 一层极简冷清家具：旧铁床架、窄破旧地毯、床头小柜、孤独弱台灯、空木椅
	add_block(2.6, 5.6, FLOOR + 0.002, FLOOR + 0.016, -2.25, -0.65, "carpet", &"WornRug", false, 0.004)
	Kit3D.prop(self, "old_bed_frame", Vector3(4.15, FLOOR, -2.05), 90.0, 0.92, "EmptyIronBed")
	Kit3D.prop(self, "ClassicNightstand_01", Vector3(2.85, FLOOR, -2.42), 0.0, 0.92, "BedsideStand")
	Kit3D.prop(self, "vintage_oil_lamp", Vector3(2.85, 0.66, -2.38), 16.0, 0.95, "WeakBedLamp")
	Kit3D.prop(self, "folding_wooden_stool", Vector3(5.45, FLOOR, -2.18), -22.0, 0.96, "LoneStool")
	# 楼梯下阴影处的闲置旧木箱与破桶
	Kit3D.prop(self, "wooden_crate_01", Vector3(11.4, FLOOR, -2.25), 14.0, 0.92, "UnderStairCrateA")
	Kit3D.prop(self, "cardboard_box_01", Vector3(12.3, FLOOR, -2.35), -18.0, 0.95, "UnderStairBoxB")
	Kit3D.prop(self, "Barrel_02", Vector3(13.2, FLOOR, -2.18), 8.0, 0.88, "UnderStairBarrel")
	# 阁楼上层：尘封木箱、旧摇椅、蒙尘镜子与空书架
	Kit3D.prop(self, "wooden_crate_01", Vector3(10.8, LOFT_Y, -2.35), -12.0, 0.86, "LoftCrateA")
	Kit3D.prop(self, "cardboard_box_01", Vector3(11.6, LOFT_Y, -2.45), 22.0, 0.88, "LoftBoxB")
	Kit3D.prop(self, "Rockingchair_01", Vector3(12.95, LOFT_Y, -1.95), -110.0, 0.86, "DustyRockingChair")
	Kit3D.prop(self, "ornate_mirror_01", Vector3(10.3, LOFT_Y + 1.25, Z_IN + 0.06), 0.0, 0.80, "DustyMirror")


func _build_foreground_and_lights() -> void:
	add_block(X0 - 0.15, X0 + 0.30, FLOOR - 0.2, CEIL + 0.2, 1.24, 1.62, "dark_wood", &"FgPostL", false, 0.012)
	add_block(X1 - 0.30, X1 + 0.15, FLOOR - 0.2, CEIL + 0.2, 1.24, 1.62, "dark_wood", &"FgPostR", false, 0.012)
	add_block(X0 - 0.2, X1 + 0.2, CEIL - 0.10, CEIL + 0.35, 1.20, 1.62, "dark_wood", &"FgBeamT", false, 0.012)
	# 冷清幽暗氛围：窗透冷蓝月光 + 床头极弱油灯暖光（照不亮整间空屋）
	Kit3D.omni(self, Vector3(2.85, 1.05, -2.15), Color(1.06, 0.78, 0.44), 1.45, 4.6)
	Kit3D.omni(self, Vector3(4.2, 1.95, -2.2), Color(0.46, 0.64, 0.90), 1.25, 6.6)
	Kit3D.omni(self, Vector3(12.2, LOFT_Y + 1.45, -2.2), Color(0.48, 0.66, 0.92), 1.05, 5.8)
	Kit3D.dust_particles(self, Vector3(7.2, 2.4, -1.3), Vector3(5.6, 2.0, 1.2), 42, Color(0.68, 0.80, 0.96, 0.26))


func _setup_interactions_and_spawn() -> void:
	add_door(Vector3(DOOR_X, FLOOR + 0.9, DEPTH), "离开空屋", &"twin", &"from_attic", 1.45)

	set_player_spawn(
		Vector3(DOOR_X + 0.65, FLOOR + 0.16, DEPTH),
		[
			[Vector3(2.85, 1.2, -1.8), Color(1.05, 0.84, 0.56), 4.0],
			[Vector3(4.2, 1.8, -1.8), Color(0.64, 0.78, 0.96), 5.0],
			[Vector3(12.2, LOFT_Y + 1.4, -1.8), Color(0.64, 0.78, 0.96), 5.0],
		],
		-3.0, -2.0, X1 + 2.0, Color(0.68, 0.74, 0.84), 1)
