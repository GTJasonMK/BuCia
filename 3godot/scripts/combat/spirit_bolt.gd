class_name SpiritBolt
extends Hitbox

var direction := 1
var speed := 460.0
var life := 0.72
var tint: Color = Palette.SPIRIT


func _ready() -> void:
	collision_layer = Layers.PLAYER_HIT
	collision_mask = Layers.ENEMY | Layers.WORLD
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 18)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	super()
	set_active(true)


func _physics_process(delta: float) -> void:
	global_position.x += direction * speed * delta
	life -= delta
	super(delta)
	for body in get_overlapping_bodies():
		if body is StaticBody2D and body.collision_layer & Layers.WORLD:
			queue_free()
			return
	queue_redraw()
	if life <= 0.0:
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 11, Color(tint, 0.22))
	draw_circle(Vector2.ZERO, 5, tint)
	draw_line(Vector2(-direction * 16, 0), Vector2.ZERO, Color(tint, 0.7), 2.0)


static func spawn(player: Node, data: SpiritData) -> void:
	if player == null or not (player is Node2D):
		return
	var bolt := SpiritBolt.new()
	bolt.direction = int(player.get("facing")) if "facing" in player else 1
	bolt.damage = Game.outgoing_damage(data.id)
	bolt.knockback = Vector2(200, -60)
	bolt.tint = data.tint
	var host: Node = player.get_tree().get_first_node_in_group("room")
	if host == null:
		host = player.get_tree().current_scene
	host.add_child(bolt)
	bolt.global_position = (player as Node2D).global_position + Vector2(bolt.direction * 22.0, -8.0)
	Audio.play(&"spirit", randf_range(0.96, 1.05), -2.0)
