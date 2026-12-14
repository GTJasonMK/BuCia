extends Node
## 本局进度：生命、能力、灵、旗帜、房间与存档点。
##
## 能力门只问 has_ability()。新能力做成资源或旗帜后，从 shrine 调 unlock_ability()。
## 已接入：dash（冲刺）、double_jump（二段跳）。

const Inventory := preload("res://scripts/core/inventory_catalog.gd")

const DEFAULT_MAX_HEALTH := 105
const WARMTH_MAX := 3
const WARMTH_HEAL := 70

var health := DEFAULT_MAX_HEALTH
var max_health := DEFAULT_MAX_HEALTH
var attack := 50
var warmth := WARMTH_MAX
var abilities: Dictionary = {}
var spirits: Array[StringName] = [&"lantern_wisp", &""]
var active_slot := 0
var flags: Dictionary = {}
var current_room: StringName = &"cellar"
var chart_room: StringName = &"cellar"
var spawn_id: StringName = &"default"
var rest_room: StringName = &"cellar"
var rest_spawn: StringName = &"rest"
var visited: Array[StringName] = [&"cellar"]
var mapped: Array[StringName] = [&"cellar"]
var play_time := 0.0
var transitioning := false
var level := 1
var enemies_defeated := 0
var xp := 0
const SET_SIZE := 4
const SKILL_SLOTS := 3

var weapons: Array[StringName] = [&"knife"]
var weapon_id: StringName = &"knife"
var owned_spirits: Array[StringName] = []
var set_a: Array[StringName] = [&"", &"", &"", &""]
var set_b: Array[StringName] = [&"", &"", &"", &""]
var set_index := 0
var sub_index := 0
var spirit_uses: Dictionary = {}
var equipment_slots := 2
var owned_equipment: Array[StringName] = []
var equipped_equipment: Array[StringName] = []
var items: Array[StringName] = []
var findings: Array[StringName] = []
var at_respite := false


func _ready() -> void:
	SettingsStore.load_settings()
	var bundled := UiKit.font(500)
	if bundled != null:
		ThemeDB.fallback_font = bundled
	EventBus.enemy_defeated.connect(_on_enemy_defeated)
	EventBus.transition_requested.connect(go_to)
	start_new()


func _process(delta: float) -> void:
	if not get_tree().paused:
		play_time += delta


func start_new() -> void:
	health = DEFAULT_MAX_HEALTH
	max_health = DEFAULT_MAX_HEALTH
	attack = 50
	warmth = WARMTH_MAX
	abilities = {}
	spirits = [&"lantern_wisp", &""]
	active_slot = 0
	flags = {}
	current_room = &"cellar"
	spawn_id = &"default"
	rest_room = &"cellar"
	rest_spawn = &"rest"
	visited = [&"cellar"]
	mapped = [&"cellar"]
	play_time = 0.0
	transitioning = false
	level = 1
	enemies_defeated = 0
	xp = 0
	weapons = [&"knife"]
	weapon_id = &"knife"
	_boot_loadout(false)


func start_chapter() -> void:
	start_new()
	current_room = &"cellar"
	chart_room = &"cellar"
	spawn_id = &"default"
	rest_room = &"cellar"
	rest_spawn = &"default"
	visited.clear()
	mapped.clear()
	_reveal_all_charts()
	set_flag(&"chapter", true)
	_boot_loadout(true)


func weapon_name() -> String:
	match weapon_id:
		&"knife":
			return "小刀"
		&"shovel":
			return "短柄铲"
		_:
			return String(weapon_id)


func weapon_damage() -> int:
	var ratio := 0.55 if weapon_id == &"shovel" else 0.4
	return maxi(int(attack * ratio), 1)


func add_weapon(id: StringName) -> void:
	if id == &"":
		return
	own_spirit(id)
	if id == &"knife" or id == &"shovel":
		var row := current_set()
		row[0] = id
		weapon_id = id
	if id not in weapons:
		weapons.append(id)
	EventBus.weapon_changed.emit(weapon_id)
	EventBus.toast_requested.emit(weapon_name())


func cycle_weapon() -> void:
	# 另一组已经装备了武器时，优先在两组武器之间交替。
	var other := set_at(1 - set_index)
	if other[0] != &"":
		if switch_set():
			EventBus.toast_requested.emit(weapon_name())
		return
	if weapons.size() < 2:
		return
	var index := weapons.find(weapon_id)
	weapon_id = weapons[(index + 1) % weapons.size()]
	current_set()[0] = weapon_id
	EventBus.weapon_changed.emit(weapon_id)
	EventBus.toast_requested.emit(weapon_name())


func xp_to_next() -> int:
	return 4 + level * 2


func gain_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	var raised := false
	var heart := false
	while xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		attack += 2 if level % 2 == 0 else 1
		if level % 3 == 0:
			max_health += 5
			heart = true
		raised = true
	set_health(health, max_health)
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.get("health") != null:
		player.health.max_health = max_health
		player.health.current = health
		player.health.changed.emit(health, max_health)
	EventBus.level_changed.emit(level, xp, xp_to_next())
	if raised and heart:
		EventBus.toast_requested.emit("等级 %d。生命上限提高了。" % level)
	elif raised:
		EventBus.toast_requested.emit("等级 %d。" % level)


func try_warmth() -> bool:
	if warmth <= 0 or health <= 0 or health >= max_health:
		return false
	warmth -= 1
	var healed := mini(health + warmth_power(), max_health)
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.get("health") != null:
		player.health.max_health = max_health
		player.health.current = healed
		player.health.changed.emit(healed, max_health)
	else:
		set_health(healed, max_health)
	return true


func warmth_power() -> int:
	var amount := WARMTH_HEAL
	if equipment_equipped(&"soiled_beads"):
		amount += 15
	return amount


func refill_warmth() -> void:
	on_respite()


func on_respite() -> void:
	warmth = WARMTH_MAX
	for id in owned_spirits:
		var data := SpiritCatalog.get_spirit(id)
		if data != null and data.uses_max > 0:
			spirit_uses[id] = data.uses_max
	at_respite = true


func _on_enemy_defeated(amount: int) -> void:
	enemies_defeated += 1
	if has_flag(&"chapter"):
		gain_xp(amount)


func has_ability(id: StringName) -> bool:
	return abilities.has(id)


func unlock_ability(id: StringName) -> void:
	if id == &"" or abilities.has(id):
		return
	abilities[id] = true
	flags[id] = true
	EventBus.ability_unlocked.emit(id)


func ability_label(id: StringName) -> String:
	match id:
		&"dash":
			return "冲刺"
		&"double_jump":
			return "二段跳"
		_:
			return String(id)


func set_flag(id: StringName, value: Variant = true) -> void:
	flags[id] = value


func has_flag(id: StringName) -> bool:
	return bool(flags.get(id, false))


func equipped_spirit() -> StringName:
	return spirits[active_slot]


func grant_spirit(id: StringName) -> void:
	if id == &"" or id in spirits:
		active_slot = spirits.find(id)
		EventBus.spirit_changed.emit(active_slot, id)
		return
	var empty := spirits.find(&"")
	if empty >= 0:
		spirits[empty] = id
		active_slot = empty
	else:
		spirits[active_slot] = id
	EventBus.spirit_changed.emit(active_slot, id)


func cycle_spirit() -> void:
	var next := 1 - active_slot
	if spirits[next] == &"":
		return
	active_slot = next
	EventBus.spirit_changed.emit(active_slot, spirits[active_slot])


func _boot_loadout(chapter: bool) -> void:
	owned_spirits.clear()
	spirit_uses.clear()
	owned_equipment.clear()
	equipped_equipment.clear()
	items.clear()
	findings.clear()
	equipment_slots = 2
	set_index = 0
	sub_index = 0
	set_a = [&"", &"", &"", &""]
	set_b = [&"", &"", &"", &""]
	if chapter:
		own_spirit(&"knife")
		own_spirit(&"lantern_wisp")
		set_a[0] = &"knife"
		set_a[1] = &"lantern_wisp"
		weapon_id = &"knife"
		owned_equipment.append(&"soiled_beads")
	else:
		own_spirit(&"knife")
		own_spirit(&"withered_edge")
		own_spirit(&"lantern_wisp")
		own_spirit(&"ash_veil")
		set_a[0] = &"knife"
		set_a[1] = &"withered_edge"
		set_a[2] = &"lantern_wisp"
		set_a[3] = &"ash_veil"


func own_spirit(id: StringName) -> void:
	if id == &"":
		return
	if id not in owned_spirits:
		owned_spirits.append(id)
	var data := SpiritCatalog.get_spirit(id)
	if data != null and data.uses_max > 0 and not spirit_uses.has(id):
		spirit_uses[id] = data.uses_max


func current_set() -> Array[StringName]:
	var row := set_a if set_index == 0 else set_b
	while row.size() < SET_SIZE:
		row.append(&"")
	return row


func other_set() -> Array[StringName]:
	var row := set_b if set_index == 0 else set_a
	while row.size() < SET_SIZE:
		row.append(&"")
	return row


func set_at(index: int) -> Array[StringName]:
	var row := set_a if index == 0 else set_b
	while row.size() < SET_SIZE:
		row.append(&"")
	return row


func main_spirit() -> StringName:
	return current_set()[0]


func active_sub() -> StringName:
	var row := current_set()
	var idx := clampi(sub_index, 0, SKILL_SLOTS - 1)
	return row[1 + idx]


func cycle_sub() -> void:
	sub_index = (sub_index + 1) % SKILL_SLOTS
	var id := active_sub()
	var data := SpiritCatalog.get_spirit(id) if id != &"" else null
	EventBus.toast_requested.emit(data.display_name if data != null else "空着的战斗技能")


func switch_set() -> bool:
	var target := 1 - set_index
	if set_at(target)[0] == &"":
		EventBus.toast_requested.emit("另一组还没有装备武器。")
		return false
	set_index = target
	var main := SpiritCatalog.get_spirit(main_spirit())
	if main != null and (main.id == &"knife" or main.id == &"shovel"):
		weapon_id = main.id
	EventBus.weapon_changed.emit(weapon_id)
	return true


func spirit_uses_left(id: StringName) -> int:
	var data := SpiritCatalog.get_spirit(id)
	if data == null or data.uses_max <= 0:
		return -1
	return int(spirit_uses.get(id, data.uses_max))


func consume_spirit(id: StringName) -> bool:
	var data := SpiritCatalog.get_spirit(id)
	if data == null or data.uses_max <= 0:
		return true
	var left := spirit_uses_left(id)
	if left <= 0:
		return false
	spirit_uses[id] = left - 1
	return true


func equip_spirit(slot: int, id: StringName) -> String:
	if slot < 0 or slot >= SET_SIZE or id not in owned_spirits:
		return ""
	var data := SpiritCatalog.get_spirit(id)
	if data == null:
		return ""
	if slot == 0 and data.role != &"main":
		return "武器只能装备在武器主槽。"
	if slot != 0 and data.role != &"sub":
		return "战斗技能需装备在三个技能槽中。"
	var row := current_set()
	for i in SET_SIZE:
		if row[i] == id:
			row[i] = &""
	row[slot] = id
	if slot == 0 and (id == &"knife" or id == &"shovel"):
		weapon_id = id
		EventBus.weapon_changed.emit(weapon_id)
	return ""


func outgoing_damage(id: StringName) -> int:
	var data := SpiritCatalog.get_spirit(id)
	if id == &"knife":
		weapon_id = &"knife"
		return weapon_damage()
	if id == &"shovel":
		weapon_id = &"shovel"
		return weapon_damage()
	var swing := weapon_damage()
	if data == null:
		return swing
	return swing * maxi(data.damage, 1)


func equipment_equipped(id: StringName) -> bool:
	return id in equipped_equipment


func equipment_cost_used() -> int:
	var total := 0
	for id in equipped_equipment:
		total += int(Inventory.equipment(id).get("cost", 1))
	return total


func toggle_equipment(id: StringName) -> String:
	if not at_respite:
		return "要在休息点才能更换装备。"
	if id not in owned_equipment:
		return ""
	if id in equipped_equipment:
		equipped_equipment.erase(id)
		return ""
	var cost := int(Inventory.equipment(id).get("cost", 1))
	if equipment_cost_used() + cost > equipment_slots:
		return "装备槽不够。"
	equipped_equipment.append(id)
	return ""


func add_item(id: StringName) -> void:
	if id != &"" and id not in items:
		items.append(id)


func held_items() -> Array[StringName]:
	var held: Array[StringName] = []
	for id in items:
		if id != &"" and id not in held:
			held.append(id)
	var from_flags: Dictionary = {
		&"dogtag": &"dogtag",
		&"shovel": &"shovel",
		&"key": &"key",
		&"map_outer": &"map_scrap",
		&"cellar_frost_glass": &"frost_glass",
	}
	for flag in from_flags.keys():
		var item_id: StringName = from_flags[flag]
		if has_flag(flag) and item_id not in held:
			held.append(item_id)
	return held


func unlock_finding(id: StringName) -> void:
	if id != &"" and id not in findings:
		findings.append(id)


func mitigated_damage(amount: int) -> int:
	if equipment_equipped(&"warm_charm"):
		amount -= 4
	return maxi(amount, 1)


func set_health(current: int, maximum: int) -> void:
	health = current
	max_health = maximum
	EventBus.health_changed.emit(current, maximum)


func note_room(room_id: StringName, spawn: StringName) -> void:
	current_room = room_id
	spawn_id = spawn
	reveal_room(room_id)
	if room_id not in visited:
		visited.append(room_id)


func go_to(room_id: StringName, spawn: StringName = &"default") -> void:
	if transitioning or room_id == &"":
		return
	var path := RoomCatalog.play_path(room_id)
	if path == "":
		return
	transitioning = true
	note_room(room_id, spawn)
	EventBus.interact_prompt_changed.emit("")
	_go_to_scene(path, room_id)


func _go_to_scene(path: String, room_id: StringName) -> void:
	await Fade.play_out()
	get_tree().change_scene_to_file(path)
	EventBus.room_changed.emit(room_id, RoomCatalog.display_name(room_id))


func reveal_room(room_id: StringName) -> void:
	if room_id not in mapped:
		mapped.append(room_id)


## 这片已经进去过，但铲子、军牌、碎片这类东西还没拿完。
func room_pending(room_id: StringName) -> bool:
	if room_id not in visited and room_id != current_room:
		return false
	var finds: Dictionary = {
		&"cellar": [&"shovel", &"dogtag"],
		&"snow": [&"map_outer"],
		&"telina": [&"talked", &"soup"],
		&"office": [&"key"],
		&"attic": [&"pursuit"],
		&"cloister": [&"relic_cloister_heart"],
	}
	for flag in finds.get(room_id, []):
		if not has_flag(flag):
			return true
	if room_id == &"attic" and has_flag(&"pursuit") and not has_flag(&"boss_down"):
		return true
	if room_id == &"cloister" and not has_ability(&"double_jump"):
		return true
	return false


func map_rooms() -> Dictionary:
	return Chapter1Layout.rooms()


## 旧的小屋编号收成现在实际加载的那一张大图。
func _live_room(id: StringName) -> StringName:
	match id:
		&"cloister", &"b01", &"b02", &"b03", &"b04", &"b05":
			return &"cellar"
		&"s01", &"s02", &"s03", &"s04", &"s05", &"s06", &"s07":
			return &"snow"
		&"t01":
			return &"gate"
		&"t02", &"t03", &"t04":
			return &"west"
		&"t14", &"street":
			return &"square"
		&"t15":
			return &"pipe"
		&"t05", &"t06", &"t07", &"t08", &"t09", &"t10", &"t11", &"t12", &"t13", &"t16":
			return &"east"
		_:
			return id


func chart_focus() -> StringName:
	if chart_room != &"":
		return chart_room
	return StringName(preload("res://scripts/core/story_chart.gd").resolve(current_room))


func enter_chart(id: StringName) -> void:
	if id == &"" or id == chart_room:
		return
	chart_room = id
	reveal_room(id)
	if id not in visited:
		visited.append(id)


## 挨着走过的地方、或是碎片揭开过、但自己还没走进去的区域。
func map_unseen() -> Array[StringName]:
	var found := map_rooms()
	var seen := {}
	for id in found.keys():
		var key := StringName(str(id))
		if key in visited or key == current_room:
			seen[key] = true
	var unseen: Array[StringName] = []
	for id in found.keys():
		var key := StringName(str(id))
		if seen.has(key):
			continue
		if str(found[id].get("zone", "")) == "sealed":
			continue
		var rect: Rect2 = found[id]["rect"]
		var beside := false
		for other in seen.keys():
			var other_id := String(other)
			if found.has(other_id) and (found[other_id]["rect"] as Rect2).grow(64.0).intersects(rect):
				beside = true
				break
		if beside or key in mapped:
			unseen.append(key)
	return unseen


func remember_rest(room_id: StringName, spawn: StringName) -> void:
	rest_room = room_id
	rest_spawn = spawn
	current_room = room_id
	spawn_id = spawn


func _weapon_names() -> Array[String]:
	var names: Array[String] = []
	for id in weapons:
		names.append(String(id))
	return names


func to_dict() -> Dictionary:
	var ability_ids: Array[String] = []
	for id in abilities.keys():
		ability_ids.append(String(id))
	var flag_data := {}
	for id in flags.keys():
		flag_data[String(id)] = flags[id]
	var seen: Array[String] = []
	for id in visited:
		seen.append(String(id))
	var charted: Array[String] = []
	for id in mapped:
		charted.append(String(id))
	return {
		"health": health,
		"max_health": max_health,
		"abilities": ability_ids,
		"spirits": [String(spirits[0]), String(spirits[1])],
		"active_slot": active_slot,
		"flags": flag_data,
		"room": String(current_room),
		"spawn": String(spawn_id),
		"rest_room": String(rest_room),
		"rest_spawn": String(rest_spawn),
		"visited": seen,
		"mapped": charted,
		"play_time": play_time,
		"level": level,
		"enemies_defeated": enemies_defeated,
		"xp": xp,
		"attack": attack,
		"warmth": warmth,
		"weapons": _weapon_names(),
		"weapon": String(weapon_id),
		"owned_spirits": _names(owned_spirits),
		"set_a": _names(set_a),
		"set_b": _names(set_b),
		"set_index": set_index,
		"sub_index": sub_index,
		"spirit_uses": spirit_uses.duplicate(),
		"equipment_slots": equipment_slots,
		"owned_equipment": _names(owned_equipment),
		"equipped_equipment": _names(equipped_equipment),
		"items": _names(items),
		"findings": _names(findings),
	}


func from_dict(data: Dictionary) -> void:
	max_health = int(data.get("max_health", DEFAULT_MAX_HEALTH))
	health = clampi(int(data.get("health", max_health)), 0, max_health)
	abilities = {}
	for id in data.get("abilities", []):
		abilities[StringName(str(id))] = true
	spirits = [&"lantern_wisp", &""]
	var raw_spirits: Array = data.get("spirits", [])
	if raw_spirits.size() > 0:
		spirits[0] = StringName(str(raw_spirits[0]))
	if raw_spirits.size() > 1:
		spirits[1] = StringName(str(raw_spirits[1]))
	active_slot = clampi(int(data.get("active_slot", 0)), 0, 1)
	if spirits[active_slot] == &"":
		active_slot = 0
	flags = {}
	var raw_flags: Dictionary = data.get("flags", {})
	for key in raw_flags.keys():
		flags[StringName(str(key))] = raw_flags[key]
	visited = []
	for id in data.get("visited", ["cellar"]):
		visited.append(StringName(str(id)))
	mapped = []
	var raw_mapped: Array = data.get("mapped", [])
	if raw_mapped.is_empty():
		raw_mapped = data.get("visited", ["cellar"])
	for id in raw_mapped:
		mapped.append(StringName(str(id)))
	current_room = _live_room(StringName(str(data.get("room", "cellar"))))
	spawn_id = StringName(str(data.get("spawn", "default")))
	rest_room = _live_room(StringName(str(data.get("rest_room", "cellar"))))
	rest_spawn = StringName(str(data.get("rest_spawn", "rest")))
	if current_room not in RoomCatalog.DATA:
		current_room = &"cellar"
		spawn_id = &"default"
	if rest_room not in RoomCatalog.DATA:
		rest_room = &"cellar"
		rest_spawn = &"rest"
	if current_room not in visited:
		visited.append(current_room)
	play_time = float(data.get("play_time", 0.0))
	level = maxi(int(data.get("level", 1)), 1)
	enemies_defeated = maxi(int(data.get("enemies_defeated", 0)), 0)
	xp = maxi(int(data.get("xp", 0)), 0)
	attack = maxi(int(data.get("attack", 50)), 1)
	warmth = clampi(int(data.get("warmth", data.get("prayers", WARMTH_MAX))), 0, WARMTH_MAX)
	weapons = [&"knife"]
	for id in data.get("weapons", ["knife"]):
		var weapon_name := StringName(str(id))
		if weapon_name not in weapons:
			weapons.append(weapon_name)
	weapon_id = StringName(str(data.get("weapon", "knife")))
	if weapon_id not in weapons:
		weapon_id = &"knife"
	if data.has("set_a"):
		owned_spirits = _name_list(data.get("owned_spirits", []))
		set_a = _loadout_row(data.get("set_a", []))
		set_b = _loadout_row(data.get("set_b", []))
		set_index = clampi(int(data.get("set_index", 0)), 0, 1)
		sub_index = clampi(int(data.get("sub_index", 0)), 0, SKILL_SLOTS - 1)
		spirit_uses = (data.get("spirit_uses", {}) as Dictionary).duplicate()
		equipment_slots = maxi(int(data.get("equipment_slots", data.get("relic_slots", 2))), 1)
		owned_equipment = _name_list(data.get("owned_equipment", data.get("owned_relics", [])))
		equipped_equipment = _name_list(data.get("equipped_equipment", data.get("equipped_relics", [])))
		items = _name_list(data.get("items", []))
		findings = _name_list(data.get("findings", []))
	else:
		_boot_loadout(has_flag(&"chapter"))
	if has_flag(&"chapter"):
		_reveal_all_charts()


func _reveal_all_charts() -> void:
	for id in preload("res://scripts/core/story_chart.gd").ids():
		if id not in visited:
			visited.append(id)
		if id not in mapped:
			mapped.append(id)


func _names(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		out.append(String(id))
	return out


func _name_list(raw: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in raw:
		var key := StringName(str(id))
		if key != &"":
			out.append(key)
	return out


func _loadout_row(raw: Array) -> Array[StringName]:
	var out: Array[StringName] = [&"", &"", &"", &""]
	for i in mini(SET_SIZE, raw.size()):
		out[i] = StringName(str(raw[i]))
	return out
