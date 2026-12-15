extends CanvasLayer

var rect: ColorRect
var busy := false


func _ready() -> void:
	layer = 90
	rect = ColorRect.new()
	rect.color = Color(0.071, 0.078, 0.122, 1)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.modulate.a = 0.0
	add_child(rect)


func is_black() -> bool:
	return rect.modulate.a > 0.95


func blackout() -> void:
	rect.modulate.a = 1.0
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	busy = true


func play_out(duration := 0.28) -> void:
	busy = true
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(rect, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE)
	await tween.finished


func play_in(duration := 0.42) -> void:
	var tween := create_tween()
	tween.tween_property(rect, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE)
	await tween.finished
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	busy = false


## 进关后把标题留下的黑幕揭开。Autoload 不会随场景卸掉。
func reveal() -> void:
	if rect == null:
		return
	if rect.modulate.a > 0.01 or busy:
		play_in()
