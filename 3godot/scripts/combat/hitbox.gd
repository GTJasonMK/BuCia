class_name Hitbox
extends Area2D

@export var damage := 1
@export var knockback := Vector2(260, -160)
@export var repeat_delay := 0.0

var active := false
var _cooldowns: Dictionary = {}


func _ready() -> void:
	monitoring = false
	monitorable = false
	area_entered.connect(_try_hit)


func set_active(on: bool) -> void:
	if active == on:
		monitoring = on
		return
	active = on
	monitoring = on
	if on:
		_cooldowns.clear()


func _physics_process(delta: float) -> void:
	if not active:
		return
	var expired: Array = []
	for id in _cooldowns.keys():
		_cooldowns[id] = float(_cooldowns[id]) - delta
		if float(_cooldowns[id]) <= 0.0:
			expired.append(id)
	for id in expired:
		_cooldowns.erase(id)
	for area in get_overlapping_areas():
		_try_hit(area)


func _try_hit(area: Area2D) -> void:
	if not active or not area is Hurtbox:
		return
	var hurtbox := area as Hurtbox
	var id := hurtbox.get_instance_id()
	if _cooldowns.has(id):
		return
	if not hurtbox.receive(self):
		return
	_cooldowns[id] = repeat_delay if repeat_delay > 0.0 else 10.0
	CombatFeel.punch(0.22 if damage <= 1 else 0.34)
	Audio.play(&"hit", randf_range(0.94, 1.06), -4.0)
