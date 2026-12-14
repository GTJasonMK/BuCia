extends Node3D
## 路过门口按 F 进屋/出门/下井/检查锁门/休息点。
## 街上只显示外景，室内是另一张横版切片。

@export var prompt := "进入"
@export var target_room: StringName = &""
@export var target_spawn: StringName = &"default"
@export var reach := 1.35
@export var vertical_reach := 1.45
@export var locked := false
@export var locked_message := "门锁着。"
@export var is_rest_point := false
@export var rest_room_id: StringName = &""
@export var rest_spawn_id: StringName = &"rest"
@export var rest_message := "在暖意中稍作歇息，体力与灵技已恢复。"
@export var chart_mark_room: StringName = &""

var _shown := false


func _process(_delta: float) -> void:
	if Game.transitioning or get_tree().paused:
		_clear()
		return
	if Dialogue.is_open():
		_clear()
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		_clear()
		return
	var dx := absf(player.global_position.x - global_position.x)
	var dy := absf(player.global_position.y - global_position.y)
	var near := dx <= reach and dy <= vertical_reach
	if near:
		if not _shown:
			_shown = true
			EventBus.interact_prompt_changed.emit(prompt)
		if Input.is_action_just_pressed(&"interact"):
			_activate()
	else:
		_clear()


func _activate() -> void:
	if chart_mark_room != &"":
		Game.reveal_room(chart_mark_room)
		if chart_mark_room not in Game.visited:
			Game.visited.append(chart_mark_room)
	if is_rest_point:
		Game.on_respite()
		Game.set_health(Game.max_health, Game.max_health)
		if rest_room_id != &"":
			Game.remember_rest(rest_room_id, rest_spawn_id)
		EventBus.toast_requested.emit(rest_message)
		return
	if locked or target_room == &"":
		EventBus.toast_requested.emit(locked_message if locked_message != "" else "门锁着。")
		return
	Game.go_to(target_room, target_spawn)


func _clear() -> void:
	if _shown:
		_shown = false
		EventBus.interact_prompt_changed.emit("")
