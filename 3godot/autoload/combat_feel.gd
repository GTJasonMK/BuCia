extends Node

var _busy := false


func punch(trauma := 0.28) -> void:
	EventBus.camera_trauma.emit(trauma)
	if _busy:
		return
	_busy = true
	Engine.time_scale = 0.08
	var until := Time.get_ticks_msec() + 42
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	_busy = false
