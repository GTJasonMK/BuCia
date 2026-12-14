class_name SpiritCatalog
extends Object

static var _cache: Dictionary = {}


static func get_spirit(id: StringName) -> SpiritData:
	if _cache.is_empty():
		_build()
	return _cache.get(id)


static func _build() -> void:
	_cache[&"knife"] = _make(&"knife", "小刀", "贴身的一刀。\n轻快迅捷，普通攻击没有冷却与次数限制。\n从地窖里带出来的第一把武器。", 0.0, 1, &"melee", Palette.BONE, &"main", 0)
	_cache[&"shovel"] = _make(&"shovel", "短柄铲", "比刀沉，打得更重。\n木头挡路的时候用它，重挥可震退敌影。\n普通攻击同样没有次数限制。", 0.0, 1, &"melee", Palette.GOLD, &"main", 0)
	_cache[&"lantern_wisp"] = _make(&"lantern_wisp", "残灯", "挥出一簇还不愿意灭掉的冷火。\n可装备在武器的任意战斗技能槽中，与普攻衔接释放。", 1.05, 1, &"bolt", Palette.SPIRIT, &"sub", 3)
	_cache[&"withered_edge"] = _make(&"withered_edge", "枯刃", "曾经属于守夜人的一道弧斩。\n可装备在武器的任意战斗技能槽中，兼具突进与破势。", 0.85, 2, &"slash", Palette.GOLD, &"sub", 2)
	_cache[&"ash_veil"] = _make(&"ash_veil", "灰幕", "扬起冬夜炉灰般的黑雾。\n可装备在武器的第三技能槽中，用于短暂障目与反制。", 1.60, 1, &"veil", Palette.WITHER, &"sub", 4)


static func all_ids() -> Array[StringName]:
	if _cache.is_empty():
		_build()
	var ids: Array[StringName] = []
	for k in _cache.keys():
		ids.append(k as StringName)
	return ids


static func _make(id: StringName, display_name: String, blurb: String, cooldown: float, damage: int, kind: StringName, tint: Color, role: StringName = &"sub", uses_max := 0) -> SpiritData:
	var data := SpiritData.new()
	data.id = id
	data.display_name = display_name
	data.blurb = blurb
	data.cooldown = cooldown
	data.damage = damage
	data.kind = kind
	data.tint = tint
	data.role = role
	data.uses_max = uses_max
	return data
