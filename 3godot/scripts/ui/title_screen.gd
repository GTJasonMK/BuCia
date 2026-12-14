extends Control
## 启动页：夜镇底图、雾与细雨。主标题「不查小镇」，副标题占位。开始 / 设置 / 退出。

const Lily := preload("res://scripts/ui/lily_mark.gd")
const SLOT_PAGE_SIZE := 5
const SLOT_ROW_H := 88
const SLOT_NEW_H := 72
const SLOT_ROW_SEP := 8

var _busy := false
var _page := "main"
var _plate: Control
var _scrim: ColorRect
var _menu: VBoxContainer
var _note: Label
var _hint: Label
var _title_lockup: Control
var _motes: Control
var _settings_host: Control
var _settings_list: VBoxContainer
var _settings_note: Label
var _settings_back: Button
var _cat := "display"
var _cat_buttons: Dictionary = {}
var _head_zh: Label
var _head_en: Label
var _head_blurb: Label
var _slots_overlay: Control
var _slots_fresh: VBoxContainer
var _slots_clip: Control
var _slots_track: VBoxContainer
var _slots_back: Button
var _slot_note: Label
var _slot_page := 0
var _slots_tween: Tween
var _fade: Tween

var _preview_cache: Dictionary = {}
var _design: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_pack_design()
	Audio.play_music(&"theme", -10.0)
	if Fade.is_black():
		Fade.play_in()
	_show_page("main")
	if OS.get_environment("BUCHA_TITLE_CHECK") == "1":
		call_deferred("_title_probe")
	elif OS.get_environment("BUCHA_SAVE_CHECK") == "1":
		call_deferred("_save_probe")
	elif OS.get_environment("BUCHA_TITLE_SHOT") == "1":
		call_deferred("_title_shot")


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _design != null:
		UiKit.fit_design(_design)
		_fit_slot_track()


func _pack_design() -> void:
	_design = Control.new()
	_design.name = "Design"
	_design.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kids := get_children()
	add_child(_design)
	for kid in kids:
		kid.reparent(_design, false)
	UiKit.fit_design(_design)


func _build() -> void:
	var night := ColorRect.new()
	night.color = Color(0.012, 0.016, 0.021, 1.0)
	night.set_anchors_preset(Control.PRESET_FULL_RECT)
	night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	night.z_index = -40
	add_child(night)

	_plate = Control.new()
	_plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.z_index = -35
	add_child(_plate)

	var background := TextureRect.new()
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var painting := load("res://assets/art/ui/title_night.png") as Texture2D
	if painting != null:
		background.texture = painting
		_apply_shader(background, "res://assets/art/ui/title_grade.gdshader")
	_plate.add_child(background)

	var fog := ColorRect.new()
	fog.color = Color(1, 1, 1, 1)
	fog.set_anchors_preset(Control.PRESET_FULL_RECT)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog.z_index = -30
	_apply_shader(fog, "res://assets/art/ui/title_fog.gdshader")
	add_child(fog)

	var rain := RainField.new()
	rain.set_anchors_preset(Control.PRESET_FULL_RECT)
	rain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rain.z_index = -10
	add_child(rain)

	_motes = MoteField.new()
	_motes.set_anchors_preset(Control.PRESET_FULL_RECT)
	_motes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_motes.z_index = 6
	add_child(_motes)

	var vignette := ColorRect.new()
	vignette.color = Color(1, 1, 1, 1)
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.z_index = -12
	_apply_shader(vignette, "res://assets/art/ui/title_vignette.gdshader")
	add_child(vignette)

	var border_frame := TitleFrame.new()
	border_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	border_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border_frame.z_index = 4
	add_child(border_frame)

	_scrim = ColorRect.new()
	_scrim.color = Color(0.005, 0.007, 0.010, 0.48)
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_scrim.z_index = 8
	_scrim.visible = false
	add_child(_scrim)

	_title_lockup = TitleLockup.new()
	_title_lockup.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_lockup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_lockup.z_index = 10
	add_child(_title_lockup)

	_menu = VBoxContainer.new()
	_menu.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_menu.offset_left = -UiKit.ui(210)
	_menu.offset_right = UiKit.ui(210)
	_menu.offset_top = -UiKit.ui(286)
	_menu.offset_bottom = -UiKit.ui(96)
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.add_theme_constant_override("separation", UiKit.ui(6))
	_menu.custom_minimum_size = Vector2(UiKit.u(420), 0)
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.z_index = 11
	add_child(_menu)

	_menu.add_child(_title_button("开  始", _on_start, 420, 50, 22, true, "BEGIN"))
	_menu.add_child(_title_button("设  置", _open_settings, 420, 50, 22, true, "SETTINGS"))
	_menu.add_child(_title_button("退  出", _on_quit, 420, 50, 22, true, "QUIT"))

	_note = _label("", 13, Color(UiKit.UI_MIST, 0.56))
	_note.custom_minimum_size = Vector2(UiKit.u(360), UiKit.u(28))
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(_note)

	_build_settings_panel()
	_build_slots_overlay()

	_hint = _label("", 12, Color(UiKit.UI_MIST, 0.48))
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.offset_left = -UiKit.ui(360)
	_hint.offset_top = -UiKit.ui(42)
	_hint.offset_right = -UiKit.ui(32)
	_hint.offset_bottom = -UiKit.ui(20)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.z_index = 12
	add_child(_hint)

	var version := _label("v%s" % ProjectSettings.get_setting("application/config/version", "0.1.0"), 11, Color(UiKit.UI_DIM, 0.42))
	version.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	version.offset_left = UiKit.ui(28)
	version.offset_top = -UiKit.ui(38)
	version.offset_right = UiKit.ui(180)
	version.offset_bottom = -UiKit.ui(18)
	version.z_index = 12
	add_child(version)


func _build_settings_panel() -> void:
	_settings_host = Control.new()
	_settings_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_host.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_host.z_index = 20
	_settings_host.visible = false
	add_child(_settings_host)

	var veil := ColorRect.new()
	veil.color = Color(0.008, 0.010, 0.014, 0.72)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_host.add_child(veil)

	var frame := SettingsFrame.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_host.add_child(frame)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", UiKit.ui(88))
	margin.add_theme_constant_override("margin_right", UiKit.ui(96))
	margin.add_theme_constant_override("margin_top", UiKit.ui(72))
	margin.add_theme_constant_override("margin_bottom", UiKit.ui(56))
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_host.add_child(margin)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", UiKit.ui(72))
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(columns)

	var rail := VBoxContainer.new()
	rail.custom_minimum_size = Vector2(UiKit.u(280), 0)
	rail.add_theme_constant_override("separation", UiKit.ui(6))
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns.add_child(rail)

	var eye := TextureRect.new()
	eye.texture = load("res://assets/art/ui/hud_eye.png")
	eye.custom_minimum_size = Vector2(UiKit.u(86), UiKit.u(46))
	eye.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	eye.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	eye.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail.add_child(eye)
	rail.add_child(_label("设置", 40, Color(UiKit.UI_BONE, 0.94)))
	rail.add_child(_label("SETTINGS", 12, Color(UiKit.UI_MIST, 0.42), HORIZONTAL_ALIGNMENT_LEFT, true))
	rail.add_child(_gap(10))
	rail.add_child(_separator())
	rail.add_child(_gap(14))
	for spec in [
		["display", "显示", "DISPLAY"],
		["audio", "音频", "AUDIO"],
		["language", "语言", "LANGUAGE"],
		["subtitles", "字幕", "SUBTITLES"],
	]:
		rail.add_child(_category_button(str(spec[0]), str(spec[1]), str(spec[2])))
	var spring := Control.new()
	spring.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail.add_child(spring)
	_settings_back = _title_button("返回", _open_main, 180, 42, 18, false)
	rail.add_child(_settings_back)

	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", UiKit.ui(8))
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns.add_child(page)
	_head_zh = _label("显示", 32, Color(UiKit.UI_BONE, 0.94))
	page.add_child(_head_zh)
	_head_en = _label("DISPLAY", 13, Color(UiKit.UI_MIST, 0.46), HORIZONTAL_ALIGNMENT_LEFT, true)
	page.add_child(_head_en)
	_head_blurb = _label("", 15, Color(UiKit.UI_DIM, 0.72))
	page.add_child(_head_blurb)
	page.add_child(_gap(6))
	page.add_child(_separator())
	page.add_child(_gap(10))
	_settings_list = VBoxContainer.new()
	_settings_list.add_theme_constant_override("separation", UiKit.ui(4))
	_settings_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(_settings_list)
	_settings_note = _label("↑ ↓ 选择分类与项目　　← → 调整　　Enter 进入　　Esc 返回", 13, Color(UiKit.UI_DIM, 0.62))
	_settings_note.custom_minimum_size = Vector2(0, UiKit.u(28))
	page.add_child(_settings_note)


func _build_slots_overlay() -> void:
	_slots_overlay = Control.new()
	_slots_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slots_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_slots_overlay.z_index = 30
	_slots_overlay.visible = false
	add_child(_slots_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.014, 0.018, 0.88)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_slots_overlay.add_child(dim)

	var slot_frame := SettingsFrame.new()
	slot_frame.show_divider = false
	slot_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	slot_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots_overlay.add_child(slot_frame)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", UiKit.ui(72))
	margin.add_theme_constant_override("margin_right", UiKit.ui(72))
	margin.add_theme_constant_override("margin_top", UiKit.ui(32))
	margin.add_theme_constant_override("margin_bottom", UiKit.ui(24))
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots_overlay.add_child(margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", UiKit.ui(8))
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(content)

	var head := _label("选 择 存 档", 28, Color(UiKit.UI_BONE, 0.94), HORIZONTAL_ALIGNMENT_CENTER)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(head)

	var sub := _label("CHRONICLES OF BUCHA  ·  记录夜行", 11, Color(UiKit.UI_MIST, 0.48), HORIZONTAL_ALIGNMENT_CENTER, true)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(sub)

	content.add_child(_separator())
	content.add_child(_gap(2))

	_slots_fresh = VBoxContainer.new()
	_slots_fresh.add_theme_constant_override("separation", 0)
	_slots_fresh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(_slots_fresh)

	_slots_clip = Control.new()
	_slots_clip.clip_contents = true
	_slots_clip.mouse_filter = Control.MOUSE_FILTER_STOP
	_slots_clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slots_clip.custom_minimum_size = Vector2(0, UiKit.u(SLOT_PAGE_SIZE * SLOT_ROW_H + (SLOT_PAGE_SIZE - 1) * SLOT_ROW_SEP))
	content.add_child(_slots_clip)

	_slots_track = VBoxContainer.new()
	_slots_track.add_theme_constant_override("separation", UiKit.ui(SLOT_ROW_SEP))
	_slots_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots_clip.add_child(_slots_track)

	_slot_note = _label("", 12, Color(UiKit.UI_DIM, 0.0), HORIZONTAL_ALIGNMENT_CENTER)
	_slot_note.custom_minimum_size = Vector2(0, UiKit.u(16))
	content.add_child(_slot_note)

	_slots_back = _title_button("返  回", _open_main, 220, 42, 16, true, "RETURN")
	_slots_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(_slots_back)


func _show_page(page: String) -> void:
	_page = page
	_settings_host.visible = page == "settings"
	_slots_overlay.visible = page == "slots"
	_menu.visible = page == "main"
	_title_lockup.visible = page == "main"
	if _motes != null:
		_motes.visible = page == "main"
	_scrim.visible = false
	if page == "main":
		_note.text = ""
		_hint.text = "↑ / ↓ 选择　Enter 确认"
	elif page == "settings":
		_cat = "display"
		_mark_categories()
		_populate_settings()
		_hint.text = ""
	else:
		_populate_slots()
		_hint.text = "↑ ↓ 选择　滚轮翻页　Esc 返回"
	call_deferred("_focus_first")
	if page == "main":
		if _fade != null and _fade.is_valid():
			_fade.kill()
		_menu.modulate.a = 0.0
		_fade = create_tween()
		_fade.tween_property(_menu, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	else:
		_menu.modulate.a = 1.0


func _populate_settings() -> void:
	_clear(_settings_list)
	var spec := _category_spec(_cat)
	_head_zh.text = str(spec["zh"])
	_head_en.text = str(spec["en"])
	_head_blurb.text = str(spec["blurb"])
	match _cat:
		"display":
			_add_setting_row("全屏", "FULLSCREEN", "开" if SettingsStore.fullscreen else "关", "fullscreen")
			_add_setting_row("画面震动", "CAMERA SHAKE", "开" if SettingsStore.shake else "关", "shake")
		"audio":
			_add_setting_row("总音量", "MASTER", SettingsStore.volume_label(SettingsStore.master), "master")
			_add_setting_row("音乐", "MUSIC", SettingsStore.volume_label(SettingsStore.music), "music")
			_add_setting_row("音效", "EFFECTS", SettingsStore.volume_label(SettingsStore.effects), "effects")
		"language":
			_add_setting_row("语言", "LANGUAGE", SettingsStore.language, "language")
		"subtitles":
			_add_setting_row("字幕", "SUBTITLES", "开" if SettingsStore.subtitles else "关", "subtitles")
	_wire_settings_focus()
	_settings_note.text = "↑ ↓ 选择分类与项目　　← → 调整　　Enter 进入　　Esc 返回"
	_settings_note.add_theme_color_override("font_color", Color(UiKit.UI_DIM, 0.62))


func _category_spec(id: String) -> Dictionary:
	match id:
		"audio":
			return {"zh": "音频", "en": "AUDIO", "blurb": "夜里留下的声音。总音量压过音乐和音效。"}
		"language":
			return {"zh": "语言", "en": "LANGUAGE", "blurb": "界面文字。这一版只有简体中文。"}
		"subtitles":
			return {"zh": "字幕", "en": "SUBTITLES", "blurb": "对白要不要留在画面下方。"}
		_:
			return {"zh": "显示", "en": "DISPLAY", "blurb": "画面怎么铺开，镜头晃不晃。"}


func _category_button(id: String, zh: String, en: String) -> Button:
	var button := Button.new()
	button.text = ""
	button.flat = true
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(0, UiKit.u(62))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.set_meta("cat", id)
	button.add_theme_stylebox_override("normal", _empty_style(4, 0))
	button.add_theme_stylebox_override("hover", _empty_style(4, 0))
	button.add_theme_stylebox_override("focus", _empty_style(4, 0))
	button.add_theme_stylebox_override("pressed", _empty_style(4, 0))
	button.add_theme_stylebox_override("hover_pressed", _empty_style(4, 0))
	var mark := CategoryMark.new()
	mark.name = "Mark"
	mark.host = button
	mark.zh = zh
	mark.en = en
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(mark)
	mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.pressed.connect(_enter_category.bind(id))
	button.mouse_entered.connect(func() -> void: button.grab_focus())
	_cat_buttons[id] = button
	return button


func _enter_category(id: String) -> void:
	_cat = id
	_mark_categories()
	_populate_settings()
	call_deferred("_focus_first_in", _settings_list)


func _mark_categories() -> void:
	for id in _cat_buttons.keys():
		var button := _cat_buttons[id] as Button
		var mark := button.get_node_or_null(^"Mark") as CategoryMark
		if mark != null:
			mark.selected = str(id) == _cat


func _add_setting_row(caption: String, en: String, value: String, id: String) -> void:
	var button := Button.new()
	button.text = ""
	button.flat = true
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(0, UiKit.u(78))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.set_meta("row", id)
	button.set_meta("caption", caption)
	button.add_theme_stylebox_override("normal", _empty_style(0, 0))
	button.add_theme_stylebox_override("hover", _empty_style(0, 0))
	button.add_theme_stylebox_override("focus", _empty_style(0, 0))
	button.add_theme_stylebox_override("pressed", _empty_style(0, 0))
	button.add_theme_stylebox_override("hover_pressed", _empty_style(0, 0))
	var line := SettingLine.new()
	line.name = "Line"
	line.host = button
	line.caption = caption
	line.en = en
	line.value = value
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(line)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.pressed.connect(_activate_setting.bind(id, button))
	button.mouse_entered.connect(func() -> void: button.grab_focus())
	_settings_list.add_child(button)


func _wire_settings_focus() -> void:
	var cats: Array[Button] = []
	for id in ["display", "audio", "language", "subtitles"]:
		cats.append(_cat_buttons[id])
	var rows: Array[Button] = []
	for child in _settings_list.get_children():
		if child is Button:
			rows.append(child)
	var first_row: Control = rows[0] if not rows.is_empty() else _settings_back
	for i in cats.size():
		var button := cats[i]
		_link(button, "top", cats[i - 1] if i > 0 else button)
		_link(button, "bottom", cats[i + 1] if i < cats.size() - 1 else _settings_back)
		_link(button, "left", button)
		_link(button, "right", first_row)
	_link(_settings_back, "top", cats[cats.size() - 1])
	_link(_settings_back, "bottom", _settings_back)
	_link(_settings_back, "left", _settings_back)
	_link(_settings_back, "right", first_row)
	var current: Control = _cat_buttons[_cat]
	for i in rows.size():
		var row := rows[i]
		_link(row, "top", rows[i - 1] if i > 0 else current)
		_link(row, "bottom", rows[i + 1] if i < rows.size() - 1 else row)
		_link(row, "left", current)
		_link(row, "right", row)


func _link(node: Control, side: String, target: Control) -> void:
	var path := node.get_path_to(target)
	match side:
		"top":
			node.focus_neighbor_top = path
		"bottom":
			node.focus_neighbor_bottom = path
		"left":
			node.focus_neighbor_left = path
		"right":
			node.focus_neighbor_right = path


func _populate_slots() -> void:
	_clear(_slots_fresh)
	_clear(_slots_track)
	_slots_fresh.add_child(_make_new_game_row())
	for slot in range(1, SaveService.SLOT_COUNT + 1):
		_slots_track.add_child(_make_slot_row(slot, SaveService.slot_summary(slot)))
	_slot_note.text = ""
	_slot_page = 0
	call_deferred("_fit_slot_track")
	_goto_slot_page(0, false)
	_wire_slot_focus()


func _make_new_game_row() -> Button:
	var row := Button.new()
	row.flat = false
	row.text = ""
	row.focus_mode = Control.FOCUS_ALL
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.custom_minimum_size = Vector2(0, UiKit.u(SLOT_NEW_H))
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.set_meta("new_game", true)
	for key in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		row.add_theme_color_override(key, Color(0, 0, 0, 0))
	row.add_theme_stylebox_override("normal", _slot_bar_style(false, true))
	row.add_theme_stylebox_override("hover", _slot_bar_style(true, true))
	row.add_theme_stylebox_override("focus", _slot_bar_style(true, true))
	row.add_theme_stylebox_override("pressed", _slot_bar_style(true, true))
	row.add_theme_stylebox_override("hover_pressed", _slot_bar_style(true, true))
	row.mouse_entered.connect(func() -> void: row.grab_focus())
	row.pressed.connect(_start_new_game.bind(0))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", UiKit.ui(14))
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(hb)
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mark := _label("＋", 30, Color(UiKit.UI_GOLD_WARM, 0.92), HORIZONTAL_ALIGNMENT_CENTER, true)
	mark.custom_minimum_size = Vector2(UiKit.u(58), 0)
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(mark)
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", UiKit.ui(6))
	info.custom_minimum_size = Vector2(UiKit.u(360), 0)
	info.size_flags_horizontal = Control.SIZE_FILL
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(info)
	info.add_child(_slot_text("新游戏", 22, Color(UiKit.UI_BONE, 0.96)))
	info.add_child(_slot_text("NEW JOURNEY  ·  写下空白的一夜", 13, Color(UiKit.UI_GOLD, 0.70)))
	return row


func _make_slot_row(slot: int, summary: Dictionary) -> Button:
	var exists := bool(summary.get("exists", false))
	var row := Button.new()
	row.flat = false
	row.text = ""
	row.focus_mode = Control.FOCUS_ALL
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.clip_contents = true
	row.set_meta("slot", slot)
	for key in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		row.add_theme_color_override(key, Color(0, 0, 0, 0))
	row.custom_minimum_size = Vector2(0, UiKit.u(SLOT_ROW_H))
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_stylebox_override("normal", _slot_bar_style(false, exists))
	row.add_theme_stylebox_override("hover", _slot_bar_style(true, exists))
	row.add_theme_stylebox_override("focus", _slot_bar_style(true, exists))
	row.add_theme_stylebox_override("pressed", _slot_bar_style(true, exists))
	row.add_theme_stylebox_override("hover_pressed", _slot_bar_style(true, exists))
	row.mouse_entered.connect(func() -> void: row.grab_focus())
	row.focus_entered.connect(_ensure_slot_page.bind(slot))
	if exists:
		row.pressed.connect(_continue_slot.bind(slot))
	else:
		row.pressed.connect(_start_new_game.bind(slot))

	var shot := SlotPreview.new()
	shot.texture = _slot_preview(str(summary.get("room", "")))
	shot.lit = exists
	shot.host = row
	shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(shot)
	shot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", UiKit.ui(14))
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(hb)
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var pad := Control.new()
	pad.custom_minimum_size = Vector2(UiKit.u(16), 0)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(pad)

	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", UiKit.ui(6))
	info.custom_minimum_size = Vector2(UiKit.u(360), 0)
	info.size_flags_horizontal = Control.SIZE_FILL
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(info)
	if exists:
		info.add_child(_slot_text(str(summary.get("area", "不查小镇")), 22, Color(UiKit.UI_BONE, 0.96)))
		info.add_child(_slot_text("LV %02d   ·   夜行时长  %s" % [int(summary.get("level", 1)), str(summary.get("time", "00:00:00"))], 14, Color(UiKit.UI_GOLD, 0.80)))
	else:
		info.add_child(_slot_text("空白存档", 21, Color(UiKit.UI_MIST, 0.56)))
		info.add_child(_slot_text("尚未写下这一夜 · 点击开启新旅途", 13, Color(UiKit.UI_DIM, 0.52)))
	return row


func _slot_page_count() -> int:
	return maxi(ceili(float(SaveService.SLOT_COUNT) / float(SLOT_PAGE_SIZE)), 1)


func _slot_page_stride() -> float:
	return UiKit.u(float(SLOT_PAGE_SIZE) * float(SLOT_ROW_H + SLOT_ROW_SEP))


func _all_slot_rows() -> Array[Button]:
	var rows: Array[Button] = []
	if _slots_track == null:
		return rows
	for child in _slots_track.get_children():
		if child is Button:
			rows.append(child)
	return rows


func _page_of_slot(slot: int) -> int:
	return int((slot - 1) / SLOT_PAGE_SIZE)


func _fit_slot_track() -> void:
	if _slots_clip == null or _slots_track == null:
		return
	var n := _slots_track.get_child_count()
	var h := 0.0
	if n > 0:
		h = UiKit.u(float(n * SLOT_ROW_H + maxi(n - 1, 0) * SLOT_ROW_SEP))
	_slots_track.size = Vector2(_slots_clip.size.x, h)
	_slots_track.position.x = 0.0
	if _slots_tween == null or not _slots_tween.is_running():
		_slots_track.position.y = -_slot_page_stride() * float(_slot_page)


func _ensure_slot_page(slot: int) -> void:
	var page := _page_of_slot(slot)
	if page != _slot_page:
		_goto_slot_page(page)


func _goto_slot_page(page: int, animate := true) -> void:
	if _slots_track == null:
		return
	page = clampi(page, 0, _slot_page_count() - 1)
	var same := page == _slot_page
	_slot_page = page
	var y := -_slot_page_stride() * float(page)
	if same:
		if not animate:
			_fit_slot_track()
			_slots_track.position.y = y
			_wire_slot_focus()
		return
	if _slots_tween != null and _slots_tween.is_valid():
		_slots_tween.kill()
	_fit_slot_track()
	if not animate:
		_slots_track.position.y = y
		_wire_slot_focus()
		return
	_slots_tween = create_tween()
	_slots_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slots_tween.tween_property(_slots_track, "position:y", y, 0.36)
	_wire_slot_focus()
	_refocus_after_page()


func _refocus_after_page() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null or focused.get_parent() != _slots_track:
		return
	var slot := int(focused.get_meta("slot", 0))
	if slot <= 0:
		return
	if _page_of_slot(slot) == _slot_page:
		return
	var start := _slot_page * SLOT_PAGE_SIZE
	var cards := _all_slot_rows()
	if start >= 0 and start < cards.size():
		cards[start].grab_focus()


func _wire_slot_focus() -> void:
	var fresh := _find_button(_slots_fresh)
	var cards := _all_slot_rows()
	var back := _slots_back
	if fresh == null:
		return
	_link(fresh, "top", fresh)
	_link(fresh, "left", fresh)
	_link(fresh, "right", fresh)
	_link(fresh, "bottom", cards[0] if not cards.is_empty() else (back if back != null else fresh))
	for i in cards.size():
		var card := cards[i]
		var up: Control = cards[i - 1] if i > 0 else fresh
		var down: Control = cards[i + 1] if i + 1 < cards.size() else (back if back != null else card)
		_link(card, "top", up)
		_link(card, "bottom", down)
		_link(card, "left", card)
		_link(card, "right", card)
	if back != null:
		_link(back, "top", cards[cards.size() - 1] if not cards.is_empty() else fresh)
		_link(back, "bottom", back)
		_link(back, "left", back)
		_link(back, "right", back)


func _slot_bar_style(on: bool, exists: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	if on:
		style.bg_color = Color(0.115, 0.122, 0.138, 0.94)
		style.border_color = Color(UiKit.UI_BLOOD.r, UiKit.UI_BLOOD.g, UiKit.UI_BLOOD.b, 0.82)
		style.border_width_left = 3
		style.border_width_top = 1
		style.border_width_right = 1
		style.border_width_bottom = 1
	elif exists:
		style.bg_color = Color(0.068, 0.074, 0.086, 0.84)
		style.border_color = Color(UiKit.UI_BONE, 0.14)
		style.border_width_left = 2
		style.border_width_top = 1
		style.border_width_right = 1
		style.border_width_bottom = 1
	else:
		style.bg_color = Color(0.052, 0.056, 0.066, 0.78)
		style.border_color = Color(UiKit.UI_BONE, 0.08)
		style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _slot_preview(_room: String) -> Texture2D:
	return _load_tex("res://assets/art/ui/title_night.png")


func _load_tex(path: String) -> Texture2D:
	if _preview_cache.has(path):
		return _preview_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		var img := Image.new()
		var abs_path := ProjectSettings.globalize_path(path)
		if img.load(abs_path) == OK or img.load(path) == OK:
			tex = ImageTexture.create_from_image(img)
	_preview_cache[path] = tex
	return tex


func _on_start() -> void:
	if _busy:
		return
	_show_page("slots")


func _open_settings() -> void:
	if _busy:
		return
	_show_page("settings")


func _open_main() -> void:
	if _busy:
		return
	_show_page("main")


func _start_new_game(slot: int) -> void:
	if _busy:
		return
	var target := slot
	if target <= 0:
		target = SaveService.first_empty_slot()
	if target <= 0:
		_slot_note.text = "存档已满。选一份记录覆盖，或先清掉一页。"
		_slot_note.add_theme_color_override("font_color", Color(0.86, 0.48, 0.44, 0.86))
		return
	_busy = true
	Game.start_chapter()
	SaveService.active_slot = target
	SaveService.save_game(target)
	await Fade.play_out()
	get_tree().change_scene_to_file(RoomCatalog.play_path(Game.current_room))


func _continue_slot(slot: int) -> void:
	if _busy:
		return
	if not SaveService.load_game(slot):
		_slot_note.text = "这份记录读不出来。"
		_slot_note.add_theme_color_override("font_color", Color(0.86, 0.48, 0.44, 0.86))
		return
	_busy = true
	await Fade.play_out()
	get_tree().change_scene_to_file(RoomCatalog.play_path(Game.current_room))


func _activate_setting(id: String, button: Button) -> void:
	if id == "language":
		_settings_note.text = "当前版本仅提供简体中文。"
		_settings_note.add_theme_color_override("font_color", Color(UiKit.UI_GOLD, 0.72))
		return
	button.grab_focus()
	_tweak(1)


func _tweak(dir: int) -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus == null or not (focus is Button):
		return
	var button := focus as Button
	if button.has_meta("cat") and not button.has_meta("row"):
		var order := ["display", "audio", "language", "subtitles"]
		var index := order.find(str(button.get_meta("cat")))
		if index < 0:
			return
		index = posmod(index + dir, order.size())
		_cat = order[index]
		_mark_categories()
		_populate_settings()
		(_cat_buttons[_cat] as Button).grab_focus()
		return
	if not button.has_meta("row"):
		return
	var row := str(button.get_meta("row"))
	match row:
		"master":
			SettingsStore.master = SettingsStore.step_volume(SettingsStore.master, dir)
			_set_value(button, SettingsStore.volume_label(SettingsStore.master))
		"music":
			SettingsStore.music = SettingsStore.step_volume(SettingsStore.music, dir)
			_set_value(button, SettingsStore.volume_label(SettingsStore.music))
		"effects":
			SettingsStore.effects = SettingsStore.step_volume(SettingsStore.effects, dir)
			_set_value(button, SettingsStore.volume_label(SettingsStore.effects))
		"fullscreen":
			SettingsStore.fullscreen = not SettingsStore.fullscreen
			_set_value(button, "开" if SettingsStore.fullscreen else "关")
			SettingsStore.apply(true)
		"shake":
			SettingsStore.shake = not SettingsStore.shake
			_set_value(button, "开" if SettingsStore.shake else "关")
		"subtitles":
			SettingsStore.subtitles = not SettingsStore.subtitles
			_set_value(button, "开" if SettingsStore.subtitles else "关")
		"language":
			_settings_note.text = "当前版本仅提供简体中文。"
			_settings_note.add_theme_color_override("font_color", Color(UiKit.UI_GOLD, 0.72))
			return
		_:
			return
	SettingsStore.save_settings()
	SettingsStore.apply(false)
	if Audio.has_method("apply_volumes"):
		Audio.apply_volumes()
	_settings_note.text = "设置已保存。"
	_settings_note.add_theme_color_override("font_color", Color(UiKit.UI_DIM, 0.58))


func _set_value(button: Button, value: String) -> void:
	var line := button.get_node_or_null(^"Line") as SettingLine
	if line != null:
		line.value = value
		line.queue_redraw()


func _row_text(caption: String, value: String) -> String:
	return "%s      %s" % [caption, value]


func _focus_first() -> void:
	match _page:
		"main":
			_focus_first_in(_menu)
		"settings":
			_focus_first_in(_settings_list)
		"slots":
			_focus_first_in(_slots_fresh)


func _focus_first_in(node: Node) -> void:
	var found := _find_button(node)
	if found != null:
		found.grab_focus()


func _find_button(node: Node) -> Button:
	if node is Button:
		var button := node as Button
		if button.focus_mode != Control.FOCUS_NONE and button.visible:
			return button
	for child in node.get_children():
		var found := _find_button(child)
		if found != null:
			return found
	return null


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _input(event: InputEvent) -> void:
	if _page == "settings":
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_open_main()
			return
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			get_viewport().set_input_as_handled()
			_tweak(-1 if event.is_action_pressed("ui_left") else 1)
	elif _page == "slots":
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_open_main()
			return
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				get_viewport().set_input_as_handled()
				_goto_slot_page(_slot_page + 1)
			elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
				get_viewport().set_input_as_handled()
				_goto_slot_page(_slot_page - 1)


func _on_quit() -> void:
	if _busy:
		return
	_busy = true
	await Fade.play_out()
	get_tree().quit()


func _title_button(text: String, callback: Callable, width := 300.0, height := 52.0, font_size := 20, lockup := false, sub := "") -> Button:
	var button := TitleButton.new()
	button.text = text
	button.lockup = lockup
	button.sub_en = sub
	button.flat = true
	button.focus_mode = Control.FOCUS_ALL
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER if lockup else HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(UiKit.u(width), UiKit.u(height))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", UiKit.serif(300))
	button.add_theme_font_size_override("font_size", UiKit.ui(font_size))
	button.add_theme_color_override("font_color", Color(0.82, 0.80, 0.76, 0.72))
	button.add_theme_color_override("font_hover_color", Color(0.96, 0.94, 0.88, 0.96))
	button.add_theme_color_override("font_focus_color", Color(0.97, 0.95, 0.90, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(0.97, 0.95, 0.90, 1.0))
	button.add_theme_constant_override("outline_size", 0)
	button.add_theme_stylebox_override("normal", _empty_style(8, 18))
	button.add_theme_stylebox_override("hover", _empty_style(8, 18))
	button.add_theme_stylebox_override("focus", _empty_style(8, 18))
	button.add_theme_stylebox_override("pressed", _empty_style(8, 18))
	button.add_theme_stylebox_override("hover_pressed", _empty_style(8, 18))
	if callback.is_valid():
		button.pressed.connect(callback)
	button.mouse_entered.connect(func() -> void: button.grab_focus())
	return button


func _small_button(text: String, width: float) -> Button:
	return _title_button(text, Callable(), width, 34, 13, false)


func _empty_style(vpad: int, hpad: int) -> StyleBoxEmpty:
	var style := StyleBoxEmpty.new()
	style.content_margin_left = UiKit.ui(hpad)
	style.content_margin_right = UiKit.ui(hpad)
	style.content_margin_top = UiKit.ui(vpad)
	style.content_margin_bottom = UiKit.ui(vpad)
	return style


func _panel_style(bg: Color, border: Color, pad := 24) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.set_corner_radius_all(0)
	style.shadow_color = Color(0, 0, 0, 0.36)
	style.shadow_size = 22
	style.content_margin_left = pad
	style.content_margin_right = pad
	style.content_margin_top = pad
	style.content_margin_bottom = pad
	return style


func _slot_text(text: String, font_size: int, color: Color) -> Label:
	var node := _label(text, font_size, color)
	node.autowrap_mode = TextServer.AUTOWRAP_OFF
	node.clip_text = false
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


func _label(text: String, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, gothic := false) -> Label:
	var node := Label.new()
	node.text = text
	node.horizontal_alignment = align
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_override("font", UiKit.serif(200 if gothic else 300))
	node.add_theme_font_size_override("font_size", UiKit.ui(font_size))
	node.add_theme_color_override("font_color", color)
	return node


func _section(parent: VBoxContainer, text: String, en: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiKit.ui(12))
	parent.add_child(row)
	row.add_child(_label(text, 13, Color(UiKit.UI_BONE, 0.68)))
	row.add_child(_label(en, 8, Color(UiKit.UI_MIST, 0.35), HORIZONTAL_ALIGNMENT_LEFT, true))


func _gap(height: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, UiKit.u(height))
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


func _separator() -> Control:
	var line := ColorRect.new()
	line.color = Color(0.92, 0.91, 0.88, 0.10)
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _apply_shader(canvas: CanvasItem, path: String) -> void:
	var shader := load(path) as Shader
	if shader == null:
		return
	var material := ShaderMaterial.new()
	material.shader = shader
	canvas.material = material


func _title_probe() -> void:
	for page in ["main", "settings", "slots", "main"]:
		_show_page(page)
		await get_tree().process_frame
	for slot in range(1, SaveService.SLOT_COUNT + 1):
		var summary := SaveService.slot_summary(slot)
		print("TITLE_SLOT %d exists=%s chapter=%s area=%s time=%s" % [slot, summary["exists"], summary["chapter"], summary["area"], summary["time"]])
	print("TITLE_OK")
	get_tree().quit()


func _title_shot() -> void:
	await get_tree().create_timer(0.9).timeout
	for page in ["main", "settings", "slots"]:
		_show_page(page)
		await get_tree().process_frame
		if page == "main":
			await get_tree().create_timer(0.65).timeout
		elif page == "slots":
			await get_tree().process_frame
			await get_tree().process_frame
			await get_tree().create_timer(0.22).timeout
		else:
			await get_tree().create_timer(0.12).timeout
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		var path := ProjectSettings.globalize_path("res://.tools").path_join("title_%s.png" % page)
		image.save_png(path)
		print("TITLE_SHOT ", path, " ", image.get_size())
	get_tree().quit()


func _save_probe() -> void:
	var test_slot := 3
	var path := SaveService.slot_path(test_slot)
	var backup := ""
	var had_backup := FileAccess.file_exists(path)
	if had_backup:
		backup = FileAccess.get_file_as_string(path)
	var failures := PackedStringArray()
	Game.start_chapter()
	SaveService.active_slot = test_slot
	if not SaveService.save_game(test_slot):
		failures.append("save")
	var summary := SaveService.slot_summary(test_slot)
	if not bool(summary.get("exists", false)) or str(summary.get("area", "")) == "":
		failures.append("summary")
	Game.start_new()
	if not SaveService.load_game(test_slot) or not Game.has_flag(&"chapter"):
		failures.append("load")
	if not SaveService.delete_save(test_slot) or SaveService.has_slot(test_slot):
		failures.append("delete")
	if had_backup:
		var restore := FileAccess.open(path, FileAccess.WRITE)
		if restore != null:
			restore.store_string(backup)
			restore.close()
	if failures.is_empty():
		print("SAVE_OK")
	else:
		print("SAVE_FAIL ", failures)
	get_tree().quit()


class TitleFrame extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var L := UiKit.begin_720(self)
		if L.x < 32.0:
			return
		var rect := Rect2(20.0, 18.0, L.x - 40.0, L.y - 36.0)
		Lily.gothic_frame(self, rect, Color(UiKit.UI_BONE, 0.11), Color(UiKit.UI_BONE, 0.34), 22.0)
		Lily.filigree_rule(self, Vector2(L.x * 0.5, 18.0), 86.0, Color(UiKit.UI_BONE, 0.16), Color(UiKit.UI_BLOOD, 0.52))
		Lily.filigree_rule(self, Vector2(L.x * 0.5, L.y - 18.0), 86.0, Color(UiKit.UI_BONE, 0.14), Color(UiKit.UI_GOLD, 0.42))


class SettingsFrame extends Control:
	var show_divider := true

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var L := UiKit.begin_720(self)
		var inset := 32.0
		var rect := Rect2(inset, inset, L.x - inset * 2.0, L.y - inset * 2.0)
		Lily.gothic_frame(self, rect, Color(UiKit.UI_BONE, 0.16), Color(UiKit.UI_GOLD, 0.48), 24.0)
		if show_divider:
			var div_x := 404.0
			draw_line(Vector2(div_x, inset + 34.0), Vector2(div_x, L.y - inset - 34.0), Color(UiKit.UI_BONE, 0.10), 1.0, true)
			Lily.diamond(self, Vector2(div_x, inset + 34.0), 2.5, 2.5, Color(UiKit.UI_GOLD, 0.45))
			Lily.diamond(self, Vector2(div_x, L.y - inset - 34.0), 2.5, 2.5, Color(UiKit.UI_GOLD, 0.45))


class CategoryMark extends Control:
	var host: Button
	var zh := ""
	var en := ""
	var selected := false
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		var on := host != null and is_instance_valid(host) and (host.has_focus() or host.is_hovered())
		var target := 1.0 if (selected or on) else 0.0
		_t = lerpf(_t, target, 1.0 - exp(-14.0 * delta))
		queue_redraw()

	func _draw() -> void:
		var L := UiKit.begin_720(self)
		var on := host != null and is_instance_valid(host) and (host.has_focus() or host.is_hovered())
		var bone := Color(UiKit.UI_BONE, lerpf(0.64, 0.98, _t))
		if _t > 0.02:
			draw_rect(Rect2(0, 6, L.x, L.y - 12), Color(UiKit.UI_BONE, 0.045 * _t))
		if selected:
			draw_rect(Rect2(0, 8, 2.5, L.y - 16), Color(UiKit.UI_BLOOD, 0.92))
			Lily.diamond(self, Vector2(1.2, L.y * 0.5), 3.0, 3.0, Color(UiKit.UI_GOLD_WARM, 0.88))
		elif on:
			draw_rect(Rect2(0, 12, 1.5, L.y - 24), Color(UiKit.UI_BONE, 0.42))
		var font := UiKit.serif(300)
		draw_string(font, Vector2(20 + _t * 4.0, 28), zh, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, bone)
		Lily.tracked(self, UiKit.serif(200), Vector2(20 + _t * 4.0, 50), en, 10, Color(UiKit.UI_MIST, lerpf(0.40, 0.68, _t)), 3.0)


class SettingLine extends Control:
	var host: Button
	var caption := ""
	var en := ""
	var value := ""
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		var on := host != null and is_instance_valid(host) and (host.has_focus() or host.is_hovered())
		_t = lerpf(_t, 1.0 if on else 0.0, 1.0 - exp(-14.0 * delta))
		queue_redraw()

	func _draw() -> void:
		var L := UiKit.begin_720(self)
		var on := host != null and is_instance_valid(host) and (host.has_focus() or host.is_hovered())
		var bone := Color(UiKit.UI_BONE, lerpf(0.76, 0.98, _t))
		var dim := Color(UiKit.UI_MIST, lerpf(0.38, 0.64, _t))
		if _t > 0.02:
			draw_rect(Rect2(0, 6, L.x, L.y - 12), Color(UiKit.UI_BONE, 0.045 * _t))
			draw_rect(Rect2(0, 8, 2.5, L.y - 16), Color(UiKit.UI_BLOOD, 0.86 * _t))
		draw_line(Vector2(0, L.y - 1), Vector2(L.x, L.y - 1), Color(UiKit.UI_BONE, 0.08), 1.0, true)
		var font := UiKit.serif(300)
		draw_string(font, Vector2(22 + _t * 3.0, 32), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, bone)
		Lily.tracked(self, UiKit.serif(200), Vector2(22 + _t * 3.0, 54), en, 10, dim, 2.4)

		var row_id := str(host.get_meta("row", "")) if host != null else ""
		var well := Rect2(L.x - 246, 15, 228, L.y - 30)
		draw_rect(well, Color(UiKit.UI_OBSIDIAN, 0.56 if on else 0.34))
		UiKit.frame(self, well, Color(UiKit.UI_GOLD if on else UiKit.UI_BONE, 0.42 if on else 0.14), 1.0)
		if row_id in ["master", "music", "effects"]:
			var vol := SettingsStore.master if row_id == "master" else (SettingsStore.music if row_id == "music" else SettingsStore.effects)
			var bar_x := well.position.x + 18.0
			var bar_w := well.size.x - 86.0
			var bar_y := well.get_center().y
			draw_line(Vector2(bar_x, bar_y), Vector2(bar_x + bar_w, bar_y), Color(UiKit.UI_BONE, 0.16), 2.0, true)
			draw_line(Vector2(bar_x, bar_y), Vector2(bar_x + bar_w * vol, bar_y), Color(UiKit.UI_GOLD_WARM if on else UiKit.UI_GOLD, 0.88), 2.2, true)
			Lily.diamond(self, Vector2(bar_x + bar_w * vol, bar_y), 5.0, 5.0, Color(UiKit.UI_BONE, 0.96), Color(UiKit.UI_BLOOD, 0.85), 1.1)
			draw_string(font, Vector2(well.end.x - 56, bar_y + 6.0), value, HORIZONTAL_ALIGNMENT_RIGHT, 44.0, 15, Color(UiKit.UI_GOLD_WARM, 0.95 if on else 0.78))
		elif value == "开" or value == "关":
			var is_on := value == "开"
			var cx := well.position.x + well.size.x * 0.38
			var cy := well.get_center().y
			draw_line(Vector2(cx - 24.0, cy), Vector2(cx + 24.0, cy), Color(UiKit.UI_GOLD if is_on else UiKit.UI_MIST, 0.52), 1.4, true)
			var knob_x := cx + (16.0 if is_on else -16.0)
			Lily.diamond(self, Vector2(knob_x, cy), 5.4, 5.4, Color(UiKit.UI_GOLD_WARM if is_on else UiKit.UI_DIM, 0.92), Color(UiKit.UI_BONE, 0.85), 1.0)
			draw_string(font, Vector2(well.position.x + well.size.x * 0.56, cy + 6.5), value, HORIZONTAL_ALIGNMENT_CENTER, 72.0, 18, Color(UiKit.UI_GOLD_WARM if is_on else UiKit.UI_MIST, 0.94 if on else 0.72))
		else:
			var arrow := Color(UiKit.UI_BONE, 0.72 if on else 0.28)
			draw_string(font, Vector2(well.position.x + 14, well.position.y + well.size.y * 0.68), "‹", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, arrow)
			draw_string(font, Vector2(well.end.x - 28, well.position.y + well.size.y * 0.68), "›", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, arrow)
			draw_string(font, Vector2(well.position.x, well.position.y + well.size.y * 0.66), value, HORIZONTAL_ALIGNMENT_CENTER, well.size.x, 18, Color(UiKit.UI_GOLD, 0.94 if on else 0.78))


class TitleButton extends Button:
	var lockup := false
	var sub_en := ""
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _process(delta: float) -> void:
		var target := 1.0 if (has_focus() or is_hovered()) else 0.0
		if not is_equal_approx(_t, target):
			_t = lerpf(_t, target, 1.0 - exp(-13.0 * delta))
			if absf(_t - target) < 0.005:
				_t = target
			queue_redraw()

	func _draw() -> void:
		var L := UiKit.begin_720(self)
		if not lockup:
			if _t > 0.01:
				var ink := Color(0.92, 0.88, 0.80, 0.42 * _t)
				draw_line(Vector2(18, L.y - 5), Vector2(18 + minf(L.x - 36.0, 130.0) * _t, L.y - 5), ink, 1.2, true)
				Lily.diamond(self, Vector2(10, L.y * 0.5), 3.0, 3.0, Color(UiKit.UI_BLOOD, 0.85 * _t))
			return
		if _t <= 0.01:
			return
		var mid := L.y * 0.5
		var cx := L.x * 0.5
		var wing := 112.0 * _t
		# Subtle obsidian gothic ribbon behind active button
		var ribbon := Rect2(cx - wing - 16.0, 5.0, (wing + 16.0) * 2.0, L.y - 10.0)
		draw_rect(ribbon, Color(UiKit.UI_OBSIDIAN, 0.44 * _t), true)
		draw_line(Vector2(cx - wing, 5.0), Vector2(cx + wing, 5.0), Color(UiKit.UI_BONE, 0.18 * _t), 1.0, true)
		draw_line(Vector2(cx - wing, L.y - 5.0), Vector2(cx + wing, L.y - 5.0), Color(UiKit.UI_BONE, 0.28 * _t), 1.0, true)
		draw_line(Vector2(cx - wing * 0.45, L.y - 5.0), Vector2(cx + wing * 0.45, L.y - 5.0), Color(UiKit.UI_BLOOD, 0.72 * _t), 1.4, true)
		# Symmetrical gothic diamond clasps
		var ink := Color(UiKit.UI_BONE, 0.90 * _t)
		var blood := Color(UiKit.UI_BLOOD, 0.85 * _t)
		for side: float in [-1.0, 1.0]:
			var dx := cx + side * (62.0 + 14.0 * _t)
			Lily.diamond(self, Vector2(dx, mid), 4.0, 4.0, Color(blood, 0.35), ink, 1.0)
			Lily.diamond(self, Vector2(dx, mid), 1.6, 1.6, Color(UiKit.UI_GOLD_WARM, 0.92 * _t))
			draw_line(Vector2(dx + side * 7.0, mid), Vector2(dx + side * (26.0 * _t), mid), Color(ink, 0.45), 1.0, true)
		if sub_en != "":
			var en_font := UiKit.title(300)
			var ew := Lily.tracked_width(en_font, sub_en, 8, 2.2)
			Lily.tracked(self, en_font, Vector2(cx - ew * 0.5, L.y - 8.5), sub_en, 8, Color(UiKit.UI_GOLD, 0.52 * _t), 2.2)


class SlotPreview extends Control:
	var texture: Texture2D
	var lit := true
	var host: Button

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _process(_delta: float) -> void:
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if texture == null or size.x < 8.0:
			return
		var on := host != null and is_instance_valid(host) and (host.has_focus() or host.is_hovered())
		var left := size.x * 0.46
		var area := Rect2(left, 0.0, size.x - left, size.y)
		var ts := texture.get_size()
		if ts.x < 1.0 or ts.y < 1.0:
			return
		var cover := maxf(area.size.x / ts.x, area.size.y / ts.y)
		var src := Vector2(area.size.x / cover, area.size.y / cover)
		var src_pos := Vector2((ts.x - src.x) * 0.52, (ts.y - src.y) * 0.28)
		var alpha := 0.96 if lit else 0.42
		var tint := Color(0.92, 0.93, 0.95, alpha) if lit else Color(0.46, 0.48, 0.52, alpha)
		draw_texture_rect_region(texture, area, Rect2(src_pos, src), tint)
		var bar := Color(0.115, 0.122, 0.138, 1.0) if on else Color(0.068, 0.074, 0.086, 1.0)
		if not lit:
			bar = Color(0.115, 0.122, 0.138, 1.0) if on else Color(0.052, 0.056, 0.066, 1.0)
		var fade_a := area.size.x * 0.30
		var fade_b := area.size.x * 0.62
		draw_polygon(PackedVector2Array([
			Vector2(area.position.x, 0.0),
			Vector2(area.position.x + fade_a, 0.0),
			Vector2(area.position.x + fade_a, size.y),
			Vector2(area.position.x, size.y),
		]), PackedColorArray([bar, Color(bar, 0.55), Color(bar, 0.55), bar]))
		draw_polygon(PackedVector2Array([
			Vector2(area.position.x + fade_a, 0.0),
			Vector2(area.position.x + fade_b, 0.0),
			Vector2(area.position.x + fade_b, size.y),
			Vector2(area.position.x + fade_a, size.y),
		]), PackedColorArray([Color(bar, 0.55), Color(bar, 0.0), Color(bar, 0.0), Color(bar, 0.55)]))
		draw_rect(Rect2(area.position.x, 0.0, area.size.x, 8.0), Color(0.01, 0.01, 0.02, 0.22))
		draw_rect(Rect2(area.position.x, size.y - 8.0, area.size.x, 8.0), Color(0.01, 0.01, 0.02, 0.28))
		if on:
			Lily.diamond(self, Vector2(size.x - 16.0, size.y * 0.5), 4.0, 4.0, Color(UiKit.UI_BLOOD, 0.85), Color(UiKit.UI_GOLD_WARM, 0.85), 1.0)


class TitleLockup extends Control:
	const EYE := preload("res://assets/art/ui/hud_eye.png")
	var _time := 0.0
	var eye_rect := Rect2()
	var bloom := 1.0
	var _pulse := 1.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var halo := EyeHalo.new()
		halo.show_behind_parent = true
		halo.set_anchors_preset(Control.PRESET_FULL_RECT)
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(halo)

	func _process(delta: float) -> void:
		_time += delta
		_refresh_eye()
		queue_redraw()

	func _refresh_eye() -> void:
		var L := size / UiKit.FROM_720
		if L.x < 8.0:
			return
		var font := UiKit.serif(200)
		var title_size := 92
		var gap := 22.0
		var left_w := Lily.tracked_width(font, "不查", title_size, gap)
		var eye_h := 78.0
		var eye_w := eye_h * float(EYE.get_width()) / float(EYE.get_height())
		var mid_gap := 18.0
		var baseline_y := L.y * (1.0 / 3.0)
		var x := L.x * 0.5 - (left_w + mid_gap + eye_w + mid_gap + Lily.tracked_width(font, "小镇", title_size, gap)) * 0.5
		eye_rect = Rect2(x + left_w + mid_gap, baseline_y - title_size * 0.70, eye_w, eye_h)
		_pulse = 0.94 + 0.06 * sin(_time * 0.42)
		bloom = 0.70 + 0.30 * (0.5 + 0.5 * sin(_time * 1.28))

	func _draw() -> void:
		var L := UiKit.begin_720(self)
		var font := UiKit.serif(200)
		var body := UiKit.serif(300)
		var title_font := UiKit.title(300)
		var title_size := 92
		var gap := 22.0
		var left := "不查"
		var right := "小镇"
		var left_w := Lily.tracked_width(font, left, title_size, gap)
		var right_w := Lily.tracked_width(font, right, title_size, gap)
		var mid_gap := 18.0
		var total := left_w + mid_gap + eye_rect.size.x + mid_gap + right_w
		var baseline_y := L.y * (1.0 / 3.0)
		var x := L.x * 0.5 - total * 0.5
		var ink := Color(0.96, 0.94, 0.88, 0.97 * _pulse)
		var shade := Color(0.02, 0.03, 0.04, 0.65)
		var glow := Color(0.92, 0.90, 0.84, 0.10 * _pulse)

		# Subtle upper Latin gothic crest
		var over := "B U C H A   ·   F A L S E   C H R O N I C L E"
		var over_w := Lily.tracked_width(title_font, over, 9, 2.2)
		Lily.tracked(self, title_font, Vector2(L.x * 0.5 - over_w * 0.5, baseline_y - 94.0), over, 9, Color(UiKit.UI_MIST, 0.46 * _pulse), 2.2)

		for dir in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
			Lily.tracked(self, font, Vector2(x, baseline_y) + dir, left, title_size, glow, gap)
		Lily.tracked(self, font, Vector2(x, baseline_y + 2.5), left, title_size, shade, gap)
		Lily.tracked(self, font, Vector2(x, baseline_y), left, title_size, ink, gap)
		if eye_rect.size.x > 2.0:
			draw_texture_rect(EYE, eye_rect, false, Color(1, 1, 1, 0.94 * _pulse))
		var rx := x + left_w + mid_gap + eye_rect.size.x + mid_gap
		for dir in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
			Lily.tracked(self, font, Vector2(rx, baseline_y) + dir, right, title_size, glow, gap)
		Lily.tracked(self, font, Vector2(rx, baseline_y + 2.5), right, title_size, shade, gap)
		Lily.tracked(self, font, Vector2(rx, baseline_y), right, title_size, ink, gap)

		# Gothic filigree divider beneath main title
		Lily.filigree_rule(self, Vector2(L.x * 0.5, baseline_y + 28.0), 178.0, Color(UiKit.UI_BONE, 0.24), Color(UiKit.UI_BLOOD, 0.72 * _pulse))

		var subtitle := "寂 雪 之 夜  ·  伪 书 第 一 章"
		var sub_size := 15
		var sub_gap := 6.5
		var sw := Lily.tracked_width(body, subtitle, sub_size, sub_gap)
		Lily.tracked(self, body, Vector2(L.x * 0.5 - sw * 0.5, baseline_y + 58.0), subtitle, sub_size, Color(UiKit.UI_BONE, 0.62 * _pulse), sub_gap)


class EyeHalo extends Control:
	var _tex: Texture2D

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat
		_tex = _radial(96)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		UiKit.begin_720(self)
		var host := get_parent() as TitleLockup
		if host == null or _tex == null or host.eye_rect.size.x < 2.0:
			return
		var rect := host.eye_rect
		var center := rect.get_center()
		var bloom := host.bloom
		var wide := rect.size.y * 3.6
		draw_texture_rect(_tex, Rect2(center - Vector2(wide, wide) * 0.5, Vector2(wide, wide)), false, Color(0.66, 0.22, 0.20, 0.22 * bloom))
		var gold_w := rect.size.y * 2.6
		draw_texture_rect(_tex, Rect2(center - Vector2(gold_w, gold_w) * 0.5, Vector2(gold_w, gold_w)), false, Color(0.92, 0.86, 0.72, 0.34 * bloom))
		var mid := rect.size.y * 1.50
		draw_texture_rect(_tex, Rect2(center - Vector2(mid, mid) * 0.5, Vector2(mid, mid)), false, Color(1.0, 0.96, 0.88, 0.28 * bloom))
		var core := rect.size.y * 0.62
		draw_texture_rect(_tex, Rect2(center - Vector2(core, core) * 0.5, Vector2(core, core)), false, Color(1.0, 0.99, 0.94, 0.22 * bloom))
		draw_texture_rect(TitleLockup.EYE, rect.grow(rect.size.y * 0.16), false, Color(0.97, 0.95, 0.88, 0.22 * bloom))

	func _radial(edge: int) -> ImageTexture:
		var image := Image.create(edge, edge, false, Image.FORMAT_RGBA8)
		var c := (edge - 1) * 0.5
		for y in edge:
			for x in edge:
				var t := clampf(1.0 - Vector2(x - c, y - c).length() / c, 0.0, 1.0)
				t = t * t * (3.0 - 2.0 * t)
				t *= t
				image.set_pixel(x, y, Color(1, 1, 1, t))
		return ImageTexture.create_from_image(image)


class MoteField extends Control:
	const COUNT := 32
	var _time := 0.0
	var _motes: Array[Dictionary] = []
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat
		_rng.seed = 0xF1A7E
		for i in COUNT:
			_motes.append(_birth(true))

	func _birth(anywhere: bool) -> Dictionary:
		return {
			"p": Vector2(_rng.randf(), _rng.randf() if anywhere else _rng.randf_range(0.92, 1.06)),
			"v": Vector2(_rng.randf_range(-0.028, 0.032), _rng.randf_range(-0.042, 0.012)),
			"r": _rng.randf_range(0.7, 1.85),
			"phase": _rng.randf() * TAU,
			"life": _rng.randf() if anywhere else 0.0,
			"span": _rng.randf_range(6.0, 12.0),
			"twinkle": _rng.randf_range(0.55, 1.7),
			"sway": _rng.randf_range(0.014, 0.038),
		}

	func _process(delta: float) -> void:
		_time += delta
		for i in _motes.size():
			var mote: Dictionary = _motes[i]
			var pos: Vector2 = mote["p"]
			var vel: Vector2 = mote["v"]
			pos.x += (vel.x + sin(_time * 0.62 + float(mote["phase"])) * float(mote["sway"])) * delta
			pos.y += (vel.y + cos(_time * 0.41 + float(mote["phase"]) * 0.7) * float(mote["sway"]) * 0.42) * delta
			pos.x = fposmod(pos.x, 1.0)
			mote["life"] = float(mote["life"]) + delta / float(mote["span"])
			if pos.y < -0.06 or pos.y > 1.08 or float(mote["life"]) >= 1.0:
				_motes[i] = _birth(false)
			else:
				mote["p"] = pos
				_motes[i] = mote
		queue_redraw()

	func _draw() -> void:
		var L := UiKit.begin_720(self)
		if L.x < 8.0:
			return
		for mote in _motes:
			var fade := sin(float(mote["life"]) * PI)
			if fade <= 0.02:
				continue
			var twinkle := 0.52 + 0.48 * sin(_time * float(mote["twinkle"]) * TAU + float(mote["phase"]))
			var alpha := 0.34 * fade * twinkle
			var at: Vector2 = mote["p"] * L
			var radius: float = mote["r"]
			draw_circle(at, radius * 3.8, Color(0.90, 0.92, 0.96, alpha * 0.12))
			draw_circle(at, radius * 1.7, Color(0.97, 0.98, 1.0, alpha * 0.34))
			draw_circle(at, radius * 0.55, Color(1.0, 1.0, 1.0, alpha))


class RainField extends Control:
	const COUNT := 132
	var _drops: Array[Vector4] = []
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rng.seed = 0xB0C4A
		for i in COUNT:
			_drops.append(Vector4(
				_rng.randf(),
				_rng.randf(),
				_rng.randf_range(0.035, 0.070),
				_rng.randf_range(5.0, 13.0)
			))

	func _process(delta: float) -> void:
		for i in _drops.size():
			var drop := _drops[i]
			drop.y = fposmod(drop.y + drop.z * delta, 1.08)
			_drops[i] = drop
		queue_redraw()

	func _draw() -> void:
		var L := UiKit.begin_720(self)
		var w := L.x
		var h := L.y
		for i in _drops.size():
			var drop := _drops[i]
			var x := drop.x * w + drop.y * 8.0
			var y := drop.y * h
			var alpha := 0.055 + (i % 7) * 0.010
			draw_line(Vector2(x, y), Vector2(x + 2.4, y + drop.w), Color(0.83, 0.87, 0.92, alpha), 1.0, true)
		draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.05, 0.03), true)
