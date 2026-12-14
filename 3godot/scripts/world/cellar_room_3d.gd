extends Node3D
## 地下地窖横版切片。站立面在地面以下，不是地面上的仓库。
##
## 镜头 +Z 看 −Z。人沿 X 走、Y 跳。
##   地面雪面 SURF=0，地窖地板 FLOOR=-7.2，厅高约 2.45 m（单层农村地窖，不是两层库房）。
##   醒来 → 干草泥厅 → 击碎木门（厅和楼道是同一间接上的）→ 上到平台再反方向上
##   → 地面小传房 → 再击碎木门出门。楼道拐角近侧墙挡住人时虚化。

const ClimbPlank := preload("res://scripts/world/climb_plank.gd")
const SliceCam := preload("res://scripts/world/slice_camera.gd")
const Breakable := preload("res://scripts/world/breakable_3d.gd")
const DoorUse := preload("res://scripts/world/door_use.gd")
const DITHER_SH := preload("res://assets/3d/shaders/occlude_dither.gdshader")
const HDRI := "res://assets/3d/polyhaven/hdri/moonless_golf/moonless_golf_1k.hdr"
const TEX := "res://assets/3d/polyhaven/textures/"
const CUT := "res://assets/3d/polyhaven/billboards/cut/"

const DEPTH := 0.55
const Z_IN := -3.0
const Z_OUT := -3.9
const Z_FRONT := 1.0
const CAM_Z := 15.0
const CAM_FOV := 26.0

const FLOOR := -7.2
const CEIL := -4.75
const SURF := 0.0
const EARTH := -11.2
const HEAD := 2.22
const VENT_X := 8.35
const HALL_X0 := 0.0
const HALL_X1 := 40.0
const WAKE_X := 4.2
const DOOR_X := 15.35
## 平台在楼道西端。第一段从东边的梯脚向西上到平台，第二段从平台东缘向东上到小传房。
const PLAT_X0 := 16.30
const PLAT_X1 := 18.20
const LAND_X0 := 16.30
const LAND_X1 := 18.20
const LAND_Y := -3.60
const FOOT_X := 22.70
const TOP_X := 22.70
const DOOR2_X := 25.72
const STAIR_X0 := 16.30
const STAIR_X1 := 26.05
const MOUTH_X0 := 25.72
const MOUTH_X1 := 26.05

var _cam: SliceCam
var _player: Node3D
var _frozen := false
var _pines: Array[Texture2D] = []
var _saplings: Array[Texture2D] = []
var _mat := {}
var _dither_mats: Array[ShaderMaterial] = []
var _stair_door: StaticBody3D
var _flight2: StaticBody3D
var _exit_cooldown := 0.55


func _ready() -> void:
	var start_room: StringName = &"gallery" if Game.spawn_id == &"from_snow" else &"cellar"
	if Game.current_room != start_room:
		Game.note_room(start_room, Game.spawn_id)
	Game.enter_chart(start_room)
	_pines = _load_pines()
	_saplings = _load_saplings()
	_build_materials()
	_environment()
	_earth()
	_shell()
	_interior()
	_stairs()
	_surface()
	_ruins()
	_woods()
	_dressing()
	_foreground()
	_lights()
	_setup_rest_point()
	_player = get_node_or_null(^"Player")
	if _player:
		var sp := Vector3(WAKE_X, FLOOR + 0.2, DEPTH)
		var face := 1
		match Game.spawn_id:
			&"from_snow", &"east":
				sp = Vector3(33.4, SURF + 0.22, DEPTH)
				face = -1
			&"rest":
				sp = Vector3(11.6, FLOOR + 0.2, DEPTH)
				face = 1
			_:
				sp = Vector3(WAKE_X, FLOOR + 0.2, DEPTH)
				face = 1
		_player.position = sp
		_player.set("spawn_point", Vector3(sp.x, sp.y + 0.2, DEPTH))
		_player.set("min_safe_y", FLOOR - 4.0)
		_player.set("min_safe_x", -4.0)
		_player.set("max_safe_x", HALL_X1 + 6.0)
		_player.set("facing", face)
		var spr := _player.get_node_or_null(^"Sprite") as Sprite3D
		if spr != null:
			spr.flip_h = face < 0
		_player.set("light_zones", [
			[Vector3(7.6, FLOOR + 2.1, -0.4), Color(0.78, 0.86, 1.02), 3.6],
			[Vector3(11.6, FLOOR + 1.2, -1.4), Color(1.12, 0.86, 0.62), 2.6],
			[Vector3(MOUTH_X0 + 1.2, SURF + 0.8, -1.0), Color(0.82, 0.90, 1.05), 4.2],
		])
		_player.set("base_tint", Color(1.08, 1.09, 1.12))
		_player_glow()
	_camera()
	_vignette()
	set_process(true)
	var shot := OS.get_environment("BUCHA_KIT3D_SHOT") == "cellar" or OS.get_environment("BUCHA_CELLAR_SHOT") == "1"
	if shot:
		call_deferred("_shot")
	else:
		Fade.reveal()
		Game.transitioning = false


func _setup_rest_point() -> void:
	var rest := DoorUse.new()
	rest.name = "CellarRestStone"
	rest.prompt = "在油灯石台歇息"
	rest.is_rest_point = true
	rest.rest_room_id = &"cellar"
	rest.rest_spawn_id = &"rest"
	rest.rest_message = "微弱油灯映照着地窖石台，体力与灵技已恢复。"
	rest.reach = 1.65
	rest.position = Vector3(11.6, FLOOR + 0.9, DEPTH)
	add_child(rest)


func _process(delta: float) -> void:
	if _player == null:
		return
	var p := _player.global_position
	for mat in _dither_mats:
		mat.set_shader_parameter("player_pos", p)
	# 折返的上段叠在下段上面。人还在下段时关掉上段碰撞，头才能过去；
	# 脚抬到两段中间以上再打开，平台上转身走回头段才踩得住。
	if _flight2 != null:
		var upper := _flight2_y(p.x)
		var lower := _flight1_y(p.x)
		var on_upper := p.y >= (lower + upper) * 0.5 - 0.06
		for c in _flight2.get_children():
			if c is CollisionShape3D:
				(c as CollisionShape3D).disabled = not on_upper
	if _frozen or Game.transitioning or get_tree().paused:
		return
	if _exit_cooldown > 0.0:
		_exit_cooldown = maxf(_exit_cooldown - delta, 0.0)
	# 逻辑房间切换：地下为 cellar，上到地面小传房及门外雪坡记为 gallery
	var target_chart: StringName = &"gallery" if (p.y > -1.35 and p.x >= TOP_X - 0.8) else &"cellar"
	if Game.chart_room != target_chart:
		Game.enter_chart(target_chart)
	if _exit_cooldown <= 0.0 and p.y > -1.5 and p.x >= 35.8:
		Game.go_to(&"snow", &"from_cellar")


# ---------------------------------------------------------------- 材质 / 资源

## 贴图按真尺度收一遍：先按目标尺寸定 uv1_scale，再按需要去饱和 / 转 90°。
## 三平面 UV 是"世界空间平铺"，uv1_scale = 1 / 一张贴图覆盖的米数。
##
## 关键修复：rot90 必须把 albedo / normal / roughness / ao **四张一起转**。
## 以前只转 albedo，木梁和地板就变成"漫反射横纹 + 法线竖纹"打架 —— 这正是
## 木料看起来像贴了张塑料膜的元凶。另外 roughness 收进 (0,1] 合法区间、
## specular 抬回物理可信的 0.3 左右，Poly Haven 的微表面细节才回得来。
func _pbr(stem: String, uv: float, tint: Color, sat := 1.0, rot90 := false, specular := 0.34, rough := 0.92) -> StandardMaterial3D:
	return Kit3D.pbr_graded(TEX + stem, stem, uv, tint, sat, rot90, specular, rough)


## 砖石一律走空间风化着色器：世界坐标 FBM 破掉平铺感，贴地泛潮、苔痕、顶缘微磨。
## 只管砖石；木材/金属/织物还是走标准 PBR（分层否则会腻）。
func _shader(stem: String, uv: float, tint: Color, sat := 1.0, damp_h := 0.9, damp_str := 0.45, moss := 0.12, rough := 0.9) -> ShaderMaterial:
	return Kit3D.cellar_mat(TEX + stem, stem, uv, tint, sat, damp_h, damp_str, moss, rough)


## 只处理 albedo：去饱和 / 转 90°（让木纹沿梁的长边、地板沿走道）。
func _grade(tex: Texture2D, sat: float, rot90: bool) -> Texture2D:
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null:
		return tex
	img = img.duplicate()
	if rot90:
		img.rotate_90(ClockDirection.CLOCKWISE)
	if not is_equal_approx(sat, 1.0):
		img.adjust_bcs(1.0, 1.0, sat)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## 粗金属：高光小、锈面哑。粗糙度不再怼到 >1（那会抹掉贴图自带的锈斑对比）。
func _metal(stem: String, uv: float, tint: Color) -> StandardMaterial3D:
	var mat := _pbr(stem, uv, tint, 0.72, false, 0.40, 0.74)
	mat.metallic = 0.62
	mat.metallic_specular = 0.46
	return mat


func _build_materials() -> void:
	# 砖石：全部走风化着色器（damp_h 是"泛潮高度"，越高潮湿带越厚）。
	# 尺度：砖层 ~7cm → 一张 stacked_brick_wall 盖 1.8m。
	_mat["brick"] = _shader("stacked_brick_wall", 0.55, Color(0.88, 0.92, 0.98), 0.30, 1.05, 0.46, 0.16)
	# 石砖台：块高 ~22cm → 一张盖 2.2m。
	_mat["stone"] = _shader("stone_brick_wall_001", 0.45, Color(0.86, 0.90, 0.96), 0.40, 1.15, 0.40, 0.12)
	# 地面：水泥板缝沿走道（X），一张盖 3m。旧水泥吸光但不反光。
	_mat["floor"] = _shader("concrete_floor_worn_001", 0.33, Color(0.80, 0.84, 0.90), 0.48, 0.55, 0.52, 0.06, 0.82)
	_mat["moss"] = _shader("brick_moss_001", 0.50, Color(0.54, 0.62, 0.58), 0.38, 1.30, 0.62, 0.55)
	_mat["crack"] = _shader("cracked_concrete_wall", 0.45, Color(0.42, 0.45, 0.50), 0.44, 1.6, 0.35, 0.10)
	# 木：板宽 ~15cm，贴图自带 7 块板 → 一张约 1.05m；rot90 让木纹顺长边。
	_mat["plank"] = _pbr("wood_planks_dirt", 0.95, Color(0.78, 0.71, 0.62), 0.55, true, 0.30, 0.86)
	_mat["wood"] = _pbr("dark_wood", 0.90, Color(0.68, 0.63, 0.57), 0.60, true, 0.30, 0.86)
	_mat["cabinet"] = _pbr("wood_cabinet_worn_long", 0.80, Color(0.72, 0.67, 0.60), 0.58, true, 0.30, 0.86)
	_mat["darkbox"] = _pbr("dark_wood", 0.90, Color(0.50, 0.47, 0.44), 0.60, true, 0.28, 0.90)
	_mat["iron"] = _metal("rusty_metal_02", 0.60, Color(0.62, 0.64, 0.68))
	_mat["rust"] = _metal("rust_coarse_01", 0.70, Color(0.60, 0.55, 0.50))
	_mat["grate"] = _metal("metal_grate_rusty", 0.70, Color(0.58, 0.60, 0.63))
	_mat["plate"] = _metal("metal_plate", 0.55, Color(0.64, 0.67, 0.72))
	_mat["snow"] = _shader("snow_02", 0.35, Color(0.86, 0.92, 1.0), 0.85, 0.0, 0.0, 0.0, 0.96)
	_mat["snowfloor"] = _shader("snow_floor", 0.33, Color(0.84, 0.90, 1.0), 0.85, 0.0, 0.0, 0.0, 0.96)
	_mat["rock"] = _shader("rock_wall_08", 0.30, Color(0.82, 0.87, 0.94), 0.34, 0.4, 0.30, 0.10)
	# 后墙的"补过"的那几段：抹灰、红砖、瓷砖各一档，让 46 m 的墙读成几间而不是一整片。
	_mat["plaster"] = _shader("damaged_plaster", 0.32, Color(0.74, 0.78, 0.84), 0.34, 1.3, 0.30, 0.08)
	_mat["redbrick"] = _shader("castle_brick_02_red", 0.46, Color(0.76, 0.70, 0.66), 0.30, 1.0, 0.40, 0.12)
	_mat["tile"] = _shader("floor_tiles_08", 0.55, Color(0.46, 0.50, 0.56), 0.36, 1.0, 0.34, 0.06)
	# 东段换成卵石地面：46 米走道不能只有一种水泥地。
	_mat["cobble"] = _shader("cobblestone_floor_04", 0.26, Color(0.70, 0.74, 0.80), 0.36, 0.5, 0.44, 0.08)
	# 补丁铁皮、旧桌面、青木板、麻袋、干草。
	_mat["corrugate"] = _metal("corrugated_iron", 0.55, Color(0.48, 0.52, 0.57))
	_mat["table"] = _pbr("wood_table_worn", 0.90, Color(0.76, 0.70, 0.62), 0.55, true, 0.30, 0.88)
	_mat["greenwood"] = _pbr("green_rough_planks", 0.95, Color(0.62, 0.68, 0.62), 0.40, true, 0.28, 0.92)
	_mat["sack"] = _pbr("fabric_leather_02", 0.85, Color(0.86, 0.78, 0.62), 0.55, false, 0.26, 0.94)
	_mat["straw"] = _pbr("leaves_forest_ground", 0.90, Color(0.62, 0.58, 0.52), 0.28, false, 0.18, 0.98)
	_mat["wash"] = _shader("damaged_plaster", 0.28, Color(0.90, 0.88, 0.82), 0.22, 1.15, 0.38, 0.10)
	_mat["jar"] = _flat(Color(0.42, 0.28, 0.18))
	_mat["pickle"] = _flat(Color(0.28, 0.36, 0.22))
	_mat["compote"] = _flat(Color(0.50, 0.22, 0.16))
	_mat["onion"] = _flat(Color(0.58, 0.34, 0.16))
	_mat["garlic"] = _flat(Color(0.72, 0.66, 0.50))
	_mat["straw_pale"] = _straw_lit(Color(0.18, 0.16, 0.13))
	_mat["straw_dark"] = _straw_lit(Color(0.11, 0.10, 0.09))
	_mat["dirt"] = _shader("forest_ground_04", 0.36, Color(0.58, 0.54, 0.50), 0.42, 0.6, 0.46, 0.20)
	_mat["dirt2"] = _shader("forest_ground_05", 0.32, Color(0.46, 0.44, 0.42), 0.34, 0.8, 0.40, 0.16)
	_mat["straw_bit"] = _straw_lit(Color(0.14, 0.13, 0.11))
	_mat["void"] = Kit3D.silhouette_mat(Color(0.012, 0.014, 0.018))
	_mat["void"].disable_fog = true
	# 剖切面不吃灯。否则角色光会把镜头前的土层照成一块亮土墙。
	_mat["cut_dark"] = Kit3D.silhouette_mat(Color(0.015, 0.014, 0.016))
	_mat["cut_dark"].disable_fog = true
	_mat["cut_lip"] = Kit3D.silhouette_mat(Color(0.028, 0.025, 0.024))
	_mat["cut_lip"].disable_fog = true
	# 门口渗进来的水冻成的一层薄冰。
	_mat["ice"] = _shader("snow_floor", 0.42, Color(0.52, 0.62, 0.74), 0.30, 0.0, 0.0, 0.0, 0.24)
	# 台面前沿的磨亮石唇：横版里"哪块能站"必须一眼看出来。
	_mat["lip"] = _pbr("stone_brick_wall_001", 0.55, Color(1.02, 1.06, 1.12), 0.30, false, 0.42, 0.70)
	# 屋里那块旧地毯（雪原用不到，上廊这里要：一层布压住石地板的冷）
	_mat["carpet"] = _pbr("dirty_carpet", 0.80, Color(0.58, 0.52, 0.50), 0.34, false, 0.26, 0.96)
	# 上廊的"有人住过"：剥落墙纸 + 木护墙板 + 旧窗帘。和地下石窖彻底分开。
	_mat["wallpaper"] = _shader("decrepit_wallpaper", 0.45, Color(0.76, 0.74, 0.78), 0.32, 1.15, 0.22, 0.04)
	_mat["wainscot"] = _pbr("brown_planks_05", 0.95, Color(0.80, 0.73, 0.64), 0.48, true, 0.30, 0.90)
	_mat["curtain"] = _pbr("fabric_pattern_05", 0.80, Color(0.54, 0.52, 0.58), 0.32, false, 0.24, 0.96)

	# 前景柱廊：压暗去色，只当剪影
	_mat["fg_brick"] = _shader("stacked_brick_wall", 0.50, Color(0.40, 0.43, 0.48), 0.20, 1.4, 0.30, 0.05, 0.96)
	_mat["fg_peel"] = _pbr("wood_peeling_paint_weathered", 0.55, Color(0.34, 0.36, 0.40), 0.22, false, 0.22, 0.96)
	_mat["fg_iron"] = _metal("corrugated_iron", 0.50, Color(0.32, 0.34, 0.38))
	# 剖切面以下 / 结构里的土石，压暗，别抢戏。
	_mat["soil"] = _shader("rock_face", 0.34, Color(0.72, 0.78, 0.86), 0.30, 0.9, 0.24, 0.06)
	# 地表废墟：掉漆木屋、覆雪砖、灰抹外墙、塌瓦、铁皮、篱笆。
	_mat["peel"] = _pbr("wood_peeling_paint_weathered", 0.62, Color(0.70, 0.74, 0.80), 0.38, false, 0.28, 0.90)
	_mat["siding"] = _pbr("weathered_plank_siding", 0.70, Color(0.62, 0.66, 0.70), 0.40, true, 0.28, 0.90)
	_mat["roof"] = _capped("roof_09", 0.48, Color(0.62, 0.66, 0.72), 0.34, 1.0, 0.22)
	_mat["greyroof"] = _capped("grey_roof_tiles_02", 0.42, Color(0.58, 0.62, 0.68), 0.32, 0.85, 0.28)
	_mat["brickout"] = _capped("castle_brick_02_red", 0.44, Color(0.70, 0.66, 0.64), 0.30, 0.70, 0.42)
	_mat["beige"] = _capped("beige_wall_001", 0.36, Color(0.68, 0.72, 0.76), 0.32, 0.55, 0.50)
	_mat["sheet"] = _metal("rusty_metal_sheet", 0.55, Color(0.52, 0.54, 0.58))
	_mat["fence"] = _pbr("factory_wall", 0.70, Color(0.50, 0.54, 0.58), 0.36, false, 0.34, 0.88)
	_mat["bark"] = _pbr("bark_brown_02", 0.55, Color(0.62, 0.64, 0.66), 0.32, false, 0.26, 0.94)
	_mat["cloth"] = _pbr("fabric_pattern_05", 0.80, Color(0.50, 0.52, 0.56), 0.30, false, 0.22, 0.96)
	_mat["paper"] = _flat(Color(0.72, 0.70, 0.64))
	_mat["paper2"] = _flat(Color(0.58, 0.56, 0.50))
	_mat["paper3"] = _flat(Color(0.64, 0.58, 0.46))
	_mat["wire"] = _flat(Color(0.11, 0.12, 0.13))
	_mat["weed"] = _flat(Color(0.16, 0.18, 0.16))
	_mat["fg_wire"] = _flat(Color(0.045, 0.05, 0.055))
	_mat["fg_weed"] = _flat(Color(0.035, 0.04, 0.038))


func _dither_mat(wall_x0: float, wall_x1: float, wall_y0: float, wall_y1: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = DITHER_SH
	var tex := load(TEX + "stacked_brick_wall/stacked_brick_wall_diff_1k.jpg") as Texture2D
	if tex:
		mat.set_shader_parameter("tex_albedo", tex)
	mat.set_shader_parameter("tint", Color(0.76, 0.80, 0.86, 1.0))
	mat.set_shader_parameter("uv_scale", 0.50)
	mat.set_shader_parameter("wall_x", Vector2(wall_x0, wall_x1))
	mat.set_shader_parameter("wall_y", Vector2(wall_y0, wall_y1))
	mat.set_shader_parameter("fade", 1.0)
	_dither_mats.append(mat)
	return mat


func _dither_blk(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, node_name: StringName, solid := false) -> Node3D:
	var xa := minf(x0, x1)
	var xb := maxf(x0, x1)
	var ya := minf(y0, y1)
	var yb := maxf(y0, y1)
	var za := minf(z0, z1)
	var zb := maxf(z0, z1)
	var size := Vector3(maxf(xb - xa, 0.01), maxf(yb - ya, 0.01), maxf(zb - za, 0.01))
	var at := Vector3((xa + xb) * 0.5, (ya + yb) * 0.5, (za + zb) * 0.5)
	var mat := _dither_mat(xa, xb, ya, yb)
	if solid:
		var body := Kit3D.slab(self, at, size, mat, node_name)
		return body
	var mi := MeshInstance3D.new()
	mi.name = String(node_name)
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = at
	add_child(mi)
	return mi


func _straw_lit(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.metallic_specular = 0.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _flat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.88
	mat.metallic = 0.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mat.metallic_specular = 0.12
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _capped(stem: String, uv: float, tint: Color, sat := 0.40, cover := 0.85, threshold := 0.38) -> ShaderMaterial:
	return Kit3D.snow_capped_mat(
		TEX + stem, stem, uv, tint,
		TEX + "snow_floor", "snow_floor", Color(0.92, 0.98, 1.06),
		cover, threshold, sat)


func _load_pines() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for n in [
		"pine_tree_01_0.png", "pine_tree_01_1.png", "pine_tree_01_2.png",
		"fir_tree_01_0.png", "fir_tree_01_1.png", "fir_tree_01_2.png",
	]:
		var t := load(CUT + n) as Texture2D
		if t:
			out.append(_grade(t, 0.34, false))
	return out


func _load_saplings() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for n in ["pine_sapling_medium_0.png", "fir_sapling_medium_0.png"]:
		var t := load(CUT + n) as Texture2D
		if t:
			out.append(_grade(t, 0.34, false))
	return out


# ---------------------------------------------------------------- 几何工具

## 盒体。bevel > 0 时改用倒角网格：每条棱切出 2~4cm 斜边，
## 石头/木料才会吃到那条细高光边 —— 直角盒体永远是"积木"。
func _blk(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, key: String, node_name: StringName, solid := true, bevel := 0.0) -> Node3D:
	var xa := minf(x0, x1)
	var xb := maxf(x0, x1)
	var ya := minf(y0, y1)
	var yb := maxf(y0, y1)
	var za := minf(z0, z1)
	var zb := maxf(z0, z1)
	var size := Vector3(maxf(xb - xa, 0.01), maxf(yb - ya, 0.01), maxf(zb - za, 0.01))
	var at := Vector3((xa + xb) * 0.5, (ya + yb) * 0.5, (za + zb) * 0.5)
	if solid:
		return Kit3D.slab(self, at, size, _mat[key], node_name, bevel)
	var mi := MeshInstance3D.new()
	mi.name = String(node_name)
	if bevel > 0.002:
		mi.mesh = Kit3D.bevel_box_mesh(size, bevel)
	else:
		var box := BoxMesh.new()
		box.size = size
		mi.mesh = box
	mi.material_override = _mat[key]
	mi.position = at
	add_child(mi)
	return mi


## 有机岩石（取代旋转方块）：seed 决定形状，rough 决定棱角。
func _rock(at: Vector3, size: Vector3, key: String, node_name: StringName, seed_val: int, rough := 0.34, flat_top := false, solid := true) -> Node3D:
	var mesh := Kit3D.rock_mesh(seed_val, size, rough, flat_top)
	if solid:
		var body := StaticBody3D.new()
		body.name = String(node_name)
		body.position = at
		var shown := MeshInstance3D.new()
		shown.mesh = mesh
		shown.material_override = _mat[key]
		body.add_child(shown)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(size.x * 0.82, size.y * 0.86, size.z * 0.82)
		cs.shape = shape
		cs.position.y = size.y * 0.04
		body.add_child(cs)
		add_child(body)
		return body
	return Kit3D.put_mesh(self, mesh, at, _mat[key], node_name)


## 斜板：从 (x0,y0) 到 (x1,y1) 的可行走面，厚度 thick，深度 z0～z1。
## show_steps=true 时可见网格换成真石阶（碰撞仍是这块平顺斜板 —— 好走又不像"斜坡积木"）。
func _ramp(x0: float, y0: float, x1: float, y1: float, thick: float, z0: float, z1: float, key: String, node_name: StringName, solid := true, show_steps := false) -> Node3D:
	var a := Vector2(x0, y0)
	var b := Vector2(x1, y1)
	var d := b - a
	var dir := d.normalized()
	var down := Vector2(dir.y, -dir.x)
	# 折返那段 x 往回走，顺时针法线会翻到坡面上面，把人顶住。法线一律朝下。
	if down.y > 0.0:
		down = -down
	var mid := (a + b) * 0.5 + down * thick * 0.5
	var at := Vector3(mid.x, mid.y, (z0 + z1) * 0.5)
	var size := Vector3(d.length(), thick, absf(z1 - z0))
	var angle := atan2(d.y, d.x)
	if solid:
		var body := Kit3D.slab(self, at, size, _mat[key], node_name)
		body.rotation.z = angle
		if show_steps:
			# 碰撞体保留这块平顺斜板；可见网格换成真石阶，直接挂在世界坐标里。
			for c in body.get_children():
				if c is MeshInstance3D:
					(c as MeshInstance3D).visible = false
			var steps := int(maxf(absf(x1 - x0) / 0.30, 4.0))
			var sm := MeshInstance3D.new()
			sm.name = StringName(String(node_name) + "Steps")
			sm.mesh = Kit3D.steps_mesh(x0, y0, x1, y1, absf(z1 - z0), steps)
			sm.material_override = _mat[key]
			sm.position = Vector3(0.0, 0.0, (z0 + z1) * 0.5)
			add_child(sm)
		return body
	var mi := MeshInstance3D.new()
	mi.name = String(node_name)
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = _mat[key]
	mi.position = at
	mi.rotation.z = angle
	add_child(mi)
	return mi


## 斜板下面的填充体：阶梯状砌体，顶端取该级斜面的低边，
## 这样填充永远埋进斜板里、不会在坡底顶出一道挡住人的台阶。
func _ramp_fill(x0: float, y0: float, x1: float, y1: float, bottom: float, z0: float, z1: float, steps: int, key: String, prefix: String) -> void:
	for i in steps:
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var top := minf(lerpf(y0, y1, t0), lerpf(y0, y1, t1))
		_blk(lerpf(x0, x1, t0), lerpf(x0, x1, t1), bottom, top, z0, z1, key, StringName("%s%d" % [prefix, i]))


## 后墙前的石柱 / 砖垛（永远贴在后侧，不挡 Z≈0.55 的走带）。
func _pier(xc: float, y0: float, y1: float, key: String, node_name: StringName, wide := 0.6, deep := 1.9) -> void:
	_blk(xc - wide * 0.5, xc + wide * 0.5, y0, y1, Z_IN + 0.05, Z_IN + 0.05 + deep, key, node_name)


## 单向木跳板：可以从下面跳穿上去，落下来才站得住（2D OneWayPlatform 的 3D 版）。
func _one_way(x0: float, x1: float, ytop: float, z0: float, z1: float, key: String, node_name: StringName, thick := 0.18) -> StaticBody3D:
	var size := Vector3(absf(x1 - x0), thick, absf(z1 - z0))
	var body := ClimbPlank.new()
	body.name = String(node_name)
	body.position = Vector3((x0 + x1) * 0.5, ytop - thick * 0.5, (z0 + z1) * 0.5)
	body.top_offset = thick * 0.5
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = _mat[key]
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	return body


func _emit(at: Vector3, size: Vector3, color: Color, energy: float, node_name: StringName) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	var mi := MeshInstance3D.new()
	mi.name = String(node_name)
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _cyl(key: String, at: Vector3, radius: float, height: float, node_name: StringName, axis_y := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = String(node_name)
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 12
	mi.mesh = cyl
	mi.material_override = _mat[key]
	mi.position = at
	if not axis_y:
		mi.rotation_degrees = Vector3(0, 0, 90)
	add_child(mi)
	return mi


func _lathe(profile: PackedVector2Array, at: Vector3, key: String, node_name: StringName, segments := 12, wobble_seed := 0, wobble := 0.0) -> MeshInstance3D:
	return Kit3D.put_mesh(self, Kit3D.lathe_mesh(profile, segments, wobble_seed, wobble), at, _mat[key], node_name, false)


func _limb(points: PackedVector3Array, radii: PackedFloat32Array, key: String, node_name: StringName, segs := 6, wobble := 0.0) -> MeshInstance3D:
	return Kit3D.put_mesh(
		self, Kit3D.tapered_limb_mesh(points, radii, segs, abs(node_name.hash()), wobble),
		Vector3.ZERO, _mat[key], node_name, false)


func _cable(a: Vector3, b: Vector3, radius: float, sag: float, key: String, node_name: StringName) -> void:
	var mid := (a + b) * 0.5
	mid.y -= sag
	mid.z += (b.z - a.z) * 0.02
	_limb(
		PackedVector3Array([a, mid, b]),
		PackedFloat32Array([radius, radius * 0.92, radius]),
		key, node_name, 6, 0.0)


# ---------------------------------------------------------------- 环境 / 光

func _environment() -> void:
	var world := Kit3D.environment(self, HDRI, Color(0.28, 0.34, 0.42), 0.5, Color(0.11, 0.14, 0.18), 0.004)
	var env := world.environment
	# 暗部接近黑。墙和地靠灯池分开，不靠一层青灰环境光铺开。
	# 不用天空平均色当环境光（night golf 的草地会把它染绿）。
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.09, 0.10, 0.12)
	env.ambient_light_energy = 0.42
	env.ambient_light_sky_contribution = 0.0
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.009, 0.012)
	env.background_energy_multiplier = 1.0
	if env.sky and env.sky.sky_material is PanoramaSkyMaterial:
		(env.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = 0.05
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.02
	# 白点抬高，人物光的亮部慢慢滚掉，不再截成一块死白。
	env.tonemap_white = 1.65
	# 雾只负责把远处吃进黑，不把近处刷成灰板。
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.012, 0.014, 0.018)
	env.fog_light_energy = 0.18
	env.fog_density = 0.9
	# 镜头在 z≈17–21。雾如果从 11m 就开始，整间厅都在雾里，墙会被吃掉。
	env.fog_depth_begin = 32.0
	env.fog_depth_end = 62.0
	env.fog_depth_curve = 1.25
	env.fog_sky_affect = 1.0
	env.fog_aerial_perspective = 0.0
	env.fog_sun_scatter = 0.0
	# 体积雾只在光束里显形。环境注入一高，整间又变成灰雾。
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.016
	env.volumetric_fog_albedo = Color(0.62, 0.66, 0.72)
	env.volumetric_fog_emission = Color(0.0, 0.0, 0.0)
	env.volumetric_fog_emission_energy = 0.0
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_ambient_inject = 0.02
	env.volumetric_fog_gi_inject = 0.0
	env.volumetric_fog_detail_spread = 1.4
	env.volumetric_fog_sky_affect = 0.0
	env.ssao_enabled = true
	env.ssao_intensity = 0.55
	env.ssao_radius = 1.35
	env.ssao_power = 1.15
	env.ssil_enabled = true
	env.ssil_radius = 1.4
	env.ssil_intensity = 0.22
	env.glow_enabled = true
	env.glow_intensity = 0.22
	env.glow_bloom = 0.72
	env.glow_hdr_threshold = 1.02
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.58
	env.adjustment_brightness = 0.96
	env.adjustment_contrast = 1.04
	env.adjustment_color_correction = _tonal_curve()


## 256×1 调色曲线。暗部压黑，亮部略收暖，灯池边缘才切得开。
func _tonal_curve() -> ImageTexture:
	var img := Image.create(256, 1, false, Image.FORMAT_RGBA8)
	for i in 256:
		var x := float(i) / 255.0
		var y := pow(x, 1.12)
		var high := pow(y, 2.2)
		var r := clampf(y * (1.0 - 0.06 * high), 0.0, 1.0)
		var g := clampf(y * (1.0 - 0.02 * high), 0.0, 1.0)
		var b := clampf(y * (1.0 + 0.04 * (1.0 - y)), 0.0, 1.0)
		img.set_pixel(i, 0, Color(r, g, b, 1.0))
	return ImageTexture.create_from_image(img)


func _lights() -> void:
	# 月光只留给洞外的雪。厅内不靠它铺亮。
	var sky := Kit3D.moon(self, 0.16, Color(0.55, 0.64, 0.80), Vector3(-28, 170, 0))
	sky.light_volumetric_fog_energy = 0.04
	sky.directional_shadow_max_distance = 36.0
	# 通风井一束冷光，照井口那一块，不照满整厅。
	var vent := SpotLight3D.new()
	vent.name = "VentSpill"
	vent.position = Vector3(VENT_X, CEIL + 0.55, -0.20)
	add_child(vent)
	vent.look_at(Vector3(VENT_X, FLOOR + 0.15, 0.15), Vector3.UP)
	vent.light_color = Color(0.68, 0.80, 1.0)
	vent.light_energy = 8.0
	vent.spot_range = 6.2
	vent.spot_angle = 18.0
	vent.spot_attenuation = 1.45
	vent.shadow_enabled = true
	vent.shadow_blur = 0.85
	vent.light_volumetric_fog_energy = 4.2
	vent.light_specular = 0.2
	# 油灯是厅里唯一的暖点，范围小，边缘自己灭掉。
	var oil := _omni(Vector3(11.6, FLOOR + 1.35, -1.55), Color(1.0, 0.62, 0.36), 1.7, 5.2, true, &"LampOil")
	oil.omni_attenuation = 2.35
	oil.shadow_blur = 2.0
	oil.light_size = 1.6
	oil.light_specular = 0.08
	oil.light_volumetric_fog_energy = 0.45
	var shelf := _omni(Vector3(13.9, FLOOR + 1.15, -1.45), Color(1.0, 0.68, 0.42), 0.55, 3.2, false, &"LampShelf")
	shelf.omni_attenuation = 2.2
	# 楼道要能看见和厅是接上的，不能黑成另一间。
	var door_lamp := _omni(Vector3(DOOR_X + 1.35, FLOOR + 1.25, 0.05), Color(0.74, 0.82, 0.94), 3.2, 6.5, false, &"DoorHallLamp")
	door_lamp.omni_attenuation = 1.25
	var stair_lamp := _omni(Vector3(20.6, FLOOR + 1.55, -0.25), Color(0.72, 0.80, 0.92), 2.8, 8.0, true, &"StairLamp")
	stair_lamp.omni_attenuation = 1.3
	stair_lamp.light_volumetric_fog_energy = 0.6
	var plat_lamp := _omni(Vector3(PLAT_X0 + 0.8, LAND_Y + 1.15, -0.2), Color(0.70, 0.78, 0.90), 1.6, 4.2, false, &"PlatLamp")
	plat_lamp.omni_attenuation = 1.5
	# 雪光从传房木门灌进来。
	var exit := SpotLight3D.new()
	exit.name = "ExitSpill"
	exit.position = Vector3(DOOR2_X + 1.35, SURF + 1.55, 0.15)
	add_child(exit)
	exit.look_at(Vector3(DOOR2_X - 0.4, SURF + 1.05, 0.15), Vector3.UP)
	exit.light_color = Color(0.70, 0.80, 0.98)
	exit.light_energy = 5.5
	exit.spot_range = 6.5
	exit.spot_angle = 18.0
	exit.spot_attenuation = 1.4
	exit.shadow_enabled = true
	exit.shadow_blur = 0.8
	exit.light_volumetric_fog_energy = 2.2
	exit.light_specular = 0.15
	var moon_fill := _omni(Vector3(MOUTH_X1 + 2.8, SURF + 2.6, -2.2), Color(0.66, 0.76, 0.94), 0.85, 14.0, false, &"ExitMoonFill")
	moon_fill.omni_attenuation = 1.35
	_atmosphere()


## 人自己带一团冷色柔光。立绘不吃灯，这团光照的是脚下和近墙。
## 近处一盏衰减很快的小灯，外面再罩一盏更淡、没有硬边的漫射，避免光池一刀切掉。
func _player_glow() -> void:
	var glow := OmniLight3D.new()
	glow.name = "PlayerGlow"
	glow.position = Vector3(0.0, 0.62, 0.16)
	glow.light_color = Color(0.78, 0.84, 0.94)
	glow.light_energy = 0.72
	glow.omni_range = 4.2
	glow.omni_attenuation = 2.8
	glow.shadow_enabled = true
	glow.shadow_blur = 2.0
	glow.light_size = 3.2
	glow.light_specular = 0.0
	glow.light_volumetric_fog_energy = 0.04
	_player.add_child(glow)
	var wrap := OmniLight3D.new()
	wrap.name = "PlayerWrap"
	wrap.position = Vector3(0.0, 0.45, 0.28)
	wrap.light_color = Color(0.70, 0.78, 0.90)
	wrap.light_energy = 0.55
	wrap.omni_range = 8.0
	wrap.omni_attenuation = 2.2
	wrap.shadow_enabled = false
	wrap.light_specular = 0.0
	wrap.light_volumetric_fog_energy = 0.04
	_player.add_child(wrap)
	var sprite := _player.get_node_or_null(^"Sprite") as Sprite3D
	if sprite:
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.modulate = Color(1.08, 1.09, 1.12)


## 画面四边吃进黑。光池留在中下，头顶和脚前的土层不再被照亮。
func _vignette() -> void:
	var layer := CanvasLayer.new()
	layer.name = "CellarVignette"
	layer.layer = 8
	var rect := ColorRect.new()
	rect.name = "Vignette"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(1, 1, 1, 1)
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nrender_mode blend_mix, unshaded;\nvoid fragment() {\n\tvec2 p = UV - vec2(0.50, 0.54);\n\tfloat d = length(p * vec2(1.05, 1.18));\n\tfloat vig = smoothstep(0.38, 0.98, d);\n\tfloat alpha = clamp(vig * 0.72, 0.0, 0.72);\n\tCOLOR = vec4(0.004, 0.005, 0.007, alpha);\n}\n"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	layer.add_child(rect)
	add_child(layer)


func _atmosphere() -> void:
	Kit3D.dust_particles(self, Vector3(VENT_X, FLOOR + 1.35, -0.45), Vector3(0.55, 1.15, 0.5), 36, Color(0.80, 0.88, 1.0, 0.30))
	Kit3D.dust_particles(self, Vector3(14.5, FLOOR + 1.15, -0.9), Vector3(5.5, 0.85, 0.45), 16, Color(0.60, 0.66, 0.76, 0.18))
	Kit3D.snow_particles(self, Vector3(MOUTH_X1 + 3.2, SURF + 2.4, -2.0), Vector3(8.0, 2.4, 4.0), 90)
	Kit3D.snow_particles(self, Vector3(12.0, SURF + 3.5, -6.0), Vector3(14.0, 2.0, 5.0), 60)
	Kit3D.snow_particles(self, Vector3(MOUTH_X1 + 2.4, SURF + 1.8, 1.2), Vector3(10.0, 1.6, 2.2), 40)


func _omni(at: Vector3, color: Color, energy: float, dist: float, shadow: bool, node_name: StringName) -> OmniLight3D:
	var light := Kit3D.omni(self, at, color, energy, dist)
	light.name = String(node_name)
	light.shadow_enabled = shadow
	if shadow:
		light.shadow_blur = 0.85
		light.light_volumetric_fog_energy = 1.0
		light.light_specular = 0.55
	else:
		light.light_volumetric_fog_energy = 0.35
		light.light_specular = 0.35
	return light


# ---------------------------------------------------------------- 地下土体 / 外壳

func _earth() -> void:
	# 地板下面整块岩土。
	_blk(-6.0, HALL_X1 + 10.0, EARTH - 5.0, FLOOR - 0.5, Z_OUT - 14.0, Z_FRONT + 0.55, "soil", &"EarthBelow", true, 0.0)
	# 厅顶以上全是土。楼梯井从门洞开始，和厅接死，不留缝。
	_blk(-6.0, VENT_X - 0.38, CEIL + 0.42, SURF - 0.08, Z_OUT - 14.0, Z_IN, "soil", &"HillOverL")
	_blk(VENT_X + 0.38, DOOR_X + 0.02, CEIL + 0.42, SURF - 0.08, Z_OUT - 14.0, Z_IN, "soil", &"HillOverM")
	_blk(VENT_X - 0.38, VENT_X + 0.38, CEIL + 0.42, SURF - 0.08, Z_OUT - 14.0, -1.55, "soil", &"HillVentBack")
	_blk(-6.0, VENT_X - 0.38, SURF - 0.08, SURF + 0.12, Z_OUT - 14.0, Z_IN + 0.25, "snowfloor", &"SnowOverL", false)
	_blk(VENT_X + 0.38, DOOR_X + 0.02, SURF - 0.08, SURF + 0.12, Z_OUT - 14.0, Z_IN + 0.25, "snowfloor", &"SnowOverM", false)
	_blk(VENT_X - 0.38, VENT_X + 0.38, SURF - 0.08, SURF + 0.12, Z_OUT - 14.0, -1.55, "snowfloor", &"SnowOverVent", false)
	_blk(MOUTH_X1 + 0.04, HALL_X1 + 10.0, CEIL + 0.02, SURF - 0.08, Z_OUT - 14.0, Z_IN, "soil", &"HillBehindExit")
	_blk(MOUTH_X1 + 0.04, HALL_X1 + 10.0, SURF - 0.08, SURF + 0.12, Z_OUT - 14.0, Z_IN, "snowfloor", &"SnowBehindExit", false)
	_blk(DOOR_X - 0.05, MOUTH_X1 + 0.1, CEIL + 0.02, SURF - 0.08, Z_OUT - 14.0, Z_IN, "soil", &"HillStairBack")
	_blk(DOOR_X - 0.05, MOUTH_X0, LAND_Y + HEAD, SURF - 0.08, Z_OUT - 14.0, Z_IN, "soil", &"HillOverLanding")
	_blk(DOOR_X - 0.05, MOUTH_X0, SURF - 0.08, SURF + 0.12, Z_OUT - 14.0, Z_IN, "snowfloor", &"SnowOverLanding", false)
	# 剖切面不露土色。镜头现在能看到地板以下，这里必须是黑，不能被角色光照亮。
	_unlit(_blk(-8.0, HALL_X1 + 6.0, FLOOR - 0.42, FLOOR, Z_FRONT + 0.02, Z_FRONT + 0.55, "cut_lip", &"EarthCutTop", false))
	_unlit(_blk(-8.0, HALL_X1 + 6.0, EARTH + 1.6, FLOOR - 0.40, Z_FRONT + 0.02, Z_FRONT + 0.70, "cut_dark", &"EarthCutMid", false))
	_unlit(_blk(-8.0, HALL_X1 + 6.0, EARTH - 6.0, EARTH + 1.62, Z_FRONT + 0.02, Z_FRONT + 0.78, "cut_dark", &"EarthCutLow", false))
	# 左墙外的土体，地窖不是一座悬空的砖盒子。
	_blk(-6.0, HALL_X0 - 1.35, FLOOR, SURF - 0.08, Z_OUT - 14.0, Z_FRONT + 0.55, "soil", &"EarthLeft")
	_blk(-6.0, HALL_X0 - 1.35, SURF - 0.08, SURF + 0.12, Z_OUT - 14.0, Z_IN + 0.2, "snowfloor", &"SnowLeft", false)
	_blackout()


func _blackout() -> void:
	# 切片外沿：土体再往下、往左全是黑幕，不露空。
	var span := HALL_X1 + 22.0
	var dark := MeshInstance3D.new()
	dark.name = "VoidBelow"
	var box := BoxMesh.new()
	box.size = Vector3(span, 9.0, 0.55)
	dark.mesh = box
	dark.material_override = _mat["void"]
	dark.position = Vector3(HALL_X1 * 0.4, EARTH - 5.4, 2.52)
	dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dark)
	var left := MeshInstance3D.new()
	left.name = "VoidLeft"
	var lbox := BoxMesh.new()
	lbox.size = Vector3(4.8, 18.0, 0.55)
	left.mesh = lbox
	left.material_override = _mat["void"]
	left.position = Vector3(-7.6, FLOOR + 1.0, 2.48)
	left.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(left)
	Kit3D.grad_quad(self, Vector3(16.0, EARTH + 0.2, 2.32), Vector2(span, 4.4), Color(0.008, 0.010, 0.012), 0.88, false)
	Kit3D.grad_quad(self, Vector3(-5.4, FLOOR + 0.4, 2.30), Vector2(5.5, 12.0), Color(0.008, 0.010, 0.012), 0.72, false)


func _shell() -> void:
	# 厅地一直铺过门洞，铺到楼道梯脚。两间是同一块地，不留缝。
	_blk(HALL_X0, FOOT_X + 0.28, FLOOR - 0.55, FLOOR, Z_IN, 0.78, "dirt", &"HallFloor", true, 0.02)
	_blk(HALL_X0 - 1.4, HALL_X0, FLOOR, CEIL + 0.4, Z_OUT, Z_FRONT + 0.2, "brick", &"LeftWall")
	_blk(HALL_X0 - 0.4, DOOR_X + 0.02, FLOOR, CEIL, Z_OUT, Z_IN, "brick", &"BackWall")
	_blk(HALL_X0, VENT_X - 0.32, CEIL, CEIL + 0.42, Z_IN, 0.78, "brick", &"HallCeilL")
	_blk(VENT_X + 0.32, DOOR_X + 0.02, CEIL, CEIL + 0.42, Z_IN, 0.78, "brick", &"HallCeilR")
	_blk(VENT_X - 0.38, VENT_X + 0.38, CEIL, CEIL + 0.10, Z_IN, -1.45, "brick", &"VentWellBack")
	_blk(VENT_X - 0.40, VENT_X + 0.40, CEIL + 0.08, SURF + 0.06, Z_IN, -1.48, "stone", &"VentShaft", false)
	# 厅顶以上是黑的土体，把镜头上沿吃掉。通风井留空，冷光还从那里下来。
	_unlit(_blk(HALL_X0 - 2.0, VENT_X - 0.48, CEIL + 0.08, SURF + 0.4, -0.85, 0.42, "cut_dark", &"CaveBrowL", false))
	_unlit(_blk(VENT_X + 0.48, DOOR_X + 0.15, CEIL + 0.08, SURF + 0.4, -0.85, 0.42, "cut_dark", &"CaveBrowR", false))
	for i in 5:
		var x := 1.7 + float(i) * 2.55
		if absf(x - VENT_X) < 0.55:
			continue
		_blk(x - 0.13, x + 0.13, CEIL - 0.14, CEIL, Z_IN, Z_FRONT + 0.04, "wood", StringName("CeilBeam%d" % i), true, 0.03)
	for x in [6.6, 11.8]:
		_blk(x - 0.11, x + 0.11, FLOOR, CEIL, Z_IN, Z_IN + 0.48, "wood", StringName("Post%d" % int(x * 10.0)))
	_doorway()


func _interior() -> void:
	# 干草铺满整厅泥地，不是醒来处一小块。
	_straw_bed(HALL_X0 + 0.04, DOOR_X - 0.06, Z_IN + 0.06, 0.64)
	_mottle_walls()
	_cellar_pipes()
	_cellar_vent()
	_cellar_props()


func _doorway() -> void:
	# 厅和楼道之间的隔墙。门洞开在走带上，门扇可击碎。
	var lintel := FLOOR + 2.08
	_blk(DOOR_X - 0.14, DOOR_X + 0.16, FLOOR, CEIL + 0.08, Z_OUT, Z_IN, "brick", &"DoorBack")
	_blk(DOOR_X - 0.14, DOOR_X + 0.16, lintel, CEIL + 0.08, Z_IN, Z_FRONT + 0.16, "brick", &"DoorLintel", true, 0.03)
	_blk(DOOR_X - 0.14, DOOR_X + 0.16, FLOOR, CEIL + 0.08, Z_IN, -0.18, "brick", &"DoorJambRear", true, 0.03)
	_dither_blk(DOOR_X - 0.14, DOOR_X + 0.16, FLOOR, CEIL + 0.08, 0.78, Z_FRONT + 0.18, &"DoorJambFront", true)
	_blk(DOOR_X - 0.16, DOOR_X + 0.18, FLOOR, FLOOR + 0.04, -0.18, 0.78, "stone", &"DoorSill", true, 0.02)
	_stair_door = _plank_door(DOOR_X, FLOOR, &"StairDoor")
	# 门楣上面接到楼道天花，洞口上沿不再是一条缝。
	_blk(DOOR_X - 0.16, DOOR_X + 0.18, CEIL + 0.02, -4.08, Z_IN, 0.82, "brick", &"DoorHead", true, 0.02)


func _plank_door(x: float, floor_y: float, node_name: StringName) -> StaticBody3D:
	var door := Breakable.new()
	door.name = node_name
	door.plank_mat = _mat["plank"]
	door.position = Vector3(x, floor_y + 1.04, DEPTH)
	var leaf := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.08, 2.04, 0.10)
	leaf.mesh = box
	leaf.material_override = _mat["plank"]
	door.add_child(leaf)
	var bar := MeshInstance3D.new()
	var b2 := BoxMesh.new()
	b2.size = Vector3(1.12, 0.09, 0.12)
	bar.mesh = b2
	bar.material_override = _mat["wood"]
	bar.position = Vector3(0.0, 0.10, 0.0)
	door.add_child(bar)
	var bar2 := MeshInstance3D.new()
	var b3 := BoxMesh.new()
	b3.size = Vector3(0.08, 2.00, 0.12)
	bar2.mesh = b3
	bar2.material_override = _mat["wood"]
	bar2.position = Vector3(-0.46, 0.0, 0.0)
	door.add_child(bar2)
	var hinge := MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = 0.03
	hc.bottom_radius = 0.03
	hc.height = 0.18
	hinge.mesh = hc
	hinge.material_override = _mat["iron"]
	hinge.position = Vector3(-0.48, 0.55, 0.0)
	door.add_child(hinge)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.12, 2.06, 0.22)
	cs.shape = shape
	door.add_child(cs)
	add_child(door)
	return door


func _flight1_y(x: float) -> float:
	# 梯脚在东、平台在西：x 越小越高。
	return lerpf(FLOOR, LAND_Y, clampf((FOOT_X - x) / (FOOT_X - PLAT_X1), 0.0, 1.0))


func _flight2_y(x: float) -> float:
	return lerpf(LAND_Y, SURF, clampf((x - PLAT_X1) / (TOP_X - PLAT_X1), 0.0, 1.0))


func _stairs() -> void:
	# 厅门东侧就是楼道，后墙、地、天花都从门洞接过去。
	# 先向西上到平台，在平台上转身，再向东上到小传房。
	_blk(DOOR_X - 0.06, DOOR2_X + 0.45, FLOOR, SURF + 2.72, Z_OUT, Z_IN, "brick", &"StairBack")
	_blk(DOOR_X - 0.02, PLAT_X0, -4.48, -4.10, Z_IN, 0.82, "brick", &"EntryCeil", true, 0.02)
	_ramp(FOOT_X, FLOOR, PLAT_X1, LAND_Y, 0.28, Z_IN, 0.78, "stone", &"Flight1", true, true)
	_ramp_fill(FOOT_X, FLOOR, PLAT_X1, LAND_Y, FLOOR, Z_IN, 0.78, 8, "stone", "Flight1Fill")
	_blk(PLAT_X0, PLAT_X1 + 0.02, LAND_Y - 0.42, LAND_Y, Z_IN, 0.82, "stone", &"Landing", true, 0.03)
	_blk(PLAT_X0, PLAT_X1, LAND_Y, LAND_Y + 0.045, Z_IN, 0.72, "lip", &"LandingLip", false)
	_blk(PLAT_X0, PLAT_X1, LAND_Y + HEAD, LAND_Y + HEAD + 0.22, Z_IN, 0.72, "brick", &"PlatCeil")
	# 拐角近侧墙。人站在平台上时整面虚化。
	_dither_blk(PLAT_X0 + 0.15, PLAT_X1 + 0.35, LAND_Y, LAND_Y + HEAD, 0.86, 1.16, &"LandFront", false)
	_ramp(PLAT_X0, LAND_Y + 0.86, PLAT_X1, LAND_Y + 0.86, 0.05, Z_IN + 0.08, Z_IN + 0.16, "wood", &"RailPlat", false)
	# 上段不要用整柱踏步：那会从平台一直浇到下段头上，两段叠成一条缝。
	_flight2 = _ramp(PLAT_X1, LAND_Y, TOP_X, SURF, 0.12, Z_IN, 0.78, "stone", &"Flight2", true, false)
	for c in _flight2.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
	_treads(PLAT_X1, LAND_Y, TOP_X + 0.45, SURF, Z_IN, 0.78, "UpStep")
	_ramp(PLAT_X1, LAND_Y + 0.86, TOP_X, SURF + 0.72, 0.05, Z_IN + 0.08, Z_IN + 0.16, "wood", &"Rail2", false)
	# 下段梯脚东侧封死，避免从梯脚走进土层。墙顶停在传房地板下面。
	_blk(FOOT_X + 0.42, FOOT_X + 0.74, FLOOR, -4.15, Z_IN, 0.82, "brick", &"FootWall", true, 0.03)
	var segs := 8
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var x0 := lerpf(PLAT_X1, TOP_X, t0)
		var x1 := lerpf(PLAT_X1, TOP_X, t1)
		var y_walk := minf(lerpf(LAND_Y, SURF, t0), lerpf(LAND_Y, SURF, t1))
		var y_c := y_walk + HEAD
		if y_c >= SURF + 1.6:
			continue
		var slab := "brick" if y_c < SURF else "plank"
		_blk(x0, x1, y_c, y_c + 0.2, Z_IN, 0.72, slab, StringName("StairCeil%d" % i))
	_vestibule()


func _treads(x0: float, y0: float, x1: float, y1: float, z0: float, z1: float, prefix: String) -> void:
	var run := absf(x1 - x0)
	var n := int(maxf(run / 0.28, 4.0))
	var riser := absf(y1 - y0) / float(n)
	for i in n:
		var t0 := float(i) / float(n)
		var t1 := float(i + 1) / float(n)
		var top := lerpf(y0, y1, t1) if y1 >= y0 else lerpf(y0, y1, t0)
		_blk(lerpf(x0, x1, t0), lerpf(x0, x1, t1), top - maxf(riser, 0.16), top, z0, z1, "stone", StringName("%s%d" % [prefix, i]), false)


func _vestibule() -> void:
	# 出口小传房。西侧接上段楼梯，东侧木门，再攻击一次打碎后出门。
	_blk(TOP_X - 0.18, MOUTH_X1 + 0.12, SURF - 0.46, SURF, Z_IN, 0.82, "wood", &"VestFloor", true, 0.02)
	_blk(TOP_X - 0.16, DOOR2_X + 0.08, SURF - 0.78, SURF - 0.44, Z_IN, 0.88, "stone", &"VestBase", true)
	_blk(TOP_X - 0.08, DOOR2_X + 0.32, SURF + 2.28, SURF + 2.62, Z_IN, 0.86, "plank", &"VestCeil", true, 0.02)
	_blk(TOP_X - 0.08, DOOR2_X + 0.32, SURF + 2.55, SURF + 2.68, Z_IN, 0.55, "snowfloor", &"VestSnow", false)
	# 西侧只留门框，楼梯从这里走进来。
	_blk(TOP_X - 0.16, TOP_X + 0.08, SURF + 2.08, SURF + 2.62, Z_IN, 0.90, "brick", &"VestWestLintel", true, 0.02)
	_blk(TOP_X - 0.16, TOP_X + 0.08, SURF, SURF + 2.62, Z_IN, -0.16, "brick", &"VestWestRear", true, 0.02)
	_dither_blk(TOP_X - 0.10, TOP_X + 0.12, SURF, SURF + 2.20, 0.84, 1.05, &"VestWestFront", false)
	# 东侧木门。
	_blk(DOOR2_X - 0.10, DOOR2_X + 0.16, SURF + 2.08, SURF + 2.62, Z_IN, 0.92, "brick", &"VestLintel", true, 0.02)
	_blk(DOOR2_X - 0.10, DOOR2_X + 0.16, SURF, SURF + 2.62, Z_IN, -0.16, "brick", &"VestJambRear", true, 0.02)
	_dither_blk(DOOR2_X - 0.08, DOOR2_X + 0.14, SURF, SURF + 2.15, 0.84, 1.08, &"VestJambFront", false)
	_blk(DOOR2_X - 0.12, DOOR2_X + 0.16, SURF, SURF + 0.04, -0.16, 0.82, "stone", &"VestSill", true, 0.02)
	_plank_door(DOOR2_X, SURF, &"VestDoor")
	var room_lamp := _omni(Vector3(TOP_X + 1.3, SURF + 1.55, -0.35), Color(0.80, 0.86, 0.96), 1.35, 4.2, false, &"VestLamp")
	var join_lamp := _omni(Vector3(TOP_X - 1.15, SURF - 0.35, 0.1), Color(0.76, 0.84, 0.96), 2.2, 5.5, false, &"VestJoinLamp")
	join_lamp.omni_attenuation = 1.4
	room_lamp.omni_attenuation = 1.45


func _surface() -> void:
	# 出口雪面：连着地窖顶上那层山，不是一块悬空板。
	_blk(MOUTH_X1 + 0.05, HALL_X1 + 10.0, EARTH - 2.0, SURF - 0.16, Z_OUT - 14.0, Z_FRONT + 0.45, "soil", &"SnowEarth")
	_blk(MOUTH_X1 + 0.05, HALL_X1 + 10.0, SURF - 0.16, SURF, Z_IN, Z_FRONT + 0.38, "snowfloor", &"SnowPack")
	# 后景雪原：从地窖顶一直铺到出口右侧，树种在这张皮上。
	_blk(-6.0, HALL_X1 + 12.0, SURF - 0.14, SURF + 0.06, -18.0, Z_IN - 0.05, "snow", &"BackSnow", false)
	# 开口两侧的雪埂，把"从地里爬出来"读清楚。
	Kit3D.put_mesh(self, Kit3D.mound_mesh(1.35, 0.42, 7101), Vector3(MOUTH_X1 + 1.1, SURF, -1.55), _mat["snow"], &"ExitMoundL", false)
	Kit3D.put_mesh(self, Kit3D.mound_mesh(1.70, 0.55, 7107), Vector3(MOUTH_X1 + 3.4, SURF, -2.20), _mat["snow"], &"ExitMoundM", false)
	Kit3D.put_mesh(self, Kit3D.mound_mesh(1.15, 0.34, 7113), Vector3(MOUTH_X1 + 5.8, SURF, -1.35), _mat["snow"], &"ExitMoundR", false)
	_rock(Vector3(MOUTH_X1 + 2.4, SURF - 0.08, -1.85), Vector3(0.85, 0.46, 0.70), "rock", &"ExitRockA", 7201, 0.40, true, false)
	_rock(Vector3(MOUTH_X1 + 6.6, SURF - 0.06, -2.40), Vector3(1.10, 0.52, 0.82), "rock", &"ExitRockB", 7208, 0.38, true, false)


## 地窖顶上的塌方：碎砖、断梁、铁皮、雪堆。没有整面立墙。
func _ruins() -> void:
	_rubble_pile(Vector3(3.6, SURF, -3.35), 1.35, 8101, 8)
	_rubble_pile(Vector3(7.2, SURF, -3.80), 1.70, 8111, 10)
	_rubble_pile(Vector3(11.4, SURF, -3.20), 1.45, 8123, 9)
	_rubble_pile(Vector3(15.8, SURF, -3.55), 1.85, 8133, 11)
	_rubble_pile(Vector3(19.6, SURF, -3.10), 1.40, 8143, 8)
	_rubble_pile(Vector3(23.4, SURF, -3.40), 1.55, 8153, 9)
	# 洞口周围一圈塌方，把小出口埋进废墟里。
	_rubble_pile(Vector3(MOUTH_X0 - 0.8, SURF, -2.55), 1.15, 8163, 7)
	_rubble_pile(Vector3(MOUTH_X1 + 1.3, SURF, -2.20), 1.25, 8171, 8)
	# 几根压在堆上的梁和铁皮，斜躺，不是立着的墙。
	_tumble(6.1, 9.4, SURF + 0.18, SURF + 0.38, -4.15, -3.85, "wood", &"FallenBeamA", Vector3(6, -12, -28))
	_tumble(12.8, 16.6, SURF + 0.22, SURF + 0.40, -3.55, -3.20, "plank", &"FallenBeamB", Vector3(-8, 18, 22))
	_tumble(17.4, 21.2, SURF + 0.35, SURF + 0.48, -4.40, -2.90, "corrugate", &"FallenSheetA", Vector3(18, -6, -34))
	_tumble(MOUTH_X0 - 1.6, MOUTH_X0 + 0.4, SURF + 0.12, SURF + 0.24, -2.85, -2.15, "corrugate", &"FallenSheetB", Vector3(10, 4, 26))
	# 倒塌后只剩齐腰的一段残垣，顶面参差。
	_blk(8.4, 10.1, SURF, SURF + 0.72, -4.05, -3.55, "brickout", &"StubA", false, 0.04)
	_blk(10.1, 11.0, SURF, SURF + 0.38, -4.05, -3.55, "brickout", &"StubB", false, 0.04)
	_blk(20.2, 21.6, SURF, SURF + 0.55, -3.70, -3.15, "brickout", &"StubC", false, 0.04)
	# 洞口外两根断篱，别排成一列栅栏。
	_blk(MOUTH_X1 + 1.55, MOUTH_X1 + 1.64, SURF, SURF + 0.95, -2.50, -2.40, "fence", &"PostA", false)
	_blk(MOUTH_X1 + 2.85, MOUTH_X1 + 2.96, SURF, SURF + 0.42, -2.48, -2.38, "fence", &"PostB", false)
	var rail := _blk(MOUTH_X1 + 1.55, MOUTH_X1 + 2.90, SURF + 0.48, SURF + 0.58, -2.52, -2.42, "greenwood", &"FenceRail", false)
	rail.rotation_degrees = Vector3(0, 0, -12)


func _rubble_pile(origin: Vector3, radius: float, seed_val: int, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	Kit3D.put_mesh(
		self, Kit3D.mound_mesh(radius * 0.92, maxf(radius * 0.22, 0.18), seed_val),
		origin, _mat["snow"], StringName("PileSnow%d" % seed_val), false)
	_rock(
		origin + Vector3(rng.randf_range(-0.2, 0.2), 0.04, rng.randf_range(-0.15, 0.1)),
		Vector3(radius * 0.55, radius * 0.28, radius * 0.42),
		"rock", StringName("PileRock%d" % seed_val), seed_val, 0.46, false, false)
	var keys: Array[String] = ["brickout", "stone", "crack", "wood", "corrugate"]
	for i in count:
		var ang := rng.randf() * TAU
		var d := rng.randf() * radius * 0.72
		var at := origin + Vector3(cos(ang) * d, rng.randf_range(0.02, 0.22), sin(ang) * d * 0.45)
		var sx := rng.randf_range(0.20, 0.52)
		var sy := rng.randf_range(0.10, 0.34)
		var sz := rng.randf_range(0.16, 0.40)
		_tumble(
			at.x - sx * 0.5, at.x + sx * 0.5, at.y, at.y + sy, at.z - sz * 0.5, at.z + sz * 0.5,
			keys[i % keys.size()], StringName("Pile%d_%d" % [seed_val, i]),
			Vector3(rng.randf_range(-28.0, 28.0), rng.randf_range(-50.0, 50.0), rng.randf_range(-32.0, 32.0)))


func _tumble(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, key: String, node_name: StringName, rot: Vector3) -> void:
	var n := _blk(x0, x1, y0, y1, z0, z1, key, node_name, false, 0.02)
	n.rotation_degrees = rot


func _mottle_walls() -> void:
	# 石灰抹灰剥落、潮渍、青苔、露出的红砖。贴后墙薄片，不挡走带。
	var z0 := Z_IN + 0.01
	var z1 := Z_IN + 0.05
	_blk(HALL_X0 + 0.05, DOOR_X - 0.08, FLOOR, FLOOR + 0.42, z0, z1 + 0.01, "moss", &"DampSkirt", false)
	_blk(0.2, 3.6, FLOOR + 0.35, CEIL - 0.08, z0, z1, "wash", &"WashA", false)
	_blk(3.2, 5.4, FLOOR + 0.55, FLOOR + 1.85, z0, z1, "plaster", &"PeelA", false)
	_blk(4.9, 7.1, FLOOR + 0.20, FLOOR + 1.15, z0, z1, "redbrick", &"BareBrickA", false)
	_blk(6.8, 9.6, FLOOR + 0.50, CEIL - 0.12, z0, z1, "wash", &"WashB", false)
	_blk(8.8, 10.4, FLOOR + 1.05, CEIL - 0.05, z0, z1, "crack", &"StainA", false)
	_blk(10.1, 13.2, FLOOR + 0.28, FLOOR + 1.70, z0, z1, "plaster", &"PeelB", false)
	_blk(12.6, 14.4, FLOOR + 0.15, FLOOR + 0.95, z0, z1, "redbrick", &"BareBrickB", false)
	_blk(13.4, 15.2, FLOOR + 0.40, CEIL - 0.10, z0, z1, "wash", &"WashC", false)
	_blk(13.8, 14.9, FLOOR + 0.85, CEIL - 0.04, z0, z1, "crack", &"StainB", false)
	_blk(1.1, 2.4, FLOOR + 1.35, CEIL - 0.06, z0, z1, "redbrick", &"BareBrickC", false)
	_blk(11.4, 12.3, FLOOR + 1.55, CEIL, z0, z1, "moss", &"CeilMoss", false)
	# 左墙同样斑驳。
	_blk(HALL_X0 + 0.02, HALL_X0 + 0.06, FLOOR + 0.2, CEIL - 0.1, Z_IN + 0.2, Z_FRONT - 0.15, "wash", &"LeftWash", false)
	_blk(HALL_X0 + 0.02, HALL_X0 + 0.06, FLOOR, FLOOR + 0.55, Z_IN + 0.2, 0.4, "moss", &"LeftMoss", false)


func _cellar_pipes() -> void:
	_cyl("iron", Vector3(8.1, CEIL - 0.22, -0.95), 0.055, 13.2, &"PipeMain", false)
	_cyl("rust", Vector3(2.15, CEIL - 0.70, -0.95), 0.048, 0.95, &"PipeDropA")
	_cyl("iron", Vector3(2.15, FLOOR + 0.20, -0.95), 0.055, 0.40, &"PipeBootA")
	_cyl("rust", Vector3(14.4, CEIL - 0.55, -0.92), 0.042, 0.70, &"PipeDropB")
	_cyl("iron", Vector3(12.6, CEIL - 0.22, -1.55), 0.046, 4.2, &"PipeBack", false)
	_cyl("rust", Vector3(6.55, (FLOOR + CEIL) * 0.5, Z_IN + 0.22), 0.032, 2.15, &"PipePost")


func _cellar_vent() -> void:
	# 天花小通风井 + 锈篦，不是能爬的活板。
	_blk(VENT_X - 0.38, VENT_X + 0.38, CEIL - 0.05, CEIL + 0.04, -1.42, 0.55, "wood", &"VentFrame", false)
	_blk(VENT_X - 0.32, VENT_X + 0.32, CEIL - 0.02, CEIL + 0.02, -1.28, 0.40, "grate", &"VentGrate", false)
	# 后墙高处一小扇铁栅气窗，像农村地窖透气口。
	_blk(VENT_X - 0.55, VENT_X + 0.55, CEIL - 0.62, CEIL - 0.08, Z_IN, Z_IN + 0.08, "grate", &"WallGrate", false)
	_blk(VENT_X - 0.62, VENT_X + 0.62, CEIL - 0.68, CEIL - 0.06, Z_IN - 0.04, Z_IN, "stone", &"WallGrateFrame", false)
	Kit3D.put_mesh(
		self, Kit3D.arch_segment_mesh(1.15, 0.42, 0.10, 0.07, 8),
		Vector3(VENT_X, CEIL - 0.62, Z_IN + 0.06), _mat["brick"], &"VentArch", false)


func _cellar_props() -> void:
	# 酒桶 / 酸菜桶。
	_barrel(Vector3(8.85, FLOOR, -1.18), 0.36, 0.72, &"BarrelA")
	_barrel(Vector3(9.65, FLOOR, -1.42), 0.32, 0.64, &"BarrelB")
	_barrel(Vector3(1.55, FLOOR, -1.25), 0.34, 0.70, &"BarrelC")
	# 土豆麻袋。
	_sack(Vector3(2.45, FLOOR, -1.05), 0.38, &"SackA")
	_sack(Vector3(3.05, FLOOR, -1.35), 0.34, &"SackB")
	_sack(Vector3(2.75, FLOOR, -0.88), 0.30, &"SackC")
	_sack(Vector3(5.85, FLOOR, -1.22), 0.36, &"SackD")
	_sack(Vector3(6.45, FLOOR, -1.48), 0.32, &"SackE")
	# 木箱、菜仓。
	_blk(9.70, 11.10, FLOOR, FLOOR + 0.52, Z_IN + 0.38, -0.88, "cabinet", &"CrateA", true, 0.03)
	_blk(9.85, 10.95, FLOOR + 0.52, FLOOR + 0.92, Z_IN + 0.48, -1.08, "darkbox", &"CrateB", true, 0.03)
	_blk(6.05, 7.55, FLOOR, FLOOR + 0.42, Z_IN + 0.30, -0.92, "greenwood", &"BinA", true, 0.03)
	_blk(6.18, 7.42, FLOOR + 0.42, FLOOR + 0.58, Z_IN + 0.38, -1.05, "straw", &"BinFill", false)
	# 后墙搁板 + 腌菜罐。
	_blk(11.15, 14.15, FLOOR + 0.72, FLOOR + 0.80, Z_IN + 0.08, -1.05, "plank", &"ShelfLow", false)
	_blk(11.15, 14.15, FLOOR + 1.38, FLOOR + 1.46, Z_IN + 0.08, -1.05, "plank", &"ShelfHigh", false)
	_blk(11.05, 11.18, FLOOR, FLOOR + 1.48, Z_IN + 0.10, -1.12, "wood", &"ShelfPostL", false)
	_blk(14.12, 14.25, FLOOR, FLOOR + 1.48, Z_IN + 0.10, -1.12, "wood", &"ShelfPostR", false)
	var jars := [
		[11.45, FLOOR + 0.80, "compote"],
		[11.85, FLOOR + 0.80, "pickle"],
		[12.28, FLOOR + 0.80, "jar"],
		[12.70, FLOOR + 0.80, "compote"],
		[13.12, FLOOR + 0.80, "pickle"],
		[13.55, FLOOR + 0.80, "jar"],
		[13.95, FLOOR + 0.80, "compote"],
		[11.55, FLOOR + 1.46, "pickle"],
		[12.05, FLOOR + 1.46, "jar"],
		[12.55, FLOOR + 1.46, "compote"],
		[13.05, FLOOR + 1.46, "pickle"],
		[13.55, FLOOR + 1.46, "jar"],
		[13.95, FLOOR + 1.46, "compote"],
	]
	for i in jars.size():
		var J: Array = jars[i]
		_jar(Vector3(float(J[0]), float(J[1]), -1.28), 0.28 if i < 7 else 0.24, String(J[2]), StringName("Jar%d" % i))
	# 挂葱蒜。
	_allium_string(5.15, CEIL - 0.22, -1.05, 7, 8801, "onion", "OnionA")
	_allium_string(5.55, CEIL - 0.22, -1.35, 6, 8807, "garlic", "GarlicA")
	_allium_string(11.85, CEIL - 0.22, -1.12, 8, 8813, "onion", "OnionB")
	# 水桶、铲子、矮凳。
	_lathe(
		PackedVector2Array([Vector2(0.16, 0.0), Vector2(0.20, 0.12), Vector2(0.18, 0.28), Vector2(0.14, 0.32)]),
		Vector3(7.35, FLOOR, -0.92), "iron", &"Bucket", 10, 8821, 0.01)
	_blk(8.22, 8.29, FLOOR, FLOOR + 1.12, -0.88, -0.82, "wood", &"ShovelHaft", false)
	_blk(8.15, 8.45, FLOOR, FLOOR + 0.08, -0.92, -0.78, "iron", &"ShovelBlade", false)
	_blk(13.9, 14.7, FLOOR, FLOOR + 0.38, Z_IN + 0.55, -0.72, "stone", &"Stool", true, 0.03)
	# 墙角煤/木柴。
	_rock(Vector3(0.85, FLOOR, -1.55), Vector3(0.55, 0.28, 0.42), "rock", &"CoalA", 8901, 0.50, false, false)
	_rock(Vector3(1.25, FLOOR, -1.72), Vector3(0.40, 0.22, 0.34), "crack", &"CoalB", 8907, 0.46, false, false)
	_blk(0.55, 1.85, FLOOR, FLOOR + 0.12, Z_IN + 0.4, -1.15, "wood", &"FirewoodA", false)
	var stick := _blk(0.70, 1.95, FLOOR + 0.10, FLOOR + 0.20, Z_IN + 0.5, -1.25, "plank", &"FirewoodB", false)
	stick.rotation_degrees = Vector3(0, 8, 6)


func _jar(at: Vector3, h: float, key: String, node_name: StringName) -> void:
	var r := h * 0.28
	_lathe(
		PackedVector2Array([
			Vector2(r * 0.55, 0.0),
			Vector2(r, h * 0.16),
			Vector2(r * 1.04, h * 0.52),
			Vector2(r * 0.70, h * 0.78),
			Vector2(r * 0.40, h * 0.88),
			Vector2(r * 0.38, h),
		]),
		at, key, node_name, 10, abs(String(node_name).hash()), 0.006)


func _sack(at: Vector3, s: float, node_name: StringName) -> void:
	_lathe(
		PackedVector2Array([
			Vector2(s * 0.50, 0.0),
			Vector2(s, s * 0.42),
			Vector2(s * 0.92, s * 1.05),
			Vector2(s * 0.38, s * 1.28),
		]),
		at, "sack", node_name, 10, abs(String(node_name).hash()), 0.045)


func _allium_string(x: float, y: float, z: float, count: int, seed_val: int, key: String, prefix: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	_blk(x - 0.02, x + 0.02, y, y + 0.04, z - 0.22, z + 0.22, "wire", StringName(prefix + "Line"), false)
	for i in count:
		var px := x + rng.randf_range(-0.05, 0.05)
		var py := y - 0.08 - float(i) * 0.09 + rng.randf_range(-0.02, 0.02)
		var pz := z + rng.randf_range(-0.16, 0.16)
		var s := rng.randf_range(0.035, 0.055)
		_lathe(
			PackedVector2Array([Vector2(s * 0.4, 0.0), Vector2(s, s * 0.7), Vector2(s * 0.2, s * 1.2)]),
			Vector3(px, py, pz), key, StringName("%s%d" % [prefix, i]), 8, seed_val + i, 0.008)


func _straw_mat() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1, 1, 1)
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.metallic_specular = 0.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _straw_layer(x0: float, x1: float, z0: float, z1: float, size: Vector3, step: float, per_cell: int, seed_val: int, y0: float, y1: float, node_name: StringName) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var nx := maxi(int((x1 - x0) / step), 1)
	var nz := maxi(int((z1 - z0) / step), 1)
	var count := nx * nz * per_cell
	var mesh := BoxMesh.new()
	mesh.size = size
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	var i := 0
	# 脏灰褐：吃地窖冷光后是灰土色，不是发亮的黄。
	var warm := Color(0.16, 0.14, 0.11)
	var cool := Color(0.10, 0.10, 0.09)
	for gx in nx:
		for gz in nz:
			for _k in per_cell:
				var t := Transform3D()
				t.origin = Vector3(
					x0 + (float(gx) + rng.randf()) * step,
					FLOOR + rng.randf_range(y0, y1),
					z0 + (float(gz) + rng.randf()) * step)
				t.basis = Basis.from_euler(Vector3(
					rng.randf_range(-0.55, 0.55),
					rng.randf_range(0.0, TAU),
					rng.randf_range(-0.85, 0.85)))
				mm.set_instance_transform(i, t)
				mm.set_instance_color(i, warm.lerp(cool, rng.randf()))
				i += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.name = String(node_name)
	mmi.multimesh = mm
	mmi.material_override = _straw_mat()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _straw_bed(x0: float, x1: float, z0: float, z1: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7701
	# 长茎交错铺底 + 碎茎填缝，整厅泥地看不见空地。
	_straw_layer(x0, x1, z0, z1, Vector3(0.58, 0.014, 0.022), 0.034, 3, 7701, 0.004, 0.022, &"StrawLong")
	_straw_layer(x0, x1, z0, z1, Vector3(0.22, 0.010, 0.016), 0.026, 2, 7713, 0.002, 0.018, &"StrawChaff")
	for j in 64:
		var cx := rng.randf_range(x0 + 0.10, x1 - 0.10)
		var cz := rng.randf_range(z0 + 0.05, z1 - 0.05)
		_limb(
			PackedVector3Array([
				Vector3(cx, FLOOR + 0.01, cz),
				Vector3(cx + rng.randf_range(-0.10, 0.10), FLOOR + 0.035, cz + rng.randf_range(-0.05, 0.05)),
				Vector3(cx + rng.randf_range(-0.20, 0.20), FLOOR + rng.randf_range(0.03, 0.08), cz + rng.randf_range(-0.07, 0.07)),
			]),
			PackedFloat32Array([0.007, 0.005, 0.002]),
			"straw_pale" if j % 2 == 0 else "straw_dark", StringName("StrawStalk%d" % j), 4, 0.10)


## 出口外能认出来的陈设：电线杆、电线、铁丝网、招牌、塌棚、远屋。
## 不是再堆无名碎砖，侧视要读出"这是一条荒掉的路边"。
func _dressing() -> void:
	var pole_a := Vector3(MOUTH_X1 + 1.20, SURF, -2.48)
	var pole_b := Vector3(MOUTH_X1 + 7.80, SURF, -4.55)
	var pole_l := Vector3(10.4, SURF, -9.15)
	var pole_r := Vector3(MOUTH_X1 + 12.4, SURF, -8.70)
	_utility_pole(pole_a, 7.35, "PoleA", 2.2, true)
	_utility_pole(pole_b, 7.85, "PoleB", -1.6, true)
	_utility_pole(pole_l, 9.40, "PoleFarL", 0.8, false)
	_utility_pole(pole_r, 10.10, "PoleFarR", -0.6, false)
	var ay := pole_a.y + 6.82
	var by := pole_b.y + 7.32
	var ly := pole_l.y + 8.82
	var ry := pole_r.y + 9.52
	_cable(Vector3(pole_a.x - 0.72, ay, pole_a.z), Vector3(pole_b.x - 0.72, by, pole_b.z), 0.012, 0.55, "wire", &"WireAB0")
	_cable(Vector3(pole_a.x + 0.72, ay, pole_a.z), Vector3(pole_b.x + 0.72, by, pole_b.z), 0.012, 0.62, "wire", &"WireAB1")
	_cable(Vector3(pole_a.x, ay - 0.18, pole_a.z), Vector3(pole_b.x, by - 0.18, pole_b.z), 0.010, 0.48, "wire", &"WireAB2")
	_cable(Vector3(pole_a.x - 0.72, ay, pole_a.z), Vector3(pole_l.x - 0.55, ly, pole_l.z), 0.011, 0.95, "wire", &"WireAL0")
	_cable(Vector3(pole_a.x + 0.72, ay, pole_a.z), Vector3(pole_l.x + 0.55, ly, pole_l.z), 0.011, 1.05, "wire", &"WireAL1")
	_cable(Vector3(pole_b.x - 0.72, by, pole_b.z), Vector3(pole_r.x - 0.55, ry, pole_r.z), 0.011, 0.88, "wire", &"WireBR0")
	_cable(Vector3(pole_b.x + 0.72, by, pole_b.z), Vector3(pole_r.x + 0.55, ry, pole_r.z), 0.011, 0.96, "wire", &"WireBR1")
	_cable(Vector3(pole_a.x + 0.55, ay - 0.4, pole_a.z), Vector3(pole_a.x + 1.85, SURF + 1.15, -1.85), 0.009, 0.22, "wire", &"WireDrop")
	_shed()
	_well(Vector3(MOUTH_X1 + 0.42, SURF, -1.88))
	_guardrail(MOUTH_X1 + 0.15, MOUTH_X1 + 8.6, -1.38)
	_wreck()
	_cottage()
	_water_tower()
	_icicles()
	_weeds(Vector3(STAIR_X1 + 1.4, SURF, -1.85), 18, 9401, "weed", "WeedM")
	_weeds(Vector3(STAIR_X1 + 4.6, SURF, -2.05), 16, 9411, "weed", "WeedR")
	_weeds(Vector3(MOUTH_X0 - 0.4, SURF, -2.15), 12, 9421, "weed", "WeedL")
	_weeds(Vector3(STAIR_X1 + 0.6, SURF, -1.55), 10, 9431, "weed", "WeedPath")
	_shrub(Vector3(STAIR_X1 + 2.4, SURF, -2.15), 9441, "ShrubM")
	_shrub(Vector3(STAIR_X1 + 6.1, SURF, -2.35), 9447, "ShrubR")
	_shrub(Vector3(MOUTH_X0 - 1.4, SURF, -2.40), 9453, "ShrubL")
	# 雾板：近中远三层，把松林和远屋切开。
	Kit3D.grad_quad(self, Vector3(28.0, SURF + 2.4, -6.4), Vector2(42.0, 7.2), Color(0.22, 0.26, 0.30), 0.18, false)
	Kit3D.grad_quad(self, Vector3(26.0, SURF + 3.2, -11.2), Vector2(52.0, 9.5), Color(0.18, 0.22, 0.27), 0.28, false)
	Kit3D.grad_quad(self, Vector3(24.0, SURF + 4.0, -17.5), Vector2(64.0, 12.0), Color(0.14, 0.18, 0.23), 0.36, false)


func _utility_pole(at: Vector3, height: float, node_name: String, lean := 0.0, xf := true) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = at
	root.rotation_degrees.z = lean
	add_child(root)
	var shaft := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.08
	cyl.bottom_radius = 0.125
	cyl.height = height
	cyl.radial_segments = 10
	shaft.mesh = cyl
	shaft.material_override = _mat["bark"]
	shaft.position = Vector3(0.0, height * 0.5, 0.0)
	root.add_child(shaft)
	var arm := MeshInstance3D.new()
	var abox := BoxMesh.new()
	abox.size = Vector3(1.92, 0.07, 0.08)
	arm.mesh = abox
	arm.material_override = _mat["wood"]
	arm.position = Vector3(0.0, height - 0.52, 0.0)
	root.add_child(arm)
	for sx in [-0.78, -0.32, 0.32, 0.78]:
		var ins := MeshInstance3D.new()
		var ic := CylinderMesh.new()
		ic.top_radius = 0.028
		ic.bottom_radius = 0.036
		ic.height = 0.11
		ic.radial_segments = 8
		ins.mesh = ic
		ins.material_override = _mat["ice"]
		ins.position = Vector3(sx, height - 0.44, 0.0)
		root.add_child(ins)
	if xf:
		var box := MeshInstance3D.new()
		var xb := BoxMesh.new()
		xb.size = Vector3(0.38, 0.42, 0.28)
		box.mesh = xb
		box.material_override = _mat["rust"]
		box.position = Vector3(0.0, height * 0.62, 0.22)
		root.add_child(box)
		var box2 := MeshInstance3D.new()
		var xb2 := BoxMesh.new()
		xb2.size = Vector3(0.30, 0.34, 0.24)
		box2.mesh = xb2
		box2.material_override = _mat["iron"]
		box2.position = Vector3(0.18, height * 0.62 - 0.08, 0.20)
		root.add_child(box2)
	var cap := MeshInstance3D.new()
	cap.mesh = Kit3D.mound_mesh(0.22, 0.10, abs(node_name.hash()))
	cap.material_override = _mat["snow"]
	cap.position = Vector3(0.0, height - 0.02, 0.0)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cap)
	return root


func _shed() -> void:
	# 塌掉半边的小木棚，高约 2.1m，不是假墙。无人区残件，不是住家。
	var x0 := MOUTH_X1 + 2.05
	var x1 := MOUTH_X1 + 5.35
	_blk(x0, x1, SURF, SURF + 2.08, -3.62, -3.42, "peel", &"ShedBack", false, 0.02)
	_blk(x0 + 1.05, x0 + 1.95, SURF + 0.82, SURF + 1.48, -3.41, -3.36, "darkbox", &"ShedWin", false)
	_blk(x0 + 1.02, x0 + 1.98, SURF + 0.78, SURF + 0.84, -3.40, -3.35, "wood", &"ShedSill", false)
	_blk(x0, x0 + 0.16, SURF, SURF + 2.08, -3.62, -2.38, "siding", &"ShedL", false, 0.02)
	_blk(x1 - 0.18, x1, SURF, SURF + 1.18, -3.62, -2.48, "siding", &"ShedR", false, 0.02)
	_blk(x0, x1, SURF + 2.08, SURF + 2.22, -3.66, -3.38, "snow", &"ShedSnow", false)
	_tumble(x0 + 0.08, x1 - 0.08, SURF + 1.42, SURF + 1.56, -3.78, -2.22, "corrugate", &"ShedRoof", Vector3(0, 4, -36))
	_tumble(x1 - 0.85, x1 + 0.20, SURF + 0.08, SURF + 0.18, -3.20, -2.35, "corrugate", &"ShedRoofBit", Vector3(8, -12, 18))
	_blk(x0 + 0.16, x0 + 0.26, SURF, SURF + 1.62, -3.12, -2.52, "wood", &"ShedJamb", false, 0.015)
	_blk(x0 + 0.18, x0 + 0.80, SURF + 0.08, SURF + 1.48, -3.08, -3.02, "darkbox", &"ShedDoor", false)
	_blk(x0 + 0.36, x0 + 1.45, SURF, SURF + 0.52, -2.72, -2.18, "cabinet", &"ShedCrate", false, 0.025)
	_blk(x0 + 1.50, x0 + 2.16, SURF, SURF + 0.36, -2.55, -2.12, "darkbox", &"ShedBox", false, 0.02)
	_barrel(Vector3(x0 + 2.30, SURF, -2.35), 0.30, 0.56, &"ShedBarrel")
	_tumble(x0 - 0.55, x0 + 0.25, SURF + 0.04, SURF + 0.14, -2.40, -1.95, "sheet", &"ShedTin", Vector3(6, 18, -16))
	Kit3D.put_mesh(self, Kit3D.mound_mesh(0.85, 0.22, 9501), Vector3((x0 + x1) * 0.5, SURF, -3.55), _mat["snow"], &"ShedDrift", false)


func _well(at: Vector3) -> void:
	_cyl("stone", at + Vector3(0, 0.28, 0), 0.46, 0.56, &"WellRing")
	_blk(at.x - 0.50, at.x + 0.50, at.y + 0.92, at.y + 1.02, at.z - 0.05, at.z + 0.05, "wood", &"WellBeam", false)
	_blk(at.x - 0.05, at.x + 0.05, at.y + 0.52, at.y + 0.96, at.z - 0.05, at.z + 0.05, "wood", &"WellPost", false)
	var handle := _blk(at.x + 0.04, at.x + 0.52, at.y + 0.84, at.y + 0.92, at.z - 0.04, at.z + 0.04, "iron", &"WellHandle", false)
	handle.rotation_degrees = Vector3(0, 0, -18)
	Kit3D.put_mesh(self, Kit3D.mound_mesh(0.62, 0.14, 9511), at + Vector3(0.18, 0.0, -0.18), _mat["snow"], &"WellDrift", false)


func _guardrail(x0: float, x1: float, z: float) -> void:
	var span := x1 - x0
	var n := int(span / 1.35)
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / float(maxi(n, 1)))
		_blk(x - 0.03, x + 0.03, SURF, SURF + 0.72, z - 0.03, z + 0.03, "iron", StringName("RailPost%d" % i), false)
	_blk(x0, x1, SURF + 0.62, SURF + 0.70, z - 0.025, z + 0.025, "iron", &"RailTop", false)
	_blk(x0, x1, SURF + 0.34, SURF + 0.40, z - 0.022, z + 0.022, "rust", &"RailMid", false)


func _wreck() -> void:
	var x0 := MOUTH_X1 + 6.4
	_blk(x0, x0 + 2.45, SURF + 0.16, SURF + 0.72, -4.85, -3.72, "rust", &"CarBody", false, 0.03)
	_blk(x0 + 0.50, x0 + 2.00, SURF + 0.72, SURF + 1.22, -4.72, -3.82, "iron", &"CarCabin", false, 0.02)
	_blk(x0 + 0.15, x0 + 2.30, SURF + 1.22, SURF + 1.34, -4.78, -3.76, "snow", &"CarSnow", false)
	_cyl("iron", Vector3(x0 + 0.30, SURF + 0.22, -3.70), 0.24, 0.12, &"CarWheelF")
	_cyl("iron", Vector3(x0 + 2.00, SURF + 0.22, -3.70), 0.24, 0.12, &"CarWheelR")
	_tumble(x0 + 2.15, x0 + 3.00, SURF + 0.06, SURF + 0.16, -4.55, -3.90, "sheet", &"CarDoor", Vector3(12, 20, -28))


func _cottage() -> void:
	# 远景小屋，雾里只剩剪影体积。
	_blk(13.55, 16.85, SURF, SURF + 2.35, -8.85, -7.35, "beige", &"CotWall", false)
	_ramp(13.25, SURF + 3.25, 17.15, SURF + 2.20, 0.14, -9.00, -7.20, "greyroof", &"CotRoof", false)
	_blk(16.25, 16.70, SURF + 2.15, SURF + 3.40, -8.20, -7.75, "brickout", &"CotChim", false)
	_blk(14.08, 14.55, SURF + 1.02, SURF + 1.42, -7.34, -7.30, "darkbox", &"CotWinA", false)
	_blk(15.40, 15.82, SURF + 1.02, SURF + 1.38, -7.34, -7.30, "darkbox", &"CotWinB", false)


func _water_tower() -> void:
	var base := Vector3(MOUTH_X1 + 9.4, SURF, -9.85)
	for i in 4:
		var ang := float(i) * TAU * 0.25 + 0.4
		var px := base.x + cos(ang) * 0.55
		var pz := base.z + sin(ang) * 0.55
		_limb(
			PackedVector3Array([Vector3(px, SURF, pz), Vector3(base.x + cos(ang) * 0.22, SURF + 3.4, base.z + sin(ang) * 0.22)]),
			PackedFloat32Array([0.045, 0.032]), "iron", StringName("TowerLeg%d" % i), 6)
	var tank := PackedVector2Array([
		Vector2(0.55, 0.0), Vector2(0.78, 0.18), Vector2(0.82, 0.85),
		Vector2(0.70, 1.15), Vector2(0.22, 1.28), Vector2(0.0, 1.32),
	])
	_lathe(tank, Vector3(base.x, SURF + 3.25, base.z), "rust", &"TowerTank", 12)
	_blk(base.x - 0.04, base.x + 0.04, SURF + 4.52, SURF + 5.05, base.z - 0.04, base.z + 0.04, "iron", &"TowerMast", false)


func _icicles() -> void:
	var drip := PackedVector2Array([
		Vector2(0.038, 0.0), Vector2(0.026, -0.12), Vector2(0.012, -0.32), Vector2(0.0, -0.46),
	])
	for i in 7:
		var x := MOUTH_X0 + 0.10 + float(i) * 0.26
		_lathe(drip, Vector3(x, SURF + 0.28, -0.85 + 0.10 * float(i % 3)), "ice", StringName("Icicle%d" % i), 8)


func _weeds(origin: Vector3, count: int, seed_val: int, key: String, prefix: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i in count:
		var ox := origin.x + rng.randf_range(-0.85, 0.85)
		var oz := origin.z + rng.randf_range(-0.28, 0.28)
		var h := rng.randf_range(0.32, 1.05)
		var lean := rng.randf_range(-0.28, 0.28)
		_limb(
			PackedVector3Array([
				Vector3(ox, origin.y - 0.02, oz),
				Vector3(ox + lean * 0.45, origin.y + h * 0.48, oz + rng.randf_range(-0.04, 0.04)),
				Vector3(ox + lean, origin.y + h, oz),
			]),
			PackedFloat32Array([0.018, 0.011, 0.004]),
			key, StringName("%s%d" % [prefix, i]), 5, 0.18)


func _shrub(at: Vector3, seed_val: int, prefix: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i in 7:
		var lean := rng.randf_range(-0.38, 0.38)
		var h := rng.randf_range(0.35, 1.15)
		_limb(
			PackedVector3Array([
				at + Vector3(rng.randf_range(-0.12, 0.12), -0.02, rng.randf_range(-0.08, 0.08)),
				at + Vector3(lean * 0.4, h * 0.45, rng.randf_range(-0.06, 0.06)),
				at + Vector3(lean, h, rng.randf_range(-0.05, 0.05)),
			]),
			PackedFloat32Array([0.028, 0.016, 0.006]),
			"bark", StringName("%s%d" % [prefix, i]), 5, 0.22)
	Kit3D.put_mesh(self, Kit3D.mound_mesh(0.38, 0.10, seed_val), at, _mat["snow"], StringName("%sSnow" % prefix), false)


func _snag(at: Vector3, height: float, seed_val: int, node_name: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lean := rng.randf_range(-0.55, 0.55)
	_limb(
		PackedVector3Array([
			at,
			at + Vector3(lean * 0.28, height * 0.38, 0.02),
			at + Vector3(lean * 0.62, height * 0.72, -0.03),
			at + Vector3(lean, height, 0.0),
		]),
		PackedFloat32Array([0.14 * height / 5.5, 0.10 * height / 5.5, 0.06 * height / 5.5, 0.025]),
		"bark", StringName(node_name), 7, 0.16)
	var bdir := -1.0 if lean > 0.0 else 1.0
	_limb(
		PackedVector3Array([
			at + Vector3(lean * 0.45, height * 0.52, 0.0),
			at + Vector3(lean * 0.45 + bdir * 0.55, height * 0.68, 0.12),
			at + Vector3(lean * 0.45 + bdir * 0.95, height * 0.78, 0.18),
		]),
		PackedFloat32Array([0.045, 0.028, 0.010]),
		"bark", StringName(node_name + "B"), 5, 0.18)
	Kit3D.put_mesh(self, Kit3D.mound_mesh(0.42, 0.12, seed_val), at, _mat["snow"], StringName(node_name + "Snow"), false)


func _chain_fence(x0: float, x1: float, y0: float, y1: float, z: float, key: String, node_name: StringName, x_step := 0.16, y_step := 0.16, thick := 0.010) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(String(node_name).hash())
	var x := x0
	var vi := 0
	while x <= x1 + 0.001:
		if rng.randf() > 0.12:
			var h := (y1 - y0) * rng.randf_range(0.72, 1.0)
			Kit3D._add_box_to_st(st, Vector3(x, y0 + h * 0.5, z), Vector3(thick, h, thick))
		x += x_step
		vi += 1
	var y := y0
	while y <= y1 + 0.001:
		Kit3D._add_box_to_st(st, Vector3((x0 + x1) * 0.5, y, z), Vector3(x1 - x0, thick, thick))
		y += y_step
	st.generate_normals()
	Kit3D.put_mesh(self, st.commit(), Vector3.ZERO, _mat[key], node_name, false)
	var posts := int((x1 - x0) / 1.55)
	for i in posts + 1:
		var px := lerpf(x0, x1, float(i) / float(maxi(posts, 1)))
		var ph := y1 + rng.randf_range(-0.08, 0.16)
		_blk(px - 0.028, px + 0.028, y0 - 0.04, ph, z - 0.028, z + 0.028, "fg_iron", StringName("%sPost%d" % [String(node_name), i]), false)


## 地窖埋在林下：树种在山体顶面，近中远三层加密，出口不再是几根稀树。
func _woods() -> void:
	if _pines.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	# 贴着地面的一排：从塌方堆里长出来，躲开洞口。
	for i in 14:
		var hx := 0.8 + float(i) * 2.15 + rng.randf_range(-0.4, 0.4)
		if hx > MOUTH_X0 - 0.6 and hx < MOUTH_X1 + 0.8:
			continue
		if hx > MOUTH_X1 + 1.8 and hx < MOUTH_X1 + 5.6:
			continue
		Kit3D.pine(
			self, _pines[(i + 4) % _pines.size()],
			Vector3(hx, SURF, rng.randf_range(-4.20, -3.35)), rng.randf_range(5.4, 8.0), true,
			Color(0.54, 0.60, 0.60), true,
			_mat["snow"], 0.52, 0.18, 0.88, rng.randf_range(-5.0, 5.0))
	# 近层。
	for i in 18:
		var nx := -1.5 + float(i) * 2.35 + rng.randf_range(-0.55, 0.55)
		if nx > 12.6 and nx < 17.6:
			continue
		if nx > MOUTH_X1 + 5.8 and nx < MOUTH_X1 + 9.2:
			continue
		Kit3D.pine(
			self, _pines[i % _pines.size()],
			Vector3(nx, SURF, rng.randf_range(-6.4, -4.6)), rng.randf_range(6.4, 9.2), true,
			Color(0.50, 0.57, 0.58), true,
			_mat["snow"], 0.58, 0.22, 0.95, rng.randf_range(-4.0, 4.0))
	# 中层：压暗一档，把开口后的天填满。小屋和水塔留缝。
	for i in 22:
		var mx := -4.0 + float(i) * 2.15 + rng.randf_range(-0.7, 0.7)
		if mx > 12.6 and mx < 17.6:
			continue
		if mx > MOUTH_X1 + 8.2 and mx < MOUTH_X1 + 10.8:
			continue
		Kit3D.pine(
			self, _pines[(i + 3) % _pines.size()],
			Vector3(mx, SURF, rng.randf_range(-9.8, -7.0)), rng.randf_range(9.0, 13.0), true,
			Color(0.36, 0.43, 0.47), true,
			_mat["snow"], 0.50, 0.22, 0.80, rng.randf_range(-3.0, 3.0))
	# 远层：剪影，几乎只剩灰。
	for i in 28:
		var fx := -7.0 + float(i) * 1.85 + rng.randf_range(-0.8, 0.8)
		Kit3D.pine(
			self, _pines[(i + 1) % _pines.size()],
			Vector3(fx, SURF, rng.randf_range(-16.5, -12.2)), rng.randf_range(13.0, 19.0), false,
			Color(0.24, 0.30, 0.35), false,
			_mat["snow"], 0.42, 0.18, 0.55)
	# 开口路边的树苗，近景才有尺度。
	if not _saplings.is_empty():
		for i in 8:
			var sx := STAIR_X1 + 0.9 + float(i) * 1.55 + rng.randf_range(-0.2, 0.2)
			if sx > MOUTH_X1 + 1.8 and sx < MOUTH_X1 + 5.6:
				continue
			Kit3D.pine(
				self, _saplings[i % _saplings.size()],
				Vector3(sx, SURF + 0.02, rng.randf_range(-2.65, -2.10)),
				rng.randf_range(1.45, 2.20), i % 2 == 0,
				Color(0.44, 0.52, 0.54), true,
				_mat["snow"], 0.30, 0.05, 0.48)
	# 枯立木 / 灌木：和松杉牌错开，无人区不是单一树种。
	for i in 7:
		var dx := 1.8 + float(i) * 5.4 + rng.randf_range(-0.8, 0.8)
		if dx > MOUTH_X0 - 0.8 and dx < MOUTH_X1 + 6.0:
			continue
		_snag(Vector3(dx, SURF, rng.randf_range(-5.8, -3.8)), rng.randf_range(3.4, 6.8), 9701 + i, "Snag%d" % i)
	for i in 9:
		var bx := 2.2 + float(i) * 4.4 + rng.randf_range(-0.6, 0.6)
		if bx > MOUTH_X0 - 0.4 and bx < MOUTH_X1 + 1.2:
			continue
		_shrub(Vector3(bx, SURF, rng.randf_range(-3.15, -2.45)), 9801 + i, "WoodShrub%d" % i)
	_ridges()


func _ridges() -> void:
	var layers := [
		[-11.6, SURF + 0.28, 2.2, 9293, Color(0.32, 0.38, 0.44), 72],
		[-13.8, SURF + 0.20, 2.8, 9301, Color(0.28, 0.35, 0.41), 64],
		[-19.4, SURF + 0.05, 4.4, 9311, Color(0.22, 0.29, 0.36), 56],
		[-26.0, SURF - 0.25, 6.2, 9323, Color(0.17, 0.24, 0.31), 48],
		[-32.5, SURF - 0.55, 7.8, 9331, Color(0.13, 0.19, 0.26), 40],
	]
	for i in layers.size():
		var L: Array = layers[i]
		var mi := MeshInstance3D.new()
		mi.name = StringName("FarRidge%d" % i)
		mi.mesh = Kit3D.ridge_mesh(-18.0, HALL_X1 + 18.0, L[1], L[2], L[3], L[5])
		mi.material_override = Kit3D.silhouette_mat(L[4])
		mi.position = Vector3(0.0, 0.0, L[0])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _barrel(at: Vector3, radius: float, height: float, node_name: StringName) -> void:
	var body := StaticBody3D.new()
	body.name = String(node_name)
	body.position = at + Vector3(0, height * 0.5, 0)
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius * 0.96
	cyl.height = height
	cyl.radial_segments = 14
	mi.mesh = cyl
	mi.material_override = _mat["cabinet"]
	body.add_child(mi)
	var shape := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = radius
	cy.height = height
	shape.shape = cy
	body.add_child(shape)
	add_child(body)


func _foreground() -> void:
	# 剖切近沿：只压暗土层和一根边柱，不挡走带。
	_blk(-0.6, 0.15, EARTH, CEIL + 0.2, 1.55, 2.15, "fg_brick", &"FgJamb", false)
	_unlit(_blk(-8.0, HALL_X1 + 6.0, EARTH - 4.0, FLOOR - 0.02, 1.35, 2.35, "cut_dark", &"FgEarth", false))
	# 出口前景：矮破铁丝网 + 杂草灌木，只压画面下沿，不挡人。
	_chain_fence(MOUTH_X1 - 0.35, MOUTH_X1 + 2.35, SURF + 0.02, SURF + 0.58, 1.72, "fg_wire", &"FgChainL")
	_chain_fence(STAIR_X1 + 3.55, STAIR_X1 + 8.35, SURF + 0.02, SURF + 0.64, 1.76, "fg_wire", &"FgChainR")
	_cable(
		Vector3(STAIR_X1 + 3.55, SURF + 0.66, 1.76),
		Vector3(STAIR_X1 + 8.35, SURF + 0.70, 1.78),
		0.010, 0.06, "fg_wire", &"FgBarb")
	_weeds(Vector3(MOUTH_X1 + 0.9, SURF, 1.58), 18, 9601, "fg_weed", "FgWeedA")
	_weeds(Vector3(STAIR_X1 + 4.6, SURF, 1.62), 16, 9611, "fg_weed", "FgWeedB")
	_weeds(Vector3(STAIR_X1 + 7.4, SURF, 1.74), 14, 9621, "fg_weed", "FgWeedC")
	_utility_pole(Vector3(STAIR_X1 + 8.35, SURF - 0.08, 1.90), 9.20, "FgPole", -3.4, false)
	_cable(
		Vector3(MOUTH_X1 + 1.20 + 0.72, SURF + 6.82, -2.48),
		Vector3(STAIR_X1 + 8.35 + 0.55, SURF + 8.55, 1.90),
		0.014, 0.85, "fg_wire", &"FgSkyWire0")
	_cable(
		Vector3(MOUTH_X1 + 1.20 - 0.72, SURF + 6.82, -2.48),
		Vector3(STAIR_X1 + 8.35 - 0.55, SURF + 8.40, 1.90),
		0.014, 0.98, "fg_wire", &"FgSkyWire1")
	_rock(Vector3(STAIR_X1 + 7.8, SURF - 0.05, 1.78), Vector3(1.35, 0.85, 0.55), "rock", &"FgRubbleA", 9101, 0.42, false, false)
	_tumble(STAIR_X1 + 6.6, STAIR_X1 + 8.4, SURF + 0.18, SURF + 0.32, 1.62, 1.82, "fg_iron", &"FgSheet", Vector3(12, 0, -22))
	_tumble(STAIR_X1 + 8.0, STAIR_X1 + 8.7, SURF, SURF + 0.55, 1.58, 1.88, "fg_peel", &"FgStub", Vector3(0, 8, 14))
	if not _pines.is_empty():
		Kit3D.pine(
			self, _pines[2 % _pines.size()],
			Vector3(STAIR_X1 + 9.6, SURF - 0.15, 1.85), 8.8, true,
			Color(0.22, 0.26, 0.28), false,
			null, 0.0, 0.20, 0.0, -3.0)
		Kit3D.pine(
			self, _pines[0],
			Vector3(STAIR_X1 + 11.4, SURF - 0.20, 2.15), 11.0, false,
			Color(0.16, 0.19, 0.22), false,
			null, 0.0, 0.25, 0.0, 2.0)
	Kit3D.grad_quad(self, Vector3(STAIR_X1 + 4.0, SURF + 0.35, 2.05), Vector2(18.0, 1.6), Color(0.04, 0.05, 0.06), 0.42, false)


# ---------------------------------------------------------------- 镜头

func _camera() -> void:
	_cam = SliceCam.new()
	add_child(_cam)
	# 默认运镜把视口底边夹在地板上。厅只有 2.45m，人就被贴在画面底边，上半屏全是土。
	# 拉远之后人变小，视口底边放到地板以下，厅落在画面中部，上下都是黑。
	_cam.cam_z = 17.4
	_cam.offset_y = 1.22
	var dist := _cam.cam_z - SliceCam.PLAY_Z
	var half_h := dist * tan(deg_to_rad(_cam.view_fov) * 0.5)
	var bottom := FLOOR - (half_h - _cam.offset_y) - 2.4
	var top := SURF + half_h + 3.2
	_cam.bind(_player, Rect2(-12.0, bottom, HALL_X1 + 28.0, top - bottom))


func _unlit(node: Node) -> void:
	var geo := node as GeometryInstance3D
	if geo == null:
		return
	geo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func freeze_at(x: float, y: float) -> void:
	_frozen = true
	if _player:
		_player.set_physics_process(false)
		_player.position = Vector3(x, y, DEPTH)
	if _cam:
		_cam.frozen = true
		_cam.snap_to(x, y)


func warp(x: float, y: float) -> void:
	_frozen = false
	if _player == null:
		return
	_player.set_physics_process(true)
	_player.position = Vector3(x, y, DEPTH)
	_player.velocity = Vector3.ZERO
	if _cam:
		_cam.frozen = false
		_cam.snap_to(x, y)


func frame_at(cx: float, cy: float) -> void:
	_frozen = true
	if _cam:
		_cam.place(cx, cy + 2.4)


func _shot() -> void:
	var hud := get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	var pause := get_node_or_null(^"Pause")
	if pause:
		pause.visible = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.tools"))
	var frames := [
		[WAKE_X, FLOOR + 0.2, "cellar_wake.png", true],
		[11.4, FLOOR + 0.2, "cellar_hall.png", true],
		[DOOR_X - 0.6, FLOOR + 0.2, "cellar_door.png", true],
		[PLAT_X0 + 0.9, LAND_Y + 0.2, "cellar_landing.png", true],
		[(FOOT_X + PLAT_X1) * 0.5, _flight1_y((FOOT_X + PLAT_X1) * 0.5) + 0.2, "cellar_stair.png", true],
		[TOP_X + 1.35, SURF + 0.2, "cellar_vest.png", true],
		[MOUTH_X1 + 0.9, SURF + 0.2, "cellar_exit.png", true],
		[MOUTH_X1 + 3.6, SURF + 0.2, "cellar_woods.png", true],
	]
	for _warm in 24:
		await get_tree().process_frame
	for item in frames:
		var px := float(item[0])
		var py := float(item[1])
		if bool(item[3]):
			freeze_at(px, py)
		else:
			frame_at(px, py)
		for _wait in 12:
			await get_tree().process_frame
		RenderingServer.force_draw(true)
		var tex := get_viewport().get_texture()
		var image := tex.get_image() if tex != null else null
		if image == null:
			print("KIT3D_SHOT_FAIL ", item[2])
			continue
		var path := ProjectSettings.globalize_path("res://.tools/" + str(item[2]))
		image.save_png(path)
		print("KIT3D_SHOT ", item[2], " ", image.get_size())
	get_tree().quit()
