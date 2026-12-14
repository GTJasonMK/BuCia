extends BuchaSliceBase
## 电工工作室（studio，室内）。
## 核心构图：哈夫狭窄杂乱的维修工作室（宽 10.6m，高 3.25m）：
## - 冷灰斑驳砖墙、磨损混凝土地面、天花裸露锈铁管线与垂挂电缆
## - 工作台、工具柜、配电箱、无线电台、纸箱木箱、靠墙梯子与维修材料堆放
## - 全室清冷幽暗，唯独桌面摆臂台灯射出一团聚焦暖黄光池，体现强烈真实工作痕迹。

const FLOOR := 0.0
const CEIL := 3.25
const X0 := 0.0
const X1 := 10.6
const DOOR_X := 1.55
const BENCH_X := 6.65


func _ready() -> void:
	_boot_slice(&"studio", "BUCHA_STUDIO_SHOT")
	setup_indoor_env(
		Color(0.032, 0.038, 0.048),
		Color(0.24, 0.29, 0.36), 0.50,
		Color(0.08, 0.10, 0.14), 13.0, 0.012)

	_build_workshop_shell()
	_build_electrical_clutter_and_workbench()
	_build_foreground_and_lights()
	_setup_interactions_and_spawn()

	_shot_points = [
		[DOOR_X + 0.6, FLOOR + 0.2, "studio_01_door.png"],
		[5.3, FLOOR + 0.2, "studio_02_workbench.png"],
		[8.6, FLOOR + 0.2, "studio_03_storage.png"],
	]
	_finish_slice(Rect2(-0.5, -0.4, X1 + 1.0, 6.6), 2.25, 13.4)


func _build_workshop_shell() -> void:
	# 磨损混凝土地面 + 斑驳砖墙 + 后侧小高窗（透冷月光）
	add_block(X0 - 0.4, X1 + 0.4, FLOOR - 0.18, FLOOR, Z_IN - 0.1, 1.0, "concrete", &"Floor", true, 0.01)
	add_block(X0 - 3.0, X1 + 3.0, -2.6, FLOOR - 0.18, Z_IN - 0.2, 1.2, "void", &"UnderVoid", false, 0.0)
	add_block(X0, X1, FLOOR, 1.65, Z_OUT, Z_IN, "brick_old", &"BackLower", true, 0.01)
	add_block(X0, X1, 2.55, CEIL, Z_OUT, Z_IN, "brick_old", &"BackUpper", true, 0.01)
	add_block(X0, 3.6, 1.65, 2.55, Z_OUT, Z_IN, "brick_old", &"BackWinL", true, 0.01)
	add_block(5.2, X1, 1.65, 2.55, Z_OUT, Z_IN, "brick_old", &"BackWinR", true, 0.01)
	Kit3D.window_assembly(self, Vector3(4.4, 2.10, Z_IN + 0.04), Vector2(1.60, 0.90), _mat["iron_dark"], _mat["glass_cold"], 2, 1, null, &"WorkshopHighWin")
	# 左右墙与天花木板
	add_block(X0, X0 + 0.24, FLOOR, CEIL, Z_IN, 1.0, "concrete_crack", &"LeftWall", true, 0.012)
	add_block(X1 - 0.24, X1, FLOOR, CEIL, Z_IN, 1.0, "concrete_crack", &"RightWall", true, 0.012)
	add_block(X0 - 2.0, X0, FLOOR - 0.4, CEIL + 0.8, Z_OUT, 1.2, "void", &"VoidL", true, 0.0)
	add_block(X1, X1 + 2.0, FLOOR - 0.4, CEIL + 0.8, Z_OUT, 1.2, "void", &"VoidR", true, 0.0)
	add_block(X0, X1, CEIL, CEIL + 0.18, Z_OUT, 1.0, "wood_grey", &"Ceiling", false, 0.0)
	# 出口门
	Kit3D.door_assembly(self, Vector3(DOOR_X, FLOOR, Z_IN + 0.05), Vector2(1.02, 2.22), _mat["dark_wood"], _mat["wood_grey"], null, null, 0, &"StudioExitDoor")
	# 墙面与天花布满裸露检修管道与垂挂电线
	Kit3D.rust_pipe_segment(self, Vector3(0.4, 2.86, Z_IN + 0.16), Vector3(10.1, 2.86, Z_IN + 0.16), 0.065, _mat["rust_pipe"], _mat["iron_dark"], true, &"CeilPipeA")
	Kit3D.rust_pipe_segment(self, Vector3(0.4, 2.66, Z_IN + 0.14), Vector3(8.8, 2.66, Z_IN + 0.14), 0.042, _mat["iron_dark"], _mat["rust_pipe"], false, &"CeilPipeB")
	Kit3D.catenary_cable(self, Vector3(2.8, 2.55, Z_IN + 0.12), Vector3(6.2, 2.25, Z_IN + 0.14), 0.014, 0.38, _mat["iron_dark"], &"ShopWireA")
	Kit3D.catenary_cable(self, Vector3(6.2, 2.25, Z_IN + 0.14), Vector3(9.4, 2.48, Z_IN + 0.12), 0.014, 0.34, _mat["iron_dark"], &"ShopWireB")


func _build_electrical_clutter_and_workbench() -> void:
	# 主工作台（木台面 + 金属支架 + 摆臂台灯 + 老式无线电 + 零件箱 + 工具洞洞板）
	add_block(BENCH_X - 1.35, BENCH_X + 1.35, 0.82, 0.90, -2.85, -1.95, "wood", &"WorkbenchTop", false, 0.014)
	for lx in [BENCH_X - 1.22, BENCH_X + 1.22]:
		add_block(lx - 0.05, lx + 0.05, FLOOR, 0.82, -2.78, -2.68, "iron_dark", StringName("LegB_%d" % int(lx * 10)), false, 0.008)
		add_block(lx - 0.05, lx + 0.05, FLOOR, 0.82, -2.08, -1.98, "iron_dark", StringName("LegF_%d" % int(lx * 10)), false, 0.008)
	add_block(BENCH_X - 1.20, BENCH_X + 1.20, 1.15, 2.05, Z_IN + 0.02, Z_IN + 0.07, "dark_wood", &"ToolPegboard", false, 0.01)
	Kit3D.prop(self, "desk_lamp_arm_01", Vector3(BENCH_X - 0.55, 0.90, -2.52), 28.0, 1.05, "WorkDeskLamp")
	Kit3D.prop(self, "vintage_radio_transceiver", Vector3(BENCH_X + 0.35, 0.90, -2.42), -14.0, 1.05, "RepairRadio")
	Kit3D.prop(self, "wooden_stool_01", Vector3(BENCH_X - 0.15, FLOOR, -1.52), 18.0, 1.0, "WorkStool")
	Kit3D.prop(self, "folding_wooden_stool", Vector3(BENCH_X + 0.95, FLOOR, -1.46), -26.0, 1.0, "SpareStool")
	# 电气设备、工具柜、货架与杂乱材料堆
	Kit3D.prop(self, "power_box_01", Vector3(3.0, 1.35, Z_IN + 0.12), 0.0, 1.10, "ShopMainBreaker")
	Kit3D.prop(self, "utility_box_01", Vector3(3.85, FLOOR, -2.55), 0.0, 1.0, "ShopTransformer")
	Kit3D.prop(self, "vintage_wooden_drawer_01", Vector3(4.95, FLOOR, -2.48), 4.0, 0.95, "ToolDrawer")
	Kit3D.prop(self, "wooden_display_shelves_01", Vector3(8.95, FLOOR, -2.48), -6.0, 0.94, "PartsRack")
	Kit3D.prop(self, "cardboard_box_01", Vector3(8.85, 0.92, -2.38), 12.0, 0.82, "PartsBoxA")
	Kit3D.prop(self, "wooden_crate_01", Vector3(9.65, FLOOR, -1.75), -18.0, 0.88, "WireCrate")
	Kit3D.prop(self, "Barrel_02", Vector3(0.85, FLOOR, -2.15), 20.0, 0.90, "OilBarrel")
	Kit3D.prop(self, "barrel_stove", Vector3(2.85, FLOOR, -1.92), 16.0, 0.92, "WorkshopStove")
	Kit3D.prop(self, "wooden_ladder", Vector3(9.92, FLOOR, -2.35), -82.0, 0.95, "SpareLadder")
	Kit3D.prop(self, "metal_trash_can", Vector3(5.35, FLOOR, -1.62), 0.0, 0.85, "ScrapBin")
	Kit3D.prop_piece(self, "modular_pipes", "pipe_valve_large_metal", Vector3(8.25, 1.85, Z_IN + 0.16), 0.0, 1.0, "WallValve")
	Kit3D.prop(self, "wall_clock", Vector3(7.95, 2.38, Z_IN + 0.07), 0.0, 0.95, "ShopClock")


func _build_foreground_and_lights() -> void:
	# 前景暗影框（工棚钢梁与门框）
	add_block(X0 - 0.15, X0 + 0.28, FLOOR - 0.2, CEIL + 0.2, 1.22, 1.58, "iron_dark", &"FgFrameL", false, 0.01)
	add_block(X1 - 0.28, X1 + 0.15, FLOOR - 0.2, CEIL + 0.2, 1.22, 1.58, "iron_dark", &"FgFrameR", false, 0.01)
	add_block(X0 - 0.2, X1 + 0.2, CEIL - 0.10, CEIL + 0.30, 1.18, 1.58, "iron_dark", &"FgFrameTop", false, 0.01)
	# 冷主调 + 摆臂台灯唯一暖光源（严格控距）
	Kit3D.omni(self, Vector3(BENCH_X - 0.35, 1.52, -2.15), Color(1.22, 0.86, 0.44), 3.1, 6.2)
	Kit3D.omni(self, Vector3(4.4, 2.25, -2.2), Color(0.56, 0.72, 0.94), 0.95, 5.4)
	Kit3D.omni(self, Vector3(DOOR_X, 1.9, -0.6), Color(0.68, 0.78, 0.92), 0.50, 3.4)
	Kit3D.dust_particles(self, Vector3(BENCH_X - 0.2, 1.4, -1.9), Vector3(1.6, 0.8, 0.9), 28, Color(1.0, 0.86, 0.58, 0.38))


func _setup_interactions_and_spawn() -> void:
	add_door(Vector3(DOOR_X, FLOOR + 0.9, DEPTH), "返回路灯坡", &"lamp", &"from_studio", 1.45)

	set_player_spawn(
		Vector3(DOOR_X + 0.65, FLOOR + 0.16, DEPTH),
		[
			[Vector3(DOOR_X, 1.6, 0.0), Color(0.72, 0.80, 0.96), 3.2],
			[Vector3(BENCH_X - 0.35, 1.4, -1.8), Color(1.18, 0.88, 0.52), 4.8],
		],
		-3.0, -2.0, X1 + 2.0, Color(0.74, 0.78, 0.86), 1)
