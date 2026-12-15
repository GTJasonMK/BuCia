extends CanvasLayer
## 暂停与全图覆盖层：接入动态磨砂模糊过渡动画与哥特薄雾层。

var _root: Control
var _veil: ColorRect
var _fog: ColorRect
var _veil_mat: ShaderMaterial
var _open_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	visible = true
	_build()
	_root.visible = false


func _input(event: InputEvent) -> void:
	var open := _root != null and _root.visible
	if event.is_action_pressed("map"):
		if open:
			var menu := _menu()
			if menu != null and menu.has_method("showing_map") and menu.showing_map():
				_resume()
			elif menu != null:
				menu.open_map()
			get_viewport().set_input_as_handled()
		elif not Fade.busy and not get_tree().paused and not Dialogue.is_open():
			_show_menu(true)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if open:
			_resume()
			get_viewport().set_input_as_handled()
		elif not Fade.busy and not get_tree().paused and not Dialogue.is_open() and event.is_action_pressed("pause"):
			_show_menu(false)
			get_viewport().set_input_as_handled()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_veil = ColorRect.new()
	_veil.name = "FrostedBackdrop"
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := load("res://assets/art/ui/menu_blur.gdshader") as Shader
	if shader != null:
		_veil_mat = ShaderMaterial.new()
		_veil_mat.shader = shader
		_veil_mat.set_shader_parameter("blur_pixels", 3.6)
		_veil_mat.set_shader_parameter("veil_alpha", 0.52)
		_veil.material = _veil_mat
	else:
		_veil.color = Color(0.045, 0.052, 0.062, 0.78)
	_root.add_child(_veil)

	# 极淡的流动雾气层，增强终焉之莉莉丝式的静止冬夜质感
	var fog_shader := load("res://assets/art/ui/title_fog.gdshader") as Shader
	if fog_shader != null:
		_fog = ColorRect.new()
		_fog.name = "MenuFog"
		_fog.color = Color(1, 1, 1, 1)
		_fog.modulate = Color(1, 1, 1, 0.42)
		_fog.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fog_mat := ShaderMaterial.new()
		fog_mat.shader = fog_shader
		_fog.material = fog_mat
		_root.add_child(_fog)

	var menu := preload("res://scripts/ui/lily_menu.gd").new()
	menu.name = "LilyMenu"
	menu.visible = false
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	menu.resume_requested.connect(_resume)
	menu.title_requested.connect(_title)
	menu.map_closed.connect(_resume)
	_root.add_child(menu)


func _menu() -> Control:
	return _root.get_node_or_null(^"LilyMenu") as Control


func _show_menu(on_map: bool) -> void:
	_root.visible = true
	get_tree().paused = true
	_hud_visible(false)
	var menu := _menu()
	for child in _root.get_children():
		child.visible = (child == menu or child == _veil or child == _fog)
	if menu == null:
		return
	if on_map and menu.has_method("open_map"):
		menu.open_map()
	elif menu.has_method("open_menu"):
		menu.open_menu()
	_animate_open(menu)


func _animate_open(menu: Control) -> void:
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	menu.modulate.a = 0.0
	if _veil_mat != null:
		_veil_mat.set_shader_parameter("blur_pixels", 0.4)
		_veil_mat.set_shader_parameter("veil_alpha", 0.14)
	_open_tween = create_tween()
	_open_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_open_tween.set_parallel(true)
	_open_tween.tween_property(menu, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _veil_mat != null:
		_open_tween.tween_method(func(v: float) -> void:
			_veil_mat.set_shader_parameter("blur_pixels", lerpf(0.4, 3.8, v))
			_veil_mat.set_shader_parameter("veil_alpha", lerpf(0.14, 0.54, v))
		, 0.0, 1.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _resume() -> void:
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	get_tree().paused = false
	_root.visible = false
	_hud_visible(true)
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null and is_ancestor_of(focus):
		focus.release_focus()


func _title() -> void:
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	get_tree().paused = false
	_root.visible = false
	_hud_visible(true)
	await Fade.play_out()
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _hud_visible(on: bool) -> void:
	var hud := get_parent().get_node_or_null("HUD") as CanvasLayer
	if hud != null:
		hud.visible = on
