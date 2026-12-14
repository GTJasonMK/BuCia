class_name SliceCamera
extends Camera3D
## 横版切片运镜。类银河常见做法：
## 人在画面中下，横向软死区 + 朝走的方向提前看；停步回中，不往房间边角漂。
## 纵向锁站立层：地面小起伏不跟，换平台才跟；起跳冻结，掉出画面才追上。
## 视口夹在房间矩形里，到边就停。姿态锁死，不每帧 look_at。

const PLAY_Z := 0.55
const CAM_Z := 15.0
const FOV := 26.0
## 横版不低头：低头会把地板下面的空也扫进来。
const TILT := 0.0
## 脚底下只留半米土层。half_h≈3.34 → 人在画面中下，头顶仍有跳跃空间。
const OFFSET_Y := 2.82
const DEAD_X := 0.72
const DEAD_Y := 0.48
const LEAD := 1.05
const LEAD_IN := 6.0
const LEAD_OUT := 2.4
const FOLLOW_X := 8.5
const FOLLOW_Y := 6.0
const FALL_CATCH := 2.2
const JUMP_VY := 0.7
const SNAP_DIST := 12.0

var actor: Node3D
var bounds := Rect2(-1.0, -4.0, 78.0, 24.0)
var frozen := false
## bind 之前可改。默认仍是户外那套：人偏下，脚底只留薄土。
var offset_y := OFFSET_Y
var cam_z := CAM_Z
var view_fov := FOV

var _focus := Vector2.ZERO
var _lead := 0.0
var _floor_y := 0.0


func bind(p_actor: Node3D, p_bounds: Rect2) -> void:
	actor = p_actor
	bounds = p_bounds
	name = "SideCam"
	projection = PROJECTION_PERSPECTIVE
	fov = view_fov
	near = 0.5
	far = 150.0
	current = true
	rotation_degrees = Vector3(-TILT, 0.0, 0.0)
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
	snap_to_actor()


func snap_to_actor() -> void:
	if actor == null:
		return
	snap_to(actor.position.x, actor.position.y)


func snap_to(x: float, y: float) -> void:
	_lead = 0.0
	_floor_y = y
	_focus = Vector2(x, y)
	_place(_clamped(Vector2(x, y + offset_y)))


func place(x: float, y: float) -> void:
	frozen = true
	_lead = 0.0
	_floor_y = y - offset_y
	_focus = Vector2(x, _floor_y)
	_place(Vector3(x, y, cam_z))


func _physics_process(delta: float) -> void:
	if frozen or actor == null:
		return
	delta = clampf(delta, 0.0005, 0.05)
	var body := actor as CharacterBody3D
	var px := actor.position.x
	var py := actor.position.y
	var vx := body.velocity.x if body else 0.0
	var vy := body.velocity.y if body else 0.0
	var grounded := body == null or body.is_on_floor()
	var fly := false
	if actor.get("noclip") != null:
		fly = bool(actor.noclip)
	if fly:
		_lead = 0.0
		_focus.x = px
		_floor_y = py
		position = Vector3(
			lerpf(position.x, px, _smooth(FOLLOW_X, delta)),
			lerpf(position.y, py + offset_y, _smooth(FOLLOW_Y, delta)),
			cam_z)
		return

	var want_lead := 0.0
	if absf(vx) > 0.45:
		want_lead = signf(vx) * LEAD
	var lead_k := LEAD_IN if absf(want_lead) > absf(_lead) + 0.02 else LEAD_OUT
	_lead = lerpf(_lead, want_lead, _smooth(lead_k, delta))

	var aim_x := px + _lead
	if aim_x > _focus.x + DEAD_X:
		_focus.x = aim_x - DEAD_X
	elif aim_x < _focus.x - DEAD_X:
		_focus.x = aim_x + DEAD_X

	if grounded:
		if absf(py - _floor_y) > DEAD_Y:
			_floor_y = lerpf(_floor_y, py, _smooth(FOLLOW_Y * 1.35, delta))
		elif absf(py - _floor_y) > 0.02:
			_floor_y = lerpf(_floor_y, py, _smooth(1.6, delta))
	elif vy > JUMP_VY:
		pass
	elif py < _floor_y - FALL_CATCH:
		_floor_y = lerpf(_floor_y, py + FALL_CATCH * 0.25, _smooth(FOLLOW_Y * 2.2, delta))

	var dest := _clamped(Vector2(_focus.x, _floor_y + offset_y))
	if Vector2(position.x, position.y).distance_to(Vector2(dest.x, dest.y)) > SNAP_DIST:
		_place(dest)
		return
	position = Vector3(
		lerpf(position.x, dest.x, _smooth(FOLLOW_X, delta)),
		lerpf(position.y, dest.y, _smooth(FOLLOW_Y, delta)),
		cam_z)


func _clamped(look: Vector2) -> Vector3:
	var half := _half_at_play()
	var x0 := bounds.position.x + half.x
	var x1 := bounds.end.x - half.x
	var y0 := bounds.position.y + half.y
	var y1 := bounds.end.y - half.y
	var x := bounds.get_center().x if x0 > x1 else clampf(look.x, x0, x1)
	var y := bounds.get_center().y if y0 > y1 else clampf(look.y, y0, y1)
	return Vector3(x, y, cam_z)


func _half_at_play() -> Vector2:
	var dist := cam_z - PLAY_Z
	var half_h := dist * tan(deg_to_rad(view_fov) * 0.5)
	var vp := get_viewport()
	var aspect := 16.0 / 9.0
	if vp != null:
		var r := vp.get_visible_rect().size
		if r.y > 1.0:
			aspect = r.x / r.y
	return Vector2(half_h * aspect, half_h)


func _place(p: Vector3) -> void:
	position = Vector3(p.x, p.y, cam_z)
	rotation_degrees = Vector3(-TILT, 0.0, 0.0)


func _smooth(k: float, delta: float) -> float:
	return 1.0 - exp(-k * delta)
