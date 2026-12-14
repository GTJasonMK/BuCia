class_name Chapter1Layout
extends Object

## 第一章现在是八张大图。矩形是 chapter_map 平移之后的世界范围。
## 每一张图内部的碰撞仍以 `计划进度/大图/` 那一页为准，不在这里再切房间。

const ZONE_COLOR := {
	"cellar": Color(0.30, 0.34, 0.38),
	"snow": Color(0.76, 0.77, 0.75),
	"dusk": Color(0.64, 0.46, 0.3),
	"town": Color(0.5, 0.44, 0.36),
	"warm": Color(0.58, 0.32, 0.18),
	"cold": Color(0.24, 0.3, 0.4),
	"sealed": Color(0.13, 0.13, 0.15),
	"night": Color(0.11, 0.15, 0.28),
}


static func rooms() -> Dictionary:
	var data := {}
	_put(data, "cellar", "地窖", Rect2(0, 1800, 6400, 3480), 4600.0, "cellar")
	_put(data, "snow", "雪原", Rect2(6400, 1200, 12800, 4480), 4600.0, "snow")
	_put(data, "gate", "镇门", Rect2(19200, 2520, 5120, 2160), 4600.0, "snow")
	# 西街节点 +5120，和镇门的右缘接上。
	_put(data, "west", "西街", Rect2(24320, 1400, 10240, 4400), 4600.0, "dusk")
	# 主街节点 +2560。
	_put(data, "street", "主街", Rect2(34560, 1400, 12800, 4480), 4600.0, "town")
	# 东镇节点 +17920。
	_put(data, "east", "东镇", Rect2(47360, 800, 12800, 5200), 4600.0, "town")
	# 夜路节点 +3840。
	_put(data, "night", "夜路", Rect2(60160, 1600, 10240, 4280), 4600.0, "town")
	# 锈管节点 +11360，管底仍是 y=5800。
	_put(data, "pipe", "锈管", Rect2(47360, 5400, 28000, 1400), 5800.0, "cold")
	return data


static func ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for key in rooms().keys():
		result.append(StringName(str(key)))
	return result


static func contains(id: StringName) -> bool:
	return rooms().has(String(id))


static func problems() -> PackedStringArray:
	var found := rooms()
	var notes: PackedStringArray = []
	var keys: Array = found.keys()
	for i in keys.size():
		var a: Dictionary = found[keys[i]]
		var ra: Rect2 = a["rect"]
		if ra.size.x < 64.0 or ra.size.y < 64.0:
			notes.append("%s 尺寸太小" % keys[i])
		for j in range(i + 1, keys.size()):
			var b: Dictionary = found[keys[j]]
			var overlap: Rect2 = ra.intersection(b["rect"])
			if overlap.size.x > 2.0 and overlap.size.y > 2.0:
				notes.append("%s 与 %s 重叠" % [keys[i], keys[j]])
	return notes


static func _put(data: Dictionary, id: String, title: String, rect: Rect2, stand: float, zone: String) -> void:
	data[id] = {
		"name": title,
		"rect": rect,
		"stand": stand,
		"zone": zone,
		"left": [],
		"right": [],
	}
