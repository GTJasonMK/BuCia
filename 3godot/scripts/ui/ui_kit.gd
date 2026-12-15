class_name UiKit
extends Object


const UI_BONE := Color(0.925, 0.918, 0.902, 1.0)
const UI_MIST := Color(0.655, 0.663, 0.675, 1.0)
const UI_DIM := Color(0.455, 0.463, 0.472, 1.0)
const UI_INK := Color(0.070, 0.075, 0.080, 1.0)
const UI_GOLD := Color(0.760, 0.690, 0.545, 1.0)
const UI_GOLD_WARM := Color(0.855, 0.765, 0.575, 1.0)
const UI_BLOOD := Color(0.615, 0.118, 0.138, 1.0)
const UI_BLOOD_SOFT := Color(0.390, 0.090, 0.110, 1.0)
const UI_OBSIDIAN := Color(0.038, 0.044, 0.054, 1.0)
const UI_SLATE := Color(0.092, 0.104, 0.120, 1.0)
const UI_FROST := Color(0.745, 0.790, 0.840, 1.0)
const UI_HAIR := Color(0.900, 0.890, 0.860, 0.16)
const DESIGN_H := 1080.0
## 旧 720 稿到 1080 的倍率。绘制里仍用 720 数字时，先 `begin_720`。
const FROM_720 := 1.5

static var _sans_file: FontFile
static var _serif_file: FontFile
static var _title_file: FontFile
static var _faces: Dictionary = {}


static func _load_fonts() -> void:
	if _sans_file != null or _serif_file != null:
		return
	_sans_file = load("res://assets/fonts/NotoSansSC.ttf") as FontFile
	_serif_file = load("res://assets/fonts/NotoSerifSC.ttf") as FontFile
	_title_file = load("res://assets/fonts/lolita.ttf") as FontFile
	if _sans_file != null:
		_sans_file.allow_system_fallback = false
	if _serif_file != null:
		_serif_file.allow_system_fallback = false
	if _title_file != null:
		_title_file.allow_system_fallback = false
		var title_fb: Array[Font] = []
		var serif_face := _vary(_serif_file, 400)
		if serif_face != null:
			title_fb.append(serif_face)
		var sans_face := _vary(_sans_file, 500)
		if sans_face != null:
			title_fb.append(sans_face)
		_title_file.fallbacks = title_fb


static func _vary(base: FontFile, weight: int) -> Font:
	if base == null:
		return null
	var clamped := clampi(weight, 200, 900)
	var key := "%s_%d" % [base.resource_path, clamped]
	if _faces.has(key):
		return _faces[key] as Font
	var face := FontVariation.new()
	face.base_font = base
	face.variation_opentype = {"wght": clamped}
	if base == _serif_file and _sans_file != null:
		var fb: Array[Font] = []
		fb.append(_vary(_sans_file, clamped))
		face.fallbacks = fb
	_faces[key] = face
	return face


static func font(weight := 500) -> Font:
	_load_fonts()
	var face := _vary(_sans_file, weight)
	if face != null:
		return face
	return _vary(_serif_file, weight)


static func serif(weight := 400) -> Font:
	_load_fonts()
	var face := _vary(_serif_file, weight)
	if face != null:
		return face
	return font(weight)


static func title(weight := 400) -> Font:
	_load_fonts()
	if _title_file != null:
		return _title_file
	return serif(weight)


static func flat(bg: Color, border: Color, margin := 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


static func label(text: String, size: int, color: Color, weight := 500) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_override("font", font(weight))
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func button(text: String) -> Button:
	var node := Button.new()
	node.text = text
	node.focus_mode = Control.FOCUS_ALL
	node.flat = true
	node.alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.custom_minimum_size = Vector2(280, 36)
	node.add_to_group(&"quiet_menu")
	node.add_theme_font_override("font", serif(300))
	node.add_theme_font_size_override("font_size", 21)
	node.add_theme_constant_override("outline_size", 0)
	node.add_theme_color_override("font_color", Color(Palette.MIST, 0.92))
	node.add_theme_color_override("font_hover_color", Palette.LILY)
	node.add_theme_color_override("font_focus_color", Palette.LILY)
	node.add_theme_color_override("font_pressed_color", Palette.LILY)
	node.add_theme_color_override("font_disabled_color", Color(Palette.MIST, 0.35))
	node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	node.add_theme_constant_override("shadow_offset_y", 1)
	node.add_theme_constant_override("shadow_outline_size", 2)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var empty := StyleBoxEmpty.new()
		empty.content_margin_left = 8
		empty.content_margin_right = 8
		empty.content_margin_top = 2
		empty.content_margin_bottom = 2
		node.add_theme_stylebox_override(state, empty)
	node.mouse_entered.connect(func() -> void:
		if node.is_visible_in_tree() and node.focus_mode != Control.FOCUS_NONE:
			node.grab_focus()
	)
	return node


static func hairline(canvas: CanvasItem, from: Vector2, to: Vector2, color := UI_HAIR, width := 1.0) -> void:
	canvas.draw_line(from, to, color, width, true)


static func frame(canvas: CanvasItem, rect: Rect2, color := UI_HAIR, width := 1.0) -> void:
	canvas.draw_rect(rect, color, false, width)


static func u(v: float) -> float:
	return v * FROM_720


static func ui(v: int) -> int:
	return int(round(float(v) * FROM_720))


## 当前 Control 在 720 稿里的尺寸（1080 稿 ÷ 1.5）。
static func layout_size(control: Control) -> Vector2:
	if control == null:
		return Vector2.ZERO
	return control.size / FROM_720


## 把 720 稿坐标画到 1080 Control 上。返回 720 空间的 size。
static func begin_720(item: CanvasItem) -> Vector2:
	item.draw_set_transform(Vector2.ZERO, 0.0, Vector2(FROM_720, FROM_720))
	if item is Control:
		return (item as Control).size / FROM_720
	return Vector2.ZERO


static func to_720(pos: Vector2) -> Vector2:
	return pos / FROM_720


## 把按 1920×1080 排的界面贴到当前视口。高度不是 1080 时按高度等比缩放。
static func fit_design(control: Control) -> void:
	if control == null or not control.is_inside_tree():
		return
	var view := control.get_viewport_rect().size
	if view.y < 8.0:
		return
	var s := view.y / DESIGN_H
	var design := Vector2(view.x / s, view.y / s)
	if (
		control.scale.is_equal_approx(Vector2(s, s))
		and control.size.is_equal_approx(design)
		and control.position.is_equal_approx(Vector2.ZERO)
		and is_equal_approx(control.anchor_right, 0.0)
		and is_equal_approx(control.anchor_bottom, 0.0)
	):
		return
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.anchor_right = 0.0
	control.anchor_bottom = 0.0
	control.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	control.grow_vertical = Control.GROW_DIRECTION_BEGIN
	control.scale = Vector2(s, s)
	control.position = Vector2.ZERO
	control.size = design


static func wrap(font: Font, text: String, width: float, size: int) -> PackedStringArray:
	var lines: PackedStringArray = []
	for paragraph in text.split("\n"):
		var line := ""
		for ch in paragraph:
			var probe := line + ch
			if not line.is_empty() and font.get_string_size(probe, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
				lines.append(line)
				line = ch
			else:
				line = probe
		if not line.is_empty():
			lines.append(line)
	return lines
