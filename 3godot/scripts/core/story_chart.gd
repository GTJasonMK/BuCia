extends Object
## 全故事 58 张图。矩形是示意。连线只接在两间相贴的那条边上，不横穿房间。

const ROOMS := [
	{"id": "cellar", "name": "地窖", "x": 50.0, "y": 560.0, "w": 210.0, "h": 180.0},
	{"id": "gallery", "name": "上廊", "x": 110.0, "y": 480.0, "w": 80.0, "h": 80.0},
	{"id": "snow", "name": "雪原西段", "x": 50.0, "y": 270.0, "w": 250.0, "h": 210.0},
	{"id": "bridge", "name": "雪原断桥", "x": 300.0, "y": 230.0, "w": 200.0, "h": 270.0},
	{"id": "fringe", "name": "林缘", "x": 500.0, "y": 300.0, "w": 100.0, "h": 90.0},
	{"id": "gate", "name": "镇门", "x": 600.0, "y": 280.0, "w": 130.0, "h": 120.0},
	{"id": "telina", "name": "特莉娜家", "x": 730.0, "y": 280.0, "w": 160.0, "h": 170.0},
	{"id": "west", "name": "主街西", "x": 890.0, "y": 280.0, "w": 190.0, "h": 130.0},
	{"id": "square", "name": "广场", "x": 1080.0, "y": 260.0, "w": 130.0, "h": 150.0},
	{"id": "east", "name": "主街东", "x": 1210.0, "y": 240.0, "w": 230.0, "h": 170.0},
	{"id": "market", "name": "超市", "x": 1080.0, "y": 80.0, "w": 120.0, "h": 180.0},
	{"id": "clinic", "name": "诊所", "x": 1320.0, "y": 60.0, "w": 120.0, "h": 180.0},
	{"id": "lamp", "name": "路灯坡", "x": 1440.0, "y": 270.0, "w": 120.0, "h": 140.0},
	{"id": "studio", "name": "电工工作室", "x": 1455.0, "y": 100.0, "w": 80.0, "h": 170.0},
	{"id": "office", "name": "办事处", "x": 1560.0, "y": 230.0, "w": 170.0, "h": 180.0},
	{"id": "loft", "name": "办事处上层", "x": 1580.0, "y": 50.0, "w": 120.0, "h": 180.0},
	{"id": "church", "name": "教堂坡", "x": 1730.0, "y": 70.0, "w": 140.0, "h": 230.0},
	{"id": "night", "name": "夜路", "x": 1730.0, "y": 320.0, "w": 320.0, "h": 90.0},
	{"id": "twin", "name": "双屋", "x": 2050.0, "y": 290.0, "w": 160.0, "h": 140.0},
	{"id": "attic", "name": "空屋与阁楼", "x": 2210.0, "y": 250.0, "w": 130.0, "h": 120.0},
	{"id": "kiln", "name": "暖炉", "x": 2224.0, "y": 370.0, "w": 110.0, "h": 80.0},
	{"id": "flat", "name": "伊蕾娜的公寓", "x": 2050.0, "y": 430.0, "w": 120.0, "h": 90.0},
	{"id": "yard", "name": "巴德别特的院子", "x": 2170.0, "y": 460.0, "w": 130.0, "h": 90.0},
	{"id": "boles", "name": "博莱斯家和管口", "x": 1730.0, "y": 410.0, "w": 130.0, "h": 390.0},
	{"id": "manor", "name": "罗琳达宅邸", "x": 890.0, "y": 90.0, "w": 170.0, "h": 190.0},
	{"id": "garden", "name": "宅邸后园", "x": 910.0, "y": 0.0, "w": 130.0, "h": 90.0},
	{"id": "ruin", "name": "火灾后的废屋", "x": 730.0, "y": 450.0, "w": 140.0, "h": 100.0},
	{"id": "shaft", "name": "井道", "x": 1320.0, "y": 410.0, "w": 48.0, "h": 390.0},
	{"id": "pipe", "name": "街底锈管", "x": 1320.0, "y": 800.0, "w": 1040.0, "h": 44.0},
	{"id": "mouth", "name": "锈管东口", "x": 1880.0, "y": 410.0, "w": 130.0, "h": 390.0},
	{"id": "pine", "name": "松林口", "x": 1870.0, "y": 110.0, "w": 100.0, "h": 80.0},
	{"id": "trail", "name": "林道", "x": 1970.0, "y": 90.0, "w": 180.0, "h": 120.0},
	{"id": "marsh", "name": "排水湿地", "x": 2150.0, "y": 100.0, "w": 150.0, "h": 130.0},
	{"id": "fork", "name": "林中岔路", "x": 2300.0, "y": 120.0, "w": 100.0, "h": 90.0},
	{"id": "front", "name": "旧教堂外", "x": 2320.0, "y": -30.0, "w": 140.0, "h": 150.0},
	{"id": "nave", "name": "教堂中殿", "x": 2460.0, "y": -50.0, "w": 180.0, "h": 160.0},
	{"id": "prayer", "name": "祈祷室与忏悔室", "x": 2640.0, "y": -20.0, "w": 120.0, "h": 80.0},
	{"id": "high", "name": "林道高处", "x": 2480.0, "y": -160.0, "w": 170.0, "h": 110.0},
	{"id": "crypt", "name": "避难地窖上层", "x": 2500.0, "y": 110.0, "w": 120.0, "h": 100.0},
	{"id": "deep", "name": "避难地窖下层", "x": 2480.0, "y": 210.0, "w": 160.0, "h": 130.0},
	{"id": "hatch", "name": "地窖暗门", "x": 2640.0, "y": 250.0, "w": 70.0, "h": 60.0},
	{"id": "main", "name": "供水干管", "x": 2710.0, "y": 256.0, "w": 230.0, "h": 40.0},
	{"id": "valve", "name": "阀井", "x": 2940.0, "y": 220.0, "w": 56.0, "h": 100.0},
	{"id": "split", "name": "干管三岔", "x": 2996.0, "y": 248.0, "w": 90.0, "h": 552.0},
	{"id": "road", "name": "关卡公路", "x": 3024.0, "y": 100.0, "w": 146.0, "h": 148.0},
	{"id": "post", "name": "废弃哨亭", "x": 3170.0, "y": 140.0, "w": 80.0, "h": 70.0},
	{"id": "check", "name": "市区关卡", "x": 3250.0, "y": 80.0, "w": 150.0, "h": 140.0},
	{"id": "pit", "name": "检查坑", "x": 3290.0, "y": 220.0, "w": 70.0, "h": 70.0},
	{"id": "wing", "name": "关卡回廊", "x": 3400.0, "y": 100.0, "w": 70.0, "h": 100.0},
	{"id": "plant", "name": "监测站外墙", "x": 3470.0, "y": 70.0, "w": 120.0, "h": 120.0},
	{"id": "hall", "name": "监测站门厅", "x": 3590.0, "y": 80.0, "w": 120.0, "h": 90.0},
	{"id": "lib", "name": "样本库", "x": 3710.0, "y": 60.0, "w": 100.0, "h": 70.0},
	{"id": "log", "name": "记录室", "x": 3724.0, "y": 130.0, "w": 96.0, "h": 70.0},
	{"id": "dock", "name": "装卸台", "x": 3590.0, "y": 170.0, "w": 100.0, "h": 60.0},
	{"id": "fence", "name": "厂区围墙", "x": 3470.0, "y": 190.0, "w": 110.0, "h": 50.0},
	{"id": "base", "name": "厂区地下", "x": 3470.0, "y": 240.0, "w": 130.0, "h": 90.0},
	{"id": "back", "name": "回镇暗管", "x": 2490.0, "y": 800.0, "w": 1200.0, "h": 44.0},
	{"id": "leak", "name": "暗管出口", "x": 2360.0, "y": 792.0, "w": 130.0, "h": 60.0},
]

const LINKS := [
	["cellar", "gallery"], ["gallery", "snow"], ["snow", "bridge"], ["bridge", "fringe"], ["fringe", "gate"],
	["gate", "telina"], ["telina", "west"], ["west", "square"], ["square", "east"], ["square", "market"],
	["east", "clinic"], ["west", "manor"], ["manor", "garden"], ["telina", "ruin"],
	["east", "lamp"], ["lamp", "studio"], ["lamp", "office"], ["office", "loft"], ["office", "church"], ["office", "night"],
	["night", "twin"], ["twin", "attic"], ["twin", "kiln"], ["attic", "kiln"], ["twin", "flat"], ["twin", "yard"], ["flat", "yard"],
	["square", "shaft"], ["east", "shaft"], ["shaft", "pipe"], ["pipe", "mouth"], ["night", "mouth"], ["night", "boles"], ["boles", "pipe"],
	["pipe", "leak"], ["leak", "back"],
	["church", "pine"], ["pine", "trail"], ["trail", "marsh"], ["marsh", "fork"], ["fork", "front"],
	["front", "nave"], ["nave", "prayer"], ["nave", "high"], ["nave", "crypt"], ["crypt", "deep"], ["deep", "hatch"],
	["hatch", "main"], ["main", "valve"], ["valve", "split"], ["split", "road"], ["split", "back"],
	["road", "post"], ["post", "check"], ["check", "pit"], ["check", "wing"], ["wing", "plant"],
	["plant", "hall"], ["hall", "lib"], ["lib", "log"], ["hall", "dock"], ["plant", "fence"], ["fence", "base"],
]


static func ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for room in ROOMS:
		result.append(StringName(room["id"]))
	return result


static func charted_count() -> int:
	var count := 0
	for room in ROOMS:
		if StringName(str(room["id"])) in Game.visited:
			count += 1
	return count


static func has_id(id: String) -> bool:
	return not _room(id).is_empty()


static func display_name(id: String) -> String:
	var room := _room(id)
	if room.is_empty():
		return ""
	return str(room["name"])


static func resolve(current: StringName) -> String:
	var id := String(current)
	if has_id(id):
		return id
	match id:
		"b01", "b02", "b03", "b04", "b05":
			return "cellar"
		"s01", "s02", "s03", "s04", "s05", "s06", "s07":
			return "snow"
		"t01", "t02":
			return "telina"
		"t04", "t05":
			return "west"
		"t09", "t10":
			return "east"
		"t14":
			return "shaft"
		"t15":
			return "pipe"
		_:
			return "cellar"


const WORLD := {
	"shaft": Rect2(25240, 4680, 400, 1120),
	"pipe": Rect2(25640, 5480, 16600, 520),
	"telina": Rect2(20980, 1800, 3340, 4000),
	"gate": Rect2(19200, 1400, 1780, 4400),
	"bridge": Rect2(12340, 1200, 1560, 4480),
	"fringe": Rect2(13900, 1200, 5300, 4480),
	"snow": Rect2(6400, 1200, 5940, 4480),
	"lamp": Rect2(29440, 800, 3600, 4000),
	"office": Rect2(33040, 800, 4200, 3000),
	"night": Rect2(34800, 3000, 4200, 2200),
	"twin": Rect2(39000, 1400, 3240, 4000),
	"west": Rect2(24320, 1400, 5120, 4400),
	"cellar": Rect2(0, 1800, 6400, 3480),
	"east": Rect2(29440, 800, 12800, 5200),
}

const REST := ["cellar", "telina", "prayer"]

## 房间牌：暗褐底、铜金边。当前房间外圈青线，中间一个圆环。休息点是牌角上的红点。
const PLAQUE := Color(0.145, 0.090, 0.048, 0.97)
const PLAQUE_DIM := Color(0.08, 0.052, 0.034, 0.48)
const PLAQUE_HOT := Color(0.22, 0.145, 0.07, 0.97)
const PLAQUE_EDGE := Color(0.86, 0.60, 0.26, 0.96)
const PLAQUE_EDGE_DIM := Color(0.58, 0.40, 0.20, 0.42)
const PLAQUE_CYAN := Color(0.36, 0.80, 0.92, 0.96)
const PLAQUE_RED := Color(0.86, 0.18, 0.16, 0.96)
const PLAQUE_RING := Color(0.96, 0.88, 0.62, 0.96)


static func room_at(point: Vector2) -> String:
	var best := ""
	var best_area := 1.0e20
	for id in WORLD.keys():
		var rect: Rect2 = WORLD[id]
		if rect.has_point(point) and rect.get_area() < best_area:
			best = String(id)
			best_area = rect.get_area()
	return best


static func neighborhood_bounds(focus: String) -> Rect2:
	var seen := {}
	for room in ROOMS:
		seen[String(room["id"])] = true
	seen[focus] = true
	var shown := {}
	_local(focus, seen, shown)
	if not shown.has(focus) and has_id(focus):
		shown[focus] = _room(focus)
	return _bounds_of(shown).grow(48.0)


static func atlas_bounds() -> Rect2:
	var shown := {}
	for room in ROOMS:
		shown[room["id"]] = room
	return _bounds_of(shown).grow(36.0)


static func all_bounds() -> Rect2:
	return atlas_bounds()


static func room_box(id: String) -> Rect2:
	if not has_id(id):
		return Rect2()
	return _box(_room(id))


const OUTSKIRTS_IDS := [
	"pine", "trail", "marsh", "fork", "front", "nave", "prayer", "high",
	"crypt", "deep", "hatch", "main", "valve", "split", "road", "post",
	"check", "pit", "wing", "plant", "hall", "lib", "log", "dock",
	"fence", "base", "back", "leak",
]


static func zone_name(id: String) -> String:
	if id in OUTSKIRTS_IDS:
		return "镇外 · OUTSKIRTS"
	return "布恰社区 · BUCHA"


static func is_rest(id: String) -> bool:
	return id in REST


static func room_at_chart(point: Vector2) -> String:
	for room in ROOMS:
		if _shrunk(_box(room)).has_point(point):
			return str(room["id"])
	return ""


static func paint(canvas: CanvasItem, view: Rect2, focus: String, local: bool, camera_scale: float = -1.0, camera_center: Vector2 = Vector2.ZERO, reveal_all := false, hovered := "", pulse_time := 0.0) -> void:
	if view.size.x < 24.0 or view.size.y < 24.0:
		return
	var visited_set := {}
	for id in Game.visited:
		var raw := String(id)
		if has_id(raw):
			visited_set[raw] = true
		else:
			var resolved := resolve(StringName(raw))
			if has_id(resolved):
				visited_set[resolved] = true
	visited_set[focus] = true

	var seen := {}
	if reveal_all:
		for room in ROOMS:
			seen[String(room["id"])] = true
	else:
		seen = visited_set.duplicate()
	var shown := {}
	if local and not reveal_all:
		_local(focus, seen, shown)
	else:
		for room in ROOMS:
			if seen.has(room["id"]):
				shown[room["id"]] = room
	if not shown.has(focus) and has_id(focus):
		shown[focus] = _room(focus)
	if shown.is_empty():
		return
	var bounds := Rect2()
	var first := true
	for id in shown.keys():
		var rect := _box(shown[id])
		bounds = rect if first else bounds.merge(rect)
		first = false
	bounds = bounds.grow(18.0)
	var scale := camera_scale
	var origin := Vector2.ZERO
	var fitted := scale <= 0.0
	if fitted:
		scale = minf(view.size.x / bounds.size.x, view.size.y / bounds.size.y)
		origin = view.position + (view.size - bounds.size * scale) * 0.5
	else:
		origin = view.position + view.size * 0.5 - camera_center * scale
	var xform := func(point: Vector2) -> Vector2:
		if fitted:
			return origin + (point - bounds.position) * scale
		return origin + point * scale

	# 区域水印分隔（布恰社区 / 镇外）
	var serif := UiKit.serif(300)
	var title_font := UiKit.title(300)
	var split_x: float = xform.call(Vector2(1870.0, 0.0)).x
	if split_x > view.position.x + 20.0 and split_x < view.end.x - 20.0:
		canvas.draw_line(Vector2(split_x, view.position.y + 8.0), Vector2(split_x, view.end.y - 8.0), Color(UiKit.UI_BONE, 0.06), 1.0, true)
	var bucha_pt: Vector2 = xform.call(Vector2(560.0, 20.0))
	if view.grow(140.0).has_point(bucha_pt):
		canvas.draw_string(serif, bucha_pt, "布恰社区", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(UiKit.UI_MIST, 0.24))
		canvas.draw_string(title_font, bucha_pt + Vector2(0, 13), "COMMUNITY", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(UiKit.UI_MIST, 0.18))
	var out_pt: Vector2 = xform.call(Vector2(2460.0, -210.0))
	if view.grow(140.0).has_point(out_pt):
		canvas.draw_string(serif, out_pt, "镇外", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(UiKit.UI_MIST, 0.24))
		canvas.draw_string(title_font, out_pt + Vector2(0, 13), "OUTSKIRTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(UiKit.UI_MIST, 0.18))

	for link in LINKS:
		var a := str(link[0])
		var b := str(link[1])
		var left_on: bool = shown.has(a)
		var right_on: bool = shown.has(b)
		if left_on and right_on:
			var both_visited: bool = visited_set.has(a) and visited_set.has(b)
			var link_col := Color(0.93, 0.90, 0.84, 0.72 if both_visited else 0.22)
			canvas.draw_line(xform.call(_port(_room(a), _room(b))), xform.call(_port(_room(b), _room(a))), link_col, 1.35 if both_visited else 1.0, true)
		elif left_on and not seen.has(b):
			_stub(canvas, xform, _room(a), _room(b))
		elif right_on and not seen.has(a):
			_stub(canvas, xform, _room(b), _room(a))

	var pulse := 0.72 + 0.28 * sin(pulse_time * 3.0)
	for id in shown.keys():
		var sid := String(id)
		var room: Dictionary = shown[id]
		var rect := _shrunk(_box(room))
		var card := Rect2(xform.call(rect.position), rect.size * scale)
		var current: bool = sid == focus
		var is_hot: bool = sid == hovered and hovered != ""
		var is_visited: bool = visited_set.has(sid)
		var open := Game.room_pending(StringName(sid))
		_plaque(canvas, card, current, is_visited, is_hot, sid in REST, open and not current, pulse)
		if card.size.x >= 56.0 and card.size.y >= 24.0 and (is_visited or is_hot or current):
			var label := str(room["name"])
			var fs := clampi(int(round(minf(card.size.y * 0.22, 11.0))), 8, 11)
			canvas.draw_string(serif, Vector2(card.position.x + 6.0, card.position.y + float(fs) + 5.0), label, HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 12.0, fs, Color(PLAQUE_RING, 0.82 if (current or is_hot) else 0.46))


## 小地图：当前房间居中并占框的一半，框外裁掉，未探索的不画。
static func paint_minimap(canvas: CanvasItem, view: Rect2, focus: String) -> void:
	if view.size.x < 8.0 or view.size.y < 8.0 or not has_id(focus):
		return
	var here := _shrunk(_box(_room(focus)))
	if here.size.x < 1.0 or here.size.y < 1.0:
		return
	var scale := minf(view.size.x / here.size.x, view.size.y / here.size.y) * 0.5
	if scale <= 0.0:
		return
	var origin := view.position + view.size * 0.5 - here.get_center() * scale
	var xform := func(point: Vector2) -> Vector2:
		return origin + point * scale
	var seen := {}
	for id in Game.visited:
		var raw := String(id)
		if has_id(raw):
			seen[raw] = true
		else:
			var mapped := resolve(StringName(raw))
			if mapped == "cellar" and not raw.begins_with("b0"):
				continue
			if has_id(mapped):
				seen[mapped] = true
	seen[focus] = true
	var ink := Color(0.93, 0.90, 0.84, 0.62)
	for link in LINKS:
		var a := str(link[0])
		var b := str(link[1])
		if not seen.has(a) or not seen.has(b):
			continue
		_stroke_clipped(canvas, xform.call(_port(_room(a), _room(b))), xform.call(_port(_room(b), _room(a))), view, ink, 1.0)
	for room in ROOMS:
		var id := str(room["id"])
		if not seen.has(id):
			continue
		var rect := _shrunk(_box(room))
		var card := Rect2(xform.call(rect.position), rect.size * scale)
		var current: bool = id == focus
		if current:
			_outline_clipped(canvas, card.grow(2.2), view, PLAQUE_CYAN, 1.5)
		_fill_clipped(canvas, card, view, PLAQUE)
		_outline_clipped(canvas, card, view, PLAQUE_EDGE, 1.7 if current else 1.35)
		if not view.has_point(card.get_center()):
			continue
		if Game.room_pending(StringName(id)) and not current:
			canvas.draw_circle(card.end + Vector2(-6.0, -card.size.y + 6.0), 1.8, Color(UiKit.UI_GOLD_WARM, 0.92))
		if id in REST:
			var dot := card.position + Vector2(clampf(card.size.x * 0.18, 4.0, 8.0), card.size.y - clampf(card.size.y * 0.22, 4.0, 7.0))
			canvas.draw_circle(dot, 1.7, PLAQUE_RED)
		if current:
			_you_are_here(canvas, card.get_center(), clampf(minf(card.size.x, card.size.y) * 0.16, 3.2, 5.4))


static func _fill_clipped(canvas: CanvasItem, card: Rect2, view: Rect2, color: Color) -> void:
	var vis := card.intersection(view)
	if vis.size.x < 0.5 or vis.size.y < 0.5:
		return
	canvas.draw_rect(vis, color)


static func _outline_clipped(canvas: CanvasItem, card: Rect2, view: Rect2, color: Color, width: float) -> void:
	var corners := PackedVector2Array([
		card.position,
		Vector2(card.end.x, card.position.y),
		card.end,
		Vector2(card.position.x, card.end.y),
	])
	for i in 4:
		_stroke_clipped(canvas, corners[i], corners[(i + 1) % 4], view, color, width)


static func _stroke_clipped(canvas: CanvasItem, a: Vector2, b: Vector2, view: Rect2, color: Color, width: float) -> void:
	var seg := _clip_segment(a, b, view)
	if seg.size() < 2:
		return
	canvas.draw_line(seg[0], seg[1], color, width, true)


static func _clip_segment(a: Vector2, b: Vector2, rect: Rect2) -> PackedVector2Array:
	var dx := b.x - a.x
	var dy := b.y - a.y
	var p := PackedFloat32Array([-dx, dx, -dy, dy])
	var q := PackedFloat32Array([
		a.x - rect.position.x,
		rect.end.x - a.x,
		a.y - rect.position.y,
		rect.end.y - a.y,
	])
	var u1 := 0.0
	var u2 := 1.0
	for i in 4:
		if is_zero_approx(p[i]):
			if q[i] < 0.0:
				return PackedVector2Array()
			continue
		var t := q[i] / p[i]
		if p[i] < 0.0:
			u1 = maxf(u1, t)
		else:
			u2 = minf(u2, t)
		if u1 > u2:
			return PackedVector2Array()
	return PackedVector2Array([a.lerp(b, u1), a.lerp(b, u2)])


static func _bounds_of(shown: Dictionary) -> Rect2:
	var bounds := Rect2()
	var first := true
	for id in shown.keys():
		var rect := _box(shown[id])
		bounds = rect if first else bounds.merge(rect)
		first = false
	if first:
		return Rect2(0, 0, 200, 120)
	return bounds


static func _local(focus: String, seen: Dictionary, shown: Dictionary) -> void:
	var near := {focus: true}
	for hop in 2:
		var edge: Array[String] = []
		for id in near.keys():
			for other in _neighbors(id):
				if not near.has(other):
					edge.append(other)
		for id in edge:
			near[id] = true
		if hop == 1:
			pass
	for id in near.keys():
		if seen.has(id):
			shown[id] = _room(id)


static func _neighbors(id: String) -> Array[String]:
	var result: Array[String] = []
	for link in LINKS:
		if str(link[0]) == id:
			result.append(str(link[1]))
		elif str(link[1]) == id:
			result.append(str(link[0]))
	return result


static func _room(id: String) -> Dictionary:
	for room in ROOMS:
		if room["id"] == id:
			return room
	return {}


static func _box(room: Dictionary) -> Rect2:
	return Rect2(float(room["x"]), float(room["y"]), float(room["w"]), float(room["h"]))


static func _shrunk(rect: Rect2) -> Rect2:
	return Rect2(rect.position + Vector2(5, 5), rect.size - Vector2(10, 10))


static func _plaque(canvas: CanvasItem, card: Rect2, current: bool, visited: bool, hot: bool, rest: bool, pending: bool, pulse: float) -> void:
	if current:
		canvas.draw_rect(card.grow(2.8), Color(PLAQUE_CYAN.r, PLAQUE_CYAN.g, PLAQUE_CYAN.b, 0.55 + 0.40 * pulse), false, 1.7)
	var fill := PLAQUE if visited else PLAQUE_DIM
	var edge := PLAQUE_EDGE if visited else PLAQUE_EDGE_DIM
	if hot:
		fill = PLAQUE_HOT
		edge = Color(0.95, 0.78, 0.42, 0.98)
	if current:
		fill = PLAQUE
		edge = PLAQUE_EDGE
	canvas.draw_rect(card, fill)
	canvas.draw_rect(card, edge, false, 2.3 if (current or hot) else 1.6)
	if pending:
		canvas.draw_circle(card.end + Vector2(-7.0, -card.size.y + 7.0), 2.3, Color(UiKit.UI_GOLD_WARM, 0.94))
	if rest:
		var dot := card.position + Vector2(clampf(card.size.x * 0.16, 6.0, 12.0), card.size.y - clampf(card.size.y * 0.18, 6.0, 11.0))
		canvas.draw_circle(dot, 2.5, PLAQUE_RED)
	if current:
		_you_are_here(canvas, card.get_center(), clampf(minf(card.size.x, card.size.y) * 0.14, 4.0, 7.0))


static func _you_are_here(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	canvas.draw_arc(center, radius, 0.0, TAU, 28, PLAQUE_RING, maxf(1.05, radius * 0.22), true)
	canvas.draw_circle(center, radius * 0.40, PLAQUE_RING)


static func _port(home: Dictionary, other: Dictionary) -> Vector2:
	var a := _shrunk(_box(home))
	var b := _shrunk(_box(other))
	var ax2 := a.end.x
	var ay2 := a.end.y
	var bx2 := b.end.x
	var by2 := b.end.y
	var overlap_x := minf(ax2, bx2) - maxf(a.position.x, b.position.x)
	var overlap_y := minf(ay2, by2) - maxf(a.position.y, b.position.y)
	if overlap_y > 6.0 and (b.position.x >= ax2 - 10.0 or a.position.x >= bx2 - 10.0):
		var lo := maxf(a.position.y, b.position.y)
		var hi := minf(ay2, by2)
		return Vector2(ax2 if b.position.x >= a.position.x else a.position.x, (lo + hi) * 0.5)
	if overlap_x > 6.0 and (b.position.y >= ay2 - 10.0 or a.position.y >= by2 - 10.0):
		var lo := maxf(a.position.x, b.position.x)
		var hi := minf(ax2, bx2)
		return Vector2((lo + hi) * 0.5, ay2 if b.position.y >= a.position.y else a.position.y)
	var ac := a.get_center()
	var bc := b.get_center()
	var delta := bc - ac
	if absf(delta.x) >= absf(delta.y):
		return Vector2(ax2 if delta.x > 0.0 else a.position.x, clampf(bc.y, a.position.y + 8.0, ay2 - 8.0))
	return Vector2(clampf(bc.x, a.position.x + 8.0, ax2 - 8.0), ay2 if delta.y > 0.0 else a.position.y)


static func _stub(canvas: CanvasItem, xform: Callable, home: Dictionary, other: Dictionary) -> void:
	var start: Vector2 = xform.call(_port(home, other))
	var aim: Vector2 = xform.call(_port(other, home))
	var delta := aim - start
	if delta.length() < 1.0:
		delta = Vector2.RIGHT
	var tip := start + delta.normalized() * 14.0
	canvas.draw_line(start, tip, Color(0.93, 0.90, 0.84, 0.46), 1.15, true)
	canvas.draw_circle(tip, 1.8, Color(0.93, 0.90, 0.84, 0.55))
