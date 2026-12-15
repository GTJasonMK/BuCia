extends CanvasLayer

const _Field := preload("res://scripts/ui/field_hud.gd")

var _field: Control


func _ready() -> void:
	layer = 10
	_build()
	EventBus.health_changed.connect(func(current: int, _m: int) -> void:
		_field.note_health(current)
	)
	EventBus.ability_unlocked.connect(func(_id: StringName) -> void: _field.queue_redraw())
	EventBus.level_changed.connect(func(_l: int, _x: int, _n: int) -> void: _field.queue_redraw())
	EventBus.weapon_changed.connect(func(_id: StringName) -> void:
		if _field.has_method("note_weapon_swap"):
			_field.note_weapon_swap()
		else:
			_field.queue_redraw()
	)
	EventBus.room_changed.connect(_on_room)
	EventBus.toast_requested.connect(_field.show_toast)
	EventBus.interact_prompt_changed.connect(func(text: String) -> void:
		_field.prompt = text
		_field.queue_redraw()
	)
	_field.note_health(Game.health)
	if Game.current_room != &"" and RoomCatalog.DATA.has(Game.current_room):
		call_deferred("_show_current_room")


func _build() -> void:
	_field = _Field.new()
	_field.name = "Field"
	add_child(_field)


func _on_room(_id: StringName, display_name: String) -> void:
	_field.show_place(display_name)


func _show_current_room() -> void:
	_field.show_place(RoomCatalog.display_name(Game.current_room))
