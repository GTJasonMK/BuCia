class_name Hurtbox
extends Area2D

@export var health_path: NodePath

var health: Health


func _ready() -> void:
	if health_path != NodePath():
		health = get_node_or_null(health_path) as Health
	monitorable = true
	monitoring = false


func receive(hitbox: Hitbox) -> bool:
	if health == null or health.invulnerable or health.current <= 0:
		return false
	var dir := signf(global_position.x - hitbox.global_position.x)
	if dir == 0.0:
		dir = 1.0 if hitbox.knockback.x >= 0.0 else -1.0
	var impulse := Vector2(dir * absf(hitbox.knockback.x), hitbox.knockback.y)
	var amount := hitbox.damage
	if get_parent() != null and get_parent().is_in_group("player"):
		amount = Game.mitigated_damage(amount)
	return health.apply_damage(amount, impulse)
