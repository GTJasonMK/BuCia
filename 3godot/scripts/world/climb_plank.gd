extends StaticBody3D
## 单向跳板（2D OneWayPlatform 的 3D 版）。
##
## Godot 4 的 3D 碰撞没有 one_way 开关，这里按角色的脚高自己开关碰撞体：
## 人在板面以下先关掉，于是能跳穿上去；脚过了板面再打开，才站得住。
## 板面高度 = 节点中心 y + top_offset（默认 0.09，即 0.18 厚板的顶面）。

@export var top_offset := 0.09

var _shape: CollisionShape3D
var _player: Node3D


func _ready() -> void:
	_shape = get_node_or_null(^"Shape") as CollisionShape3D
	if _shape == null:
		push_warning("ClimbPlank %s 缺少名为 Shape 的 CollisionShape3D" % name)


func _physics_process(_delta: float) -> void:
	if _shape == null:
		return
	var player := _resolve_player()
	if player == null:
		return
	var feet := player.global_position.y
	var top := global_position.y + top_offset
	var rising := 0.0
	if player is CharacterBody3D:
		rising = (player as CharacterBody3D).velocity.y
	# 脚在板面上 → 打开；正在下落且已经贴近板面 → 也打开（否则一帧就穿过去了）；
	# 正在上升 → 关掉，于是能从下面跳穿上去。
	var standing := feet >= top - 0.02
	var landing := feet >= top - 0.35 and rising <= 0.0
	_shape.disabled = not (standing or landing)


func _resolve_player() -> Node3D:
	if _player != null and is_instance_valid(_player):
		return _player
	var root := get_tree().current_scene
	if root == null:
		return null
	_player = root.get_node_or_null(^"Player") as Node3D
	return _player
