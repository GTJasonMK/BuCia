class_name TalkSprite
extends TextureRect
## Gal 立绘：随机眨眼 + 说话时按句长循环口型。变暗/高亮由对话层做位移与亮度。

const _Catalog := preload("res://scripts/core/character_catalog.gd")

const BLINK_MIN := 2.5
const BLINK_MAX := 6.5
const BLINK_DURATION := 0.22
const MOUTH_CYCLE := 0.3
const TALK_MIN := 0.3
const TALK_MAX := 12.0
const CPS := 25.0
const REFRESH := 0.033

var tag := ""
var eye_count := 1
var mouth_count := 1
var side := "left"

var _frames: Array[Texture2D] = []
var _idle: Texture2D
var _talk_start := 0.0
var _talk_until := 0.0
var _mouth_cycles := 0
var _blink_next := 0.0
var _blink_until := 0.0
var _accum := 0.0
var _placed_align := 0.32


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func configure(p_tag: String) -> void:
	tag = p_tag
	eye_count = maxi(1, _Catalog.eye_count(p_tag))
	mouth_count = maxi(1, _Catalog.mouth_count(p_tag))
	_load_frames()
	_blink_next = _now() + randf_range(BLINK_MIN, BLINK_MAX)
	_blink_until = 0.0
	_apply_frame()
	set_process(true)


func start_talk(text: String) -> void:
	var plain := _plain(text)
	var duration := TALK_MIN
	if not plain.is_empty():
		duration = clampf(float(plain.length()) / CPS, TALK_MIN, TALK_MAX)
	var now := _now()
	_talk_start = now
	_talk_until = now + duration
	_mouth_cycles = _cycles(duration, MOUTH_CYCLE)


func stop_talk() -> void:
	_talk_until = _now()


func place(view: Vector2, x_align: float) -> void:
	_placed_align = x_align
	var tex := texture if texture != null else _idle
	if tex == null:
		return
	var scale := view.y / 1080.0
	var w := float(tex.get_width()) * scale
	var h := float(tex.get_height()) * scale
	size = Vector2(w, h)
	position = Vector2(view.x * x_align - w * 0.5, view.y - h)
	pivot_offset = Vector2(w * 0.5, h)


func _process(delta: float) -> void:
	_accum += delta
	if _accum < REFRESH:
		return
	_accum = 0.0
	_apply_frame()


func _apply_frame() -> void:
	var now := _now()
	var ei := _blink_eye(now)
	var mi := 0
	var speaking := _talk_until > _talk_start and now < _talk_until and mouth_count > 0
	if speaking:
		var duration := maxf(0.001, _talk_until - _talk_start)
		var progress := clampf((now - _talk_start) / duration, 0.0, 1.0)
		var phase := progress * float(_mouth_cycles)
		mi = int(phase * float(mouth_count)) % mouth_count
	var idx := ei * mouth_count + mi
	if idx >= 0 and idx < _frames.size() and _frames[idx] != null:
		texture = _frames[idx]
	elif _idle != null:
		texture = _idle


func _blink_eye(now: float) -> int:
	var ec := maxi(1, eye_count)
	if ec <= 1:
		return 0
	if now < _blink_until:
		var sub := 1.0 - (_blink_until - now) / BLINK_DURATION
		sub = clampf(sub, 0.0, 1.0)
		var seq: Array[int] = []
		for i in ec:
			seq.append(i)
		for i in range(ec - 2, -1, -1):
			seq.append(i)
		var idx := mini(seq.size() - 1, int(sub * float(seq.size())))
		return seq[idx]
	if now >= _blink_next:
		_blink_until = now + BLINK_DURATION
		_blink_next = _blink_until + randf_range(BLINK_MIN, BLINK_MAX)
	return 0


func _load_frames() -> void:
	_frames.clear()
	_idle = _load_tex(_Catalog.idle_path(tag))
	for ei in eye_count:
		for mi in mouth_count:
			var tex := _load_tex(_Catalog.frame_path(tag, ei, mi))
			if tex == null:
				tex = _idle
			_frames.append(tex)
	if _idle == null and not _frames.is_empty():
		_idle = _frames[0]


func _load_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _plain(text: String) -> String:
	var stripped := text
	var regex := RegEx.new()
	if regex.compile("\\[[^\\]]*\\]") == OK:
		stripped = regex.sub(stripped, "", true)
	return stripped


func _cycles(duration: float, cycle: float) -> int:
	var safe := maxf(0.001, cycle)
	if duration < safe:
		return 0
	var base := int(duration / safe)
	var remainder := duration - float(base) * safe
	if remainder >= safe * 0.5:
		base += 1
	return maxi(0, base)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
