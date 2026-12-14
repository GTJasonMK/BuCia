extends Node3D
## 雪原西段（snow）的横版 3D 切片：一台连续的外景，断桥/壕沟不在这张里。
##
## 镜头与地窖同一套：+Z 侧看向 −Z，人沿 X 走、Y 跳，Z 锁 DEPTH。
## 100 像素 = 1 米，本场景原点对准 2D x=6400：
##   X = (px − 6400) / 100，Y = (4600 − py) / 100，站立面 Y = 0。
## 左口就是地窖右口：2D 门洞 x=6400、地板 y=4360 → 本场景 X=0、Y=2.4，
## 再按 CellarEntryRamp 缓坡落到 Y=0（X≈4.8）。
## 空间到小屋东墙（X≈41.6）为止，约 42m 宽。
##
## 三层：前景 Z≈+1.6～+2.4（雪岩、断栅），站立面 Z −3～+1（雪面、雪堆、枯树、破屋外景），
## 背景 Z≈−4～−16（雪地、松/冷杉牌、远脊、雾）。破屋关着，从屋前路过。

const SliceCam := preload("res://scripts/world/slice_camera.gd")
const HDRI := "res://assets/3d/polyhaven/hdri/satara_night/satara_night_1k.hdr"
const TEX := "res://assets/3d/polyhaven/textures/"
const CUT := "res://assets/3d/polyhaven/billboards/cut/"

const DEPTH := 0.55
# 深度分带（米）
const Z_IN := -3.0
const Z_OUT := -3.9
const Z_FRONT := 1.0
const CAM_Z := 15.0
const CAM_FOV := 26.0

# 关键坐标（由 map_snow.gd 的像素换出，x<10560 那一段）
const ENTRY_Y := 2.4      # 2D DOOR_LEFT 底 y=4360
const RAMP_END_X := 4.8   # CellarEntryRamp 6400 → 6880
const DRIFT_X0 := 9.2     # DriftUp 7320
const DRIFT_X1 := 16.8    # 顶 8080（Y=0.92）
const DRIFT_X2 := 24.0    # DriftDown 8800
const DRIFT_Y := 0.92
const TREE_X := 26.2      # DeadTree 8960..9080
const HUT_X0 := 32.0      # 9600
const HUT_X1 := 41.6      # 10560
const RIGHT_END := 45.0   # 石基中段收尾（2D 10560 之后不再往下搭）
## 剖切面只留 2.6 m 厚：再深就变成"半屏土墙"，反而压掉画面。
## 更深的土体交给后面的 BackFieldMass（暗一档、退到 z −2.9 之后）。
const GROUND_BOTTOM := -2.6

var _cam: SliceCam
var _player: Node3D
var _frozen := false
var _pines: Array[Texture2D] = []
var _saplings: Array[Texture2D] = []
var _mat := {}
var _exit_cooldown := 0.55


func _ready() -> void:
	if Game.current_room != &"snow":
		Game.note_room(&"snow", Game.spawn_id)
	Game.enter_chart(&"snow")
	_pines = _load_pines()
	_saplings = _load_saplings()
	_build_materials()
	_init_noise()
	_environment()
	_ground()
	_entry()
	_drifts()
	_tree()
	_hut()
	_outcrops()
	_backdrop()
	_foreground()
	_lights()
	_props()
	_player = get_node_or_null(^"Player")
	if _player:
		var sp := Vector3(1.6, ENTRY_Y + 0.2, DEPTH)
		var face := 1
		match Game.spawn_id:
			&"from_bridge", &"east":
				sp = Vector3(42.2, _on_ground(42.2) + 0.2, DEPTH)
				face = -1
			&"from_cellar", &"default":
				sp = Vector3(1.6, ENTRY_Y + 0.2, DEPTH)
				face = 1
			_:
				sp = Vector3(1.6, ENTRY_Y + 0.2, DEPTH)
				face = 1
		_player.position = sp
		# 立绘的光区（这一间几乎没有暖光，只有破屋窗缝那一盏极弱的）
		_player.set("light_zones", [
			[Vector3(0.0, 3.0, 0.0), Color(0.80, 0.88, 1.06), 4.0],
			[Vector3(37.0, 1.4, -2.2), Color(1.05, 0.94, 0.80), 3.0],
		])
		_player.set("spawn_point", Vector3(sp.x, sp.y + 0.2, DEPTH))
		_player.set("min_safe_y", -4.5)
		_player.set("min_safe_x", -4.0)
		_player.set("max_safe_x", 50.0)
		_player.set("facing", face)
		var spr := _player.get_node_or_null(^"Sprite") as Sprite3D
		if spr != null:
			spr.flip_h = face < 0
	_camera()
	set_process(true)
	var shot := OS.get_environment("BUCHA_KIT3D_SHOT") == "snow" or OS.get_environment("BUCHA_SNOW_SHOT") == "1"
	if shot:
		call_deferred("_shot")
	else:
		Fade.reveal()
		Game.transitioning = false


func _process(delta: float) -> void:
	if _frozen or _player == null or Game.transitioning or get_tree().paused:
		return
	if _exit_cooldown > 0.0:
		_exit_cooldown = maxf(_exit_cooldown - delta, 0.0)
		return
	var x := _player.position.x
	if x <= 0.45:
		Game.go_to(&"gallery", &"from_snow")
	elif x >= 44.2:
		Game.go_to(&"bridge", &"from_snow")


# ---------------------------------------------------------------- 镜头

func _camera() -> void:
	_cam = SliceCam.new()
	add_child(_cam)
	_cam.bind(_player, Rect2(-1.4, -0.55, 46.6, 12.6))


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


# ---------------------------------------------------------------- 材质

## 贴图按真尺度收一遍。rot90 时四张贴图一起转 —— 只转 albedo 会让漫反射横纹、
## 法线竖纹打架，木料看起来像塑料贴膜。
func _pbr(stem: String, uv: float, tint: Color, sat := 1.0, rot90 := false, specular := 0.36, rough := 0.90) -> StandardMaterial3D:
	return Kit3D.pbr_graded(TEX + stem, stem, uv, tint, sat, rot90, specular, rough)


## 室外覆雪材质：底层材质 + 朝上自然积雪，由空间着色器算，不再堆白色方块。
func _snowcapped(base_stem: String, base_uv: float, base_tint: Color, sat := 0.40, cover := 1.0, threshold := 0.34, open_shell := false) -> ShaderMaterial:
	return Kit3D.snow_capped_mat(TEX + base_stem, base_stem, base_uv, base_tint, TEX + "snow_floor", "snow_floor", Color(0.96, 1.0, 1.08), cover, threshold, sat, open_shell)


## 纯雪材质（走地窖那支风化着色器，只是把泛潮/苔痕关掉）。
func _plain(stem: String, uv: float, tint: Color, sat := 1.0, rough := 0.92, open_shell := false) -> ShaderMaterial:
	return Kit3D.cellar_mat(TEX + stem, stem, uv, tint, sat, 0.0, 0.0, 0.0, rough, open_shell)


## 只处理 albedo：去饱和 / 转 90°（木纹顺长边）。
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


func _build_materials() -> void:
	# 雪面：压实雪（走道）+ 浮雪（雪堆/屋檐）。
	_mat["snow"] = _plain("snow_floor", 0.33, Color(0.92, 0.97, 1.05), 0.80, 0.94)
	_mat["powder"] = _plain("snow_02", 0.42, Color(0.74, 0.78, 0.84), 0.80, 0.96)
	# 石基：岩。顶面被雪压着，侧面是暗的 —— 现在积雪交给着色器算。
	_mat["rock"] = _snowcapped("rock_wall_08", 0.30, Color(0.78, 0.84, 0.92), 0.34, 1.0, 0.30)
	_mat["rockface"] = _snowcapped("rock_wall_08", 0.22, Color(0.58, 0.64, 0.72), 0.30, 0.55, 0.62)
	# 小屋：外墙掉漆木板 / 梁 / 灰木地板 / 薄瓦檐。
	_mat["siding"] = _pbr("weathered_plank_siding", 0.70, Color(0.86, 0.88, 0.94), 0.40, false, 0.30, 0.88)
	_mat["peel"] = _pbr("wood_peeling_paint_weathered", 0.70, Color(0.78, 0.80, 0.84), 0.40, false, 0.30, 0.90)
	_mat["plank"] = _pbr("wood_planks_dirt", 0.95, Color(0.78, 0.76, 0.74), 0.55, true, 0.30, 0.88)
	_mat["greyplank"] = _pbr("wood_planks_grey", 0.95, Color(0.92, 0.94, 0.98), 0.60, true, 0.32, 0.86)
	# 屋顶：换成 roof_09（原本闲置），檐上积雪交给覆雪着色器。
	_mat["roof"] = _snowcapped("roof_09", 0.50, Color(0.66, 0.70, 0.76), 0.34, 1.0, 0.20)
	# 枯树皮、桶箱、斧/锈件。
	_mat["bark"] = _pbr("bark_brown_02", 0.55, Color(0.58, 0.58, 0.60), 0.30, false, 0.26, 0.94)
	_mat["barrel"] = _pbr("wood_cabinet_worn_long", 0.80, Color(0.92, 0.92, 0.94), 0.55, true, 0.30, 0.88)
	_mat["crate"] = _pbr("dark_wood", 0.90, Color(0.80, 0.80, 0.82), 0.55, true, 0.30, 0.88)
	# 剖切面以下压暗的石体（贴图收小一档，避免整条走道重复同一段岩层纹理）
	_mat["under"] = _snowcapped("rock_wall_08", 0.52, Color(0.42, 0.47, 0.54), 0.26, 0.0, 0.98)
	# 连续地形用的两张皮：手搓网格没有 UV，全靠三平面世界坐标；双面渲染防绕序翻车。
	_mat["snow_strip"] = _plain("snow_floor", 0.30, Color(1.02, 1.07, 1.15), 0.80, 0.92, true)
	_mat["rock_strip"] = _snowcapped("rock_wall_08", 0.28, Color(0.58, 0.62, 0.68), 0.26, 0.85, 0.42, true)
	# 半埋的石头：雪线以下露一点边，地表才有厚度
	_mat["buried"] = _snowcapped("rock_wall_08", 0.55, Color(0.44, 0.50, 0.58), 0.25, 0.65, 0.44)
	# 冰：檐下冰柱、门口冻住的水。
	_mat["ice"] = _pbr("snow_floor", 0.55, Color(0.66, 0.80, 0.96), 0.30, false, 0.82, 0.26)
	# 小屋里的旧桌面、青木板、麻袋：一间屋子要有人味，全靠这几档换料。
	_mat["table"] = _pbr("wood_table_worn", 0.90, Color(0.78, 0.72, 0.64), 0.50, true, 0.30, 0.88)
	_mat["greenwood"] = _pbr("green_rough_planks", 0.95, Color(0.68, 0.76, 0.72), 0.40, true, 0.28, 0.92)
	_mat["cloth"] = _pbr("fabric_leather_02", 0.85, Color(0.70, 0.66, 0.60), 0.40, false, 0.26, 0.94)
	# 枯草 / 被雪压塌的灌木
	_mat["brush"] = _pbr("leaves_forest_ground", 0.75, Color(0.78, 0.74, 0.62), 0.30, false, 0.24, 0.96)
	# 屋里那块旧地毯（原本闲置的 dirty_carpet）
	_mat["carpet"] = _pbr("dirty_carpet", 0.80, Color(0.62, 0.56, 0.52), 0.34, false, 0.24, 0.96)


## 小树苗：只沿路摆几丛，给近景一点"能长起来的东西"。
## 原来整张图只有六张十几米高的成树，远近全一个尺度 —— 这也是"素材单一"的一部分。
func _load_saplings() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for n in ["pine_sapling_medium_0.png", "fir_sapling_medium_0.png"]:
		var t := load(CUT + n) as Texture2D
		if t:
			out.append(_grade(t, 0.34, false))
	return out


## 地形表面高度（道具、树、石头都要按这个落，不能一律压在 y=0）。
func _on_ground(x: float) -> float:
	return _terrain_y(x)


func _load_pines() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for n in [
		"pine_tree_01_0.png", "pine_tree_01_1.png", "pine_tree_01_2.png",
		"fir_tree_01_0.png", "fir_tree_01_1.png", "fir_tree_01_2.png",
	]:
		var t := load(CUT + n) as Texture2D
		if t:
			# 树牌先去掉照片的绿：青灰剪影，不是鲜绿松。
			out.append(_grade(t, 0.30, false))
	return out


# ---------------------------------------------------------------- 几何工具

## 只留碰撞、把可见网格藏掉（地形换成连续网格后，盒体退成碰撞代理）。
func _hide_mesh(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			c.visible = false
		_hide_mesh(c)


func _blk(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, key: String, node_name: StringName, solid := true, show := true) -> Node3D:
	var xa := minf(x0, x1)
	var xb := maxf(x0, x1)
	var ya := minf(y0, y1)
	var yb := maxf(y0, y1)
	var za := minf(z0, z1)
	var zb := maxf(z0, z1)
	var size := Vector3(maxf(xb - xa, 0.01), maxf(yb - ya, 0.01), maxf(zb - za, 0.01))
	var at := Vector3((xa + xb) * 0.5, (ya + yb) * 0.5, (za + zb) * 0.5)
	var node: Node3D
	if solid:
		node = Kit3D.slab(self, at, size, _mat[key], node_name)
	else:
		var mi := MeshInstance3D.new()
		mi.name = String(node_name)
		var box := BoxMesh.new()
		box.size = size
		mi.mesh = box
		mi.material_override = _mat[key]
		mi.position = at
		add_child(mi)
		node = mi
	if not show:
		_hide_mesh(node)
	return node


## 斜板：从 (x0,y0) 到 (x1,y1) 的可行走面。
func _ramp(x0: float, y0: float, x1: float, y1: float, thick: float, z0: float, z1: float, key: String, node_name: StringName, solid := true, show := true) -> Node3D:
	var a := Vector2(x0, y0)
	var b := Vector2(x1, y1)
	var d := b - a
	var dir := d.normalized()
	var down := Vector2(dir.y, -dir.x)
	var mid := (a + b) * 0.5 + down * thick * 0.5
	var at := Vector3(mid.x, mid.y, (z0 + z1) * 0.5)
	var size := Vector3(d.length(), thick, absf(z1 - z0))
	var angle := atan2(d.y, d.x)
	var node: Node3D
	if solid:
		node = Kit3D.slab(self, at, size, _mat[key], node_name)
		node.rotation.z = angle
	else:
		var mi := MeshInstance3D.new()
		mi.name = String(node_name)
		var box := BoxMesh.new()
		box.size = size
		mi.mesh = box
		mi.material_override = _mat[key]
		mi.position = at
		mi.rotation.z = angle
		add_child(mi)
		node = mi
	if not show:
		_hide_mesh(node)
	return node


## 有机岩石（取代旋转方块 + 顶上盖白方块）。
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
		body.add_child(cs)
		add_child(body)
		return body
	return Kit3D.put_mesh(self, mesh, at, _mat[key], node_name)


## 车削器皿（铁锅、木桶、陶罐、麻袋）。
func _lathe(profile: PackedVector2Array, at: Vector3, key: String, node_name: StringName, segments := 14, wobble_seed := 0, wobble := 0.0) -> MeshInstance3D:
	return Kit3D.put_mesh(self, Kit3D.lathe_mesh(profile, segments, wobble_seed, wobble), at, _mat[key], node_name)


## 鼓包麻袋。
func _sack(at: Vector3, size: float, key: String, node_name: StringName, squash := 1.0) -> void:
	var r := size * 0.5
	var profile := PackedVector2Array([
		Vector2(r * 0.96, 0.0),
		Vector2(r * 1.08, r * 0.5),
		Vector2(r * 0.98, r * 1.1 * squash),
		Vector2(r * 0.55, r * 1.45 * squash),
		Vector2(r * 0.30, r * 1.62 * squash),
		Vector2(r * 0.34, r * 1.72 * squash),
	])
	_lathe(profile, at, key, node_name, 12, int(at.x * 71.0), 0.17)


## 有机雪丘。
func _mound(at: Vector3, radius: float, height: float, node_name: StringName) -> MeshInstance3D:
	return Kit3D.put_mesh(self, Kit3D.mound_mesh(radius, height, int(at.x * 53.0 + at.z * 17.0)), at, _mat["snow"], node_name, false)


# ---------------------------------------------------------------- 连续地形
#
# 室外不再用盒体当地面：所有可见地形是一张按剖面 + 噪声生成的连续网格
# （顶面 / 带噪声的前缘 / 雪线以上是雪、以下是岩），盒体只留作碰撞代理。
# 这样雪坡有脊、前缘不直、雪线是碎的，土地才有厚度。

var _noise := FastNoiseLite.new()
var _fine := FastNoiseLite.new()


func _init_noise() -> void:
	_noise.seed = 7
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.45
	_noise.fractal_octaves = 3
	_noise.fractal_gain = 0.5
	_fine.seed = 19
	_fine.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_fine.frequency = 0.85
	_fine.fractal_octaves = 2


## 设计剖面（和碰撞一致），但把折点全收圆：入口坡末端、雪堆是余弦丘、东端是雪坝。
func _terrain_y(x: float) -> float:
	var y := 0.0
	if x < RAMP_END_X:
		var t := clampf(x / RAMP_END_X, 0.0, 1.0)
		y = ENTRY_Y * (1.0 - sin(t * PI * 0.5))
	if x >= DRIFT_X0 and x <= DRIFT_X2:
		var u := (x - DRIFT_X0) / (DRIFT_X2 - DRIFT_X0)
		y = maxf(y, DRIFT_Y * 0.5 * (1.0 - cos(u * TAU)))
	# 起伏：一级是地形的缓波，一级是雪被的碎面（加起来 ±8cm，脚不会看出来）
	return y + _noise.get_noise_2d(x, 0.0) * 0.055 + _fine.get_noise_2d(x * 0.7, 3.0) * 0.022


func _slope_normal(x: float) -> Vector3:
	var d := 0.2
	var dy := (_terrain_y(x + d) - _terrain_y(x - d)) / (2.0 * d)
	return Vector3(-dy, 1.0, 0.0).normalized()


func _add_quad(st: SurfaceTool, p0: Vector3, n0: Vector3, p1: Vector3, n1: Vector3, p2: Vector3, n2: Vector3, p3: Vector3, n3: Vector3) -> void:
	# 绕序按 Godot 的顺时针正面；反了的话背面会被翻转法线，整片变黑。
	# 必须给 UV：没有 UV 就没有切线，法线贴图会退化成一条条亮暗条纹（以前剖切面就是这么花的）。
	st.set_normal(n0)
	st.set_uv(Vector2(p0.x, p0.y))
	st.add_vertex(p0)
	st.set_normal(n2)
	st.set_uv(Vector2(p2.x, p2.y))
	st.add_vertex(p2)
	st.set_normal(n3)
	st.set_uv(Vector2(p3.x, p3.y))
	st.add_vertex(p3)
	st.set_normal(n0)
	st.set_uv(Vector2(p0.x, p0.y))
	st.add_vertex(p0)
	st.set_normal(n3)
	st.set_uv(Vector2(p3.x, p3.y))
	st.add_vertex(p3)
	st.set_normal(n1)
	st.set_uv(Vector2(p1.x, p1.y))
	st.add_vertex(p1)


## 一段地形网格：x0..x1 之间。
func _terrain_strip(x0: float, x1: float, node_name: StringName) -> void:
	var step := 0.16
	var n := maxi(2, int(ceil((x1 - x0) / step)) + 1)
	var xs := []
	var ys := []
	var zs := []
	var lows := []
	for i in n:
		var t := float(i) / float(n - 1)
		var x := lerpf(x0, x1, t)
		var y := _terrain_y(x)
		xs.append(x)
		ys.append(y)
		# 前缘不是一条直线：整条剖切面在 Z 上带噪声
		zs.append(Z_FRONT + _fine.get_noise_2d(x * 1.3, 5.0) * 0.11)
		# 雪线：雪的可见厚度 14～26cm 之间跳，边界是碎的
		lows.append(y - (0.14 + 0.12 * (0.5 + 0.5 * _fine.get_noise_2d(x * 2.1, 13.0))))
	var z_back := Z_IN - 0.10
	var st_snow := SurfaceTool.new()
	var st_rock := SurfaceTool.new()
	st_snow.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_front := Vector3(0.0, 0.0, 1.0)
	for i in n - 1:
		var ax: float = xs[i]
		var bx: float = xs[i + 1]
		var ay: float = ys[i]
		var by: float = ys[i + 1]
		var az: float = zs[i]
		var bz: float = zs[i + 1]
		var al: float = lows[i]
		var bl: float = lows[i + 1]
		var na := _slope_normal(ax)
		var nb := _slope_normal(bx)
		# 前缘顶点的法线往 +Z 倾一点：顶面和剖切面之间不出现硬折线
		var fa := (na + Vector3(0.0, 0.0, 0.9)).normalized()
		var fb := (nb + Vector3(0.0, 0.0, 0.9)).normalized()
		# 顶面（后 → 前）
		_add_quad(st_snow,
			Vector3(ax, ay, z_back), na,
			Vector3(ax, ay, az), fa,
			Vector3(bx, by, z_back), nb,
			Vector3(bx, by, bz), fb)
		# 雪的前截面（雪线以上，底边往外挑 6cm 当雪檐）
		_add_quad(st_snow,
			Vector3(ax, ay, az), fa,
			Vector3(ax, al, az + 0.06), n_front,
			Vector3(bx, by, bz), fb,
			Vector3(bx, bl, bz + 0.06), n_front)
		# 岩基前截面（雪线以下）
		_add_quad(st_rock,
			Vector3(ax, al, az + 0.06), n_front,
			Vector3(ax, GROUND_BOTTOM, az + 0.02), n_front,
			Vector3(bx, bl, bz + 0.06), n_front,
			Vector3(bx, GROUND_BOTTOM, bz + 0.02), n_front)
	var snow := MeshInstance3D.new()
	snow.name = StringName(String(node_name) + "Snow")
	var snow_mesh := st_snow.commit()
	snow.mesh = snow_mesh
	snow.material_override = _mat["snow_strip"]
	add_child(snow)
	# 碰撞就用这张网格本身：脚踩的就是看见的那个起伏，不再有一层"看不见的斜坡"。
	var body := StaticBody3D.new()
	body.name = StringName(String(node_name) + "Body")
	var shape := CollisionShape3D.new()
	shape.shape = snow_mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)
	var rock := MeshInstance3D.new()
	rock.name = StringName(String(node_name) + "Rock")
	rock.mesh = st_rock.commit()
	rock.material_override = _mat["rock_strip"]
	add_child(rock)

## 斜板下面的填充体：顶端取该级斜面的低边（min），只要「一级落差 ≤ 斜板的竖直厚度」
## 就既不会从坡面顶出来，也不会在剖切面留缝。级数按落差 / 板厚定。
func _ramp_fill(x0: float, y0: float, x1: float, y1: float, bottom: float, z0: float, z1: float, steps: int, key: String, prefix: String) -> void:
	for i in steps:
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var top := minf(lerpf(y0, y1, t0), lerpf(y0, y1, t1))
		_blk(lerpf(x0, x1, t0), lerpf(x0, x1, t1), bottom, top, z0, z1, key, StringName("%s%d" % [prefix, i]))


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


func _cyl(key: String, at: Vector3, radius: float, height: float, node_name: StringName) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = String(node_name)
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.86
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 10
	mi.mesh = cyl
	mi.material_override = _mat[key]
	mi.position = at
	add_child(mi)
	return mi


# ---------------------------------------------------------------- 环境 / 光

func _environment() -> void:
	var world := Kit3D.environment(self, HDRI, Color(0.30, 0.36, 0.44), 0.6, Color(0.14, 0.18, 0.24), 0.006)
	var env := world.environment
	# 远景换成真天空板：开阔夜雪地不能是一条平色地平线。
	# 只给很低的天光能量 —— 天只负责"远处亮一点"，不参与打亮雪面。
	env.background_mode = Environment.BG_SKY
	env.background_energy_multiplier = 0.85
	if env.sky and env.sky.sky_material is PanoramaSkyMaterial:
		(env.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = 0.30
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.34, 0.41, 0.50)
	env.ambient_light_energy = 0.85
	env.ambient_light_sky_contribution = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 1.15
	# 雾当空气：近处清、中景松退后、最远一层化掉。
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.13, 0.17, 0.22)
	env.fog_light_energy = 1.0
	env.fog_density = 0.9
	env.fog_depth_begin = 11.0
	env.fog_depth_end = 29.0
	env.fog_depth_curve = 1.35
	env.fog_sky_affect = 0.92
	env.fog_aerial_perspective = 0.0
	env.fog_sun_scatter = 0.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.014
	env.volumetric_fog_albedo = Color(0.58, 0.64, 0.70)
	env.volumetric_fog_emission = Color(0.014, 0.018, 0.024)
	env.volumetric_fog_emission_energy = 1.0
	env.volumetric_fog_anisotropy = 0.30
	env.volumetric_fog_length = 80.0
	env.volumetric_fog_ambient_inject = 0.35
	env.volumetric_fog_gi_inject = 0.15
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_sky_affect = 0.0
	env.ssao_enabled = true
	env.ssao_intensity = 1.3
	env.ssao_radius = 1.2
	env.ssil_enabled = true
	env.ssil_radius = 2.4
	env.ssil_intensity = 0.5
	env.glow_enabled = true
	env.glow_intensity = 0.30
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.82
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.04
	env.adjustment_color_correction = _tonal_curve()


## 逐通道曲线：暗部抬青蓝、亮部收红 —— 整帧一层冷青灰。
func _tonal_curve() -> ImageTexture:
	var img := Image.create(256, 1, false, Image.FORMAT_RGBA8)
	for i in 256:
		var x := float(i) / 255.0
		var shadow := pow(1.0 - x, 2.2)
		var high := pow(x, 2.4)
		var r := clampf(x * (1.0 - 0.04 * high) + 0.010 * shadow, 0.0, 1.0)
		var g := clampf(x + 0.008 * shadow, 0.0, 1.0)
		var b := clampf(x * (1.0 + 0.03 * shadow) + 0.006 * shadow, 0.0, 1.0)
		img.set_pixel(i, 0, Color(r, g, b, 1.0))
	return ImageTexture.create_from_image(img)


func _lights() -> void:
	# 冷夜：月光从背后（−Z）压过来 —— 雪面亮、松是剪影、石基正面是暗的。
	var moon := Kit3D.moon(self, 1.15, Color(0.62, 0.72, 0.90), Vector3(-24, 196, 0))
	moon.light_volumetric_fog_energy = 0.25
	moon.directional_shadow_max_distance = 60.0
	moon.shadow_blur = 0.5
	# 剖切面朝 +Z，补一盏不投影的冷填充，石基与雪堆的体块才读得出来。
	var front := DirectionalLight3D.new()
	front.name = "FrontFill"
	front.rotation_degrees = Vector3(-40, 4, 0)
	front.light_color = Color(0.50, 0.58, 0.70)
	front.light_energy = 0.52
	front.shadow_enabled = false
	add_child(front)
	# 左口：地窖口漏出来的一点冷光，进门那段比雪地暗。
	var mouth := SpotLight3D.new()
	mouth.name = "CellarMouth"
	mouth.position = Vector3(-1.2, 3.4, -1.0)
	add_child(mouth)
	mouth.look_at(Vector3(5.0, 0.6, -1.0), Vector3.UP)
	mouth.light_color = Color(0.60, 0.70, 0.90)
	mouth.light_energy = 3.2
	mouth.spot_range = 9.0
	mouth.spot_angle = 30.0
	mouth.spot_attenuation = 1.1
	mouth.shadow_blur = 0.6
	mouth.light_volumetric_fog_energy = 0.8
	# 雪地贴地的一点冷反光，别让人在黑里瞎走
	var bounce := Kit3D.omni(self, Vector3(14.0, 2.8, -1.9), Color(0.66, 0.74, 0.88), 0.16, 14.0)
	bounce.name = "SnowBounce"
	bounce.shadow_enabled = false
	bounce.light_volumetric_fog_energy = 0.25
	var bounce2 := Kit3D.omni(self, Vector3(34.0, 2.8, -1.9), Color(0.66, 0.74, 0.88), 0.14, 12.0)
	bounce2.name = "SnowBounceB"
	bounce2.shadow_enabled = false
	bounce2.light_volumetric_fog_energy = 0.2
	# 破屋关着，窗缝漏一点暖，当作雪原上的路标，不是屋里的灯。
	var win := Kit3D.omni(self, Vector3(36.2, 1.7, -1.6), Color(1.0, 0.70, 0.40), 0.85, 5.0)
	win.name = "HutWindowGlow"
	win.shadow_enabled = false
	win.light_volumetric_fog_energy = 0.28
	_emit(Vector3(36.2, 1.65, -1.18), Vector3(0.22, 0.16, 0.04), Color(1.0, 0.66, 0.36), 0.7, &"HutWinEmit")
	var spill := SpotLight3D.new()
	spill.name = "HutWindowSpill"
	spill.position = Vector3(36.2, 2.1, -0.6)
	add_child(spill)
	spill.look_at(Vector3(36.2, 0.2, 0.8), Vector3.UP)
	spill.light_color = Color(1.0, 0.74, 0.48)
	spill.light_energy = 3.4
	spill.spot_range = 7.0
	spill.spot_angle = 32.0
	spill.spot_attenuation = 1.2
	spill.shadow_enabled = true
	spill.shadow_blur = 0.7
	spill.light_volumetric_fog_energy = 0.55
	# 雪夜飘雪 + 月下的雪面微尘：室外必须有粒子，静态几何怎么摆都"死"。
	Kit3D.snow_particles(self, Vector3(20.0, 6.0, -1.0), Vector3(24.0, 3.0, 5.0), 150)
	Kit3D.snow_particles(self, Vector3(38.0, 4.5, -1.0), Vector3(12.0, 2.4, 4.0), 70)
	Kit3D.dust_particles(self, Vector3(36.8, 2.6, -1.4), Vector3(2.4, 1.6, 0.8), 26, Color(1.0, 0.80, 0.54, 0.30))


# ---------------------------------------------------------------- 地面 / 石基

func _ground() -> void:
	# 可见地形和碰撞是同一张连续网格（顶面带噪声，前缘带雪檐，雪线以上雪、以下岩）。
	_terrain_strip(0.06, 47.0, &"Terrain")
	# 门槛那一小块（地形网格从 x=0.06 起，门洞底下要托住）
	_blk(-2.0, 0.5, ENTRY_Y - 0.5, ENTRY_Y - 0.02, Z_IN, Z_FRONT, "under", &"MouthFloor", true, false)
	# 东端通向断桥西岸（开放通道，不再用雪坝阻挡）
	_blk(43.8, 47.6, -1.6, -0.02, Z_IN, Z_FRONT + 0.3, "snow", &"EastPassFloor", true, false)
	# 远一点的地面：背景雪原（压低 7cm，让近处地形压在上面，接缝不生硬）
	_blk(-8.0, 60.0, -1.42, -0.07, -34.0, -2.9, "snow", &"BackField", false)
	# 更深的土体：一直填到画面下沿，剖切面变薄以后下面不是空的
	_blk(-8.0, 60.0, -7.0, -1.39, -34.0, -2.9, "under", &"BackFieldMass", false)


func _entry() -> void:
	# 入口缓坡的碰撞与形状由上方的连续地形网格担任，这里只留建筑：
	# 门洞两侧与上方的石壁（2D LeftLintel 6400..6580 @ 3540..4160 → Y 10.6..4.4）
	_blk(-1.6, 1.8, 4.4, 10.6, Z_OUT, Z_FRONT + 0.4, "rockface", &"LeftLintel")
	_blk(-1.6, 0.0, ENTRY_Y, 4.4, Z_OUT, Z_FRONT + 0.4, "rockface", &"LeftJamb")
	_blk(-1.6, 1.8, 10.6, 12.0, Z_OUT, Z_FRONT + 0.4, "powder", &"LeftLintelSnow", false)
	# 门洞里的黑（地窖那头）
	_blk(-1.55, -0.02, ENTRY_Y, 4.4, Z_OUT + 0.02, Z_IN + 0.02, "under", &"MouthDark", false)
	# 门楣下的木过梁（旧的）
	_blk(0.0, 1.9, 4.28, 4.46, -2.9, 0.9, "plank", &"MouthBeam")
	# 左边界（不让走出切片）
	_blk(-2.2, -1.6, GROUND_BOTTOM, 12.0, Z_OUT, Z_FRONT + 0.4, "rockface", &"LeftWall")


## 雪堆的形状已经在 _terrain_y 里（余弦丘），这里只补零散的被雪压住的东西。
## 雪堆的形状已经在 _terrain_y 里（余弦丘），这里补的是"被雪压住的零碎"：
## 路两侧的雪埂、坡脊上的风成雪檐、半埋的栅栏柱、界石、枯灌木。全部按地形高度落。
func _drifts() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	# 路两侧的雪埂：贴着走带边缘堆起来的一道低雪坎（有机丘，不是圆饼）
	for i in 9:
		var x := 1.6 + float(i) * 4.6 + rng.randf_range(-0.5, 0.5)
		var r := rng.randf_range(0.42, 0.72)
		_mound(Vector3(x, _on_ground(x) - 0.06, rng.randf_range(-2.35, -1.75)), r, rng.randf_range(0.16, 0.30), StringName("Drift%d" % i))
	# 坡脊上的风成雪檐：几段短雪埂顺着坡脊接，别用一整根直条（会浮在坡上）
	for i in 4:
		var x := 13.2 + float(i) * 1.55
		_mound(Vector3(x + 0.8, _on_ground(x + 0.8) - 0.10, -1.1), 0.92, 0.20, StringName("CrestLip%d" % i))
	# 半埋的栅栏：从小屋那头一路歪歪扭扭地过来，是最省事的"路标"。
	# 每一根横杆都按两端地形高度斜着接（直接拉一条 6 米长直杆会浮在坡上面）。
	var fence_x := []
	for i in 10:
		fence_x.append(2.6 + float(i) * 2.30)
	for i in fence_x.size():
		var x: float = fence_x[i]
		var base := _on_ground(x)
		var post := _blk(x - 0.07, x + 0.07, base - 0.28, base + 1.12, -2.48, -2.24, "plank", StringName("FencePost%d" % i), false)
		post.rotation_degrees = Vector3(0, 0, rng.randf_range(-5, 5))
		if i + 1 < fence_x.size():
			var x2: float = fence_x[i + 1]
			var b2 := _on_ground(x2)
			_ramp(x + 0.06, base + 0.62, x2 - 0.06, b2 + 0.62, 0.09, -2.44, -2.28, "plank", StringName("FenceRail%d" % i), false)
			_ramp(x + 0.06, base + 0.24, x2 - 0.06, b2 + 0.24, 0.08, -2.44, -2.30, "plank", StringName("FenceRailLow%d" % i), false)
	# 栅栏尽头的雪堆：把"这条路到这里为止"讲清楚
	_mound(Vector3(26.9, _on_ground(26.6) - 0.12, -2.1), 1.35, 0.52, &"FenceDrift")


## 雪里露出来的岩层：三个石头簇 + 两块更远的大石。
## 室外最怕"一马平川的雪坡"，岩层是唯一能把地面读成地形的东西。
## 石头全部换成有机岩网格；顶上那层白方块由覆雪着色器接管，表面不再有硬矩形接缝。
func _outcrops() -> void:
	var clusters := [
		[6.4, 2, 0.55, -2.30],
		[19.6, 3, 0.75, -2.05],
		[29.4, 2, 0.60, -2.20],
	]
	for c in clusters:
		var x0: float = c[0]
		var count: int = c[1]
		var size: float = c[2]
		var z: float = c[3]
		for i in count:
			var x := x0 + float(i) * size * 1.15 - size * 0.55
			var s := size * (0.7 + 0.3 * float(i))
			var base := _on_ground(x)
			_rock(Vector3(x, base + s * 0.30, z), Vector3(s * 2.0, s * 1.7, s * 1.6), "rock", StringName("Outcrop%d_%d" % [int(x0 * 10.0), i]), int(x0 * 131.0) + i, 0.34, false)
	# 中景两块大石：拉开第二层深度（放远一点、用亮一档的岩，别在角色背后立一堵黑墙）
	for i in 2:
		var x := 12.0 + float(i) * 17.0
		var s := 1.25 + float(i) * 0.2
		_rock(Vector3(x, s * 0.30, -5.7), Vector3(s * 2.0, s * 2.2, s * 1.7), "rock", StringName("MidBoulder%d" % i), 8801 + i, 0.30, false, false)
	_cut_face()


## 剖切面（地面正面的那堵土墙）以前是一整片深色贴图，占了画面下半幅却什么都不讲。
## 这一段往土里塞石头、贴土层、垂几条根 —— 让它读成"很厚的土"，而不是一堵墙。
func _cut_face() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	for i in 9:
		var x := 1.2 + float(i) * 4.6 + rng.randf_range(-0.8, 0.8)
		var top := _on_ground(x) - rng.randf_range(0.20, 1.35)
		var s := rng.randf_range(0.30, 0.62)
		_rock(Vector3(x, top + s * 0.62, 1.06), Vector3(s * 2.0, s * 1.5, s * 0.55), "rock", StringName("FaceRock%d" % i), 9301 + i, 0.44, false, false)
	# 两道土层线（压暗的一薄层，横向拉开"沉积"的感觉）
	for i in 2:
		var y := -0.9 - float(i) * 1.25
		_blk(-1.5, 46.0, y, y + 0.16, 0.97, 1.01, "under", StringName("Strata%d" % i), false)
	# 雪线垂下来的草根：换成扫掠出来的弯根，不再是竖直细条
	for i in 7:
		var x := 2.4 + float(i) * 6.2 + rng.randf_range(-0.6, 0.6)
		var top := _on_ground(x) - 0.05
		var h := rng.randf_range(0.5, 1.5)
		var pts := PackedVector3Array()
		var radii := PackedFloat32Array()
		for k in 4:
			var t := float(k) / 3.0
			pts.append(Vector3(x + sin(t * 2.4 + x) * 0.06, top - h * t, 1.02))
			radii.append(lerpf(0.030, 0.010, t))
		Kit3D.put_mesh(self, Kit3D.tapered_limb_mesh(pts, radii, 6), Vector3.ZERO, _mat["bark"], StringName("FaceRoot%d" % i), false)
	# 剖切面越往下越沉进暗部：眼睛应该停在雪线上，而不是盯着半屏土
	Kit3D.grad_quad(self, Vector3(20.0, -1.30, 1.14), Vector2(64.0, 2.9), Color(0.010, 0.014, 0.020), 0.62, false)


func _tree() -> void:
	# 枯树（2D DeadTree 8960..9080 @ 3000..4424）。
	# 以前是一根 1.2×17 m 的直角木柱 —— 真正的"积木树"。
	# 现在用扫掠网格长出来：弯曲主干 + 4 条扎进雪地的板根 + 3 根分叉断枝。
	var base := Vector3(TREE_X, 0.0, -2.30)
	var trunk := PackedVector3Array([
		base,
		base + Vector3(0.05, 3.2, 0.02),
		base + Vector3(-0.08, 6.4, -0.03),
		base + Vector3(0.06, 9.4, 0.04),
		base + Vector3(-0.04, 12.6, 0.00),
		base + Vector3(0.10, 16.0, -0.05),
	])
	var trunk_r := PackedFloat32Array([0.62, 0.55, 0.47, 0.40, 0.32, 0.20])
	var trunk_mesh := MeshInstance3D.new()
	trunk_mesh.name = "DeadTreeTrunk"
	trunk_mesh.mesh = Kit3D.tapered_limb_mesh(trunk, trunk_r, 10, 3311, 0.16)
	trunk_mesh.material_override = _mat["bark"]
	add_child(trunk_mesh)
	var trunk_body := StaticBody3D.new()
	trunk_body.name = "DeadTree"
	trunk_body.position = base
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 16.0, 0.9)
	cs.shape = box
	cs.position = Vector3(0.0, 8.0, 0.0)
	trunk_body.add_child(cs)
	add_child(trunk_body)
	# 四条板根：从树干基部斜插进雪里
	for i in 4:
		var ang := -PI * 0.75 + float(i) * (PI * 0.5)
		var dir := Vector3(cos(ang), 0.0, sin(ang) * 0.55)
		var pts := PackedVector3Array([
			base + Vector3(0, 0.85, 0),
			base + dir * 0.55 + Vector3(0, 0.42, 0),
			base + dir * 1.15 + Vector3(0, 0.06, 0),
		])
		var radii := PackedFloat32Array([0.28, 0.16, 0.05])
		Kit3D.put_mesh(self, Kit3D.tapered_limb_mesh(pts, radii, 7, 3400 + i, 0.22), Vector3.ZERO, _mat["bark"], StringName("DeadTreeRoot%d" % i))
	# 三根分叉断枝
	var branches := [
		[Vector3(0.0, 5.6, 0.0), Vector3(-2.2, 8.4, 0.5), Vector3(-3.4, 10.2, 0.9)],
		[Vector3(0.1, 8.2, -0.1), Vector3(1.9, 10.6, -0.6), Vector3(3.1, 12.4, -1.0)],
		[Vector3(0.05, 11.4, 0.0), Vector3(-1.6, 13.2, 0.4), Vector3(-2.4, 14.6, 0.8)],
	]
	for i in branches.size():
		var b: Array = branches[i]
		var pts := PackedVector3Array([
			base + (b[0] as Vector3),
			base + (b[1] as Vector3),
			base + (b[2] as Vector3),
		])
		var radii := PackedFloat32Array([0.22, 0.12, 0.04])
		Kit3D.put_mesh(self, Kit3D.tapered_limb_mesh(pts, radii, 7, 3500 + i, 0.20), Vector3.ZERO, _mat["bark"], StringName("DeadBranch%d" % i))
	# 根球处的积雪
	_mound(base + Vector3(0.0, -0.04, 0.10), 1.30, 0.30, &"TreeSnowFoot")
	# 倒下的另一半树干
	var fallen := _blk(TREE_X - 2.60, TREE_X - 0.20, 0.0, 0.40, -2.40, -1.20, "bark", &"FallenTrunk", true, 0.10)
	fallen.rotation_degrees = Vector3(0, 0, -6)
	# 地上的一圈落枝
	for i in 3:
		var pts := PackedVector3Array([
			Vector3(TREE_X + 0.9, 0.06, -2.10),
			Vector3(TREE_X + 1.3 + float(i) * 0.2, 0.05, -2.00),
			Vector3(TREE_X + 1.9 + float(i) * 0.3, 0.04, -1.92),
		])
		var radii := PackedFloat32Array([0.055, 0.040, 0.022])
		Kit3D.put_mesh(self, Kit3D.tapered_limb_mesh(pts, radii, 5, 3600 + i, 0.18), Vector3.ZERO, _mat["bark"], StringName("TreeDebris%d" % i), false)


func _hut() -> void:
	# 破屋是雪原外景：坐在走带后面，实墙关着。人从屋前雪地路过，不进屋。
	var zf := -1.22
	var zb := -3.58
	_blk(HUT_X0, HUT_X1, GROUND_BOTTOM, 0.0, zb, zf, "under", &"HutFill")
	_blk(HUT_X0, HUT_X1, 0.0, 4.6, zb, zb + 0.22, "siding", &"HutBack")
	_blk(HUT_X0 + 0.25, HUT_X1 - 0.25, 0.0, 1.28, zb + 0.22, zb + 0.28, "peel", &"HutWainscot", false)
	_blk(HUT_X0, HUT_X0 + 0.28, 0.0, 4.6, zb, zf, "siding", &"HutLeft")
	_blk(HUT_X1 - 0.28, HUT_X1, 0.0, 4.6, zb, zf, "siding", &"HutRight")
	_blk(HUT_X0, HUT_X1, 0.0, 4.6, zf - 0.14, zf, "siding", &"HutFront")
	_blk(33.05, 34.12, 0.02, 2.38, zf - 0.02, zf + 0.06, "plank", &"HutDoor", false)
	_blk(32.96, 33.05, 0.0, 2.48, zf - 0.04, zf + 0.07, "plank", &"HutJambL", false)
	_blk(34.12, 34.22, 0.0, 2.48, zf - 0.04, zf + 0.07, "plank", &"HutJambR", false)
	_blk(35.55, 36.85, 1.15, 2.22, zf - 0.02, zf + 0.04, "plank", &"HutWinFrame", false)
	_blk(35.62, 36.78, 1.22, 2.15, zf + 0.02, zf + 0.03, "bark", &"HutWin", false)
	_ramp(32.4, 5.9, 41.3, 3.9, 0.14, zb - 0.2, zf + 0.25, "roof", &"Eave")
	var chim := PackedVector3Array([
		Vector3(37.9, 4.3, -2.45),
		Vector3(37.9, 5.6, -2.45),
		Vector3(37.92, 6.4, -2.45),
	])
	Kit3D.put_mesh(self, Kit3D.tapered_limb_mesh(chim, PackedFloat32Array([0.115, 0.105, 0.10]), 8, 4701, 0.03), Vector3.ZERO, _mat["bark"], &"HutChimney")
	var cap_profile := PackedVector2Array([
		Vector2(0.20, 0.0),
		Vector2(0.22, 0.03),
		Vector2(0.10, 0.10),
		Vector2(0.0, 0.11),
	])
	_lathe(cap_profile, Vector3(37.92, 6.4, -2.45), "bark", &"HutChimneyCap", 10)
	_mound(Vector3(HUT_X0 + 0.35, -0.02, zf + 0.55), 0.85, 0.16, &"HutSill")
	_mound(Vector3(HUT_X1 - 0.4, -0.02, zf + 0.4), 0.70, 0.12, &"HutEastDrift")
	Kit3D.prop(self, "wooden_crate_01", Vector3(34.7, 0.0, zf + 0.35), 18.0, 0.85, "HutCrateOut")
	Kit3D.prop(self, "wooden_lantern_01", Vector3(32.55, 0.0, zf + 0.28), 15.0, 1.0, "HutLanternOut")


func _backdrop() -> void:
	if _pines.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	# 树根一律踩在背景雪原的表面上（BackField 顶面 = −0.07），再往下埋 0.25 m、
	# 根部补一圈雪堆 + 脚下一块接触暗部 —— 以前它们只是浮在雪面上的一片纸。
	var ground := -0.07
	# 近层：退到 9 米外、压低到 7～10.5 米 —— 太近太高的成树会把画面切成几根黑杆，
	# 树冠全在框外。这一层要的是"能看见一整棵树"。
	for i in 7:
		var x := 2.0 + float(i) * 6.2 + rng.randf_range(-1.0, 1.0)
		Kit3D.pine(self, _pines[i % _pines.size()], Vector3(x, ground, rng.randf_range(-9.8, -8.6)), rng.randf_range(7.0, 10.5), true, Color(0.56, 0.63, 0.65), true,
			_mat["snow"], 0.62, 0.25, 1.05)
	# 中层：压暗一档
	for i in 12:
		var x := -4.0 + float(i) * 4.4 + rng.randf_range(-1.2, 1.2)
		Kit3D.pine(self, _pines[(i + 2) % _pines.size()], Vector3(x, ground, rng.randf_range(-14.0, -11.5)), rng.randf_range(10.0, 14.0), true, Color(0.38, 0.45, 0.49), true,
			_mat["snow"], 0.55, 0.25, 0.85)
	# 远层：剪影，几乎只剩灰
	for i in 16:
		var x := -8.0 + float(i) * 3.6 + rng.randf_range(-1.4, 1.4)
		Kit3D.pine(self, _pines[i % _pines.size()], Vector3(x, ground, rng.randf_range(-19.0, -16.0)), rng.randf_range(14.0, 20.0), false, Color(0.26, 0.32, 0.37), false,
			_mat["snow"], 0.45, 0.20, 0.60)
	# 树苗：沿路边、贴着走带后沿摆几丛，近景才有尺度对比
	if not _saplings.is_empty():
		for i in 10:
			var x := 1.8 + float(i) * 3.8 + rng.randf_range(-0.4, 0.4)
			var s := 1.15 + rng.randf_range(0.0, 1.1)
			Kit3D.pine(self, _saplings[i % _saplings.size()], Vector3(x, ground + 0.02, rng.randf_range(-2.65, -2.05)), s, i % 2 == 0, Color(0.46, 0.54, 0.56), true,
				_mat["snow"], 0.34, 0.06, 0.55)
	# 枯立木：和松杉错开，雪原不是单一树种。
	for i in 8:
		var x := 0.8 + float(i) * 5.2 + rng.randf_range(-0.9, 0.9)
		_snag(Vector3(x, ground, rng.randf_range(-8.4, -4.6)), rng.randf_range(3.2, 7.4), 7701 + i, "Snag%d" % i)
	for i in 12:
		var x := 1.4 + float(i) * 3.5 + rng.randf_range(-0.5, 0.5)
		_shrub(Vector3(x, _on_ground(x), rng.randf_range(-2.85, -2.20)), 7801 + i, "FarShrub%d" % i)
	# 更远一层剪影松，把地平线填实。
	for i in 18:
		var x := -10.0 + float(i) * 3.2 + rng.randf_range(-1.2, 1.2)
		Kit3D.pine(self, _pines[(i + 4) % _pines.size()], Vector3(x, ground, rng.randf_range(-24.0, -20.5)), rng.randf_range(16.0, 24.0), false, Color(0.18, 0.23, 0.28), false,
			_mat["snow"], 0.36, 0.16, 0.42)
	_ridges()


## 三层远景山脊：近的偏灰蓝，远的偏青，最后化进天空。
## 每层是一张沿 X 的锯齿山线薄板，比"一整块雪色长方体"能读出地形起伏。
func _ridges() -> void:
	var layers := [
		# [z, 基准高度, 峰高, seed, 颜色, 段数]
		[-11.2, 0.45, 1.9, 8793, Color(0.34, 0.40, 0.46), 72],
		[-13.5, 0.35, 2.6, 8801, Color(0.30, 0.37, 0.43), 64],
		[-19.0, 0.15, 4.2, 8807, Color(0.24, 0.31, 0.38), 56],
		[-26.0, -0.20, 6.0, 8819, Color(0.19, 0.26, 0.33), 48],
		[-33.0, -0.45, 7.6, 8827, Color(0.14, 0.20, 0.27), 40],
	]
	for i in layers.size():
		var L: Array = layers[i]
		var mi := MeshInstance3D.new()
		mi.name = StringName("FarRidge%d" % i)
		mi.mesh = Kit3D.ridge_mesh(-24.0, 78.0, L[1], L[2], L[3], L[5])
		mi.material_override = Kit3D.silhouette_mat(L[4])
		mi.position = Vector3(0.0, 0.0, L[0])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _foreground() -> void:
	# 前景 Z≈+1.7～+2.3：雪岩、断栅。只压画面边角，不挡走带。
	for x in [7.4, 20.6, 33.8]:
		_rock(Vector3(x, -0.36, 1.98), Vector3(1.9, 2.1, 0.72), "rock", StringName("FgRock%d" % int(x * 10.0)), int(x * 97.0), 0.30, false, false)
	# 断栅：两根斜柱 + 一根塌下的横杆
	_blk(15.6, 15.72, -1.4, 1.2, 1.88, 2.02, "plank", &"FgFenceA", true, 0.01)
	var rail_lean := _blk(15.66, 15.78, -1.4, 1.06, 1.86, 2.04, "plank", &"FgFenceB")
	rail_lean.rotation_degrees = Vector3(0, 0, 13)
	_blk(15.5, 16.9, 0.86, 0.98, 1.90, 1.98, "plank", &"FgFenceRail", false, 0.01)
	# 前景倒木：横在前面的一根粗枝（扫掠树干，不再是圆柱）。收短一点，
	# 别和剖切面连成一条又宽又暗的横带。
	var log := Kit3D.put_mesh(self, Kit3D.tapered_limb_mesh(
		PackedVector3Array([Vector3(24.6, -0.78, 1.90), Vector3(26.3, -0.80, 1.90), Vector3(28.0, -0.76, 1.90)]),
		PackedFloat32Array([0.17, 0.20, 0.15]), 9, 6101, 0.14), Vector3.ZERO, _mat["bark"], &"FgFallenLog")
	log.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mound(Vector3(26.3, -0.86, 1.90), 0.72, 0.14, &"FgLogSnow")
	# 前景雪块：比别的岩块更近一层，正好在画面角落做暗部
	for x in [11.2, 39.0]:
		_rock(Vector3(x, -0.48, 2.05), Vector3(2.0, 2.1, 0.62), "rock", StringName("FgSnowRock%d" % int(x * 10.0)), int(x * 89.0) + 7, 0.28, false, false)
	# 顶部暗影垂枝画框（呼应《终焉之莉莉丝》空间纵深，位于高空绝不遮挡走带）
	Kit3D.fg_overhang_branch(self, Vector3(4.5, 6.8, 2.28), 4.8, 1.0, _mat["bark"], 6801, &"FgTopBranchA")
	Kit3D.fg_overhang_branch(self, Vector3(28.0, 6.7, 2.30), 5.2, -1.0, _mat["bark"], 6802, &"FgTopBranchB")
	Kit3D.fg_overhang_branch(self, Vector3(43.5, 6.5, 2.25), 4.4, -1.0, _mat["bark"], 6803, &"FgTopBranchC")


func _props() -> void:
	# 雪里露出来的东西：半埋的木箱、断枝、石头。全部按地形高度落 —— 压在 y=0
	# 会让雪坡上的道具整块埋进地里。
	var crate_x := 11.6
	var crate_base := _on_ground(crate_x)
	var crate := _blk(crate_x, crate_x + 0.8, crate_base - 0.22, crate_base + 0.42, -2.90, -1.90, "crate", &"BuriedCrate", true, 0.025)
	crate.rotation_degrees = Vector3(0, 0, -9)
	_mound(Vector3(crate_x + 0.85, crate_base - 0.14, -2.35), 0.58, 0.16, &"BuriedCrateSnow")
	Kit3D.put_mesh(self, Kit3D.tapered_limb_mesh(
		PackedVector3Array([Vector3(21.6, _on_ground(21.6) + 0.14, -2.2), Vector3(22.6, _on_ground(22.6) + 0.16, -2.2), Vector3(23.7, _on_ground(23.7) + 0.12, -2.18)]),
		PackedFloat32Array([0.11, 0.13, 0.09]), 7, 6201, 0.14), Vector3.ZERO, _mat["bark"], &"FallenBranch")
	# 路边的散石（贴着走带后沿，不挡路）
	for i in 6:
		var x := 2.4 + float(i) * 6.6
		var base := _on_ground(x)
		var s := 0.30 + 0.10 * float(i % 3)
		_rock(Vector3(x + s, base + s * 0.30, -2.20), Vector3(s * 2.0, s * 1.7, s * 1.7), "rock", StringName("Rock%d" % i), 6301 + i, 0.40)
	# 一块指路的界石（地窖那头走过来的第一件"人造物"）
	var stone_x := 8.40
	var stone_base := _on_ground(stone_x)
	var marker := _blk(stone_x, stone_x + 0.42, stone_base - 0.25, stone_base + 1.35, -2.15, -1.75, "rockface", &"Waystone", true, 0.03)
	marker.rotation_degrees = Vector3(0, 0, 3)
	_mound(Vector3(stone_x + 0.21, stone_base + 1.28, -1.95), 0.34, 0.13, &"WaystoneSnow")
	# 路边枯灌木：几丛不同高度，不要两坨一模一样。
	for i in 6:
		var x := 4.2 + float(i) * 5.6
		_shrub(Vector3(x, _on_ground(x), -2.32), 6400 + i, "PathBrush%d" % i)
	# 倒地的细枯枝
	for i in 4:
		var x := 5.5 + float(i) * 7.2
		var y := _on_ground(x) + 0.04
		Kit3D.put_mesh(self, Kit3D.tapered_limb_mesh(
			PackedVector3Array([Vector3(x, y, -2.05), Vector3(x + 0.85, y + 0.02, -2.00), Vector3(x + 1.55, y, -1.94)]),
			PackedFloat32Array([0.045, 0.032, 0.014]), 5, 6500 + i, 0.16), Vector3.ZERO, _mat["bark"], StringName("PathStick%d" % i), false)


func _snag(at: Vector3, height: float, seed_val: int, node_name: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lean := rng.randf_range(-0.6, 0.6)
	Kit3D.put_mesh(self, Kit3D.tapered_limb_mesh(
		PackedVector3Array([
			at,
			at + Vector3(lean * 0.28, height * 0.38, 0.02),
			at + Vector3(lean * 0.62, height * 0.72, -0.03),
			at + Vector3(lean, height, 0.0),
		]),
		PackedFloat32Array([0.13 * height / 5.5, 0.09 * height / 5.5, 0.055 * height / 5.5, 0.022]),
		7, seed_val, 0.16), Vector3.ZERO, _mat["bark"], StringName(node_name), false)
	var bdir := -1.0 if lean > 0.0 else 1.0
	Kit3D.put_mesh(self, Kit3D.tapered_limb_mesh(
		PackedVector3Array([
			at + Vector3(lean * 0.42, height * 0.50, 0.0),
			at + Vector3(lean * 0.42 + bdir * 0.6, height * 0.66, 0.10),
			at + Vector3(lean * 0.42 + bdir * 1.05, height * 0.76, 0.16),
		]),
		PackedFloat32Array([0.042, 0.024, 0.009]),
		5, seed_val + 3, 0.18), Vector3.ZERO, _mat["bark"], StringName(node_name + "B"), false)
	_mound(at + Vector3(0.0, -0.02, 0.0), 0.40, 0.11, StringName(node_name + "Snow"))


func _shrub(at: Vector3, seed_val: int, prefix: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i in 6:
		var lean := rng.randf_range(-0.34, 0.34)
		var h := rng.randf_range(0.28, 0.95)
		Kit3D.put_mesh(self, Kit3D.tapered_limb_mesh(
			PackedVector3Array([
				at + Vector3(rng.randf_range(-0.10, 0.10), -0.02, rng.randf_range(-0.08, 0.08)),
				at + Vector3(lean * 0.4, h * 0.45, rng.randf_range(-0.05, 0.05)),
				at + Vector3(lean, h, rng.randf_range(-0.04, 0.04)),
			]),
			PackedFloat32Array([0.024, 0.014, 0.005]),
			5, seed_val + i, 0.20), Vector3.ZERO, _mat["bark"], StringName("%s%d" % [prefix, i]), false)
	_mound(at, 0.34, 0.09, StringName("%sSnow" % prefix))


## 截图用（环境变量触发）
func _shot() -> void:
	var hud := get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	var pause := get_node_or_null(^"Pause")
	if pause:
		pause.visible = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.tools"))
	var frames := [
		[6.0, 0.2, "snow_entry.png"],
		[16.0, 0.4, "snow_drift.png"],
		[TREE_X, 0.2, "snow_tree.png"],
		[36.4, 0.2, "snow_hut.png"],
	]
	for _warm in 10:
		await get_tree().process_frame
	for item in frames:
		freeze_at(float(item[0]), float(item[1]))
		for _wait in 8:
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
