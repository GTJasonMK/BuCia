extends Node
## 全局信号。系统之间只通过这里说话，避免互相引用场景节点。

signal health_changed(current: int, maximum: int)
signal ability_unlocked(ability_id: StringName)
signal spirit_changed(slot: int, spirit_id: StringName)
signal room_changed(room_id: StringName, display_name: String)
signal transition_requested(target_room: StringName, spawn_id: StringName)
signal rest_requested(spawn_id: StringName)
signal player_died
signal toast_requested(text: String)
signal interact_prompt_changed(text: String)
signal dialogue_started
signal dialogue_finished
signal game_saved
signal game_loaded
signal camera_trauma(amount: float)
signal enemy_defeated(xp: int)
signal weapon_changed(weapon_id: StringName)
signal level_changed(level: int, xp: int, need: int)
