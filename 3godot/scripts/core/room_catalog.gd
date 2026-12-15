class_name RoomCatalog
extends Object
## 大块一（布恰社区）30 个逻辑房间 → 23 张 3D 横版切片登记。
## 街上外景和室内独立切片；纯远景/合景房间指向其所在承载场景。

const CELLAR := "res://scenes/cellar_3d.tscn"
const SNOW := "res://scenes/snow_3d.tscn"
const BRIDGE := "res://scenes/bridge_3d.tscn"
const FRINGE := "res://scenes/fringe_3d.tscn"
const GATE := "res://scenes/gate_3d.tscn"
const WEST := "res://scenes/house_3d.tscn"
const TELINA := "res://scenes/telina_3d.tscn"
const MANOR := "res://scenes/manor_3d.tscn"
const GARDEN := "res://scenes/garden_3d.tscn"
const SQUARE := "res://scenes/square_3d.tscn"
const MARKET := "res://scenes/market_3d.tscn"
const EAST := "res://scenes/east_3d.tscn"
const LAMP := "res://scenes/lamp_3d.tscn"
const STUDIO := "res://scenes/studio_3d.tscn"
const OFFICE := "res://scenes/office_3d.tscn"
const CHURCH := "res://scenes/church_3d.tscn"
const NIGHT := "res://scenes/night_3d.tscn"
const TWIN := "res://scenes/twin_3d.tscn"
const ATTIC := "res://scenes/attic_3d.tscn"
const KILN := "res://scenes/kiln_3d.tscn"
const SHAFT := "res://scenes/shaft_3d.tscn"
const PIPE := "res://scenes/pipe_3d.tscn"
const MOUTH := "res://scenes/mouth_3d.tscn"

const DATA := {
	&"cellar": {"path": CELLAR, "name": "地窖", "cell": Vector2i(0, 1)},
	&"gallery": {"path": CELLAR, "name": "上廊", "cell": Vector2i(0, 0)},
	&"snow": {"path": SNOW, "name": "雪原西段", "cell": Vector2i(1, 0)},
	&"bridge": {"path": BRIDGE, "name": "雪原断桥", "cell": Vector2i(2, 0)},
	&"fringe": {"path": FRINGE, "name": "林缘", "cell": Vector2i(3, 0)},
	&"gate": {"path": GATE, "name": "镇门", "cell": Vector2i(4, 0)},
	&"telina": {"path": TELINA, "name": "特莉娜家", "cell": Vector2i(5, 0)},
	&"west": {"path": WEST, "name": "主街西", "cell": Vector2i(6, 0)},
	&"ruin": {"path": WEST, "name": "火灾后的废屋", "cell": Vector2i(5, 1)},
	&"manor": {"path": MANOR, "name": "罗琳达宅邸", "cell": Vector2i(6, -1)},
	&"garden": {"path": GARDEN, "name": "宅邸后园", "cell": Vector2i(6, -2)},
	&"square": {"path": SQUARE, "name": "广场", "cell": Vector2i(7, 0)},
	&"market": {"path": MARKET, "name": "超市", "cell": Vector2i(7, -1)},
	&"east": {"path": EAST, "name": "主街东", "cell": Vector2i(8, 0)},
	&"clinic": {"path": EAST, "name": "诊所", "cell": Vector2i(8, -1)},
	&"lamp": {"path": LAMP, "name": "路灯坡", "cell": Vector2i(9, 0)},
	&"studio": {"path": STUDIO, "name": "电工工作室", "cell": Vector2i(9, -1)},
	&"office": {"path": OFFICE, "name": "办事处", "cell": Vector2i(10, 0)},
	&"loft": {"path": OFFICE, "name": "办事处上层", "cell": Vector2i(10, -1)},
	&"church": {"path": CHURCH, "name": "教堂坡", "cell": Vector2i(11, -1)},
	&"night": {"path": NIGHT, "name": "夜路", "cell": Vector2i(11, 0)},
	&"boles": {"path": NIGHT, "name": "博莱斯家和管口", "cell": Vector2i(11, 1)},
	&"twin": {"path": TWIN, "name": "双屋", "cell": Vector2i(12, 0)},
	&"attic": {"path": ATTIC, "name": "空屋与阁楼", "cell": Vector2i(13, 0)},
	&"kiln": {"path": KILN, "name": "暖炉", "cell": Vector2i(13, 1)},
	&"flat": {"path": TWIN, "name": "伊蕾娜的公寓", "cell": Vector2i(12, 1)},
	&"yard": {"path": TWIN, "name": "巴德别特的院子", "cell": Vector2i(13, 2)},
	&"shaft": {"path": SHAFT, "name": "井道", "cell": Vector2i(8, 1)},
	&"pipe": {"path": PIPE, "name": "街底锈管", "cell": Vector2i(9, 2)},
	&"mouth": {"path": MOUTH, "name": "锈管东口", "cell": Vector2i(11, 2)},
}


static func scene_path(id: StringName) -> String:
	if DATA.has(id):
		return DATA[id]["path"]
	return play_path(id)


static func play_path(id: StringName) -> String:
	if DATA.has(id):
		return DATA[id]["path"]
	match id:
		&"street":
			return SQUARE
		_:
			return CELLAR


static func display_name(id: StringName) -> String:
	if DATA.has(id):
		return DATA[id]["name"]
	return String(id)


static func cell(id: StringName) -> Vector2i:
	if DATA.has(id):
		return DATA[id]["cell"]
	return Vector2i.ZERO
