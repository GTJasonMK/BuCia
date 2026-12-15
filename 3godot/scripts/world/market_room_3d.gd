extends BuchaSliceBase
## 社区超市外景（market）。
## 第一夜严格状态：抹灰商业立面、波纹铁皮坡顶与金属檐沟、紧闭的铁皮卷帘门与卷帘窗。
## 不制作室内货架，不擅自开放营业；门口按 F 给出正确第一夜锁定提示。

const FLOOR := 0.0
const X_MIN := 0.0
const X_MAX := 18.0
const SHUTTER_X := 9.2
const BACK_GATE_X := 1.9


func _ready() -> void:
	_boot_slice(&"market", "BUCHA_MARKET_SHOT")
	setup_outdoor_env(
		"cobblestone_street_night",
		Color(0.10, 0.14, 0.21), 8.0, 26.0,
		Color(0.26, 0.32, 0.42), 0.68, 0.22, Vector3(-36.0, -24.0, 8.0), 0.015)

	_build_forecourt()
	_build_market_building()
	_build_external_shop_traces()
	_build_backdrop_and_foreground()
	_setup_interactions_and_spawn()

	_shot_points = [
		[3.4, FLOOR + 0.2, "market_01_approach.png"],
		[SHUTTER_X, FLOOR + 0.2, "market_02_shutter.png"],
		[14.8, FLOOR + 0.2, "market_03_sideyard.png"],
	]
	_finish_slice(Rect2(-0.8, -0.5, X_MAX + 1.6, 9.2))


func _ground_y(_x: float) -> float:
	return FLOOR


func _build_forecourt() -> void:
	add_block(X_MIN - 2.5, X_MAX + 2.5, -2.4, FLOOR - 0.06, -6.0, 1.6, "soil", &"MarketSub", true, 0.0)
	add_block(X_MIN - 1.5, X_MAX + 1.5, FLOOR - 0.08, FLOOR, -2.8, 0.96, "concrete", &"MarketApron", true, 0.012)
	add_block(X_MIN - 1.5, X_MAX + 1.5, FLOOR - 0.06, FLOOR + 0.045, 0.96, 1.52, "pave", &"MarketCurb", true, 0.012)
	# 东端围墙封闭死胡同（超市是广场岔出的独立外景）
	add_block(X_MAX - 0.35, X_MAX + 0.8, FLOOR, FLOOR + 2.8, -3.5, 1.2, "brick_old", &"EastDeadEndWall", true, 0.025)
	add_invisible_wall(X_MAX - 0.45, -1.0, 6.0, &"EastStop")
	add_mound(Vector3(15.6, FLOOR - 0.01, -1.35), 1.15, 0.24, "snow_solid", &"CornerSnow")
	add_mound(Vector3(3.6, FLOOR - 0.01, -1.55), 0.85, 0.16, "snow_solid", &"WestSnow")


func _build_market_building() -> void:
	# 超市主体：石/混凝土台基 + 抹灰立面 + 柱间装饰框 + 顶楣招牌槽 + 波纹铁皮单坡屋顶
	add_block(4.0, 14.6, FLOOR, 0.32, -5.2, -1.52, "concrete", &"MarketPlatform", false, 0.02)
	add_block(4.2, 14.4, 0.32, 4.15, -5.0, -1.78, "plaster_beige", &"MarketMainWall", false, 0.02)
	# 墙面壁柱与门楣檐口（打破大平板感）
	for px in [4.35, 7.35, 11.05, 14.25]:
		add_block(px - 0.18, px + 0.18, 0.32, 4.25, -1.86, -1.66, "concrete", StringName("MarketPilaster_%d" % int(px * 10)), false, 0.018)
	# 顶部高挑女儿墙招牌框（褪色旧木板底，呼应东欧老社区百货）
	add_block(4.1, 14.5, 4.10, 4.92, -1.96, -1.62, "concrete", &"MarketFasciaBand", false, 0.02)
	add_block(5.4, 13.2, 4.20, 4.82, -1.66, -1.54, "siding_teal", &"MarketSignBoard", false, 0.015)
	# 波纹铁皮坡顶与檐口金属排水槽
	Kit3D.put_mesh(self, Kit3D.shed_roof_mesh(11.1, 3.9, 0.95, 0.08, 0.12), Vector3(9.3, 4.88, -3.35), _mat["iron_corrugated"], &"MarketMetalRoof", true)
	Kit3D.prop_piece(self, "modular_metal_gutter", "modular_metal_gutter_section", Vector3(4.22, 2.2, -1.65), 0.0, 1.0, "MarketGutter")
	# 核心视觉焦点：紧闭的金属卷帘门 + 两侧紧闭的卷帘橱窗
	Kit3D.prop(self, "rollershutter_door", Vector3(SHUTTER_X, FLOOR + 0.32, -1.72), 0.0, 1.12, "MarketMainShutter")
	Kit3D.prop(self, "rollershutter_window_01", Vector3(5.85, FLOOR + 1.38, -1.72), 0.0, 1.05, "MarketShutterWinL")
	Kit3D.prop(self, "rollershutter_window_01", Vector3(12.65, FLOOR + 1.38, -1.72), 0.0, 1.05, "MarketShutterWinR")
	# 入口两步宽混凝土台阶与卷帘上方的防雨小挑檐
	add_block(SHUTTER_X - 1.55, SHUTTER_X + 1.55, FLOOR, 0.16, -1.52, -0.95, "concrete", &"StepLower", false, 0.016)
	add_block(SHUTTER_X - 1.35, SHUTTER_X + 1.35, 0.16, 0.32, -1.65, -1.20, "concrete", &"StepUpper", false, 0.016)
	Kit3D.put_mesh(self, Kit3D.shed_roof_mesh(3.6, 0.95, 0.24, 0.0, 0.08), Vector3(SHUTTER_X, 3.65, -1.32), _mat["iron_corrugated"], &"EntranceCanopy", true)
	# 招牌上方昏黄泛冷安防壁灯（局部微弱照亮紧闭的卷帘门纹理）
	Kit3D.prop(self, "security_light", Vector3(SHUTTER_X, 4.02, -1.58), 0.0, 1.0, "MarketSecLight")
	Kit3D.omni(self, Vector3(SHUTTER_X, 3.55, -1.18), Color(0.95, 0.88, 0.72), 1.85, 6.2)
	Kit3D.wall_wash(self, Vector3(SHUTTER_X, 3.85, -1.50), Vector2(1.2, 0.9), Color(0.98, 0.86, 0.65), 0.26)


func _build_external_shop_traces() -> void:
	# 少量外部经营痕迹（绝不做室内货架）：卸货木箱、空纸箱、铁皮垃圾桶、空调外机、电表箱、铁丝网侧院
	Kit3D.prop(self, "wooden_crate_01", Vector3(4.9, FLOOR + 0.32, -1.42), 14.0, 0.92, "DeliveryCrateA")
	Kit3D.prop(self, "wooden_crate_01", Vector3(5.65, FLOOR + 0.32, -1.48), -8.0, 0.82, "DeliveryCrateB")
	Kit3D.prop(self, "cardboard_box_01", Vector3(5.1, FLOOR + 0.98, -1.46), 22.0, 0.95, "EmptyCarton")
	Kit3D.prop_piece(self, "metal_trash_can", "metal_trash_can_rust", Vector3(13.8, FLOOR, -1.12), -20.0, 1.0, "MarketTrashA")
	Kit3D.prop_piece(self, "metal_trash_can", "metal_trash_can", Vector3(14.55, FLOOR, -1.24), 16.0, 0.96, "MarketTrashB")
	Kit3D.prop(self, "exterior_aircon_unit", Vector3(13.6, FLOOR + 2.85, -1.68), 0.0, 1.0, "MarketAC")
	Kit3D.prop(self, "power_box_01", Vector3(4.55, FLOOR + 1.42, -1.68), 0.0, 0.92, "MarketPowerBox")
	Kit3D.prop_piece(self, "modular_chainlink_fence", "modular_chainlink_fence_double", Vector3(15.8, FLOOR, -2.45), 0.0, 1.0, "SideYardFence")
	Kit3D.iron_fence_run(self, 0.2, 4.0, Callable(self, "_ground_y"), -2.2, 1.55, _mat["iron_dark"], _mat["brick_old"], 2.0, &"WestAlleyFence")
	add_street_lamp(Vector3(2.4, FLOOR, -1.05), 2, 2.05, 8.2, Color(1.10, 0.84, 0.50), "MarketCornerLamp")


func _build_backdrop_and_foreground() -> void:
	Kit3D.far_town_silhouettes(self, -8.0, X_MAX + 10.0, FLOOR, -12.4, Color(0.14, 0.18, 0.25), 8001, &"MarketFarTown")
	Kit3D.far_forest_band(self, _pines, -6.0, X_MAX + 8.0, FLOOR - 0.2, -16.5, -10.5, 10, 9.5, 15.0, Color(0.20, 0.26, 0.34), false, null, 8002)
	add_far_ridges(-14.0, X_MAX + 16.0, FLOOR, 8010, 3)
	Kit3D.grad_quad(self, Vector3(X_MAX * 0.5, FLOOR + 2.4, -9.2), Vector2(30.0, 7.6), Color(0.11, 0.15, 0.22), 0.30, false)
	# 前景画框
	Kit3D.fg_overhang_branch(self, Vector3(-0.6, FLOOR + 6.4, 2.25), 4.2, 1.0, _mat["bark_fg"], 8021, &"FgBranchMktL")
	Kit3D.fg_overhang_branch(self, Vector3(X_MAX + 0.6, FLOOR + 6.5, 2.25), 4.4, -1.0, _mat["bark_fg"], 8022, &"FgBranchMktR")
	add_rock(Vector3(12.8, FLOOR - 0.48, 2.02), Vector3(1.5, 1.05, 0.50), "rock", 8031, false, 0.30, false, &"FgMktRock")
	Kit3D.snow_particles(self, Vector3(X_MAX * 0.5, 4.4, 0.2), Vector3(11.0, 3.0, 4.0), 75)


func _setup_interactions_and_spawn() -> void:
	register_edge_exit("left", X_MIN + 0.55, &"square", &"from_market")
	add_door(Vector3(BACK_GATE_X, FLOOR + 0.9, DEPTH), "返回社区广场", &"square", &"from_market", 1.45)
	add_locked_door(Vector3(SHUTTER_X, FLOOR + 0.9, DEPTH), "查看超市卷帘门", "超市的铁皮卷帘门拉得很严实，第一夜不会开门，明天再来吧。", 1.65, &"market")

	set_player_spawn(
		Vector3(2.4, FLOOR + 0.16, DEPTH),
		[
			[Vector3(2.4, 3.2, -0.4), Color(1.08, 0.86, 0.54), 5.2],
			[Vector3(SHUTTER_X, 2.4, -0.8), Color(0.95, 0.88, 0.74), 5.0],
		],
		-3.0, -2.5, X_MAX + 2.0, Color(0.74, 0.78, 0.84), 1)
