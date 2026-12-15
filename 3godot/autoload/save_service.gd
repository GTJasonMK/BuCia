extends Node
## 九个独立存档槽。旧版单存档会迁移到存档 1。
## 槽位摘要只读文件，不修改当前局内状态。

const SLOT_COUNT := 9
const LEGACY_PATH := "user://bucha_save.json"
const SLOT_PREFIX := "user://bucha_slot_"

var active_slot := 0


func _ready() -> void:
	_migrate_legacy()


func slot_path(slot: int) -> String:
	return "%s%d.json" % [SLOT_PREFIX, clampi(slot, 1, SLOT_COUNT)]


func has_slot(slot: int) -> bool:
	if slot < 1 or slot > SLOT_COUNT:
		return false
	return FileAccess.file_exists(slot_path(slot))


func has_save() -> bool:
	return has_any_save()


func has_any_save() -> bool:
	if FileAccess.file_exists(LEGACY_PATH):
		return true
	for slot in range(1, SLOT_COUNT + 1):
		if has_slot(slot):
			return true
	return false


func first_empty_slot() -> int:
	for slot in range(1, SLOT_COUNT + 1):
		if not has_slot(slot):
			return slot
	return 0


func first_save_slot() -> int:
	for slot in range(1, SLOT_COUNT + 1):
		if has_slot(slot):
			return slot
	return 0


func save_game(slot := 0) -> bool:
	var target := clampi(slot, 0, SLOT_COUNT)
	if target == 0:
		target = active_slot if active_slot > 0 else first_empty_slot()
	if target < 1:
		return false
	target = clampi(target, 1, SLOT_COUNT)
	var file := FileAccess.open(slot_path(target), FileAccess.WRITE)
	if file == null:
		push_error("无法写入存档: %s" % FileAccess.get_open_error())
		return false
	var data := Game.to_dict()
	data["_saved_at"] = int(Time.get_unix_time_from_system())
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	active_slot = target
	EventBus.game_saved.emit()
	return true


func load_game(slot := 0) -> bool:
	var target := clampi(slot, 0, SLOT_COUNT)
	if target == 0:
		target = active_slot if has_slot(active_slot) else first_save_slot()
	if target <= 0 or not has_slot(target):
		return false
	var file := FileAccess.open(slot_path(target), FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	Game.from_dict(parsed)
	active_slot = target
	EventBus.game_loaded.emit()
	return true


func delete_save(slot := 0) -> bool:
	var target := clampi(slot, 0, SLOT_COUNT)
	if target == 0:
		target = active_slot if active_slot > 0 else first_save_slot()
	if target <= 0 or not has_slot(target):
		return false
	var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(target)))
	if err != OK:
		return false
	if active_slot == target:
		active_slot = first_save_slot()
	return true


func delete_all() -> void:
	for slot in range(1, SLOT_COUNT + 1):
		if has_slot(slot):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(slot)))
	if FileAccess.file_exists(LEGACY_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LEGACY_PATH))
	active_slot = 0


func slot_summary(slot: int) -> Dictionary:
	var empty := {
		"slot": slot,
		"exists": false,
		"chapter": "空存档",
		"area": "尚未点亮灯火",
		"room": "",
		"time": "00:00:00",
		"level": 0,
		"saved_at": 0,
	}
	if not has_slot(slot):
		return empty
	var text := FileAccess.get_file_as_string(slot_path(slot))
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		empty["chapter"] = "损坏的存档"
		empty["area"] = "无法读取"
		empty["exists"] = true
		return empty
	var data: Dictionary = parsed
	var flags: Dictionary = data.get("flags", {})
	var chapter := "第一章" if bool(flags.get("chapter", false)) else "序章"
	var area := _area_label(str(data.get("room", "cellar")))
	return {
		"slot": slot,
		"exists": true,
		"chapter": chapter,
		"area": area,
		"room": str(data.get("room", "")),
		"time": _time_text(float(data.get("play_time", 0.0))),
		"level": maxi(int(data.get("level", 1)), 1),
		"saved_at": int(data.get("_saved_at", 0)),
	}


func _area_label(room: String) -> String:
	var key := StringName(room)
	if RoomCatalog.DATA.has(key):
		return RoomCatalog.display_name(key)
	if Chapter1Layout.contains(key):
		var room_data: Dictionary = Chapter1Layout.rooms().get(room, {})
		return str(room_data.get("name", room))
	var chart := preload("res://scripts/core/story_chart.gd")
	if chart.has_id(room):
		return chart.display_name(room)
	return "未知区域"


func _time_text(seconds: float) -> String:
	var total := maxi(int(seconds), 0)
	var hours := total / 3600
	var minutes := (total % 3600) / 60
	return "%02d:%02d:%02d" % [hours, minutes, total % 60]


func _migrate_legacy() -> void:
	if not FileAccess.file_exists(LEGACY_PATH):
		return
	var target := slot_path(1)
	if FileAccess.file_exists(target):
		return
	var text := FileAccess.get_file_as_string(LEGACY_PATH)
	if text.is_empty():
		return
	var file := FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(text)
	file.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LEGACY_PATH))
	if active_slot == 0:
		active_slot = 1
