extends StaticBody3D
## 可击碎的静态件。玩家攻击扫到 smash()。

var plank_mat: Material
var smashed := false


func smash() -> void:
	if smashed:
		return
	smashed = true
	collision_layer = 0
	collision_mask = 0
	for c in get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).disabled = true
		elif c is VisualInstance3D:
			(c as VisualInstance3D).visible = false
	Audio.play(&"hit", randf_range(0.86, 1.08), -6.0)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var parent := get_parent()
	if parent == null:
		return
	for i in 9:
		var chip := MeshInstance3D.new()
		chip.name = "DoorChip%d" % i
		var box := BoxMesh.new()
		box.size = Vector3(rng.randf_range(0.18, 0.52), rng.randf_range(0.03, 0.07), rng.randf_range(0.06, 0.12))
		chip.mesh = box
		chip.material_override = plank_mat
		chip.position = global_position + Vector3(
			rng.randf_range(-0.35, 0.45),
			rng.randf_range(0.15, 1.55),
			rng.randf_range(-0.28, 0.28))
		chip.rotation_degrees = Vector3(
			rng.randf_range(-50.0, 50.0),
			rng.randf_range(-90.0, 90.0),
			rng.randf_range(-40.0, 40.0))
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(chip)
