extends BuchaSliceBase
## 特莉娜家室内（telina，休息点）。
## 全面重制：温暖而克制的东欧老木屋起居室横版切片（宽 13.6m，净空 3.35m）。
## 具备真窗洞与双侧垂帘（窗外冷蓝夜林）、护墙板压线、天花外露承重梁、砖石壁炉及烟道、
## 丰富生活家具、壁炉暖光粒子与真实休息点交互，近侧无实墙仅留左右顶木梁画框。

const FLOOR := 0.0
const CEIL := 3.35
const X0 := 0.0
const X1 := 13.6
const DOOR_X := 1.65
const HEARTH_X := 10.65


func _ready() -> void:
	_boot_slice(&"telina", "BUCHA_TELINA_SHOT")
	setup_indoor_env(
		Color(0.045, 0.042, 0.046),
		Color(0.42, 0.36, 0.30), 0.62,
		Color(0.12, 0.10, 0.09), 15.0, 0.011)

	_build_room_shell()
	_build_fireplace_and_windows()
	_build_furniture_and_clutter()
	_build_window_exterior()
	_build_foreground_frame()
	_build_lights_and_particles()
	_setup_interactions_and_spawn()

	_shot_points = [
		[DOOR_X + 0.8, FLOOR + 0.2, "telina_01_door.png"],
		[6.4, FLOOR + 0.2, "telina_02_living.png"],
		[HEARTH_X - 0.5, FLOOR + 0.2, "telina_03_hearth.png"],
	]
	_finish_slice(Rect2(-0.6, -0.4, X1 + 1.2, 6.9), 2.35, 14.2)


func _build_room_shell() -> void:
	# 地板与底部暗壳
	add_block(X0 - 0.4, X1 + 0.4, FLOOR - 0.18, FLOOR, Z_IN - 0.1, 1.05, "parquet", &"Floor", true, 0.01)
	add_block(X0 - 3.5, X1 + 3.5, -2.8, FLOOR - 0.18, Z_IN - 0.2, 1.2, "void", &"UnderVoid", false, 0.0)
	# 后墙分段留出两扇真窗洞（W1: 4.5..6.3, W2: 7.7..9.3，窗台高 1.15..2.45）
	add_block(X0, X1, FLOOR, 1.15, Z_OUT, Z_IN, "plaster_in", &"BackLower", true, 0.01)
	add_block(X0, X1, 2.45, CEIL, Z_OUT, Z_IN, "plaster_in", &"BackUpper", true, 0.01)
	add_block(X0, 4.5, 1.15, 2.45, Z_OUT, Z_IN, "plaster_in", &"BackPierL", true, 0.01)
	add_block(6.3, 7.7, 1.15, 2.45, Z_OUT, Z_IN, "plaster_in", &"BackPierM", true, 0.01)
	add_block(9.3, X1, 1.15, 2.45, Z_OUT, Z_IN, "plaster_in", &"BackPierR", true, 0.01)
	# 护墙板、压顶木线、踢脚线与墙顶阴角线
	add_block(X0 + 0.12, X1 - 0.12, FLOOR, 1.10, Z_IN, Z_IN + 0.055, "wainscot", &"Wainscot", false, 0.008)
	add_block(X0 + 0.12, X1 - 0.12, 1.08, 1.15, Z_IN, Z_IN + 0.09, "dark_wood", &"ChairRail", false, 0.01)
	add_block(X0 + 0.12, X1 - 0.12, FLOOR, 0.14, Z_IN + 0.02, Z_IN + 0.085, "dark_wood", &"Baseboard", false, 0.008)
	add_block(X0 + 0.12, X1 - 0.12, CEIL - 0.12, CEIL, Z_IN, Z_IN + 0.12, "dark_wood", &"CrownMolding", false, 0.01)
	# 左右实墙 + 外侧暗边
	add_block(X0, X0 + 0.24, FLOOR, CEIL, Z_IN, 1.05, "siding", &"LeftWall", true, 0.014)
	add_block(X1 - 0.24, X1, FLOOR, CEIL, Z_IN, 1.05, "siding", &"RightWall", true, 0.014)
	add_block(X0 - 2.2, X0, FLOOR - 0.4, CEIL + 0.8, Z_OUT, 1.2, "void", &"VoidL", true, 0.0)
	add_block(X1, X1 + 2.2, FLOOR - 0.4, CEIL + 0.8, Z_OUT, 1.2, "void", &"VoidR", true, 0.0)
	# 天花板与 5 根横跨进深的深色承重木梁
	add_block(X0, X1, CEIL, CEIL + 0.18, Z_OUT, 1.05, "ceil", &"Ceiling", false, 0.0)
	for bx in [1.8, 4.4, 7.0, 9.6, 12.1]:
		add_block(bx - 0.11, bx + 0.11, CEIL - 0.20, CEIL + 0.01, Z_IN, 1.02, "dark_wood", StringName("CeilingBeam_%d" % int(bx * 10)), false, 0.015)
	# 客厅暖色花纹旧地毯 + 入户门垫
	add_block(3.2, 11.4, FLOOR + 0.002, FLOOR + 0.022, -2.35, -0.18, "carpet_warm", &"LivingRug", false, 0.005)
	add_block(DOOR_X - 0.65, DOOR_X + 0.65, FLOOR + 0.002, FLOOR + 0.018, -2.65, -1.75, "carpet", &"EntryMat", false, 0.004)
	# 入户木门（立体镶板门套）
	Kit3D.door_assembly(self, Vector3(DOOR_X, FLOOR, Z_IN + 0.05), Vector2(1.06, 2.26), _mat["dark_wood"], _mat["wood"], null, null, 0, &"InteriorExitDoor")


func _build_fireplace_and_windows() -> void:
	# 砖砌壁炉基座、炉膛深腔、实木壁炉台架与直通天花的砖烟道
	add_block(HEARTH_X - 1.15, HEARTH_X + 1.15, FLOOR, 0.16, -2.92, -1.55, "stone_wall", &"HearthPad", false, 0.02)
	add_block(HEARTH_X - 0.96, HEARTH_X + 0.96, 0.16, 1.72, -3.02, -2.18, "brick_red", &"ChimneyBreast", false, 0.02)
	add_block(HEARTH_X - 0.72, HEARTH_X + 0.72, 1.72, CEIL, -3.02, -2.36, "brick_red", &"ChimneyFlue", false, 0.02)
	add_block(HEARTH_X - 1.08, HEARTH_X + 1.08, 1.66, 1.82, -3.02, -2.02, "dark_wood", &"MantelShelf", false, 0.018)
	# 炉膛暗腔与燃烧木柴/炭火暖芯
	add_block(HEARTH_X - 0.52, HEARTH_X + 0.52, 0.18, 1.10, -2.28, -2.12, "void", &"FireboxHollow", false, 0.0)
	var ember_mat := Kit3D.window_glass_mat(Color(1.0, 0.54, 0.18), Color(1.0, 0.48, 0.14), 3.4, 0.6)
	Kit3D.put_mesh(self, Kit3D.mound_mesh(0.38, 0.24, 4101), Vector3(HEARTH_X, 0.20, -2.14), ember_mat, &"EmberBed", false)
	Kit3D.prop(self, "scandinavian_masonry_heater", Vector3(12.25, FLOOR, -2.28), -22.0, 0.96, "CornerHeater")
	Kit3D.prop(self, "mantel_clock_01", Vector3(HEARTH_X, 1.82, -2.22), 0.0, 1.0, "MantelClock")

	# 两扇真窗洞的木窗棂 + 两侧亚麻窗帘
	for wx in [5.4, 8.5]:
		var w := 1.80 if wx < 7.0 else 1.60
		Kit3D.window_assembly(self, Vector3(wx, 1.80, Z_IN + 0.03), Vector2(w, 1.30), _mat["dark_wood"], _mat["glass_dark"], 2, 1, null, StringName("BackWin_%d" % int(wx * 10)))
		add_block(wx - w * 0.5 - 0.34, wx - w * 0.5 - 0.04, 0.95, 2.58, Z_IN + 0.05, Z_IN + 0.17, "linen", StringName("CurtainL_%d" % int(wx * 10)), false, 0.02)
		add_block(wx + w * 0.5 + 0.04, wx + w * 0.5 + 0.34, 0.95, 2.58, Z_IN + 0.05, Z_IN + 0.17, "linen", StringName("CurtainR_%d" % int(wx * 10)), false, 0.02)
		add_block(wx - w * 0.5 - 0.42, wx + w * 0.5 + 0.42, 2.58, 2.65, Z_IN + 0.08, Z_IN + 0.15, "dark_wood", StringName("CurtainRod_%d" % int(wx * 10)), false, 0.01)


func _build_furniture_and_clutter() -> void:
	# 入口区：挂衣柜、雕花镜、小提灯、老无线电与旧炉灶
	Kit3D.prop(self, "painted_wooden_cabinet", Vector3(2.85, FLOOR, -2.52), 4.0, 0.92, "EntryCabinet")
	Kit3D.prop(self, "vintage_radio_transceiver", Vector3(2.85, FLOOR + 1.10, -2.35), 14.0, 1.0, "Radio")
	Kit3D.prop(self, "ornate_mirror_01", Vector3(2.85, FLOOR + 1.88, Z_IN + 0.07), 0.0, 0.88, "EntryMirror")
	Kit3D.prop(self, "wooden_lantern_01", Vector3(0.85, FLOOR, -1.55), 22.0, 1.0, "EntryLantern")
	Kit3D.prop(self, "electric_stove", Vector3(3.85, FLOOR, -2.58), 6.0, 0.84, "KitchenStove")
	# 餐桌与待客区
	Kit3D.prop(self, "painted_wooden_table", Vector3(5.35, FLOOR, -1.65), 90.0, 0.68, "DiningTable")
	Kit3D.prop(self, "painted_wooden_chair_01", Vector3(4.52, FLOOR, -1.30), 108.0, 0.96, "ChairA")
	Kit3D.prop(self, "painted_wooden_chair_02", Vector3(6.18, FLOOR, -1.85), -74.0, 0.96, "ChairB")
	Kit3D.prop(self, "vintage_oil_lamp", Vector3(5.32, FLOOR + 0.82, -1.58), 18.0, 1.0, "TableLamp")
	Kit3D.prop(self, "tea_set_01", Vector3(5.12, FLOOR + 0.82, -1.42), 36.0, 1.0, "TeaSet")
	Kit3D.prop(self, "wooden_bowl_01", Vector3(5.58, FLOOR + 0.82, -1.72), 0.0, 1.0, "FruitBowl")
	# 壁炉休息区：沙发、靠枕、书架、扶手椅、茶壶、藤篮、小圆桌、摇椅
	Kit3D.prop(self, "painted_wooden_sofa", Vector3(8.05, FLOOR, -2.18), 6.0, 0.94, "Sofa")
	Kit3D.prop(self, "throw_pillows_01", Vector3(7.78, FLOOR + 0.44, -1.96), 14.0, 1.0, "Pillows")
	Kit3D.prop(self, "ArmChair_01", Vector3(9.42, FLOOR, -1.32), -36.0, 0.88, "FiresideChair")
	Kit3D.prop(self, "painted_wooden_shelves", Vector3(6.95, FLOOR, -2.62), 2.0, 0.90, "BookShelf")
	Kit3D.prop(self, "book_encyclopedia_set_01", Vector3(6.92, FLOOR + 1.16, -2.48), 4.0, 1.0, "Books")
	Kit3D.prop(self, "wicker_basket_01", Vector3(9.45, FLOOR, -2.42), 28.0, 1.0, "FirewoodBasket")
	Kit3D.prop(self, "pot_enamel_01", Vector3(11.35, FLOOR + 0.16, -1.78), 12.0, 1.0, "Kettle")
	Kit3D.prop(self, "Rockingchair_01", Vector3(12.25, FLOOR, -1.05), -118.0, 0.90, "RockingChair")
	Kit3D.prop(self, "painted_wooden_nightstand", Vector3(12.85, FLOOR, -2.05), -90.0, 0.92, "SideStand")
	# 墙面生活装饰
	Kit3D.prop(self, "hanging_picture_frame_01", Vector3(3.85, FLOOR + 1.98, Z_IN + 0.08), 0.0, 1.0, "FrameA")
	Kit3D.prop(self, "hanging_picture_frame_02", Vector3(7.00, FLOOR + 2.04, Z_IN + 0.08), 0.0, 1.0, "FrameB")
	Kit3D.prop(self, "wall_clock", Vector3(11.85, FLOOR + 2.28, Z_IN + 0.07), 0.0, 1.0, "WallClock")


func _build_window_exterior() -> void:
	# 窗外冷月松林（仅从两扇真窗洞透出，不将整条街道透视进屋）
	Kit3D.far_forest_band(self, _pines, 2.5, 11.5, FLOOR - 0.4, -10.8, -8.2, 6, 8.5, 12.0, Color(0.24, 0.30, 0.38), false, _mat["snow_solid"], 4201)
	Kit3D.grad_quad(self, Vector3(7.0, FLOOR + 2.2, -7.8), Vector2(14.0, 5.5), Color(0.08, 0.11, 0.16), 0.34, false)


func _build_foreground_frame() -> void:
	# 近侧剖切建筑画框：左右端暗色立柱与顶沿木梁（绝不遮挡走带）
	add_block(X0 - 0.15, X0 + 0.32, FLOOR - 0.2, CEIL + 0.2, 1.25, 1.65, "dark_wood", &"FgPillarL", false, 0.016)
	add_block(X1 - 0.32, X1 + 0.15, FLOOR - 0.2, CEIL + 0.2, 1.25, 1.65, "dark_wood", &"FgPillarR", false, 0.016)
	add_block(X0 - 0.2, X1 + 0.2, CEIL - 0.12, CEIL + 0.35, 1.20, 1.65, "dark_wood", &"FgHeader", false, 0.016)


func _build_lights_and_particles() -> void:
	# 壁炉为主暖源 + 餐桌油灯次暖源 + 门口与窗洞微弱冷夜光
	Kit3D.omni(self, Vector3(HEARTH_X, 0.95, -1.78), Color(1.25, 0.72, 0.34), 3.4, 8.2)
	Kit3D.omni(self, Vector3(HEARTH_X - 0.2, 1.85, -1.45), Color(1.16, 0.78, 0.44), 1.4, 5.8)
	Kit3D.omni(self, Vector3(5.32, 1.38, -1.48), Color(1.18, 0.84, 0.48), 1.9, 6.2)
	Kit3D.omni(self, Vector3(DOOR_X, 1.85, -0.6), Color(0.76, 0.84, 0.98), 0.55, 3.2)
	Kit3D.omni(self, Vector3(5.4, 1.9, -3.5), Color(0.62, 0.76, 0.96), 0.75, 4.2)
	Kit3D.omni(self, Vector3(8.5, 1.9, -3.5), Color(0.62, 0.76, 0.96), 0.70, 4.2)
	Kit3D.dust_particles(self, Vector3(7.4, 1.65, -1.35), Vector3(4.8, 1.2, 1.3), 46, Color(1.0, 0.82, 0.52, 0.34))


func _setup_interactions_and_spawn() -> void:
	add_door(Vector3(DOOR_X, FLOOR + 0.9, DEPTH), "离开特莉娜家", &"west", &"telina_door", 1.45)
	add_rest_point(Vector3(HEARTH_X, FLOOR + 0.9, DEPTH), "在壁炉旁歇息", &"telina", &"rest", "壁炉的暖意驱散了寒气，体力与灵技已恢复。")

	var sx := DOOR_X + 0.65
	var face := 1
	match Game.spawn_id:
		&"rest":
			sx = HEARTH_X - 1.15
			face = -1
		&"door", &"default":
			sx = DOOR_X + 0.65
			face = 1
		_:
			sx = DOOR_X + 0.65
			face = 1

	set_player_spawn(
		Vector3(sx, FLOOR + 0.16, DEPTH),
		[
			[Vector3(DOOR_X, 1.6, 0.1), Color(0.80, 0.86, 1.00), 3.4],
			[Vector3(5.32, 1.4, -1.4), Color(1.16, 0.88, 0.58), 5.6],
			[Vector3(HEARTH_X, 1.2, -1.8), Color(1.22, 0.74, 0.40), 6.2],
		],
		-3.0, -2.0, X1 + 2.0, Color(0.84, 0.78, 0.72), face)
