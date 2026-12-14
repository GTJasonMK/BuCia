class_name ShrinkingText
extends Control
## 复刻 Gal 对话框：打字机 + 满 10 字开始缩、30 字缩到最小 + 每 30 字强制换行。
## 字号相对 Gal 的 45/34 各缩小一号（4px），再按 1080→当前视口高度缩放。

const CPS := 25.0
const WRAP := 30
const SHRINK_START := 10
const SHRINK_END := 30
const GAL_MAX := 45
const GAL_MIN := 34
const SIZE_STEP := 4
const LINE_LEADING := 2.0

var full_text := ""
var elapsed := 0.0
var playing := false
var ink := Color(0.96, 0.95, 0.92, 1.0)

var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = UiKit.serif(400)


func play(text: String) -> void:
	full_text = text
	elapsed = 0.0
	playing = true
	set_process(true)
	queue_redraw()


func complete() -> void:
	elapsed = 9999.0
	playing = false
	set_process(false)
	queue_redraw()


func is_done() -> bool:
	return _visible_len() >= full_text.length()


func _process(delta: float) -> void:
	if not playing:
		return
	elapsed += delta
	if is_done():
		playing = false
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if _font == null or full_text.is_empty():
		return
	var shown := _visible_len()
	var visible := full_text.substr(0, shown)
	var wrapped := _wrap(visible)
	var font_size := _font_size(shown)
	var leading := LINE_LEADING * _view_scale()
	var ascent := _font.get_ascent(font_size)
	var line_h := _font.get_height(font_size) + leading
	var y := ascent
	for line in wrapped.split("\n"):
		_font.draw_string(get_canvas_item(), Vector2(0.0, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
		y += line_h


func _visible_len() -> int:
	if full_text.is_empty():
		return 0
	return mini(int(elapsed * CPS), full_text.length())


func _font_size(char_count: int) -> int:
	var scale := _view_scale()
	var max_f := maxi(1, int(round(float(GAL_MAX - SIZE_STEP) * scale)))
	var min_f := maxi(1, int(round(float(GAL_MIN - SIZE_STEP) * scale)))
	if min_f > max_f:
		min_f = max_f
	if char_count <= SHRINK_START:
		return max_f
	if char_count >= SHRINK_END:
		return min_f
	var ratio := float(char_count - SHRINK_START) / float(SHRINK_END - SHRINK_START)
	return int(round(float(max_f) - float(max_f - min_f) * ratio))


func name_size() -> int:
	return _font_size(0)


func _view_scale() -> float:
	var view := get_viewport_rect().size
	if view.y <= 1.0:
		return 1.0
	return view.y / 1080.0


func _wrap(text: String) -> String:
	if text.is_empty():
		return ""
	var lines: PackedStringArray = []
	var i := 0
	while i < text.length():
		lines.append(text.substr(i, WRAP))
		i += WRAP
	return "\n".join(lines)
