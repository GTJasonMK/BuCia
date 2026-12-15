class_name FocusMark
extends Control
## 选中项左侧的一朵小花。终焉之莉莉的菜单用这个，不用方框，也不用箭头。


const Lily := preload("res://scripts/ui/lily_mark.gd")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(16, 16)
	custom_minimum_size = Vector2(16, 16)
	z_index = 40
	visible = false


func _process(_delta: float) -> void:
	var owner := get_viewport().gui_get_focus_owner()
	if owner == null or not owner.is_visible_in_tree() or not owner.is_in_group(&"quiet_menu"):
		visible = false
		return
	visible = true
	var rect := owner.get_global_rect()
	var text_width := 44.0
	if owner is Button:
		var button := owner as Button
		var face := button.get_theme_font("font")
		if face != null:
			text_width = face.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
	var center := rect.get_center()
	global_position = Vector2(center.x - text_width * 0.5 - 18.0, center.y - 8.0)
	queue_redraw()


func _draw() -> void:
	var mid := Vector2(8, 8)
	Lily.flower(self, mid, 6.2, Color(Palette.LILY, 0.95))
