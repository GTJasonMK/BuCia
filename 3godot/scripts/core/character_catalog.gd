class_name CharacterCatalog
extends Object
## Gal 立绘元数据：眼/口档位与显示名。烘焙帧在 assets/art/characters/<tag>/。


const DATA := {
	"andrea": {"name": "安德莉娅", "eyes": 4, "mouths": 3, "color": Color(0.53, 0.53, 1.0)},
	"tsibela": {"name": "茨贝拉", "eyes": 4, "mouths": 5, "color": Color(1, 1, 1)},
	"telina": {"name": "特莉娜", "eyes": 4, "mouths": 4, "color": Color(1.0, 0.67, 0.0)},
	"molorava": {"name": "莫洛拉瓦", "eyes": 4, "mouths": 2, "color": Color(0.67, 0.53, 1.0)},
	"badebiete": {"name": "巴德别特", "eyes": 4, "mouths": 4, "color": Color(0.53, 0.53, 0.53)},
	"hafu": {"name": "哈夫", "eyes": 4, "mouths": 4, "color": Color(1.0, 0.80, 0.40)},
	"bolai": {"name": "博莱斯", "eyes": 4, "mouths": 4, "color": Color(0.60, 0.40, 0.20)},
	"ileina": {"name": "伊蕾娜", "eyes": 1, "mouths": 1, "color": Color(1.0, 0.53, 0.67)},
	"rolinda": {"name": "罗琳达", "eyes": 3, "mouths": 3, "color": Color(0.80, 0.0, 0.0)},
	"yedina": {"name": "叶蒂娜", "eyes": 3, "mouths": 3, "color": Color(0.40, 0.80, 0.40)},
}


static func has_tag(tag: String) -> bool:
	return DATA.has(tag)


static func info(tag: String) -> Dictionary:
	return DATA.get(tag, {}) as Dictionary


static func display_name(tag: String) -> String:
	var row: Dictionary = info(tag)
	if row.is_empty():
		return tag
	return str(row.get("name", tag))


static func eye_count(tag: String) -> int:
	return int(info(tag).get("eyes", 1))


static func mouth_count(tag: String) -> int:
	return int(info(tag).get("mouths", 1))


static func frame_path(tag: String, eye: int, mouth: int) -> String:
	return "res://assets/art/characters/%s/e%d_m%d.png" % [tag, eye, mouth]


static func idle_path(tag: String) -> String:
	return "res://assets/art/characters/%s/idle.png" % tag
