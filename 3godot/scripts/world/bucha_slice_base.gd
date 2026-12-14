class_name BuchaSliceBase
extends Node3D
## 布恰社区 3D 横版切片公共基类。
## 封装公共材质构建、边缘切图、区域逻辑房间追踪、门交互、摄像机与镜头验收工具；
## 具体场景仅专注自身独一无二的构图、建筑、地形、布景与氛围设计。

const SliceCam := preload("res://scripts/world/slice_camera.gd")
const DoorUse := preload("res://scripts/world/door_use.gd")

const TEX := "res://assets/3d/polyhaven/textures/"
const CUT := "res://assets/3d/polyhaven/billboards/cut/"
const HDRI_DIR := "res://assets/3d/polyhaven/hdri/"

const DEPTH := 0.55
const Z_IN := -3.05
const Z_OUT := -3.95
const Z_FRONT := 1.05
const CAM_Z := 15.0

var room_id: StringName = &"west"
var shot_env_key := ""
var _cam: SliceCam
var _player: Node3D
var _frozen := false
var _pines: Array[Texture2D] = []
var _saplings: Array[Texture2D] = []
var _mat: Dictionary = {}

var _edge_exits: Array[Dictionary] = []
var _zone_rooms: Array[Dictionary] = []
var _exit_cooldown := 0.55
var _shot_points: Array = []


func _boot_slice(p_room_id: StringName, p_shot_env: String) -> void:
	room_id = p_room_id
	shot_env_key = p_shot_env
	if Game.current_room != room_id:
		Game.note_room(room_id, Game.spawn_id)
	Game.enter_chart(room_id)
	_pines = _load_cut_textures([
		"pine_tree_01_0.png", "pine_tree_01_1.png", "pine_tree_01_2.png",
		"fir_tree_01_0.png", "fir_tree_01_1.png", "fir_tree_01_2.png",
	], 0.30)
	_saplings = _load_cut_textures([
		"pine_sapling_medium_0.png", "fir_sapling_medium_0.png",
	], 0.34)
	_build_common_materials()
	_player = get_node_or_null(^"Player")


func _finish_slice(cam_bounds: Rect2, cam_offset_y := SliceCam.OFFSET_Y, cam_z := CAM_Z) -> void:
	_cam = SliceCam.new()
	_cam.offset_y = cam_offset_y
	_cam.cam_z = cam_z
	add_child(_cam)
	_cam.bind(_player, cam_bounds)
	set_process(true)
	var shot := (shot_env_key != "" and OS.get_environment(shot_env_key) == "1") or OS.get_environment("BUCHA_SHOT_ROOM") == String(room_id)
	if shot:
		call_deferred("_run_shots")
	else:
		Fade.reveal()
		Game.transitioning = false


func _process(delta: float) -> void:
	if _frozen or _player == null or Game.transitioning or get_tree().paused:
		return
	if _exit_cooldown > 0.0:
		_exit_cooldown = maxf(_exit_cooldown - delta, 0.0)
	var p := _player.position
	# 1. 多逻辑区域追踪（如 west/ruin、east/clinic、night/boles 等）
	for z in _zone_rooms:
		var r: Rect2 = z["rect"]
		if r.has_point(Vector2(p.x, p.y)):
			var zid: StringName = z["id"]
			if Game.chart_room != zid:
				Game.enter_chart(zid)
			break
	# 2. 边界切图触发（防止刚进门即被吸回）
	if _exit_cooldown <= 0.0:
		for ex in _edge_exits:
			var kind: String = str(ex["kind"])
			var hit := false
			if kind == "right" and p.x >= float(ex["limit"]):
				hit = true
			elif kind == "left" and p.x <= float(ex["limit"]):
				hit = true
			elif kind == "up" and p.y >= float(ex["limit"]):
				hit = true
			elif kind == "down" and p.y <= float(ex["limit"]):
				hit = true
			if hit:
				Game.go_to(ex["target_room"], ex["target_spawn"])
				return


func register_edge_exit(kind: String, limit: float, target_room: StringName, target_spawn: StringName) -> void:
	_edge_exits.append({
		"kind": kind,
		"limit": limit,
		"target_room": target_room,
		"target_spawn": target_spawn,
	})


func register_zone_room(x0: float, x1: float, y0: float, y1: float, zid: StringName) -> void:
	_zone_rooms.append({
		"rect": Rect2(minf(x0, x1), minf(y0, y1), absf(x1 - x0), absf(y1 - y0)),
		"id": zid,
	})


func set_player_spawn(pos: Vector3, light_zones: Array, min_safe_y := -10.0, min_safe_x := -10.0, max_safe_x := 120.0, base_tint := Color(0.76, 0.78, 0.84), face_dir := 1) -> void:
	if _player == null:
		return
	_player.position = Vector3(pos.x, pos.y, DEPTH)
	_player.set("spawn_point", Vector3(pos.x, pos.y + 0.2, DEPTH))
	_player.set("min_safe_y", min_safe_y)
	_player.set("min_safe_x", min_safe_x)
	_player.set("max_safe_x", max_safe_x)
	_player.set("light_zones", light_zones)
	_player.set("base_tint", base_tint)
	_player.set("facing", face_dir)
	var spr := _player.get_node_or_null(^"Sprite") as Sprite3D
	if spr != null:
		spr.flip_h = face_dir < 0


func add_door(at: Vector3, prompt: String, target_room: StringName, target_spawn: StringName, reach := 1.4, v_reach := 1.5, chart_mark: StringName = &"") -> Node3D:
	var node := DoorUse.new()
	node.prompt = prompt
	node.target_room = target_room
	node.target_spawn = target_spawn
	node.reach = reach
	node.vertical_reach = v_reach
	node.chart_mark_room = chart_mark
	node.position = Vector3(at.x, at.y, DEPTH)
	add_child(node)
	return node


func add_locked_door(at: Vector3, prompt: String, locked_msg: String, reach := 1.4, chart_mark: StringName = &"") -> Node3D:
	var node := DoorUse.new()
	node.prompt = prompt
	node.locked = true
	node.locked_message = locked_msg
	node.reach = reach
	node.chart_mark_room = chart_mark
	node.position = Vector3(at.x, at.y, DEPTH)
	add_child(node)
	return node


func add_rest_point(at: Vector3, prompt: String, rest_room: StringName, rest_spawn: StringName, msg := "壁炉的暖意驱散了寒气，体力与灵技已恢复。") -> Node3D:
	var node := DoorUse.new()
	node.prompt = prompt
	node.is_rest_point = true
	node.rest_room_id = rest_room
	node.rest_spawn_id = rest_spawn
	node.rest_message = msg
	node.reach = 1.65
	node.position = Vector3(at.x, at.y, DEPTH)
	add_child(node)
	return node


# ---------------------------------------------------------------- 材质系统

func _pbr(stem: String, uv: float, tint: Color, sat := 0.42, rot90 := false, spec := 0.34, rough := 0.90) -> StandardMaterial3D:
	return Kit3D.pbr_graded(TEX + stem, stem, uv, tint, sat, rot90, spec, rough)


func _capped(stem: String, uv: float, tint: Color, sat := 0.40, cover := 0.72, threshold := 0.40, open_shell := false) -> ShaderMaterial:
	return Kit3D.snow_capped_mat(
		TEX + stem, stem, uv, tint,
		TEX + "snow_floor", "snow_floor", Color(0.92, 0.97, 1.05),
		cover, threshold, sat, open_shell)


func _weathered(stem: String, uv: float, tint: Color, sat := 0.36, damp_h := 0.85, damp_str := 0.42, moss := 0.14, rough := 0.90, open_shell := false) -> ShaderMaterial:
	return Kit3D.cellar_mat(TEX + stem, stem, uv, tint, sat, damp_h, damp_str, moss, rough, open_shell)


func _metal(stem: String, uv: float, tint: Color, metallic := 0.64, rough := 0.72, sat := 0.68) -> StandardMaterial3D:
	return Kit3D.pbr_metal(TEX + stem, stem, uv, tint, metallic, rough, sat)


func _build_common_materials() -> void:
	# 地面与雪
	_mat["snow"] = _weathered("snow_floor", 0.32, Color(0.90, 0.95, 1.04), 0.75, 0.0, 0.0, 0.0, 0.94, true)
	_mat["snow_solid"] = _weathered("snow_floor", 0.34, Color(0.88, 0.94, 1.03), 0.75, 0.0, 0.0, 0.0, 0.94, false)
	_mat["powder"] = _weathered("snow_02", 0.42, Color(0.78, 0.84, 0.92), 0.70, 0.0, 0.0, 0.0, 0.96, false)
	_mat["cobble"] = _capped("cobblestone_floor_01", 0.30, Color(0.62, 0.66, 0.74), 0.34, 0.48, 0.48)
	_mat["cobble_wet"] = _weathered("cobblestone_floor_04", 0.32, Color(0.54, 0.59, 0.68), 0.32, 0.45, 0.55, 0.08, 0.82)
	_mat["pave"] = _capped("herringbone_pavement", 0.36, Color(0.58, 0.61, 0.67), 0.32, 0.36, 0.52)
	_mat["asphalt"] = _capped("asphalt_snow", 0.26, Color(0.56, 0.60, 0.68), 0.30, 0.52, 0.42)
	_mat["soil"] = _weathered("forest_ground_04", 0.30, Color(0.42, 0.41, 0.40), 0.38, 0.4, 0.25, 0.08, 0.94, true)
	_mat["rock"] = _capped("rock_wall_08", 0.28, Color(0.60, 0.65, 0.73), 0.30, 0.82, 0.34)
	_mat["rock_cliff"] = _capped("rock_face", 0.24, Color(0.50, 0.55, 0.62), 0.28, 0.55, 0.54, true)
	# 建筑砖石与抹灰
	_mat["brick_red"] = _weathered("brick_wall_13", 0.46, Color(0.72, 0.62, 0.58), 0.44, 0.75, 0.36, 0.12, 0.88)
	_mat["brick_old"] = _weathered("brick_wall_001", 0.46, Color(0.64, 0.58, 0.56), 0.36, 0.85, 0.42, 0.18, 0.90)
	_mat["brick_moss"] = _weathered("brick_moss_001", 0.48, Color(0.58, 0.64, 0.60), 0.45, 1.15, 0.55, 0.32, 0.90)
	_mat["stone_wall"] = _weathered("stone_brick_wall_001", 0.42, Color(0.64, 0.68, 0.74), 0.30, 0.80, 0.40, 0.16, 0.90)
	_mat["plaster_grey"] = _weathered("plaster_grey_04", 0.34, Color(0.74, 0.77, 0.82), 0.26, 0.70, 0.34, 0.10, 0.92)
	_mat["plaster_beige"] = _weathered("beige_wall_001", 0.34, Color(0.78, 0.75, 0.70), 0.30, 0.65, 0.30, 0.08, 0.92)
	_mat["plaster_blue"] = _weathered("blue_plaster_weathered", 0.38, Color(0.62, 0.74, 0.76), 0.46, 0.70, 0.35, 0.10, 0.90)
	_mat["plaster_worn"] = _weathered("damaged_plaster", 0.36, Color(0.68, 0.68, 0.70), 0.30, 0.75, 0.40, 0.14, 0.92)
	_mat["concrete"] = _weathered("dirty_concrete", 0.34, Color(0.58, 0.62, 0.68), 0.24, 0.95, 0.48, 0.18, 0.90)
	_mat["concrete_crack"] = _weathered("cracked_concrete_wall", 0.36, Color(0.54, 0.58, 0.64), 0.24, 1.10, 0.52, 0.22, 0.92)
	# 木材与屋顶
	_mat["siding"] = _pbr("weathered_plank_siding", 0.58, Color(0.66, 0.70, 0.74), 0.38, true, 0.28, 0.90)
	_mat["siding_teal"] = _pbr("green_rough_planks", 0.62, Color(0.52, 0.72, 0.70), 0.52, true, 0.28, 0.90)
	_mat["peel"] = _pbr("wood_peeling_paint_weathered", 0.60, Color(0.70, 0.74, 0.78), 0.36, false, 0.28, 0.90)
	_mat["wood"] = _pbr("wood_planks_dirt", 0.72, Color(0.64, 0.58, 0.50), 0.44, true, 0.30, 0.88)
	_mat["wood_grey"] = _pbr("wood_planks_grey", 0.72, Color(0.66, 0.69, 0.74), 0.34, true, 0.30, 0.90)
	_mat["dark_wood"] = _pbr("dark_wood", 0.74, Color(0.42, 0.36, 0.32), 0.36, true, 0.28, 0.90)
	_mat["bark"] = _pbr("bark_brown_02", 0.58, Color(0.50, 0.49, 0.50), 0.32, false, 0.24, 0.94)
	_mat["bark_fg"] = _pbr("bark_brown_02", 0.62, Color(0.16, 0.18, 0.22), 0.20, false, 0.18, 0.96)
	_mat["roof_clay"] = _capped("clay_roof_tiles_02", 0.44, Color(0.62, 0.52, 0.48), 0.40, 0.86, 0.26)
	_mat["roof_grey"] = _capped("grey_roof_tiles_02", 0.44, Color(0.54, 0.58, 0.64), 0.30, 0.88, 0.26)
	_mat["roof_slate"] = _capped("roof_09", 0.46, Color(0.52, 0.56, 0.62), 0.30, 0.86, 0.24)
	_mat["iron_corrugated"] = _capped("corrugated_iron", 0.52, Color(0.56, 0.58, 0.62), 0.34, 0.72, 0.34)
	# 金属与锈铁
	_mat["iron_dark"] = _metal("metal_plate", 0.65, Color(0.26, 0.29, 0.34), 0.74, 0.62, 0.30)
	_mat["rust_pipe"] = _metal("rust_coarse_01", 0.46, Color(0.58, 0.44, 0.38), 0.56, 0.80, 0.62)
	_mat["rust_sheet"] = _metal("rusty_metal_sheet", 0.50, Color(0.54, 0.46, 0.42), 0.58, 0.78, 0.58)
	_mat["grate"] = _metal("metal_grate_rusty", 0.72, Color(0.46, 0.44, 0.42), 0.66, 0.72, 0.45)
	# 室内材质
	_mat["parquet"] = _pbr("herringbone_parquet", 0.44, Color(0.76, 0.68, 0.56), 0.52, true, 0.34, 0.84)
	_mat["wood_floor"] = _pbr("old_wood_floor", 0.46, Color(0.58, 0.56, 0.54), 0.36, true, 0.30, 0.90)
	_mat["wainscot"] = _pbr("brown_planks_03", 0.58, Color(0.68, 0.60, 0.48), 0.46, true, 0.30, 0.88)
	_mat["wallpaper_old"] = _pbr("decrepit_wallpaper", 0.44, Color(0.56, 0.62, 0.66), 0.30, false, 0.24, 0.94)
	_mat["plaster_in"] = _pbr("patterned_plaster_wall", 0.34, Color(0.80, 0.78, 0.72), 0.30, false, 0.26, 0.92)
	_mat["ceil"] = _pbr("ceiling_interior", 0.30, Color(0.66, 0.68, 0.72), 0.22, false, 0.24, 0.94)
	_mat["carpet"] = _pbr("dirty_carpet", 0.55, Color(0.54, 0.46, 0.40), 0.42, false, 0.20, 0.96)
	_mat["carpet_warm"] = _pbr("floral_jacquard", 0.60, Color(0.68, 0.46, 0.38), 0.55, false, 0.22, 0.95)
	_mat["linen"] = _pbr("rough_linen", 0.70, Color(0.74, 0.72, 0.68), 0.28, false, 0.20, 0.96)
	# 玻璃 / 水 / 虚空
	_mat["glass_dark"] = Kit3D.window_glass_mat(Color(0.08, 0.11, 0.15), Color(0.05, 0.08, 0.12), 0.18, 0.14)
	_mat["glass_warm"] = Kit3D.window_glass_mat(Color(0.95, 0.72, 0.42), Color(1.0, 0.74, 0.40), 1.65, 0.20)
	_mat["glass_soft"] = Kit3D.window_glass_mat(Color(0.82, 0.68, 0.48), Color(0.92, 0.70, 0.42), 0.85, 0.22)
	_mat["glass_cold"] = Kit3D.window_glass_mat(Color(0.58, 0.70, 0.86), Color(0.55, 0.72, 0.92), 0.65, 0.18)
	_mat["puddle"] = Kit3D.puddle_mat(Color(0.06, 0.09, 0.12, 0.84), 0.08)
	_mat["void"] = Kit3D.silhouette_mat(Color(0.012, 0.014, 0.018))


func _load_cut_textures(names: Array[String], sat: float) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for fname in names:
		var path := CUT + fname
		if ResourceLoader.exists(path):
			var raw := load(path) as Texture2D
			if raw != null:
				out.append(Kit3D._grade_tex(raw, sat, false))
	return out


# ---------------------------------------------------------------- 公共构图辅助

func setup_outdoor_env(hdri_name: String, fog_col: Color, fog_begin: float, fog_end: float, ambient_col: Color, ambient_energy: float, moon_energy := 0.24, moon_deg := Vector3(-38.0, -22.0, 8.0), vol_density := 0.016) -> WorldEnvironment:
	var hdri := HDRI_DIR + hdri_name + "/" + hdri_name + "_1k.hdr"
	var world := Kit3D.environment(self, hdri, ambient_col, ambient_energy, fog_col, 0.008)
	var env := world.environment
	env.background_mode = Environment.BG_SKY
	env.background_energy_multiplier = 0.65
	if env.sky and env.sky.sky_material is PanoramaSkyMaterial:
		(env.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = 0.24
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient_col
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.96
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = fog_col
	env.fog_depth_begin = fog_begin
	env.fog_depth_end = fog_end
	env.fog_depth_curve = 1.25
	env.fog_sky_affect = 0.88
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = vol_density
	env.volumetric_fog_albedo = fog_col.lightened(0.38)
	env.ssao_enabled = true
	Kit3D.moon(self, moon_energy, Color(0.62, 0.74, 0.92), moon_deg)
	return world


func setup_indoor_env(bg_col: Color, ambient_col: Color, ambient_energy: float, fog_col: Color, fog_end := 16.0, vol_density := 0.010) -> WorldEnvironment:
	var hdri := HDRI_DIR + "moonless_golf/moonless_golf_1k.hdr"
	var world := Kit3D.environment(self, hdri, ambient_col, ambient_energy, fog_col, 0.012)
	var env := world.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg_col
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient_col
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = fog_col
	env.fog_depth_begin = 5.5
	env.fog_depth_end = fog_end
	env.fog_depth_curve = 1.18
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = vol_density
	env.volumetric_fog_albedo = fog_col.lightened(0.45)
	env.ssao_enabled = true
	return world


func add_block(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat_key: String, node_name: StringName, solid := true, bevel := 0.014) -> Node3D:
	var xa := minf(x0, x1)
	var xb := maxf(x0, x1)
	var ya := minf(y0, y1)
	var yb := maxf(y0, y1)
	var za := minf(z0, z1)
	var zb := maxf(z0, z1)
	var size := Vector3(maxf(xb - xa, 0.01), maxf(yb - ya, 0.01), maxf(zb - za, 0.01))
	var at := Vector3((xa + xb) * 0.5, (ya + yb) * 0.5, (za + zb) * 0.5)
	var mat: Material = _mat[mat_key]
	if solid:
		return Kit3D.slab(self, at, size, mat, node_name, bevel)
	var mesh: Mesh = Kit3D.bevel_box_mesh(size, bevel) if bevel > 0.002 else _box_mesh(size)
	return Kit3D.put_mesh(self, mesh, at, mat, node_name, true)


func _box_mesh(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func add_invisible_wall(x: float, y0: float, y1: float, node_name: StringName = &"BoundWall") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = String(node_name)
	body.position = Vector3(x, (y0 + y1) * 0.5, DEPTH)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.45, absf(y1 - y0), 4.0)
	cs.shape = box
	body.add_child(cs)
	add_child(body)
	return body


func add_street_lamp(at: Vector3, style := 1, light_energy := 2.4, light_range := 9.5, light_col := Color(1.14, 0.86, 0.52), node_name := "Lamp") -> void:
	var id := "street_lamp_01" if style == 1 else "street_lamp_02"
	Kit3D.prop(self, id, at, 0.0, 1.0, node_name)
	Kit3D.omni(self, at + Vector3(0.0, 4.35, -0.15), light_col, light_energy, light_range)
	Kit3D.wall_wash(self, at + Vector3(0.0, 4.32, 0.05), Vector2(1.4, 1.4), light_col, 0.26)
	Kit3D.contact_shadow(self, at + Vector3(0.0, 0.02, 0.0), 0.45, 0.48)


func add_far_ridges(x0: float, x1: float, base_y: float, seed_base: int, layers_count := 4) -> void:
	var specs := [
		[-14.5, 0.35, 2.8, Color(0.25, 0.31, 0.39), 64],
		[-21.0, 0.10, 4.6, Color(0.19, 0.25, 0.33), 56],
		[-28.5, -0.25, 6.4, Color(0.14, 0.19, 0.27), 48],
		[-36.0, -0.55, 8.2, Color(0.10, 0.14, 0.21), 40],
	]
	for i in mini(layers_count, specs.size()):
		var s: Array = specs[i]
		var mi := MeshInstance3D.new()
		mi.name = StringName("FarRidge%d" % i)
		mi.mesh = Kit3D.ridge_mesh(x0, x1, base_y + float(s[1]), float(s[2]), seed_base + i * 17, int(s[4]))
		mi.material_override = Kit3D.silhouette_mat(s[3])
		mi.position = Vector3(0.0, 0.0, float(s[0]))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func add_rock(at: Vector3, size: Vector3, mat_key: String, seed_val: int, solid := false, rough := 0.34, flat_top := false, node_name: StringName = &"Rock") -> Node3D:
	var mesh := Kit3D.rock_mesh(seed_val, size, rough, flat_top)
	if solid:
		var body := StaticBody3D.new()
		body.name = String(node_name)
		body.position = at
		var shown := MeshInstance3D.new()
		shown.mesh = mesh
		shown.material_override = _mat[mat_key]
		body.add_child(shown)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(size.x * 0.80, size.y * 0.84, size.z * 0.80)
		cs.shape = shape
		body.add_child(cs)
		add_child(body)
		return body
	return Kit3D.put_mesh(self, mesh, at, _mat[mat_key], node_name, true)


func add_mound(at: Vector3, radius: float, height: float, mat_key := "snow_solid", node_name: StringName = &"SnowMound") -> MeshInstance3D:
	return Kit3D.put_mesh(self, Kit3D.mound_mesh(radius, height, int(absf(at.x * 53.0 + at.z * 19.0)) + 3), at, _mat[mat_key], node_name, false)


func add_apartment_bay(x: float, y: float, z: float, style := 0, prefix := "Apt") -> void:
	var kit := "modular_urban_apartments_facade"
	var w_door: String = ["wall_door_centered_small_01", "wall_door_centered_large_01", "wall_door_centered_small_02"][style % 3]
	var door: String = ["door_centered_small_01", "door_centered_large_01", "door_centered_small_02"][style % 3]
	var w_win: String = ["wall_window_centered_small_01", "wall_window_centered_large_01", "wall_window_centered_double_01"][style % 3]
	var win: String = ["window_centered_small_01", "window_centered_large_01", "window_centered_double_01"][style % 3]
	Kit3D.prop_piece(self, kit, w_door, Vector3(x, y, z), 0.0, 1.0, "%sW1_%d" % [prefix, int(x * 10)])
	Kit3D.prop_piece(self, kit, door, Vector3(x, y, z), 0.0, 1.0, "%sD1_%d" % [prefix, int(x * 10)])
	Kit3D.prop_piece(self, kit, w_win, Vector3(x, y + 3.4, z), 0.0, 1.0, "%sW2_%d" % [prefix, int(x * 10)])
	Kit3D.prop_piece(self, kit, win, Vector3(x, y + 3.4, z), 0.0, 1.0, "%sWin2_%d" % [prefix, int(x * 10)])
	Kit3D.prop_piece(self, kit, "cornice_standard_standard_01", Vector3(x, y + 3.35, z), 0.0, 1.0, "%sCor_%d" % [prefix, int(x * 10)])
	Kit3D.prop_piece(self, kit, "crown_standard_standard_01", Vector3(x, y + 6.85, z), 0.0, 1.0, "%sCrn_%d" % [prefix, int(x * 10)])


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


func _run_shots() -> void:
	var hud := get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	var pause := get_node_or_null(^"Pause")
	if pause:
		pause.visible = false
	var out_dir := "res://artifacts/community_map/screenshots/" + String(room_id)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	for _warm in 14:
		await get_tree().process_frame
	for item in _shot_points:
		freeze_at(float(item[0]), float(item[1]))
		for _wait in 8:
			await get_tree().process_frame
		RenderingServer.force_draw(true)
		var tex := get_viewport().get_texture()
		var image := tex.get_image() if tex != null else null
		if image == null:
			print("KIT3D_SHOT_FAIL ", room_id, " ", item[2])
			continue
		var path := ProjectSettings.globalize_path(out_dir + "/" + str(item[2]))
		image.save_png(path)
		print("KIT3D_SHOT ", room_id, " ", item[2], " ", image.get_size())
	get_tree().quit()
