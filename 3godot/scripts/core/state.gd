class_name State
extends Node

var machine: StateMachine
var player: Node


func setup(state_machine: StateMachine) -> void:
	machine = state_machine
	player = state_machine.player


func enter(_msg: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass
