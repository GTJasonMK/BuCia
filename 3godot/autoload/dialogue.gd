extends CanvasLayer
## 类银河里的 Gal 对白：设置同款磨砂蒙版 + 摄像机对话框 + 立绘口型，不用独立摄像机 UI。

signal finished

const PAIR_OFFSET := 0.18
const TRANSITION := 0.2
const BOX_DESIGN_W := 2729.0
const BOX_DESIGN_H := 482.0
const NAME_X_AT_1920 := 400.0
const TEXT_Y_AT_1080 := 100.0
const DIM_BRIGHT := -0.1
const DIM_ZOOM := 0.99
const DIM_Y := 5.0

const _Text := preload("res://scripts/ui/shrinking_text.gd")
const _Sprite := preload("res://scripts/ui/talk_sprite.gd")
const _Scripts := preload("res://scripts/core/story_scripts.gd")
const _Catalog := preload("res://scripts/core/character_catalog.gd")

var _root: Control
var _veil: ColorRect
var _stage: Control
var _box: TextureRect
var _name: Label
var _text
var _choices: VBoxContainer
var _open := false
var _busy_choice := false
var _nodes: Dictionary = {}
var _queue: Array = []
var _pair: Array[String] = []
var _active := ""
var _last_side := "left"
var _sprites: Dictionary = {}
var _was_paused := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 35
	visible = true
	_build()
	_root.visible = false
	get_viewport().size_changed.connect(_on_view_resized)


func is_open() -> bool:
	return _open


func play(id: String) -> void:
	if _open or Fade.busy:
		return
	var pack: Dictionary = _Scripts.of(id)
	if pack.is_empty():
		return
	_nodes = pack.get("nodes", {}) as Dictionary
	var start := str(pack.get("start", "start"))
	if not _nodes.has(start):
		return
	_open = true
	_busy_choice = false
	_was_paused = get_tree().paused
	get_tree().paused = true
	_hud(false)
	_root.visible = true
	_clear_stage()
	_layout()
	_goto(start)
	EventBus.dialogue_started.emit()


func play_and_wait(id: String) -> void:
	play(id)
	if _open:
		await finished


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
		var material := ShaderMaterial.new()
		material.shader = shader
		_veil.material = material
	else:
		_veil.color = Color(0.055, 0.06, 0.066, 0.72)
	_root.add_child(_veil)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stage)
	_box = TextureRect.new()
	_box.name = "DialogueBox"
	_box.texture = load("res://assets/art/ui/dialogue_box.png") as Texture2D
	_box.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_box.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_box.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_box)
	_name = Label.new()
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name.add_theme_font_override("font", UiKit.serif(500))
	_name.add_theme_color_override("font_color", Color(0.96, 0.95, 0.92, 1.0))
	_root.add_child(_name)
	_text = _Text.new()
	_text.name = "Line"
	_root.add_child(_text)
	_choices = VBoxContainer.new()
	_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	_choices.add_theme_constant_override("separation", 8)
	_choices.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_choices)


func _on_view_resized() -> void:
	if _open:
		_layout()


func _input(event: InputEvent) -> void:
	if not _open or _busy_choice:
		return
	var press := event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("attack")
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		press = press or (mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT)
	if not press:
		return
	get_viewport().set_input_as_handled()
	_advance()


func _advance() -> void:
	if _busy_choice:
		return
	if _text != null and _text.has_method("is_done") and not _text.is_done():
		_text.complete()
		_stop_talking()
		return
	_next_beat()


func _goto(label: String) -> void:
	_busy_choice = false
	_clear_choices()
	var node: Variant = _nodes.get(label, [])
	_queue = []
	if node is Array:
		_queue = (node as Array).duplicate()
	_next_beat()


func _next_beat() -> void:
	while not _queue.is_empty():
		var beat: Variant = _queue.pop_front()
		if not beat is Dictionary:
			continue
		var row: Dictionary = beat
		var kind := str(row.get("kind", "say"))
		match kind:
			"flag":
				Game.set_flag(StringName(str(row.get("id", ""))))
				continue
			"goto":
				_goto(str(row.get("to", "")))
				return
			"menu":
				_show_menu(row.get("options", []) as Array)
				return
			_:
				_say(str(row.get("who", "")), str(row.get("text", "")))
				return
	_close()


func _say(who: String, text: String) -> void:
	_name.text = _Catalog.display_name(who) if _Catalog.has_tag(who) else who
	_name.visible = not who.is_empty()
	if _Catalog.has_tag(who):
		_set_active(who)
		_talk(who, text)
	else:
		_stop_talking()
	if _text.has_method("play"):
		_text.play(text)


func _show_menu(options: Array) -> void:
	_busy_choice = true
	_stop_talking()
	_clear_choices()
	for raw in options:
		if not raw is Dictionary:
			continue
		var opt: Dictionary = raw
		var caption := str(opt.get("text", ""))
		var dest := str(opt.get("to", ""))
		var button := UiKit.button(caption)
		button.custom_minimum_size = Vector2(420, 36)
		button.pressed.connect(_pick_choice.bind(caption, dest))
		_choices.add_child(button)
	_choices.visible = true
	if _choices.get_child_count() > 0:
		(_choices.get_child(0) as Control).grab_focus()


func _pick_choice(caption: String, dest: String) -> void:
	_busy_choice = false
	_clear_choices()
	_queue.push_front({"kind": "goto", "to": dest})
	if not caption.is_empty():
		_queue.push_front({"who": "tsibela", "text": caption})
	_next_beat()


func _close() -> void:
	_stop_talking()
	_clear_stage()
	_clear_choices()
	_open = false
	_busy_choice = false
	_queue.clear()
	_nodes = {}
	_root.visible = false
	get_tree().paused = _was_paused
	_hud(true)
	finished.emit()
	EventBus.dialogue_finished.emit()


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.x < 8.0 or view.y < 8.0:
		return
	var sx := view.x / 1920.0
	var sy := view.y / 1080.0
	var box_h := BOX_DESIGN_H * (view.x / BOX_DESIGN_W)
	_box.position = Vector2(0.0, view.y - box_h)
	_box.size = Vector2(view.x, box_h)
	var name_x := NAME_X_AT_1920 * sx
	var name_y := view.y - box_h + 18.0 * sy
	var name_size: int = 27
	if _text != null and _text.has_method("name_size"):
		name_size = int(_text.name_size())
	_name.add_theme_font_size_override("font_size", name_size)
	_name.position = Vector2(name_x, name_y)
	_name.size = Vector2(view.x - name_x - 40.0 * sx, name_size + 8.0)
	_text.position = Vector2(name_x, view.y - box_h + TEXT_Y_AT_1080 * sy)
	_text.size = Vector2(view.x - name_x - 64.0 * sx, box_h - TEXT_Y_AT_1080 * sy - 16.0 * sy)
	_choices.position = Vector2(view.x * 0.5 - 210.0, view.y - box_h - 160.0)
	_choices.size = Vector2(420.0, 150.0)
	_place_pair(false)


func _set_active(tag: String) -> void:
	if not _Catalog.has_tag(tag):
		return
	if tag in _pair:
		_active = tag
		if _pair.size() >= 2:
			_last_side = "left" if _pair[0] == tag else "right"
		_refresh_pair()
		_ensure_sprite(tag)
		return
	if _pair.size() >= 2:
		if _last_side == "left":
			_pair.assign([_pair[0], tag])
		else:
			_pair.assign([tag, _pair[1]])
	elif _pair.size() == 1:
		if _last_side == "left":
			_pair.assign([_pair[0], tag])
		else:
			_pair.assign([tag, _pair[0]])
	else:
		_pair.assign([tag])
		_last_side = "left"
	_active = tag
	if _pair.size() >= 2:
		_last_side = "left" if _pair[0] == tag else "right"
	_refresh_pair()


func _refresh_pair() -> void:
	var keep: Dictionary = {}
	for tag in _pair:
		keep[tag] = true
		_ensure_sprite(tag)
	for tag in _sprites.keys():
		if not keep.has(tag):
			var stale: Node = _sprites[tag]
			stale.queue_free()
			_sprites.erase(tag)
	_place_pair(true)


func _place_pair(animate: bool) -> void:
	var view := get_viewport().get_visible_rect().size
	if _pair.size() == 1:
		_pose(_pair[0], 0.5 - PAIR_OFFSET, _pair[0] == _active, view, animate)
		return
	if _pair.size() >= 2:
		_pose(_pair[0], 0.5 - PAIR_OFFSET, _pair[0] == _active, view, animate)
		_pose(_pair[1], 0.5 + PAIR_OFFSET, _pair[1] == _active, view, animate)


func _pose(tag: String, x_align: float, active: bool, view: Vector2, animate: bool) -> void:
	var sprite := _sprites.get(tag) as Control
	if sprite == null or not sprite.has_method("place"):
		return
	sprite.call("place", view, x_align)
	var zoom := 1.0 if active else DIM_ZOOM
	var y_off := 0.0 if active else DIM_Y * (view.y / 1080.0)
	var bright := 0.0 if active else DIM_BRIGHT
	var shade := Color(1.0 + bright, 1.0 + bright, 1.0 + bright, 1.0)
	var base_y: float = sprite.position.y
	if sprite.has_meta("pose_tween"):
		var old: Variant = sprite.get_meta("pose_tween")
		if old is Tween:
			(old as Tween).kill()
	if not animate:
		sprite.scale = Vector2(zoom, zoom)
		sprite.modulate = shade
		sprite.position.y = base_y + y_off
		return
	var tween: Tween = sprite.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", Vector2(zoom, zoom), TRANSITION).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "modulate", shade, TRANSITION).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "position:y", base_y + y_off, TRANSITION).set_trans(Tween.TRANS_SINE)
	sprite.set_meta("pose_tween", tween)


func _ensure_sprite(tag: String) -> Control:
	if _sprites.has(tag) and is_instance_valid(_sprites[tag]):
		return _sprites[tag]
	var sprite := _Sprite.new()
	sprite.name = tag
	_stage.add_child(sprite)
	sprite.configure(tag)
	_sprites[tag] = sprite
	return sprite


func _talk(tag: String, text: String) -> void:
	for other in _sprites.keys():
		var sprite: Control = _sprites[other]
		if other == tag:
			sprite.call("start_talk", text)
		else:
			sprite.call("stop_talk")


func _stop_talking() -> void:
	for tag in _sprites.keys():
		(_sprites[tag] as Control).call("stop_talk")


func _clear_stage() -> void:
	_pair.clear()
	_active = ""
	_last_side = "left"
	for tag in _sprites.keys():
		(_sprites[tag] as Node).queue_free()
	_sprites.clear()


func _clear_choices() -> void:
	for child in _choices.get_children():
		child.queue_free()
	_choices.visible = false


func _hud(on: bool) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var hud := scene.get_node_or_null("HUD") as CanvasLayer
	if hud != null:
		hud.visible = on
