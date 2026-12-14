class_name InventoryCatalog
extends Object
## 装备要穿；持有物只是随身器物；剧情与见闻归入收集页的 LORE。


static func equipment(id: StringName) -> Dictionary:
	match id:
		&"soiled_beads":
			return {"name": "旧念珠", "cost": 1, "text": "余温的回复提高 15。", "kind": "护符", "glyph": "beads"}
		&"warm_charm":
			return {"name": "暖身的小符", "cost": 1, "text": "受到的伤害减少 4，最少仍会掉 1 点。", "kind": "护符", "glyph": "charm"}
		_:
			return {}


static func equipment_ids() -> Array[StringName]:
	return [&"soiled_beads", &"warm_charm"]


static func item(id: StringName) -> Dictionary:
	match id:
		&"amulet_fragment":
			return {"name": "护符残片", "text": "生命上限已经提高。持有即可，不必装备。", "kind": "素材", "glyph": "shard"}
		&"dogtag":
			return {"name": "军牌", "text": "上面只有被划花的名字：茨贝拉。", "kind": "信物", "glyph": "tag"}
		&"shovel":
			return {"name": "短柄铲", "text": "比刀沉，打得更重。按 Q 换武器。", "kind": "工具", "glyph": "shovel"}
		&"map_scrap":
			return {"name": "地图碎片", "text": "只揭开了布恰社区附近这一带。", "kind": "素材", "glyph": "map"}
		&"frost_glass":
			return {"name": "霜玻璃", "text": "地窖石缝里冻住的一小片冷光。", "kind": "素材", "glyph": "shard"}
		&"key":
			return {"name": "空屋钥匙", "text": "罗琳达交给你的铜钥匙，齿口很新。", "kind": "信物", "glyph": "key"}
		_:
			return {}


static func finding(id: StringName) -> Dictionary:
	match id:
		&"night_name":
			return {"name": "这一夜", "text": "壁炉稳住以后，外面的雪还在下。他们把这一夜叫做相逢。"}
		_:
			return {}


static func item_kind(id: StringName) -> StringName:
	var info := item(id)
	return StringName(str(info.get("kind", "重要物品")))


static func is_material(id: StringName) -> bool:
	return item_kind(id) == &"素材"


static func all_items() -> Array[StringName]:
	return [&"dogtag", &"shovel", &"map_scrap", &"frost_glass", &"amulet_fragment", &"key"]
