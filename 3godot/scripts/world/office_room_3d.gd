extends BuchaSliceBase
## 社区办事处（office，室内）+ 办事处上层入口（loft，第一夜锁门）。
## 参考 `assets/art/reference/backgrounds/office_night.png`：
## 宽 18.6m、高 3.65m 的偏冷白行政办公大厅：
## - 居中巨幅落地三联高窗 + 垂坠长窗帘（窗外寒冷夜林）
## - 行政大办公桌、皮/布会客椅、成排高大档案书架与卷宗文件柜、冷白色吸顶照明
## - 东侧真实木质楼梯通往二楼半开放上层楼板（loft），楼梯口装设铁栅锁门（第一夜锁定，严禁空切！）
## - 出口：西门回 lamp，中后侧门去 church（教堂坡），东门去 night（夜路）。

const FLOOR := 0.0
const CEIL := 3.65
const X0 := 0.0
const X1 := 18.6
const LAMP_DOOR_X := 1.65
const CHURCH_DOOR_X := 11.95
const LOFT_STAIR_X := 14.35
const NIGHT_DOOR_X := 17.05


func _ready() -> void:
	_boot_slice(&"office", "BUCHA_OFFICE_SHOT")
	setup_indoor_env(
		Color(0.036, 0.044, 0.058),
		Color(0.36, 0.42, 0.50), 0.62,
		Color(0.10, 0.13, 0.18), 18.0, 0.009)

	_build_office_hall_shell()
	_build_loft_staircase_and_mezzanine()
	_build_admin_furniture()
	_build_window_night_backdrop()
	_build_foreground_and_lights()
	_setup_interactions_and_spawn()

	_shot_points = [
		[3.2, FLOOR + 0.2, "office_01_west_desk.png"],
		[7.6, FLOOR + 0.2, "office_02_tall_window.png"],
		[15.2, FLOOR + 0.2, "office_03_loft_east.png"],
	]
	_finish_slice(Rect2(-0.6, -0.4, X1 + 1.2, 7.6), 2.45, 14.8)


func _build_office_hall_shell() -> void:
	add_block(X0 - 0.4, X1 + 0.4, FLOOR - 0.18, FLOOR, Z_IN - 0.1, 1.05, "parquet", &"OfficeFloor", true, 0.01)
	add_block(X0 - 3.5, X1 + 3.5, -2.8, FLOOR - 0.18, Z_IN - 0.2, 1.2, "void", &"UnderVoid", false, 0.0)
	# 后墙留出居中三联高窗洞（5.4..9.8，高 0.45..3.35，致敬 office_night.png）
	add_block(X0, 5.4, FLOOR, CEIL, Z_OUT, Z_IN, "plaster_grey", &"BackWallL", true, 0.01)
	add_block(9.8, X1, FLOOR, CEIL, Z_OUT, Z_IN, "plaster_grey", &"BackWallR", true, 0.01)
	add_block(5.4, 9.8, FLOOR, 0.48, Z_OUT, Z_IN, "plaster_grey", &"BackWindowSillWall", true, 0.01)
	add_block(5.4, 9.8, 3.32, CEIL, Z_OUT, Z_IN, "plaster_grey", &"BackWindowLintel", true, 0.01)
	# 浅灰行政墙裙、壁柱与踢脚线
	add_block(X0 + 0.12, 5.38, FLOOR, 1.18, Z_IN, Z_IN + 0.05, "wainscot", &"WainscotL", false, 0.008)
	add_block(9.82, X1 - 0.12, FLOOR, 1.18, Z_IN, Z_IN + 0.05, "wainscot", &"WainscotR", false, 0.008)
	for px in [3.2, 5.35, 9.85, 13.1, 16.0]:
		add_block(px - 0.14, px + 0.14, FLOOR, CEIL, Z_IN, Z_IN + 0.10, "concrete", StringName("HallPilaster_%d" % int(px * 10)), false, 0.012)
	# 巨幅三联高窗框与两侧长亚麻窗帘
	Kit3D.window_assembly(self, Vector3(7.6, 1.90, Z_IN + 0.03), Vector2(4.40, 2.84), _mat["dark_wood"], _mat["glass_dark"], 2, 2, null, &"OfficeGrandWindow")
	add_block(4.85, 5.42, 0.12, 3.45, Z_IN + 0.06, Z_IN + 0.22, "linen", &"GrandCurtainL", false, 0.02)
	add_block(9.78, 10.35, 0.12, 3.45, Z_IN + 0.06, Z_IN + 0.22, "linen", &"GrandCurtainR", false, 0.02)
	# 左右墙与天花
	add_block(X0, X0 + 0.24, FLOOR, CEIL, Z_IN, 1.05, "plaster_grey", &"LeftWall", true, 0.012)
	add_block(X1 - 0.24, X1, FLOOR, CEIL, Z_IN, 1.05, "plaster_grey", &"RightWall", true, 0.012)
	add_block(X0 - 2.2, X0, FLOOR - 0.4, CEIL + 2.8, Z_OUT, 1.2, "void", &"VoidL", true, 0.0)
	add_block(X1, X1 + 2.2, FLOOR - 0.4, CEIL + 2.8, Z_OUT, 1.2, "void", &"VoidR", true, 0.0)
	add_block(X0, X1, CEIL, CEIL + 0.20, Z_OUT, 1.05, "ceil", &"OfficeCeiling", false, 0.0)
	# 三扇可交互出入口门套
	Kit3D.door_assembly(self, Vector3(LAMP_DOOR_X, FLOOR, Z_IN + 0.05), Vector2(1.12, 2.34), _mat["dark_wood"], _mat["wood"], null, null, 0, &"DoorToLamp")
	Kit3D.door_assembly(self, Vector3(CHURCH_DOOR_X, FLOOR, Z_IN + 0.05), Vector2(1.06, 2.28), _mat["dark_wood"], _mat["siding_teal"], null, null, 0, &"DoorToChurch")
	Kit3D.door_assembly(self, Vector3(NIGHT_DOOR_X, FLOOR, Z_IN + 0.05), Vector2(1.06, 2.28), _mat["dark_wood"], _mat["wood_grey"], null, null, 0, &"DoorToNight")


func _build_loft_staircase_and_mezzanine() -> void:
	# 真实表现办事处上层（loft）的高度关系：上行木梯 + 上层楼板储物间 + 楼梯口锁闭铁栅门
	Kit3D.put_mesh(self, Kit3D.steps_mesh(LOFT_STAIR_X - 0.2, FLOOR, LOFT_STAIR_X + 2.4, 2.55, 1.05, 11), Vector3(0.0, 0.0, -2.35), _mat["dark_wood"], &"LoftStairs", true)
	# 扶手立柱与斜栏杆
	add_block(LOFT_STAIR_X - 0.22, LOFT_STAIR_X - 0.08, FLOOR, 1.15, -1.86, -1.72, "dark_wood", &"NewelPostBot", false, 0.015)
	var rail := add_block(LOFT_STAIR_X - 0.15, LOFT_STAIR_X + 2.45, 1.08, 1.18, -1.84, -1.74, "dark_wood", &"StairRail", false, 0.01)
	rail.rotation_degrees = Vector3(0.0, 0.0, 44.0)
	# 上层阁楼夹板边缘与隐约可见的冷清木箱（体现 loft 空间）
	add_block(LOFT_STAIR_X + 1.85, X1 - 0.24, 2.45, 2.66, Z_IN, -1.25, "wood_floor", &"LoftMezzanineSlab", false, 0.015)
	Kit3D.prop(self, "wooden_crate_01", Vector3(16.6, 2.66, -2.42), 12.0, 0.78, "LoftVisibleCrate")
	Kit3D.prop(self, "cardboard_box_01", Vector3(17.4, 2.66, -2.35), -15.0, 0.82, "LoftVisibleBox")
	# 楼梯口第一夜锁闭铁艺隔栅门
	Kit3D.iron_fence_run(self, LOFT_STAIR_X - 0.35, LOFT_STAIR_X + 0.65, func(_v: float) -> float: return FLOOR, -1.75, 2.15, _mat["iron_dark"], null, 0.0, &"LoftLockedGate")
	# 上层冷暗灯
	Kit3D.omni(self, Vector3(16.8, 3.25, -2.1), Color(0.70, 0.82, 0.98), 0.75, 4.6)


func _build_admin_furniture() -> void:
	# 窗前主行政大办公桌、办公椅与访客沙发会客区（还原 office_night.png 气质）
	Kit3D.prop(self, "dining_table", Vector3(7.6, FLOOR, -2.18), 0.0, 1.05, "MainAdminDesk")
	Kit3D.prop(self, "dining_chair_02", Vector3(7.6, FLOOR, -2.62), 0.0, 1.0, "DeskChair")
	Kit3D.prop(self, "desk_lamp_arm_01", Vector3(8.25, 0.78, -2.15), -35.0, 0.95, "AdminDeskLamp")
	Kit3D.prop(self, "book_encyclopedia_set_01", Vector3(6.95, 0.78, -2.12), 8.0, 1.0, "AdminFiles")
	Kit3D.prop(self, "sofa_02", Vector3(5.65, FLOOR, -1.45), 62.0, 0.84, "VisitorSofa")
	Kit3D.prop(self, "ArmChair_01", Vector3(9.65, FLOOR, -1.45), -68.0, 0.86, "VisitorChairA")
	Kit3D.prop(self, "round_wooden_table_01", Vector3(7.6, FLOOR, -1.22), 0.0, 0.72, "MeetingTeaTable")
	# 两侧成排高大档案书架与文件柜
	Kit3D.prop(self, "wooden_bookshelf_worn", Vector3(3.45, FLOOR, -2.58), 0.0, 1.02, "ArchiveShelfL")
	Kit3D.prop(self, "painted_wooden_cabinet_02", Vector3(4.55, FLOOR, -2.55), 0.0, 0.96, "FileCabL")
	Kit3D.prop(self, "wooden_bookshelf_worn", Vector3(10.65, FLOOR, -2.58), 0.0, 1.02, "ArchiveShelfR")
	Kit3D.prop(self, "vintage_wooden_drawer_01", Vector3(13.25, FLOOR, -2.52), 0.0, 0.98, "IndexCabinet")
	Kit3D.prop(self, "wall_clock", Vector3(3.95, 2.55, Z_IN + 0.07), 0.0, 1.0, "OfficeClock")
	Kit3D.prop(self, "hanging_picture_frame_01", Vector3(11.0, 2.42, Z_IN + 0.07), 0.0, 1.0, "OfficeCharter")
	# 冷色调平织长地毯
	add_block(4.8, 10.6, FLOOR + 0.002, FLOOR + 0.018, -2.55, -0.35, "carpet", &"OfficeRug", false, 0.004)


func _build_window_night_backdrop() -> void:
	Kit3D.far_forest_band(self, _pines, 2.5, 13.0, FLOOR - 0.3, -11.5, -7.8, 8, 9.0, 13.5, Color(0.22, 0.28, 0.38), false, _mat["snow_solid"], 8301)
	Kit3D.grad_quad(self, Vector3(7.6, 2.2, -7.2), Vector2(14.0, 6.0), Color(0.08, 0.12, 0.20), 0.34, false)


func _build_foreground_and_lights() -> void:
	add_block(X0 - 0.15, X0 + 0.30, FLOOR - 0.2, CEIL + 0.2, 1.24, 1.62, "concrete", &"FgColL", false, 0.012)
	add_block(X1 - 0.30, X1 + 0.15, FLOOR - 0.2, CEIL + 0.2, 1.24, 1.62, "concrete", &"FgColR", false, 0.012)
	add_block(X0 - 0.2, X1 + 0.2, CEIL - 0.10, CEIL + 0.34, 1.20, 1.62, "concrete", &"FgBeamTop", false, 0.012)
	# 行政大厅偏冷白主照明 + 办公台灯一点克制微暖
	Kit3D.omni(self, Vector3(4.2, 3.15, -1.2), Color(0.84, 0.90, 1.02), 1.75, 7.6)
	Kit3D.omni(self, Vector3(11.4, 3.15, -1.2), Color(0.84, 0.90, 1.02), 1.65, 7.4)
	Kit3D.omni(self, Vector3(8.25, 1.28, -2.02), Color(1.12, 0.88, 0.56), 1.35, 4.4)
	Kit3D.omni(self, Vector3(7.6, 2.1, -4.2), Color(0.56, 0.72, 0.96), 1.10, 6.8)
	Kit3D.dust_particles(self, Vector3(8.5, 2.1, -1.3), Vector3(6.5, 1.2, 1.2), 36, Color(0.82, 0.90, 1.0, 0.26))


func _setup_interactions_and_spawn() -> void:
	add_door(Vector3(LAMP_DOOR_X, FLOOR + 0.9, DEPTH), "返回路灯坡", &"lamp", &"from_office", 1.45)
	add_door(Vector3(CHURCH_DOOR_X, FLOOR + 0.9, DEPTH), "前往教堂坡", &"church", &"from_office", 1.45)
	add_locked_door(Vector3(LOFT_STAIR_X, FLOOR + 0.9, DEPTH), "查看上层楼梯门", "通往办事处上层（二楼）的铁门锁着，第一夜无法上去。", 1.55, &"loft")
	add_door(Vector3(NIGHT_DOOR_X, FLOOR + 0.9, DEPTH), "从东门前往夜路", &"night", &"from_office", 1.45)

	var sx := LAMP_DOOR_X + 0.65
	var face := 1
	match Game.spawn_id:
		&"from_church":
			sx = CHURCH_DOOR_X
			face = 1
		&"from_night", &"east":
			sx = NIGHT_DOOR_X - 0.65
			face = -1
		&"from_lamp", &"default":
			sx = LAMP_DOOR_X + 0.65
			face = 1
		_:
			sx = LAMP_DOOR_X + 0.65
			face = 1

	set_player_spawn(
		Vector3(sx, FLOOR + 0.16, DEPTH),
		[
			[Vector3(4.2, 2.4, -1.0), Color(0.86, 0.90, 0.98), 6.2],
			[Vector3(8.25, 1.4, -1.8), Color(1.08, 0.92, 0.72), 4.0],
			[Vector3(11.4, 2.4, -1.0), Color(0.84, 0.90, 0.98), 5.8],
		],
		-3.0, -2.0, X1 + 2.0, Color(0.80, 0.84, 0.90), face)
