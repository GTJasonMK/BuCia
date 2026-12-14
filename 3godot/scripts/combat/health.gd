class_name Health
extends Node

signal changed(current: int, maximum: int)
signal damaged(amount: int, knockback: Vector2)
signal died

@export var max_health := 5

var current := 5
var invulnerable := false
var invuln_left := 0.0


func _ready() -> void:
	current = max_health
	changed.emit(current, max_health)


func _process(delta: float) -> void:
	if invuln_left > 0.0:
		invuln_left -= delta
		if invuln_left <= 0.0:
			invulnerable = false


func apply_damage(amount: int, knockback := Vector2.ZERO) -> bool:
	if invulnerable or current <= 0 or amount <= 0:
		return false
	current = maxi(current - amount, 0)
	changed.emit(current, max_health)
	damaged.emit(amount, knockback)
	if current == 0:
		died.emit()
	return true


func set_invulnerable(time: float) -> void:
	invulnerable = true
	invuln_left = maxf(invuln_left, time)


func heal(amount: int) -> void:
	if current <= 0 or amount <= 0:
		return
	current = mini(current + amount, max_health)
	changed.emit(current, max_health)


func heal_full() -> void:
	current = max_health
	changed.emit(current, max_health)


func kill() -> void:
	if current <= 0:
		return
	current = 0
	changed.emit(current, max_health)
	died.emit()
