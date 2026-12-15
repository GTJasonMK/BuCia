class_name StateMachine
extends Node

signal state_changed(from_state: StringName, to_state: StringName)

var player: Node
var current: State
var states: Dictionary = {}


func _ready() -> void:
	player = owner
	for child in get_children():
		if child is State:
			states[StringName(child.name)] = child
			child.setup(self)


func physics_update(delta: float) -> void:
	if current:
		current.physics_update(delta)


func start(state_name: StringName) -> void:
	current = states[state_name]
	current.enter()
	state_changed.emit(&"", state_name)


func transition(to: StringName, msg: Dictionary = {}) -> void:
	if not states.has(to):
		push_error("缺少状态: %s" % to)
		return
	var next: State = states[to]
	if current == next and msg.is_empty():
		return
	var prev := StringName(current.name) if current else &""
	if current:
		current.exit()
	current = next
	state_changed.emit(prev, to)
	current.enter(msg)
