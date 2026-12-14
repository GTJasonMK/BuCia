extends CharacterBody3D
## 侧视用的 2D 人。身体锁在一条深度上，镜头从侧面看。

const SPEED := 4.4
const JUMP := 7.4
const GRAVITY := 22.0
const DEPTH := 0.55
const FLY_SPEED := 8.6
const DASH_SPEED := 11.0
const DASH_TIME := 0.18
const DASH_CD := 0.55
const CHEAT := "ohdudeb"

## 立绘不吃灯，但按"离哪个光区近"轻微换色，人才像站在这个光里。
## [锚点, 该光区的色偏, 影响半径]；房间脚本可以整套换掉（雪原几乎没有暖光）。
const BASE_TINT := Color(0.70, 0.72, 0.76)
## 房间可以换底色。地窖把人提亮，她才像那团光的中心。
var base_tint := BASE_TINT

var light_zones := [
	[Vector3(3.6, 1.6, 0.0), Color(0.74, 0.83, 1.04), 5.5],    # 木梯口冷光柱
	[Vector3(6.9, 2.2, -1.2), Color(1.10, 0.93, 0.72), 3.4],   # 木搁板上的油灯
	[Vector3(18.9, 4.2, -0.8), Color(1.08, 0.93, 0.74), 4.2],  # 休息石台的灯
	[Vector3(64.0, 2.4, -1.0), Color(0.82, 0.90, 1.06), 8.0],  # 出口门洞的雪光
]
## 掉出切片后的回位点，房间脚本按自己的落地高度改。
var spawn_point := Vector3(5.2, 0.4, DEPTH)
## 可选的自定义防掉出阈值（NaN 表示沿用默认 spawn_point 相对值，避免宽地图或竖井误触发回拉）。
var min_safe_y := -99999.0
var min_safe_x := -99999.0
var max_safe_x := 99999.0
var facing := 1
var spirit_cooldown := 0.0
var noclip := false
var _attack_cd := 0.0
var _dash_left := 0.0
var _dash_cd := 0.0

var _sprite: Sprite3D
var _contact: Sprite3D
var _cheat_buf := ""
var _col_layer := 1
var _col_mask := 1


func _ready() -> void:
	add_to_group("player")
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
	axis_lock_linear_z = true
	floor_snap_length = 0.20
	floor_max_angle = deg_to_rad(52.0)
	floor_constant_speed = true
	# safe_margin 必须贴默认值（0.001）：抬到 0.04 以后，斜板的坡底会把 33° 的缓坡判成墙，
	# 人走到 x≈9 就再也上不去了（地窖左缓坡 / 出口主坡都会卡住）。
	safe_margin = 0.001
	position.z = DEPTH
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.22
	capsule.height = 1.45
	shape.shape = capsule
	shape.position.y = 0.72
	add_child(shape)
	# 脚边接触暗部：一块软黑椭圆贴在脚后，人像才站在地上（不是浮着）。
	_contact = Sprite3D.new()
	_contact.name = "Contact"
	_contact.texture = _contact_texture()
	_contact.shaded = false
	_contact.transparent = true
	_contact.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_contact.pixel_size = 0.0125
	_contact.scale = Vector3(1.85, 0.72, 1.0)
	_contact.position = Vector3(0.0, 0.12, 0.02)
	_contact.modulate = Color(0.05, 0.07, 0.09, 0.32)
	add_child(_contact)
	_sprite = Sprite3D.new()
	_sprite.name = "Sprite"
	var face := _load_body()
	_sprite.texture = face
	_sprite.shaded = false
	_sprite.transparent = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var body_h := 1.68
	_sprite.pixel_size = body_h / float(maxi(face.get_height(), 1))
	_sprite.position = Vector3(0, body_h * 0.5, 0.05)
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.modulate = Color(0.70, 0.72, 0.76)
	add_child(_sprite)
	_col_layer = collision_layer
	_col_mask = collision_mask


func _load_body() -> Texture2D:
	var path := "res://assets/art/characters/tsibela/body.png"
	if ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex != null:
			return tex
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img != null:
		return ImageTexture.create_from_image(img)
	return load("res://assets/art/characters/tsibela/idle.png") as Texture2D


## 64×64 的软椭圆，用作脚边接触暗部。
func _contact_texture() -> ImageTexture:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var dx := (float(x) + 0.5 - float(size) * 0.5) / (float(size) * 0.5)
			var dy := (float(y) + 0.5 - float(size) * 0.5) / (float(size) * 0.5)
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		var code: int = key.unicode
		if code >= 65 and code <= 90:
			code += 32
		if code >= 97 and code <= 122:
			_cheat_buf += String.chr(code)
			if _cheat_buf.length() > CHEAT.length():
				_cheat_buf = _cheat_buf.substr(_cheat_buf.length() - CHEAT.length())
			if _cheat_buf == CHEAT:
				_toggle_noclip()
				_cheat_buf = ""
				get_viewport().set_input_as_handled()


func _toggle_noclip() -> void:
	noclip = not noclip
	if noclip:
		collision_layer = 0
		collision_mask = 0
		velocity = Vector3.ZERO
		EventBus.toast_requested.emit("观察模式")
	else:
		collision_layer = _col_layer
		collision_mask = _col_mask
		EventBus.toast_requested.emit("观察关闭")


func _physics_process(delta: float) -> void:
	var dir := Input.get_axis(&"move_left", &"move_right")
	if noclip:
		var up := 0.0
		if Input.is_action_pressed(&"jump"):
			up += 1.0
		if Input.is_action_pressed(&"move_down"):
			up -= 1.0
		velocity = Vector3(dir * FLY_SPEED, up * FLY_SPEED, 0.0)
		move_and_slide()
		if dir < -0.01:
			facing = -1
			_sprite.flip_h = true
		elif dir > 0.01:
			facing = 1
			_sprite.flip_h = false
		_update_light_tint(delta)
		return
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	if _dash_left > 0.0:
		_dash_left = maxf(_dash_left - delta, 0.0)
		velocity.x = float(facing) * DASH_SPEED
	else:
		velocity.x = dir * SPEED
		if Input.is_action_just_pressed(&"dash") and _dash_cd <= 0.0:
			_dash_left = DASH_TIME
			_dash_cd = DASH_CD
			if absf(dir) > 0.01:
				facing = -1 if dir < 0.0 else 1
			_sprite.flip_h = facing < 0
			velocity.x = float(facing) * DASH_SPEED
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed(&"jump"):
		velocity.y = JUMP
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	if Input.is_action_just_pressed(&"attack") and _attack_cd <= 0.0:
		_attack()
	move_and_slide()
	if _dash_left <= 0.0:
		if dir < -0.01:
			facing = -1
			_sprite.flip_h = true
		elif dir > 0.01:
			facing = 1
			_sprite.flip_h = false
	_update_light_tint(delta)
	if noclip:
		return
	var y_limit := min_safe_y if min_safe_y > -90000.0 else (spawn_point.y - 5.6)
	var x_min_limit := min_safe_x if min_safe_x > -90000.0 else (spawn_point.x - 30.0)
	if position.y < y_limit or position.x < x_min_limit or position.x > max_safe_x:
		position = spawn_point
		velocity = Vector3.ZERO


func _attack() -> void:
	_attack_cd = 0.28
	var box := BoxShape3D.new()
	box.size = Vector3(1.25, 1.40, 1.00)
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = box
	params.transform = Transform3D(Basis(), global_position + Vector3(float(facing) * 0.90, 0.82, 0.0))
	params.collision_mask = 0xFFFFFFFF
	params.collide_with_areas = false
	params.collide_with_bodies = true
	params.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	for hit in space.intersect_shape(params, 12):
		var col: Variant = hit.get("collider")
		if col is Node and (col as Node).has_method("smash"):
			(col as Node).call("smash")


## 按离光区的距离混一点色偏（范围有限、幅度很小），再平滑贴到立绘上。
func _update_light_tint(delta: float) -> void:
	var tint := base_tint
	for z in light_zones:
		var anchor: Vector3 = z[0]
		var zone_tint: Color = z[1]
		var radius: float = z[2]
		var d := position.distance_to(anchor)
		if d >= radius:
			continue
		var w := 1.0 - d / radius
		w = w * w
		tint = tint.lerp(zone_tint, w * 0.55)
	_sprite.modulate = Color(
		lerpf(_sprite.modulate.r, tint.r, clampf(6.0 * delta, 0.0, 1.0)),
		lerpf(_sprite.modulate.g, tint.g, clampf(6.0 * delta, 0.0, 1.0)),
		lerpf(_sprite.modulate.b, tint.b, clampf(6.0 * delta, 0.0, 1.0)),
		1.0)
