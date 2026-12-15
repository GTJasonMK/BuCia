extends Control
## 终焉之莉莉丝式的暂停菜单：磨砂深灰、极细描边、白色细衬线。
## 四页：行囊（持有物与装备）、档案（记录与收集）、设定、地图。

signal resume_requested
signal title_requested
signal map_closed

const Lily := preload("res://scripts/ui/lily_mark.gd")
const _Notes := preload("res://scripts/core/notebook_catalog.gd")
const Chart := preload("res://scripts/core/story_chart.gd")

const TABS: PackedStringArray = ["行囊", "档案", "设定", "地图"]
const TAB_EN: PackedStringArray = ["SATCHEL", "ARCHIVE", "SETTINGS", "MAP"]
const PAGE_BAG := 0
const PAGE_ARCHIVE := 1
const PAGE_SETTINGS := 2
const PAGE_MAP := 3

const BODY_TOP := 156.0
const BODY_SIDE := 68.0
const BODY_BOTTOM := 84.0
const GAP := 26.0
const RAIL_ROW := 48.0
const ANIM_TIME := 0.22
## 行囊详情上半区固定高度（图标+名称+正文+属性+装备按钮），下半区留给双武器武装。
## 早期按 DETAIL_SPLIT=0.54 百分比切分，会让武装区只剩 200px 左右，非常拥挤。
const DETAIL_TOP_H := 252.0

const BAG_CATS = [
	{"id": &"weapon", "label": "武器", "en": "WEAPON", "glyph": "knife"},
	{"id": &"spirit", "label": "战斗技能", "en": "COMBAT SKILL", "glyph": "sigil"},
	{"id": &"charm", "label": "护符", "en": "CHARM", "glyph": "charm"},
	{"id": &"material", "label": "素材", "en": "MATERIAL", "glyph": "shard"},
	{"id": &"key", "label": "关键物品", "en": "KEY ITEM", "glyph": "key"},
	{"id": &"lore", "label": "残篇", "en": "LORE", "glyph": "map"},
]
const FILTERS: PackedStringArray = ["全部", "已装备", "未获得"]
const ALL_SPIRITS = [&"knife", &"shovel", &"withered_edge", &"lantern_wisp", &"ash_veil"]
const SKILL_KEYS := ["J", "1", "2", "3"]

const ARCHIVE_CATS = [
	{"id": &"journey", "label": "旅途进度", "en": "JOURNEY"},
	{"id": &"story", "label": "剧情记录", "en": "STORY"},
	{"id": &"collection", "label": "收集图鉴", "en": "CODEX"},
	{"id": &"glossary", "label": "世界观术语", "en": "GLOSSARY"},
]

const SETTING_GROUPS = [
	{"id": &"game", "label": "游戏设置", "en": "GAMEPLAY", "blurb": "影响手感与流程。屏幕摇动关闭后镜头不再抖。"},
	{"id": &"av", "label": "音画设置", "en": "AUDIO & VIDEO", "blurb": "总音量、音乐、音效与全屏。改动即时写入全局设置。"},
	{"id": &"keys", "label": "按键设置", "en": "CONTROLS", "blurb": "这一夜固定的键位一览，暂不支持改键。"},
	{"id": &"lang", "label": "语言", "en": "LANGUAGE", "blurb": "这一章只做简体中文，其他语言留到以后。"},
]

const GLOSSARY = [
	{"id": "warmth", "name": "余温", "en": "WARMTH", "text": "受了伤还能再站起来三次。耗尽的点数在休息点的灯火旁补满。"},
	{"id": "spirit", "name": "灵", "en": "SPIRIT", "text": "从死者身上留下来的技。每把武器配三个战斗技能槽，最多同时装备两把武器，可组两套轮流用。"},
	{"id": "book", "name": "伪书", "en": "FALSE BOOK", "text": "这本书记下的不是发生过的事，而是被写下来的事。翻过的页会留下来。"},
	{"id": "bucha", "name": "不查小镇", "en": "BUCHA", "text": "镇子没有名字。地图上只写着一个不愿被查的记号。"},
	{"id": "lore", "name": "残篇", "en": "LORE", "text": "散落在这一夜的旧纸。读过的页会收进档案，空白页等下一次风雪。"},
	{"id": "respite", "name": "休息点", "en": "RESPITE", "text": "灯火所在。补满余温与战技次数，也是更换护符的唯一地方。"},
]

var page := PAGE_BAG
var cursor := 0
var inside := false
var row := 0

var bag_cat := 0
var bag_filter := 0
var archive_cat := 0
var collection_cat := 0

var _map: Control
var _clip
var _veil
var _clip_mode := ""
var _clip_region := Rect2()
var _fade_alpha := 0.0

var _tab_hover := -1
var _rail_hover := -1
var _item_hover := -1
var _action_hover := -1

var _tab_rects: Array[Rect2] = []
var _tab_centers: Array[float] = []
var _rail_rects: Array[Rect2] = []
var _item_rects: Dictionary = {}
var _action_rects: Array[Dictionary] = []
var _slot_rects: Array[Dictionary] = []

var _bag_cache: Array = []
var _bag_rows_rect := Rect2()
var _bag_grid := true
var _bag_cols := 2
var _bag_cell_w := 140.0
var _bag_cell_h := 92.0
var _bag_row_h := 104.0

var _archive_cache: Array = []
var _archive_list_rect := Rect2()
var _archive_row_h := 54.0
var _archive_kind := ""

var _settings_cache: Array = []
var _settings_list_rect := Rect2()
var _settings_row_h := 46.0

var _rows_count := 0
var _rows_cols := 1
var _rows_row_h := 54.0
var _rows_view_h := 100.0

var _scroll := 0.0
var _scroll_target := 0.0

var _anim := 1.0
var _anim_from := 0
var _mouse := Vector2.ZERO
var _press_pos := Vector2.ZERO
var _press_row: Dictionary = {}
var _press_item := -1
var _press_same := false
var _drag_pending := false
var _dragging := false

var _flash: Dictionary = {}
var _setting_open := {0: true, 1: false, 2: false, 3: false}
var _message := ""
var _message_left := 0.0
var _title_confirm_left := 0.0
var _last_w := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = MOUSE_FILTER_STOP
	focus_mode = FOCUS_ALL
	_map = preload("res://scripts/ui/explore_map.gd").new()
	_map.embedded = true
	_map.visible = false
	_map.mouse_filter = MOUSE_FILTER_STOP
	_map.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_map)
	_map.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_clip = ClipBox.new()
	_clip.host = self
	_clip.visible = false
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.clip_contents = true
	add_child(_clip)
	_veil = VeilBox.new()
	_veil.host = self
	_veil.visible = false
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	resized.connect(_on_resized)
	get_viewport().size_changed.connect(_on_resized)
	_on_resized()


func open_menu() -> void:
	visible = true
	page = PAGE_BAG
	cursor = 0
	bag_cat = 0
	bag_filter = 0
	archive_cat = 0
	collection_cat = 0
	_anim = 1.0
	_anim_from = PAGE_BAG
	_scroll = 0.0
	_scroll_target = 0.0
	_message = ""
	_message_left = 0.0
	_title_confirm_left = 0.0
	if _map:
		_map.visible = false
	call_deferred("grab_focus")
	queue_redraw()


func open_map() -> void:
	visible = true
	_goto(PAGE_MAP)
	call_deferred("grab_focus")


func showing_map() -> bool:
	return visible and page == PAGE_MAP


func _on_resized() -> void:
	UiKit.fit_design(self)
	_fit()


func _ls() -> Vector2:
	return UiKit.layout_size(self)


func _fit() -> void:
	if _map == null:
		return
	_map.position = Vector2(UiKit.u(38.0), UiKit.u(116.0))
	_map.size = Vector2(
		maxf(size.x - UiKit.u(76.0), 64.0),
		maxf(size.y - UiKit.u(186.0), 64.0)
	)
	if not is_equal_approx(_last_w, size.x):
		_last_w = size.x
		queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	var dirty := false
	if _anim < 1.0:
		_anim = minf(_anim + delta / ANIM_TIME, 1.0)
		dirty = true
	if _message_left > 0.0:
		_message_left = maxf(_message_left - delta, 0.0)
		dirty = true
	if _title_confirm_left > 0.0:
		_title_confirm_left = maxf(_title_confirm_left - delta, 0.0)
		if _title_confirm_left <= 0.0:
			_message = ""
		dirty = true
	if not _flash.is_empty():
		for key in _flash.keys():
			var left := maxf(float(_flash[key]) - delta, 0.0)
			if left <= 0.0:
				_flash.erase(key)
			else:
				_flash[key] = left
		dirty = true
	if absf(_scroll - _scroll_target) < 0.05:
		if not is_equal_approx(_scroll, _scroll_target):
			_scroll = _scroll_target
			dirty = true
	else:
		_scroll = lerpf(_scroll, _scroll_target, 1.0 - exp(-13.0 * delta))
		dirty = true
	if dirty:
		if _clip != null and _clip.visible:
			_clip.queue_redraw()
		if _veil != null and _veil.visible:
			_veil.queue_redraw()
		queue_redraw()


func _draw() -> void:
	UiKit.begin_720(self)
	_tab_rects.clear()
	_tab_centers.clear()
	_rail_rects.clear()
	_item_rects.clear()
	_action_rects.clear()
	_slot_rects.clear()
	_clip_mode = ""

	_surface()
	if page == PAGE_MAP:
		_tabs(false)
		_draw_map_page()
		_footer(false)
		_draw_drag()
		_sync_layers()
		return
	if _map:
		_map.visible = false
	_tabs()
	_page_header()
	match page:
		PAGE_BAG:
			_draw_bag()
		PAGE_ARCHIVE:
			_draw_archive()
		PAGE_SETTINGS:
			_draw_settings()
	_footer()
	_draw_drag()
	_sync_layers()


func _surface() -> void:
	var w := _ls().x
	var h := _ls().y
	draw_rect(Rect2(Vector2.ZERO, _ls()), Color(0.014, 0.017, 0.021, 0.34))
	# 只用极少数几块压边代替原先 18 条渐变色带，画面不再发闷
	draw_rect(Rect2(0, 0, w, 108), Color(0.010, 0.013, 0.016, 0.16))
	draw_rect(Rect2(0, h - 64, w, 64), Color(0.008, 0.010, 0.013, 0.20))
	draw_rect(Rect2(0, 0, w, 2), Color(0.006, 0.008, 0.010, 0.34))

	var frame := Rect2(24, 20, w - 48, h - 40)
	Lily.gothic_frame(self, frame, Color(UiKit.UI_BONE, 0.14), Color(UiKit.UI_GOLD, 0.42), 26.0)
	Lily.diamond(self, Vector2(w * 0.5, frame.position.y), 3.6, 3.6, Color(UiKit.UI_BLOOD, 0.78))
	Lily.diamond(self, Vector2(w * 0.5, frame.end.y), 3.2, 3.2, Color(UiKit.UI_GOLD, 0.52))

	draw_line(Vector2(50, 106), Vector2(w - 50, 106), Color(UiKit.UI_BONE, 0.10), 1.0)
	draw_line(Vector2(50, h - 62), Vector2(w - 50, h - 62), Color(UiKit.UI_BONE, 0.10), 1.0)


func _corner(at: Vector2, sx: float, sy: float) -> void:
	var c := Color(0.925, 0.918, 0.902, 0.26)
	draw_line(at, at + Vector2(38 * sx, 0), c, 1.0, true)
	draw_line(at, at + Vector2(0, 38 * sy), c, 1.0, true)


func _tabs(show_brand := true) -> void:
	var font := UiKit.serif(300)
	var sans := UiKit.font(500)
	var en_font := UiKit.title(300)
	if show_brand:
		var brand_x := 52.0
		Lily.diamond(self, Vector2(brand_x + 4, 41), 5.0, 5.0, Color(UiKit.UI_BLOOD, 0.72), Color(UiKit.UI_BONE, 0.65), 1.0)
		draw_string(en_font, Vector2(brand_x + 18, 46), "BUCHA", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_BONE, 0.74))
		draw_string(font, Vector2(brand_x + 76, 46), "伪书 · 终夜", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_MIST, 0.64))

	var pause_text := "PAUSED"
	var pause_w := en_font.get_string_size(pause_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(en_font, Vector2(_ls().x - 54 - pause_w, 46), pause_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(UiKit.UI_MIST, 0.54))
	draw_line(Vector2(_ls().x - 54 - pause_w - 38, 42), Vector2(_ls().x - 54 - pause_w - 12, 42), Color(UiKit.UI_BLOOD, 0.52), 1.2)

	var widths: Array[float] = []
	var total := 0.0
	for i in TABS.size():
		var tw := Lily.tracked_width(font, TABS[i], 18, 3.2)
		widths.append(tw)
		total += tw
	total += 48.0 * float(TABS.size() - 1)
	var start_x := _ls().x * 0.5 - total * 0.5
	Lily.keycap(self, Vector2(start_x - 42.0, 64.0), "Q", sans, 9, false)
	Lily.keycap(self, Vector2(start_x + total + 14.0, 64.0), "Tab", sans, 9, false)

	var x := start_x
	for i in TABS.size():
		var on := page == i
		var hot := _tab_hover == i
		var col := Color(UiKit.UI_BONE, 0.98 if on else (0.86 if hot else 0.50))
		var baseline := Vector2(x, 81)
		Lily.tracked(self, font, baseline, TABS[i], 18, col, 3.2)
		var hit := Rect2(x - 14, 56, widths[i] + 28, 42)
		_tab_rects.append(hit)
		_tab_centers.append(x + widths[i] * 0.5)
		x += widths[i] + 48.0

	var from := _anim_from
	if from < 0 or from >= _tab_centers.size():
		from = page
	if page < 0 or page >= _tab_centers.size():
		return
	var mx := lerpf(_tab_centers[from], _tab_centers[page], _ease(_anim))
	draw_line(Vector2(mx - 26, 93), Vector2(mx - 8, 93), Color(UiKit.UI_BLOOD, 0.85), 1.4, true)
	draw_line(Vector2(mx + 8, 93), Vector2(mx + 26, 93), Color(UiKit.UI_BLOOD, 0.85), 1.4, true)
	Lily.diamond(self, Vector2(mx, 93), 4.0, 4.0, Color(UiKit.UI_BLOOD, 0.42), Color(UiKit.UI_GOLD_WARM, 0.94), 1.1)
	draw_circle(Vector2(mx, 93), 16.0, Color(UiKit.UI_BLOOD, 0.05))


func _page_header() -> void:
	var w := _ls().x
	var font := UiKit.serif(300)
	var en_font := UiKit.title(300)
	var title := TABS[page]
	var title_w := Lily.tracked_width(font, title, 31, 5.0)
	Lily.tracked(self, font, Vector2(BODY_SIDE, 136), title, 31, Color(UiKit.UI_BONE, 0.96), 5.0)
	Lily.tracked(self, en_font, Vector2(BODY_SIDE + title_w + 24, 128), TAB_EN[page], 9, Color(UiKit.UI_MIST, 0.54), 2.6)
	var rule_from := BODY_SIDE + title_w + 26.0 + Lily.tracked_width(en_font, TAB_EN[page], 9, 2.6) + 24.0
	var rule_y := 134.0
	draw_line(Vector2(rule_from, rule_y), Vector2(w - BODY_SIDE - 58, rule_y), Color(UiKit.UI_BONE, 0.12), 1.0, true)
	Lily.flower(self, Vector2(w - BODY_SIDE - 40, rule_y), 4.0, Color(UiKit.UI_BONE, 0.42))
	var num := "%02d" % (page + 1)
	_right(self, en_font, Vector2(w - BODY_SIDE - 24, 112), num, 38, Color(UiKit.UI_BONE, 0.055))
	_right(self, en_font, Vector2(w - BODY_SIDE - 48, 128), "/ 04", 9, Color(UiKit.UI_DIM, 0.48))


func _content_rect() -> Rect2:
	var w := maxf(_ls().x - BODY_SIDE * 2.0, 320.0)
	var h := maxf(_ls().y - BODY_TOP - BODY_BOTTOM, 240.0)
	return Rect2(BODY_SIDE, BODY_TOP + 6.0, w, h)


# ---------------------------------------------------------------- 通用绘制

func _section(canvas: CanvasItem, pos: Vector2, text: String, en: String) -> void:
	var font := UiKit.font(500)
	canvas.draw_string(font, pos + Vector2(0, 18), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(UiKit.UI_BONE, 0.90))
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	Lily.tracked(canvas, UiKit.title(300), pos + Vector2(tw + 18, 17), en, 8, Color(UiKit.UI_MIST, 0.52), 1.7)
	draw_line(pos + Vector2(0, 27), pos + Vector2(maxf(tw + 20, 90), 27), Color(UiKit.UI_BONE, 0.13), 1.0, true)


func _row_bg(canvas: CanvasItem, rect: Rect2, active: bool, hot: bool) -> void:
	if active:
		canvas.draw_rect(rect, Color(UiKit.UI_BONE, 0.048), true)
		canvas.draw_line(Vector2(rect.position.x + 2, rect.position.y + 8), Vector2(rect.position.x + 2, rect.end.y - 8), Color(UiKit.UI_BONE, 0.82), 1.4, true)
		_glow(canvas, Vector2(rect.position.x + 26, rect.get_center().y), 20.0, Color(UiKit.UI_BONE, 0.05))
		Lily.flower(canvas, Vector2(rect.position.x - 9, rect.get_center().y), 3.0, Color(UiKit.UI_BONE, 0.82))
	elif hot:
		canvas.draw_rect(rect, Color(UiKit.UI_BONE, 0.022), true)


func _glow(canvas: CanvasItem, center: Vector2, radius: float, tint: Color) -> void:
	for i in 3:
		var r := radius * (0.55 + 0.22 * float(i))
		canvas.draw_circle(center, r, Color(tint, tint.a * (0.55 - 0.14 * float(i))))


func _chip(rect: Rect2, label: String, on: bool, hot: bool) -> void:
	var font := UiKit.font(500)
	var col := Color(UiKit.UI_BONE, 0.92 if on else (0.76 if hot else 0.62))
	if on:
		draw_rect(rect, Color(UiKit.UI_BONE, 0.05), true)
	UiKit.frame(self, rect, Color(UiKit.UI_BONE, 0.34 if on else 0.14), 1.0)
	draw_string(font, rect.position + Vector2(10, rect.size.y * 0.5 + 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)
	if on:
		draw_line(Vector2(rect.position.x + 8, rect.end.y - 3), Vector2(rect.end.x - 8, rect.end.y - 3), Color(UiKit.UI_BONE, 0.70), 1.0, true)


func _set_chip(rect: Rect2, text: String, on: bool, hot: bool) -> void:
	var font := UiKit.title(300)
	var col := Color(UiKit.UI_BONE, 0.86 if on else (0.62 if hot else 0.34))
	draw_string(font, rect.position + Vector2(8, 17), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col)
	if on:
		draw_line(rect.position + Vector2(6, 23), rect.position + Vector2(rect.size.x - 6, 23), Color(UiKit.UI_BONE, 0.58), 1.0, true)
		Lily.flower(self, rect.position + Vector2(rect.size.x * 0.5, 28), 2.2, Color(UiKit.UI_BONE, 0.72))


func _bar(origin: Vector2, width: float, ratio: float, tint: Color) -> void:
	draw_line(origin, origin + Vector2(width, 0), Color(UiKit.UI_BONE, 0.10), 1.0, true)
	var fill := clampf(ratio, 0.0, 1.0) * width
	if fill > 0.6:
		draw_line(origin, origin + Vector2(fill, 0), tint, 1.4, true)
		draw_colored_polygon(PackedVector2Array([
			origin + Vector2(fill - 3, -2.4),
			origin + Vector2(fill + 3, 0),
			origin + Vector2(fill - 3, 2.4),
		]), Color(tint, 0.85))


func _wrap_text(font: Font, text: String, width: float, size: int) -> PackedStringArray:
	var raw := UiKit.wrap(font, text, width, size)
	var lines: PackedStringArray = []
	for line in raw:
		if not lines.is_empty() and not line.is_empty() and "。，、；：？！）」』】…".contains(line.substr(0, 1)):
			lines[lines.size() - 1] = lines[lines.size() - 1] + line
		else:
			lines.append(line)
	return lines


func _right(canvas: CanvasItem, font: Font, pos: Vector2, text: String, size: int, color: Color) -> void:
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	canvas.draw_string(font, Vector2(pos.x - tw, pos.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _empty_text(canvas: CanvasItem, rect: Rect2, text: String) -> void:
	var font := UiKit.font(500)
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	canvas.draw_string(font, Vector2(rect.get_center().x - tw * 0.5, rect.get_center().y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(UiKit.UI_DIM, 0.68))


func _scroll_bar(rect: Rect2, offset: float, visible: float, total: float) -> void:
	if total <= visible + 0.5 or total <= 0.0:
		return
	draw_line(Vector2(rect.position.x, rect.position.y), Vector2(rect.position.x, rect.end.y), Color(UiKit.UI_BONE, 0.09), 1.0, true)
	var top := rect.position.y + rect.size.y * clampf(offset / total, 0.0, 1.0)
	var length := maxf(rect.size.y * visible / total, 18.0)
	draw_line(Vector2(rect.position.x, top), Vector2(rect.position.x, minf(top + length, rect.end.y)), Color(UiKit.UI_BONE, 0.52), 1.6, true)


func _stat_icon(kind: String, center: Vector2, tint: Color) -> void:
	var ink := Color(tint, 0.82)
	match kind:
		"attack":
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(0, -7), center + Vector2(2, 1), center + Vector2(-2, 1),
			]), ink)
			draw_line(center + Vector2(-4, 2), center + Vector2(4, 2), ink, 1.0, true)
			draw_line(center + Vector2(0, 2), center + Vector2(0, 6), ink, 1.0, true)
		"cooldown", "time":
			draw_arc(center, 6.0, 0, TAU, 24, Color(ink, 0.7), 1.0, true)
			draw_line(center, center + Vector2(0, -4), ink, 1.0, true)
			draw_line(center, center + Vector2(3, 1), ink, 1.0, true)
		"uses":
			for i in 3:
				draw_circle(center + Vector2(-5 + i * 5, 0), 1.7, Color(ink, 0.8 if i < 2 else 0.32))
		"cost":
			draw_polyline(PackedVector2Array([
				center + Vector2(0, -6), center + Vector2(5, 0), center + Vector2(0, 6),
				center + Vector2(-5, 0), center + Vector2(0, -6),
			]), Color(ink, 0.72), 1.0, true)
			draw_circle(center, 1.2, ink)
		"level":
			draw_polyline(PackedVector2Array([
				center + Vector2(-5, 4), center + Vector2(0, -5), center + Vector2(5, 4),
			]), Color(ink, 0.8), 1.1, true)
		"room":
			UiKit.frame(self, Rect2(center - Vector2(4.5, 4.5), Vector2(9, 9)), Color(ink, 0.7), 1.0)
		"place":
			draw_arc(center + Vector2(0, -1), 4.5, 0, TAU, 18, Color(ink, 0.7), 1.0, true)
			draw_line(center + Vector2(0, 4), center + Vector2(0, 6), Color(ink, 0.5), 1.0, true)
		_:
			Lily.flower(self, center, 4.2, Color(ink, 0.8))


# ---------------------------------------------------------------- 行囊

func _bag_layout() -> Dictionary:
	var area := _content_rect()
	var avail := area.size.x - GAP * 2.0
	var rail_w := maxf(avail * 0.13, 146.0)
	var list_w := maxf(avail * 0.27, 296.0)
	var detail_w := avail - rail_w - list_w
	if detail_w < 380.0:
		list_w = maxf(280.0, list_w - (380.0 - detail_w))
		detail_w = avail - rail_w - list_w
	var rail := Rect2(area.position, Vector2(rail_w, area.size.y))
	var list := Rect2(Vector2(rail.end.x + GAP, area.position.y), Vector2(list_w, area.size.y))
	var detail := Rect2(Vector2(list.end.x + GAP, area.position.y), Vector2(detail_w, area.size.y))
	return {"area": area, "rail": rail, "list": list, "detail": detail}


func _draw_bag() -> void:
	var layout := _bag_layout()
	var rail: Rect2 = layout["rail"]
	var list: Rect2 = layout["list"]
	var detail: Rect2 = layout["detail"]
	var cats := _bag_categories()
	bag_cat = clampi(bag_cat, 0, cats.size() - 1)
	var cat: Dictionary = cats[bag_cat]
	var rows: Array = cat["rows"]
	cursor = 0 if rows.is_empty() else clampi(cursor, 0, rows.size() - 1)

	_section(self, rail.position, "分类", "CATEGORY")
	var sep_top := rail.position.y
	var sep_bottom := rail.position.y + rail.size.y
	# 三栏之间只用一条竖细线分栏，避免到处套方框
	draw_line(Vector2(rail.end.x + 13.0, sep_top), Vector2(rail.end.x + 13.0, sep_bottom), Color(UiKit.UI_BONE, 0.09), 1.0, true)
	for i in cats.size():
		var at := Vector2(rail.position.x, rail.position.y + 34.0 + float(i) * RAIL_ROW)
		var rect := Rect2(at, Vector2(rail.size.x, 44.0))
		_rail_rects.append(rect)
		_draw_bag_cat(rect, cats[i], i)

	_section(self, list.position, str(cat["label"]), str(cat["en"]))
	var count_text := "%d 件" % rows.size()
	_right(self, UiKit.font(500), Vector2(list.position.x + list.size.x - 8, list.position.y + 18), count_text, 12, Color(UiKit.UI_MIST, 0.54))

	for f in FILTERS.size():
		var fr := Rect2(list.position.x + float(f) * 74.0, list.position.y + 34.0, 66.0, 26.0)
		_action_rects.append({"rect": fr, "id": "filter_%d" % f})
		_chip(fr, FILTERS[f], bag_filter == f, _action_hover == _action_rects.size() - 1)

	var rows_top := list.position.y + 72.0
	var rows_rect := Rect2(list.position.x, rows_top, list.size.x, list.size.y - 72.0)
	# 只留一条起始细线：去掉原来套在列表外面的方框，减少一层盒子
	draw_line(Vector2(rows_rect.position.x, rows_rect.position.y - 6.0), Vector2(rows_rect.end.x, rows_rect.position.y - 6.0), Color(UiKit.UI_BONE, 0.10), 1.0, true)
	_layout_bag_rows(rows, rows_rect, bool(cat["grid"]))
	var total_rows := int(ceil(float(rows.size()) / float(maxi(_bag_cols, 1))))
	_scroll_bar(Rect2(rows_rect.end.x + 4.0, rows_rect.position.y + 4.0, 2.0, rows_rect.size.y - 8.0), _scroll, _rows_view_h, float(total_rows) * _bag_row_h)

	# 只有装备类分类才需要「双武器武装」；素材/关键物品/残篇不需要，把整列让给正文
	var show_loadout := bag_cat <= 2
	_draw_bag_detail(detail, rows, show_loadout)
	if show_loadout:
		_draw_bag_loadout(detail)

	_clip_mode = "bag"
	_clip_region = rows_rect


func _layout_bag_rows(rows: Array, rect: Rect2, grid: bool) -> void:
	_bag_cache = rows
	_bag_rows_rect = rect
	_bag_grid = grid
	if grid:
		_bag_cols = clampi(int(rect.size.x / 148.0), 2, 3)
		_bag_cell_w = (rect.size.x - 12.0 * float(_bag_cols - 1)) / float(_bag_cols)
		_bag_cell_h = 92.0
		_bag_row_h = 104.0
	else:
		_bag_cols = 1
		_bag_cell_w = rect.size.x
		_bag_cell_h = 52.0
		_bag_row_h = 56.0
	_rows_count = rows.size()
	_rows_cols = _bag_cols
	_rows_row_h = _bag_row_h
	_rows_view_h = rect.size.y
	_scroll_target = clampf(_scroll_target, 0.0, _max_scroll())
	_scroll = clampf(_scroll, 0.0, _max_scroll())
	_item_rects.clear()
	for i in rows.size():
		var col := i % _bag_cols
		var line := i / _bag_cols
		var x := rect.position.x + float(col) * (_bag_cell_w + 12.0)
		var y := rect.position.y - _scroll + float(line) * _bag_row_h
		var r := Rect2(x, y, _bag_cell_w, _bag_cell_h)
		if r.position.y >= rect.position.y - 1.0 and r.end.y <= rect.end.y + 1.0:
			_item_rects[i] = r


func _draw_bag_cat(rect: Rect2, cat: Dictionary, index: int) -> void:
	var active := index == bag_cat
	_row_bg(self, rect, active, index == _rail_hover)
	var glyph := str(cat["glyph"])
	var tint := Color(UiKit.UI_BONE, 0.86 if active else 0.40)
	_icon(Vector2(rect.position.x + 24.0, rect.position.y + 22.0), glyph, 12.0, tint)
	draw_string(UiKit.font(500), Vector2(rect.position.x + 46.0, rect.position.y + 27.0), str(cat["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(UiKit.UI_BONE, 0.96 if active else 0.70))
	draw_string(UiKit.font(500), Vector2(rect.position.x + 48.0, rect.position.y + 42.0), str(cat["en"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(UiKit.UI_MIST, 0.52 if active else 0.32))
	_right(self, UiKit.font(500), Vector2(rect.end.x - 10.0, rect.position.y + 27.0), "%d" % _bag_owned_count(index), 12, Color(UiKit.UI_MIST, 0.62))


func _bag_owned_count(index: int) -> int:
	var all := _bag_all_rows(index)
	var count := 0
	for row in all:
		if bool(row.get("owned", false)):
			count += 1
	return count


func _paint_bag_rows() -> void:
	var canvas: CanvasItem = _clip
	var origin: Vector2 = _clip_region.position
	var rows: Array = _bag_cache
	if rows.is_empty():
		_empty_text(canvas, Rect2(0, 0, _bag_rows_rect.size.x, _bag_rows_rect.size.y), "没有符合条件的东西。")
		return
	for i in rows.size():
		var col := i % _bag_cols
		var line := i / _bag_cols
		var x := float(col) * (_bag_cell_w + 12.0)
		var y := _bag_rows_rect.position.y - _scroll + float(line) * _bag_row_h - origin.y
		if y + _bag_row_h < -6.0 or y > _bag_rows_rect.size.y + 6.0:
			continue
		if _bag_grid:
			_paint_bag_cell(canvas, Rect2(x, y, _bag_cell_w, _bag_cell_h), i, rows[i])
		else:
			_paint_bag_line(canvas, Rect2(0, y, _bag_rows_rect.size.x, _bag_cell_h), i, rows[i])


func _paint_bag_cell(canvas: CanvasItem, rect: Rect2, index: int, row: Dictionary) -> void:
	var active := index == cursor
	var hot := index == _item_hover
	var owned : bool = bool(row.get("owned", false))
	if active:
		canvas.draw_rect(rect, Color(UiKit.UI_BONE, 0.065), true)
		UiKit.frame(canvas, rect, Color(UiKit.UI_BONE, 0.40), 1.0)
		Lily.flower(canvas, Vector2(rect.position.x + 7, rect.position.y + 7), 2.4, Color(UiKit.UI_BONE, 0.72))
	elif hot:
		canvas.draw_rect(rect, Color(UiKit.UI_BONE, 0.032), true)
		UiKit.frame(canvas, rect, Color(UiKit.UI_BONE, 0.16), 1.0)
	else:
		canvas.draw_rect(rect, Color(UiKit.UI_BONE, 0.020), true)
		UiKit.frame(canvas, rect, Color(UiKit.UI_BONE, 0.10), 1.0)
	var center := Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 32.0)
	if active:
		_glow(canvas, center, 26.0, Color(UiKit.UI_BONE, 0.055))
	_icon_on(canvas, center, str(row.get("glyph", "")), 17.0, Color(UiKit.UI_BONE, 0.86 if owned else 0.26))
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x, rect.position.y + 64.0), str(row.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 13, Color(UiKit.UI_BONE, 0.98 if active and owned else (0.82 if owned else 0.34)))
	var tag := str(row.get("tag", ""))
	if tag == "":
		tag = str(row.get("kind_en", ""))
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x, rect.position.y + 82.0), tag, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 9, Color(UiKit.UI_MIST, 0.64 if owned else 0.30))
	if bool(row.get("equipped", false)):
		Lily.flower(canvas, Vector2(rect.end.x - 12.0, rect.position.y + 12.0), 3.0, Color(UiKit.UI_GOLD, 0.78))
	if not owned:
		draw_line(Vector2(rect.position.x + rect.size.x - 10, rect.position.y + 8), Vector2(rect.position.x + rect.size.x - 4, rect.position.y + 14), Color(UiKit.UI_DIM, 0.5), 1.0, true)


func _paint_bag_line(canvas: CanvasItem, rect: Rect2, index: int, row: Dictionary) -> void:
	var active := index == cursor
	var hot := index == _item_hover
	var owned : bool = bool(row.get("owned", false))
	_row_bg(canvas, rect, active, hot)
	_icon_on(canvas, Vector2(rect.position.x + 22.0, rect.position.y + 24.0), str(row.get("glyph", "")), 14.0, Color(UiKit.UI_BONE, 0.80 if owned else 0.24))
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 46.0, rect.position.y + 23.0), str(row.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(UiKit.UI_BONE, 0.98 if active and owned else (0.82 if owned else 0.36)))
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 47.0, rect.position.y + 39.0), str(row.get("tag", str(row.get("kind", "")))), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(UiKit.UI_MIST, 0.64 if owned else 0.30))
	var trailing := str(row.get("state", ""))
	if trailing != "":
		_right(canvas, UiKit.font(500), Vector2(rect.end.x - 12.0, rect.position.y + 23.0), trailing, 11, Color(UiKit.UI_GOLD, 0.76))
	canvas.draw_line(Vector2(rect.position.x + 46.0, rect.end.y + 1.0), Vector2(rect.end.x - 10.0, rect.end.y + 1.0), Color(UiKit.UI_BONE, 0.07), 1.0, true)


func _draw_bag_detail(detail: Rect2, rows: Array, show_loadout := true) -> void:
	var top_h := DETAIL_TOP_H if show_loadout else detail.size.y
	draw_line(Vector2(detail.position.x - 14.0, detail.position.y), Vector2(detail.position.x - 14.0, detail.end.y), Color(UiKit.UI_BONE, 0.09), 1.0, true)
	if show_loadout:
		draw_line(Vector2(detail.position.x, detail.position.y + top_h), Vector2(detail.end.x, detail.position.y + top_h), Color(UiKit.UI_BONE, 0.09), 1.0, true)
	if rows.is_empty():
		# 列表栏已经提示“没有符合条件的东西”，这里不再重复一遍
		return
	var row: Dictionary = rows[cursor]
	var body := UiKit.font(500)
	var serif := UiKit.serif(300)
	var en_font := UiKit.title(300)
	var owned : bool = bool(row.get("owned", false))

	Lily.tracked(self, en_font, detail.position + Vector2(0, 10), str(row.get("kind_en", "")), 9, Color(UiKit.UI_MIST, 0.56), 2.2)

	# 徽章：缩到 30，环距拉开，避免和右侧名字挤在一行
	var icon_c := detail.position + Vector2(46.0, 74.0)
	_icon(icon_c, str(row.get("glyph", "")), 30.0, Color(UiKit.UI_BONE, 0.88 if owned else 0.30))
	_glow(self, icon_c, 44.0, Color(UiKit.UI_BONE, 0.030))
	draw_arc(icon_c, 41.0, -PI * 0.92, PI * 0.08, 40, Color(UiKit.UI_BONE, 0.13), 1.0)
	draw_arc(icon_c, 46.0, PI * 0.10, PI * 0.60, 24, Color(UiKit.UI_BONE, 0.06), 1.0)

	var tx := detail.position.x + 104.0
	draw_string(serif, Vector2(tx, detail.position.y + 58.0), str(row.get("name", "空着")), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color(UiKit.UI_BONE, 0.98 if owned else 0.46))
	draw_string(body, Vector2(tx, detail.position.y + 80.0), str(row.get("tag", str(row.get("kind_en", "")))), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_GOLD, 0.82 if owned else 0.30))
	draw_line(Vector2(detail.position.x, detail.position.y + 102.0), Vector2(detail.end.x, detail.position.y + 102.0), Color(UiKit.UI_BONE, 0.13), 1.0, true)

	# 正文：宽 55%，最多 3 行（25px 行距），行距比原来松
	var text := str(row.get("text", ""))
	if not owned:
		text = "还没有找到它。\n等走进更深的雪里，这一页会自己补上。"
	var text_w := maxf(detail.size.x * (0.55 if show_loadout else 0.62), 200.0)
	var y := detail.position.y + 128.0
	var lines := _wrap_text(body, text, text_w, 15)
	var max_lines := 3 if show_loadout else 9
	for i in mini(lines.size(), max_lines):
		draw_string(body, Vector2(detail.position.x, y), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(UiKit.UI_BONE, 0.82 if owned else 0.46))
		y += 25.0

	# 属性列：右对齐到详情右边界，行距 30
	var stats: Array = row.get("meta", [])
	var sx := detail.position.x + detail.size.x * 0.62
	var sy := detail.position.y + 130.0
	var stat_rows := mini(stats.size(), 4)
	for i in stat_rows:
		var stat: Dictionary = stats[i]
		_stat_icon(str(stat.get("icon", "")), Vector2(sx + 6.0, sy - 4.0), Color(UiKit.UI_MIST, 0.70))
		draw_string(body, Vector2(sx + 22.0, sy), str(stat.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_MIST, 0.70))
		_right(self, serif, Vector2(detail.end.x, sy), str(stat.get("value", "")), 16, Color(UiKit.UI_BONE, 0.92))
		if i < stat_rows - 1:
			draw_line(Vector2(sx, sy + 9.0), Vector2(detail.end.x, sy + 9.0), Color(UiKit.UI_BONE, 0.07), 1.0, true)
		sy += 30.0

	# 装备按钮跟着正文走（贴着说明文字下方），并保证不会越过详情区底边
	var btn_y := minf(y + 6.0, detail.position.y + top_h - 48.0)
	var btn := Rect2(detail.position.x, btn_y, 152.0, 34.0)
	_action_rects.append({"rect": btn, "id": "equip"})
	var label := "装 备"
	var usable := true
	var equip_kind := str(row.get("equip", "none"))
	if not owned:
		label = "未 持 有"
		usable = false
	elif equip_kind == "none":
		label = "无需装备"
		usable = false
	elif bool(row.get("equipped", false)) and equip_kind == "charm":
		label = "卸 下"
	UiKit.frame(self, btn, Color(UiKit.UI_BONE, 0.28 if usable else 0.08), 1.0)
	if _action_hover >= 0 and _action_hover < _action_rects.size() and (_action_rects[_action_hover]["rect"] as Rect2) == btn:
		draw_rect(btn, Color(UiKit.UI_BONE, 0.05), true)
	var label_w := serif.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var key_w := en_font.get_string_size("E", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var gx := btn.position.x + (btn.size.x - label_w - 10.0 - key_w) * 0.5
	draw_string(serif, Vector2(gx, btn.position.y + 23.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(UiKit.UI_BONE, 0.94 if usable else 0.34))
	draw_string(en_font, Vector2(btn.end.x - 14.0 - key_w, btn.position.y + 23.0), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(UiKit.UI_MIST, 0.66 if usable else 0.26))
	draw_string(body, Vector2(btn.end.x + 16.0, btn.position.y + 22.0), "选中后按 E，或拖到下方槽位", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(UiKit.UI_DIM, 0.66))


func _draw_bag_loadout(detail: Rect2) -> void:
	var top := detail.position.y + DETAIL_TOP_H + 14.0
	var bottom := detail.end.y
	var body := UiKit.font(500)
	var en_font := UiKit.title(300)
	_section(self, Vector2(detail.position.x, top), "双武器武装", "DUAL LOADOUT")

	# 右上：双武器组卡片切换（同时预览两把已装备武器）
	var set_w := 132.0
	var set_x := detail.end.x - set_w * 2.0 - 10.0
	for si in 2:
		var sr := Rect2(set_x + float(si) * (set_w + 8.0), top + 1.0, set_w, 28.0)
		var act_id := "set_i" if si == 0 else "set_ii"
		_action_rects.append({"rect": sr, "id": act_id})
		var is_cur := Game.set_index == si
		var hot := _action_hover == _action_rects.size() - 1
		var w_id: StringName = Game.set_at(si)[0]
		var w_data := SpiritCatalog.get_spirit(w_id) if w_id != &"" else null
		var w_label := w_data.display_name if w_data != null else "空置"
		draw_rect(sr, Color(UiKit.UI_BLOOD, 0.18) if is_cur else Color(UiKit.UI_OBSIDIAN, 0.16 if hot else 0.08), true)
		UiKit.frame(self, sr, Color(UiKit.UI_BLOOD, 0.84) if is_cur else Color(UiKit.UI_BONE, 0.28 if hot else 0.13), 1.0)
		if is_cur:
			draw_rect(Rect2(sr.position.x, sr.position.y + 3.0, 2.0, sr.size.y - 6.0), Color(UiKit.UI_GOLD_WARM, 0.92), true)
		var roman := "I" if si == 0 else "II"
		draw_string(en_font, sr.position + Vector2(8.0, 18.0), roman, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(UiKit.UI_GOLD_WARM if is_cur else UiKit.UI_MIST, 0.92 if is_cur else 0.56))
		draw_string(body, sr.position + Vector2(26.0, 18.5), w_label, HORIZONTAL_ALIGNMENT_LEFT, sr.size.x - 32.0, 11, Color(UiKit.UI_BONE, 0.96 if is_cur else 0.62))

	# 自下而上排布：护符行贴底 → 槽位行 → 段落标题，保证底部不再被挤掉
	var charm_h := 34.0
	var charm_y := bottom - 6.0 - charm_h
	var charm_label_y := charm_y - 14.0
	var slot_h := 92.0
	var sy := charm_label_y - 16.0 - slot_h

	# 1 主武器（普攻 [J]） + 3 专属战斗技能槽
	var slot_gap := 8.0
	var main_w := clampf(detail.size.x * 0.26, 132.0, 152.0)
	var skill_w := (detail.size.x - main_w - slot_gap * 3.0) / 3.0

	var main_rect := Rect2(detail.position.x, sy, main_w, slot_h)
	_slot_rects.append({"rect": main_rect, "slot": 0})
	_loadout_slot(main_rect, 0)

	for s_i in Game.SKILL_SLOTS:
		var srx := main_rect.end.x + slot_gap + float(s_i) * (skill_w + slot_gap)
		var sr := Rect2(srx, sy, skill_w, slot_h)
		_slot_rects.append({"rect": sr, "slot": 1 + s_i})
		_loadout_slot(sr, 1 + s_i)

	# 护符区（带 Cost 菱形格指示）
	draw_string(body, Vector2(detail.position.x, charm_label_y), "护符", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_MIST, 0.72))
	var used := Game.equipment_cost_used()
	for pi in Game.equipment_slots:
		var pc := Vector2(detail.position.x + 44.0 + float(pi) * 14.0, charm_label_y - 4.0)
		Lily.diamond(self, pc, 4.0, 4.0, Color(UiKit.UI_GOLD_WARM, 0.88) if pi < used else Color(0, 0, 0, 0), Color(UiKit.UI_BONE, 0.45), 1.0)
	_right(self, body, Vector2(detail.end.x, charm_label_y), "COST %d / %d  ·  休息点更换" % [used, Game.equipment_slots], 10, Color(UiKit.UI_MIST, 0.56))
	var charm_count := maxi(Game.equipment_slots, 2)
	var charm_w := minf((detail.size.x - 10.0 * float(charm_count - 1)) / float(charm_count), 236.0)
	for i in charm_count:
		var cr := Rect2(detail.position.x + (charm_w + 10.0) * float(i), charm_y, charm_w, charm_h)
		_slot_rects.append({"rect": cr, "slot": -1})
		_charm_chip(cr, i)


func _loadout_slot(rect: Rect2, slot: int) -> void:
	var row := Game.current_set()
	var id: StringName = row[slot] if slot < row.size() else &""
	var data := SpiritCatalog.get_spirit(id) if id != &"" else null
	var flash := float(_flash.get(slot, 0.0))
	var is_main := slot == 0
	var is_active_skill := (slot > 0) and (Game.sub_index == slot - 1)
	var bg := Color(UiKit.UI_BLOOD, 0.11) if is_main else (Color(UiKit.UI_GOLD, 0.07) if is_active_skill else Color(UiKit.UI_OBSIDIAN, 0.14))
	draw_rect(rect, bg, true)
	var border := Color(UiKit.UI_GOLD_WARM, 0.72) if flash > 0.0 else (Color(UiKit.UI_BLOOD, 0.62) if is_main else (Color(UiKit.UI_GOLD, 0.42) if is_active_skill else Color(UiKit.UI_BONE, 0.14)))
	UiKit.frame(self, rect, border, 1.2 if (is_main or flash > 0.0) else 1.0)
	if flash > 0.0:
		_glow(self, rect.get_center(), rect.size.x * 0.55, Color(UiKit.UI_GOLD_WARM, flash * 0.18))

	var body := UiKit.font(500)
	var titles := ["武器 · 普攻", "技能 1", "技能 2", "技能 3"]
	var key_text: String = SKILL_KEYS[clampi(slot, 0, SKILL_KEYS.size() - 1)]
	draw_string(body, Vector2(rect.position.x + 10.0, rect.position.y + 18.0), titles[clampi(slot, 0, 3)], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(UiKit.UI_GOLD_WARM if is_main else UiKit.UI_MIST, 0.86 if is_main else 0.66))
	Lily.keycap(self, Vector2(rect.end.x - 28.0, rect.position.y + 4.0), key_text, body, 9, is_main or is_active_skill)

	if data != null:
		var ic := Vector2(rect.position.x + 26.0, rect.position.y + 50.0)
		_icon(ic, String(data.id), 14.0, Color(UiKit.UI_BONE, 0.94))
		draw_string(body, Vector2(rect.position.x + 48.0, rect.position.y + 48.0), data.display_name, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 54.0, 13, Color(UiKit.UI_BONE, 0.96))
		var sub_info := ("攻击 %d" % _weapon_power(data.id)) if is_main else ("%.1fs · %d次" % [data.cooldown, data.uses_max])
		draw_string(body, Vector2(rect.position.x + 48.0, rect.position.y + 68.0), sub_info, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 54.0, 10, Color(UiKit.UI_MIST, 0.72))
	else:
		Lily.diamond(self, Vector2(rect.position.x + 26.0, rect.position.y + 50.0), 5.0, 5.0, Color(0, 0, 0, 0), Color(UiKit.UI_DIM, 0.50), 1.0)
		draw_string(body, Vector2(rect.position.x + 42.0, rect.position.y + 54.0), "空置槽位", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_DIM, 0.66))


func _charm_chip(rect: Rect2, index: int) -> void:
	var id: StringName = Game.equipped_equipment[index] if index < Game.equipped_equipment.size() else &""
	var flash := float(_flash.get(10 + index, 0.0))
	draw_rect(rect, Color(UiKit.UI_BONE, 0.012), true)
	UiKit.frame(self, rect, Color(UiKit.UI_BONE, 0.26 if flash > 0.0 else 0.09), 1.0)
	if flash > 0.0:
		_glow(self, rect.get_center(), rect.size.x * 0.5, Color(UiKit.UI_BONE, flash * 0.14))
	if id != &"":
		var info := InventoryCatalog.equipment(id)
		_icon(Vector2(rect.position.x + 22.0, rect.position.y + 17.0), str(info.get("glyph", "charm")), 10.0, Color(UiKit.UI_BONE, 0.82))
		draw_string(UiKit.font(500), Vector2(rect.position.x + 38.0, rect.position.y + 22.0), str(info.get("name", String(id))), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(UiKit.UI_BONE, 0.92))
		_right(self, UiKit.font(500), Vector2(rect.end.x - 8.0, rect.position.y + 22.0), "COST %d" % int(info.get("cost", 1)), 10, Color(UiKit.UI_GOLD, 0.66))
	else:
		draw_string(UiKit.font(500), Vector2(rect.position.x + 14.0, rect.position.y + 22.0), "空 着", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(UiKit.UI_DIM, 0.68))


# ---------------------------------------------------------------- 档案

func _archive_layout() -> Dictionary:
	var area := _content_rect()
	var rail_w := clampf(area.size.x * 0.20, 176.0, 248.0)
	var rail := Rect2(area.position, Vector2(rail_w, area.size.y))
	var panel := Rect2(Vector2(rail.end.x + GAP, area.position.y), Vector2(area.size.x - rail_w - GAP, area.size.y))
	return {"area": area, "rail": rail, "panel": panel}


func _draw_archive() -> void:
	var layout := _archive_layout()
	var rail: Rect2 = layout["rail"]
	var panel: Rect2 = layout["panel"]
	archive_cat = clampi(archive_cat, 0, ARCHIVE_CATS.size() - 1)
	_section(self, rail.position, "档案", "ARCHIVE")
	for i in ARCHIVE_CATS.size():
		var rect := Rect2(rail.position.x, rail.position.y + 34.0 + float(i) * 52.0, rail.size.x, 46.0)
		_rail_rects.append(rect)
		var cat: Dictionary = ARCHIVE_CATS[i]
		var active := i == archive_cat
		_row_bg(self, rect, active, i == _rail_hover)
		draw_string(UiKit.font(500), Vector2(rect.position.x + 4.0, rect.position.y + 28.0), "−" if active else "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_MIST, 0.60 if active else 0.30))
		draw_string(UiKit.font(500), Vector2(rect.position.x + 22.0, rect.position.y + 26.0), str(cat["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(UiKit.UI_BONE, 0.94 if active else 0.66))
		draw_string(UiKit.font(500), Vector2(rect.position.x + 23.0, rect.position.y + 42.0), str(cat["en"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(UiKit.UI_MIST, 0.40 if active else 0.26))
	draw_line(Vector2(panel.position.x - 16.0, panel.position.y), Vector2(panel.position.x - 16.0, panel.end.y), Color(UiKit.UI_BONE, 0.085), 1.0, true)
	match archive_cat:
		0:
			_draw_journey(panel)
		1:
			_draw_story(panel)
		2:
			_draw_codex(panel)
		3:
			_draw_glossary(panel)


func _draw_journey(panel: Rect2) -> void:
	var serif := UiKit.serif(300)
	var body := UiKit.font(500)
	var y := panel.position.y
	Lily.tracked(self, UiKit.title(300), Vector2(panel.position.x, y + 8.0), "JOURNEY", 9, Color(UiKit.UI_MIST, 0.42), 2.4)
	draw_string(serif, Vector2(panel.position.x, y + 40.0), "第一章 · 不查小镇", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(UiKit.UI_BONE, 0.94))
	Lily.tracked(self, UiKit.title(300), Vector2(panel.position.x, y + 57.0), "FIRST NIGHT", 8, Color(UiKit.UI_MIST, 0.36), 1.6)
	var objective := _Notes.objective()
	var ow := body.get_string_size(objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(body, Vector2(panel.end.x - ow - 2.0, y + 38.0), objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(UiKit.UI_MIST, 0.62))

	var steps := _story_steps()
	var line_y := y + 88.0
	var span := panel.size.x - 96.0
	draw_line(Vector2(panel.position.x + 8.0, line_y), Vector2(panel.position.x + 8.0 + span, line_y), Color(UiKit.UI_BONE, 0.11), 1.0, true)
	for i in steps.size():
		var t := 0.0 if steps.size() <= 1 else float(i) / float(steps.size() - 1)
		var p := Vector2(panel.position.x + 8.0 + span * t, line_y)
		var have : bool = bool(steps[i].get("have", false))
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(0, -4.5), p + Vector2(4.5, 0), p + Vector2(0, 4.5), p + Vector2(-4.5, 0),
		]), Color(UiKit.UI_BONE, 0.88 if have else 0.12))
		if have:
			_glow(self, p, 12.0, Color(UiKit.UI_BONE, 0.05))
		var step_label := str(steps[i].get("label", ""))
		var step_w := body.get_string_size(step_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var step_x := clampf(p.x - step_w * 0.5, panel.position.x, panel.end.x - step_w)
		draw_string(body, Vector2(step_x, p.y + 22), step_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(UiKit.UI_MIST, 0.68 if have else 0.28))

	var card_y := y + 124.0
	var card_gap := 16.0
	var card_w := (panel.size.x - card_gap * 2.0) / 3.0
	for i in 3:
		_stat_card(Rect2(panel.position.x + (card_w + card_gap) * float(i), card_y, card_w, 104.0), i)

	var lower_y := y + 252.0
	var left_w := panel.size.x * 0.42
	_section(self, Vector2(panel.position.x, lower_y), "行囊统计", "SATCHEL")
	var bag_stats := _bag_stats()
	for i in bag_stats.size():
		var col := i % 2
		var line := i / 2
		var bx := panel.position.x + float(col) * (left_w * 0.5)
		var by := lower_y + 46.0 + float(line) * 34.0
		draw_string(body, Vector2(bx, by), str(bag_stats[i].get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_MIST, 0.60))
		draw_string(serif, Vector2(bx + 88.0, by), str(bag_stats[i].get("value", "0")), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(UiKit.UI_BONE, 0.88))
		draw_line(Vector2(bx, by + 8.0), Vector2(bx + 150.0, by + 8.0), Color(UiKit.UI_BONE, 0.055), 1.0, true)

	draw_line(Vector2(panel.position.x + left_w + 12.0, lower_y), Vector2(panel.position.x + left_w + 12.0, panel.end.y), Color(UiKit.UI_BONE, 0.07), 1.0, true)
	var rx := panel.position.x + left_w + 34.0
	var rw := panel.end.x - rx
	_section(self, Vector2(rx, lower_y), "收集概览", "CODEX")
	var collected := _collection_stats()
	for i in collected.size():
		var col := i % 2
		var line := i / 2
		var col_w := (rw - 26.0) * 0.5
		var bx := rx + float(col) * (col_w + 26.0)
		var by := lower_y + 46.0 + float(line) * 30.0
		var text_w := col_w - 34.0
		draw_string(body, Vector2(bx, by), str(collected[i].get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_MIST, 0.60))
		_right(self, body, Vector2(bx + text_w, by), "%d / %d" % [int(collected[i].get("open", 0)), int(collected[i].get("total", 0))], 10, Color(UiKit.UI_MIST, 0.50))
		var total := maxi(int(collected[i].get("total", 1)), 1)
		_bar(Vector2(bx, by + 7.0), text_w, float(int(collected[i].get("open", 0))) / float(total), Color(UiKit.UI_GOLD, 0.44))


func _stat_card(rect: Rect2, index: int) -> void:
	UiKit.frame(self, rect, Color(UiKit.UI_BONE, 0.075), 1.0)
	var serif := UiKit.serif(300)
	var body := UiKit.font(500)
	var en: String = ["LEVEL", "TIME", "CHARTED"][index]
	Lily.tracked(self, UiKit.title(300), rect.position + Vector2(14, 20), en, 8, Color(UiKit.UI_MIST, 0.40), 2.0)
	var value := ""
	var sub := ""
	var ratio := -1.0
	match index:
		0:
			value = "%02d" % Game.level
			sub = "EXP %d / %d" % [Game.xp, Game.xp_to_next()]
			ratio = float(Game.xp) / float(maxi(Game.xp_to_next(), 1))
		1:
			value = _time_text(Game.play_time)
			sub = "击败 %02d 次 · 余温 %d" % [Game.enemies_defeated, Game.warmth]
		2:
			var rooms := maxi(Chart.ROOMS.size(), 1)
			var charted := Chart.charted_count()
			value = "%d / %d" % [charted, rooms]
			sub = "已探索 %d%%" % int(round(float(charted) / float(rooms) * 100.0))
			ratio = float(charted) / float(rooms)
	draw_string(serif, rect.position + Vector2(14, 58), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(UiKit.UI_BONE, 0.94))
	draw_string(body, rect.position + Vector2(14, 79), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(UiKit.UI_MIST, 0.54))
	if ratio >= 0.0:
		_bar(rect.position + Vector2(14, 94), rect.size.x - 28.0, ratio, Color(UiKit.UI_GOLD, 0.5))


func _draw_story(panel: Rect2) -> void:
	var rows := _story_records()
	var body := UiKit.font(500)
	var serif := UiKit.serif(300)
	var list_w := panel.size.x * 0.38
	var list_rect := Rect2(panel.position, Vector2(list_w, panel.size.y))
	var detail := Rect2(panel.position.x + list_w + 30.0, panel.position.y, panel.size.x - list_w - 30.0, panel.size.y)
	_section(self, list_rect.position, "剧情记录", "STORY")
	var line_rect := Rect2(list_rect.position.x, list_rect.position.y + 36.0, list_rect.size.x, list_rect.size.y - 36.0)
	cursor = 0 if rows.is_empty() else clampi(cursor, 0, rows.size() - 1)
	_layout_archive_rows(rows, line_rect, 62.0, "story")
	_scroll_bar(Rect2(line_rect.end.x + 4.0, line_rect.position.y + 4.0, 2.0, line_rect.size.y - 8.0), _scroll, _rows_view_h, float(rows.size()) * 62.0)
	if rows.is_empty():
		_empty_text(self, line_rect, "还没有记下什么。")
	draw_line(Vector2(detail.position.x - 16.0, detail.position.y), Vector2(detail.position.x - 16.0, detail.end.y), Color(UiKit.UI_BONE, 0.085), 1.0, true)
	if rows.is_empty():
		return
	var entry: Dictionary = rows[cursor]
	Lily.tracked(self, UiKit.title(300), detail.position + Vector2(0, 10), "STORY", 9, Color(UiKit.UI_MIST, 0.42), 2.2)
	draw_string(serif, Vector2(detail.position.x, detail.position.y + 52.0), str(entry.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(UiKit.UI_BONE, 0.94))
	draw_line(Vector2(detail.position.x, detail.position.y + 72.0), Vector2(detail.end.x - 10.0, detail.position.y + 72.0), Color(UiKit.UI_BONE, 0.12), 1.0, true)
	Lily.flower(self, Vector2(detail.end.x - 14.0, detail.position.y + 72.0), 3.2, Color(UiKit.UI_BONE, 0.32))
	var y := detail.position.y + 104.0
	for line in _wrap_text(body, str(entry.get("text", "")), detail.size.x - 10.0, 16):
		draw_string(body, Vector2(detail.position.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(UiKit.UI_BONE, 0.76))
		y += 29.0
	_right(self, body, Vector2(detail.end.x - 10.0, detail.end.y - 8.0), "RECORD %02d / %02d" % [cursor + 1, rows.size()], 10, Color(UiKit.UI_MIST, 0.42))
	draw_string(body, Vector2(detail.position.x, detail.end.y - 8.0), "已记入伪书 · 只读", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(UiKit.UI_DIM, 0.48))


func _draw_codex(panel: Rect2) -> void:
	var cats := _collection_categories()
	collection_cat = clampi(collection_cat, 0, cats.size() - 1)
	var body := UiKit.font(500)
	var serif := UiKit.serif(300)
	var chip_gap := 8.0
	var chip_w := (panel.size.x - chip_gap * float(cats.size() - 1)) / float(cats.size())
	for i in cats.size():
		var rect := Rect2(panel.position.x + (chip_w + chip_gap) * float(i), panel.position.y, chip_w, 30.0)
		_action_rects.append({"rect": rect, "id": "codex_%d" % i})
		_chip(rect, str(cats[i]["label"]), i == collection_cat, _action_hover == _action_rects.size() - 1)

	var content_y := panel.position.y + 46.0
	var list_w := panel.size.x * 0.46
	var list_rect := Rect2(panel.position.x, content_y, list_w, panel.size.y - 46.0)
	var detail := Rect2(panel.position.x + list_w + 30.0, content_y, panel.size.x - list_w - 30.0, panel.size.y - 46.0)
	var cat: Dictionary = cats[collection_cat]
	var rows: Array = cat["rows"]
	cursor = 0 if rows.is_empty() else clampi(cursor, 0, rows.size() - 1)
	_section(self, list_rect.position, str(cat["label"]), str(cat["en"]))
	var line_rect := Rect2(list_rect.position.x, list_rect.position.y + 36.0, list_rect.size.x, list_rect.size.y - 36.0)
	_layout_archive_rows(rows, line_rect, 58.0, "codex")
	_scroll_bar(Rect2(line_rect.end.x + 4.0, line_rect.position.y + 4.0, 2.0, line_rect.size.y - 8.0), _scroll, _rows_view_h, float(rows.size()) * 58.0)
	draw_line(Vector2(detail.position.x - 16.0, detail.position.y), Vector2(detail.position.x - 16.0, detail.end.y), Color(UiKit.UI_BONE, 0.085), 1.0, true)
	if rows.is_empty():
		_empty_text(self, line_rect, "这一类还是空白。")
		return
	var entry: Dictionary = rows[cursor]
	var have : bool = bool(entry.get("have", false))
	var title := str(entry.get("name", "")) if have else "？？？"
	Lily.tracked(self, UiKit.title(300), detail.position + Vector2(0, 10), str(cat["en"]), 9, Color(UiKit.UI_MIST, 0.42), 2.2)
	draw_string(serif, Vector2(detail.position.x, detail.position.y + 52.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(UiKit.UI_BONE, 0.95 if have else 0.44))
	draw_line(Vector2(detail.position.x, detail.position.y + 74.0), Vector2(detail.end.x - 10.0, detail.position.y + 74.0), Color(UiKit.UI_BONE, 0.12), 1.0, true)
	Lily.flower(self, Vector2(detail.end.x - 14.0, detail.position.y + 74.0), 3.2, Color(UiKit.UI_BONE, 0.32))
	if not have:
		draw_string(serif, Vector2(detail.position.x, detail.position.y + 118.0), "这一页仍是空白。", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(UiKit.UI_DIM, 0.72))
		draw_string(body, Vector2(detail.position.x, detail.position.y + 146.0), "继续走进雪里，才能补上它。", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(UiKit.UI_DIM, 0.46))
		return
	var y := detail.position.y + 108.0
	for line in _wrap_text(body, str(entry.get("text", "")), detail.size.x - 10.0, 16):
		draw_string(body, Vector2(detail.position.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(UiKit.UI_BONE, 0.76))
		y += 29.0
	var meta: Array = entry.get("meta", [])
	for i in mini(meta.size(), 3):
		var stat: Dictionary = meta[i]
		_stat_icon(str(stat.get("icon", "")), Vector2(detail.position.x + 6.0, y + 2.0), Color(UiKit.UI_MIST, 0.60))
		draw_string(body, Vector2(detail.position.x + 20.0, y + 6.0), str(stat.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_MIST, 0.54))
		_right(self, serif, Vector2(detail.end.x - 10.0, y + 6.0), str(stat.get("value", "")), 14, Color(UiKit.UI_BONE, 0.82))
		y += 28.0
	draw_line(Vector2(detail.position.x, y + 4.0), Vector2(detail.position.x + 54.0, y + 4.0), Color(UiKit.UI_GOLD, 0.38), 1.0, true)
	Lily.flower(self, Vector2(detail.position.x + 58.0, y + 4.0), 3.0, Color(UiKit.UI_GOLD, 0.48))


func _draw_glossary(panel: Rect2) -> void:
	var rows := _glossary_rows()
	var body := UiKit.font(500)
	var serif := UiKit.serif(300)
	var list_w := panel.size.x * 0.40
	var list_rect := Rect2(panel.position, Vector2(list_w, panel.size.y))
	var detail := Rect2(panel.position.x + list_w + 30.0, panel.position.y, panel.size.x - list_w - 30.0, panel.size.y)
	_section(self, list_rect.position, "世界观术语", "GLOSSARY")
	var line_rect := Rect2(list_rect.position.x, list_rect.position.y + 36.0, list_rect.size.x, list_rect.size.y - 36.0)
	cursor = 0 if rows.is_empty() else clampi(cursor, 0, rows.size() - 1)
	_layout_archive_rows(rows, line_rect, 58.0, "glossary")
	_scroll_bar(Rect2(line_rect.end.x + 4.0, line_rect.position.y + 4.0, 2.0, line_rect.size.y - 8.0), _scroll, _rows_view_h, float(rows.size()) * 58.0)
	draw_line(Vector2(detail.position.x - 16.0, detail.position.y), Vector2(detail.position.x - 16.0, detail.end.y), Color(UiKit.UI_BONE, 0.085), 1.0, true)
	if rows.is_empty():
		return
	var entry: Dictionary = rows[cursor]
	Lily.tracked(self, UiKit.title(300), detail.position + Vector2(0, 10), str(entry.get("en", "GLOSSARY")), 9, Color(UiKit.UI_MIST, 0.42), 2.2)
	draw_string(serif, Vector2(detail.position.x, detail.position.y + 52.0), str(entry.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(UiKit.UI_BONE, 0.94))
	draw_line(Vector2(detail.position.x, detail.position.y + 74.0), Vector2(detail.end.x - 10.0, detail.position.y + 74.0), Color(UiKit.UI_BONE, 0.12), 1.0, true)
	Lily.flower(self, Vector2(detail.end.x - 14.0, detail.position.y + 74.0), 3.2, Color(UiKit.UI_BONE, 0.32))
	var y := detail.position.y + 110.0
	for line in _wrap_text(body, str(entry.get("text", "")), detail.size.x - 10.0, 16):
		draw_string(body, Vector2(detail.position.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(UiKit.UI_BONE, 0.76))
		y += 30.0
	_right(self, body, Vector2(detail.end.x - 10.0, detail.end.y - 8.0), "ENTRY %02d / %02d" % [cursor + 1, rows.size()], 10, Color(UiKit.UI_MIST, 0.42))


func _layout_archive_rows(rows: Array, rect: Rect2, row_h: float, kind: String) -> void:
	_archive_cache = rows
	_archive_list_rect = rect
	_archive_row_h = row_h
	_archive_kind = kind
	_rows_count = rows.size()
	_rows_cols = 1
	_rows_row_h = row_h
	_rows_view_h = rect.size.y
	_scroll_target = clampf(_scroll_target, 0.0, _max_scroll())
	_scroll = clampf(_scroll, 0.0, _max_scroll())
	_item_rects.clear()
	for i in rows.size():
		var y := rect.position.y - _scroll + float(i) * row_h
		if y >= rect.position.y - 1.0 and y + row_h <= rect.end.y + 1.0:
			_item_rects[i] = Rect2(rect.position.x, y, rect.size.x, row_h - 2.0)
	_clip_mode = "archive"
	_clip_region = rect


func _paint_archive_rows() -> void:
	var canvas: CanvasItem = _clip
	var origin: Vector2 = _clip_region.position
	var rows: Array = _archive_cache
	var body := UiKit.font(500)
	for i in rows.size():
		var y := _archive_list_rect.position.y - _scroll + float(i) * _archive_row_h - origin.y
		if y + _archive_row_h < -4.0 or y > _archive_list_rect.size.y + 4.0:
			continue
		var rect := Rect2(0.0, y, _archive_list_rect.size.x, _archive_row_h - 2.0)
		var entry: Dictionary = rows[i]
		var active := i == cursor
		var hot := i == _item_hover
		_row_bg(canvas, rect, active, hot)
		var have : bool = bool(entry.get("have", true))
		var glyph := str(entry.get("glyph", "shard"))
		_icon_on(canvas, Vector2(rect.position.x + 22.0, rect.position.y + _archive_row_h * 0.5 - 2.0), glyph, 12.0, Color(UiKit.UI_BONE, 0.70 if have else 0.22))
		if _archive_kind == "story":
			canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 44.0, rect.position.y + 24.0), str(entry.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(UiKit.UI_BONE, 0.92 if active else 0.70))
			canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 45.0, rect.position.y + 40.0), "RECORD %02d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(UiKit.UI_MIST, 0.42))
			canvas.draw_string(body, Vector2(rect.position.x + 45.0, rect.position.y + 56.0), str(entry.get("text", "")).replace("\n", " "), HORIZONTAL_ALIGNMENT_LEFT, _archive_list_rect.size.x - 70.0, 10, Color(UiKit.UI_MIST, 0.44))
		else:
			var shown_name: String = str(entry.get("name", "")) if have else "未记录"
			canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 44.0, rect.position.y + 24.0), shown_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(UiKit.UI_BONE, 0.90 if (active and have) else (0.68 if have else 0.32)))
			canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 45.0, rect.position.y + 40.0), str(entry.get("en", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(UiKit.UI_MIST, 0.42 if have else 0.22))
			_right(canvas, body, Vector2(rect.end.x - 12.0, rect.position.y + 24.0), "已录" if have else "未解", 10, Color(UiKit.UI_GOLD, 0.64) if have else Color(UiKit.UI_DIM, 0.52))
		canvas.draw_line(Vector2(rect.position.x + 44.0, rect.end.y + 1.0), Vector2(rect.end.x - 12.0, rect.end.y + 1.0), Color(UiKit.UI_BONE, 0.05), 1.0, true)


# ---------------------------------------------------------------- 设定

func _draw_settings() -> void:
	var area := _content_rect()
	var list_w := area.size.x * 0.56
	var list := Rect2(area.position, Vector2(list_w, area.size.y))
	var panel := Rect2(list.end.x + GAP, area.position.y, area.size.x - list_w - GAP, area.size.y)
	var rows := _setting_rows()
	cursor = clampi(cursor, 0, maxi(rows.size() - 1, 0))
	_section(self, list.position, "系统设定", "SYSTEM")
	var rows_h: float = floor((list.size.y - 44.0) / 46.0) * 46.0
	var line_rect := Rect2(list.position.x, list.position.y + 36.0, list.size.x, rows_h)
	var divider_x := panel.position.x - 16.0
	draw_line(Vector2(divider_x, area.position.y), Vector2(divider_x, area.end.y), Color(UiKit.UI_BONE, 0.085), 1.0, true)
	_settings_cache = rows
	_settings_list_rect = line_rect
	_settings_row_h = 46.0
	_rows_count = rows.size()
	_rows_cols = 1
	_rows_row_h = _settings_row_h
	_rows_view_h = line_rect.size.y
	_scroll_target = clampf(_scroll_target, 0.0, _max_scroll())
	_scroll = clampf(_scroll, 0.0, _max_scroll())
	_item_rects.clear()
	for i in rows.size():
		var y := line_rect.position.y - _scroll + float(i) * _settings_row_h
		if y >= line_rect.position.y - 1.0 and y + _settings_row_h <= line_rect.end.y + 1.0:
			_item_rects[i] = Rect2(line_rect.position.x, y, line_rect.size.x, _settings_row_h - 2.0)
	_clip_mode = "settings"
	_clip_region = line_rect
	_scroll_bar(Rect2(line_rect.end.x + 3.0, line_rect.position.y + 2.0, 2.0, line_rect.size.y - 4.0), _scroll, _rows_view_h, float(rows.size()) * _settings_row_h)

	_section(self, panel.position, "说明", "NOTES")
	var gi := 0
	if cursor >= 0 and cursor < rows.size():
		gi = int(rows[cursor].get("group", 0))
	gi = clampi(gi, 0, SETTING_GROUPS.size() - 1)
	var group: Dictionary = SETTING_GROUPS[gi]
	Lily.tracked(self, UiKit.title(300), panel.position + Vector2(0, 44), str(group["en"]), 9, Color(UiKit.UI_MIST, 0.42), 2.2)
	draw_string(UiKit.serif(300), Vector2(panel.position.x, panel.position.y + 78), str(group["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(UiKit.UI_BONE, 0.92))
	draw_line(Vector2(panel.position.x, panel.position.y + 96), Vector2(panel.end.x - 10, panel.position.y + 96), Color(UiKit.UI_BONE, 0.10), 1.0, true)
	var body := UiKit.font(500)
	var by := panel.position.y + 126
	for line in _wrap_text(body, str(group["blurb"]), panel.size.x - 16.0, 14):
		draw_string(body, Vector2(panel.position.x, by), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(UiKit.UI_BONE, 0.68))
		by += 25.0

	var sy := panel.position.y + 196
	Lily.tracked(self, UiKit.title(300), Vector2(panel.position.x, sy), "CURRENT", 8, Color(UiKit.UI_MIST, 0.38), 1.8)
	var summary := [
		["总音量", SettingsStore.volume_label(SettingsStore.master)],
		["音乐", SettingsStore.volume_label(SettingsStore.music)],
		["音效", SettingsStore.volume_label(SettingsStore.effects)],
		["全屏", "开" if SettingsStore.fullscreen else "关"],
		["屏幕摇动", "开" if SettingsStore.shake else "关"],
		["语言", SettingsStore.language],
	]
	var row_y := sy + 30
	for i in summary.size():
		draw_string(body, Vector2(panel.position.x, row_y), str(summary[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_MIST, 0.58))
		_right(self, UiKit.serif(300), Vector2(panel.end.x - 10, row_y), str(summary[i][1]), 14, Color(UiKit.UI_BONE, 0.82))
		draw_line(Vector2(panel.position.x, row_y + 8), Vector2(panel.end.x - 10, row_y + 8), Color(UiKit.UI_BONE, 0.05), 1.0, true)
		row_y += 30
	draw_string(body, Vector2(panel.position.x, panel.end.y - 12), "设置会自动保存。E 展开分组，A / D 调整。", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(UiKit.UI_DIM, 0.52))


func _paint_settings_rows() -> void:
	var canvas: CanvasItem = _clip
	var origin: Vector2 = _clip_region.position
	var rows: Array = _settings_cache
	for i in rows.size():
		var y := _settings_list_rect.position.y - _scroll + float(i) * _settings_row_h - origin.y
		if y + _settings_row_h < -4.0 or y > _settings_list_rect.size.y + 4.0:
			continue
		var rect := Rect2(0.0, y, _settings_list_rect.size.x, _settings_row_h - 2.0)
		var entry: Dictionary = rows[i]
		var active := i == cursor
		var hot := i == _item_hover
		_row_bg(canvas, rect, active, hot)
		match str(entry.get("kind", "")):
			"group":
				_setting_group_row(canvas, rect, entry)
			"volume":
				_setting_volume_row(canvas, rect, entry)
			"toggle":
				_setting_toggle_row(canvas, rect, entry)
			"action":
				_setting_action_row(canvas, rect, entry)
			"key":
				_setting_key_row(canvas, rect, entry)
			_:
				_setting_static_row(canvas, rect, entry)


func _setting_group_row(canvas: CanvasItem, rect: Rect2, entry: Dictionary) -> void:
	var open : bool = bool(entry.get("open", false))
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 16.0, rect.position.y + 27.0), "−" if open else "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(UiKit.UI_MIST, 0.58))
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 38.0, rect.position.y + 27.0), str(entry.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(UiKit.UI_BONE, 0.92))
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 39.0, rect.position.y + 41.0), str(entry.get("en", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(UiKit.UI_MIST, 0.38))
	_right(canvas, UiKit.font(500), Vector2(rect.end.x - 12.0, rect.position.y + 27.0), "收起" if open else "展开", 10, Color(UiKit.UI_DIM, 0.46))


func _setting_volume_row(canvas: CanvasItem, rect: Rect2, entry: Dictionary) -> void:
	var value := float(entry.get("value", 0.0))
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 38.0, rect.position.y + 24.0), str(entry.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(UiKit.UI_BONE, 0.86))
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 39.0, rect.position.y + 38.0), str(entry.get("en", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(UiKit.UI_MIST, 0.38))
	var bx := rect.end.x - 236.0
	var by := rect.position.y + 26.0
	canvas.draw_line(Vector2(bx, by), Vector2(bx + 158.0, by), Color(UiKit.UI_BONE, 0.12), 1.0, true)
	canvas.draw_line(Vector2(bx, by), Vector2(bx + 158.0 * value, by), Color(UiKit.UI_BONE, 0.72), 1.5, true)
	var knob := Vector2(bx + 158.0 * value, by)
	canvas.draw_colored_polygon(PackedVector2Array([
		knob + Vector2(0, -5), knob + Vector2(5, 0), knob + Vector2(0, 5), knob + Vector2(-5, 0),
	]), Color(UiKit.UI_BONE, 0.90))
	_right(canvas, UiKit.serif(300), Vector2(rect.end.x - 12.0, rect.position.y + 29.0), "%d" % int(round(value * 100.0)), 15, Color(UiKit.UI_BONE, 0.82))


func _setting_toggle_row(canvas: CanvasItem, rect: Rect2, entry: Dictionary) -> void:
	var on : bool = bool(entry.get("value", false))
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 38.0, rect.position.y + 24.0), str(entry.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(UiKit.UI_BONE, 0.86))
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 39.0, rect.position.y + 38.0), str(entry.get("en", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(UiKit.UI_MIST, 0.38))
	var tx := rect.end.x - 54.0
	canvas.draw_string(UiKit.font(500), Vector2(tx, rect.position.y + 28.0), "开" if on else "关", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(UiKit.UI_BONE, 0.84 if on else 0.42))
	canvas.draw_line(Vector2(tx - 32.0, rect.position.y + 22.0), Vector2(tx - 14.0, rect.position.y + 22.0), Color(UiKit.UI_BONE, 0.58 if on else 0.16), 1.0, true)
	canvas.draw_circle(Vector2(tx - 23.0, rect.position.y + 22.0), 3.0, Color(UiKit.UI_BONE, 0.80 if on else 0.26))


func _setting_action_row(canvas: CanvasItem, rect: Rect2, entry: Dictionary) -> void:
	var warn := _title_confirm_left > 0.0
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 38.0, rect.position.y + 24.0), str(entry.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(UiKit.UI_BONE, 0.86))
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 39.0, rect.position.y + 38.0), str(entry.get("en", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(UiKit.UI_MIST, 0.38))
	_right(canvas, UiKit.font(500), Vector2(rect.end.x - 12.0, rect.position.y + 28.0), "再次确认" if warn else "›", 12, Color(UiKit.UI_GOLD, 0.84 if warn else 0.56))


func _setting_key_row(canvas: CanvasItem, rect: Rect2, entry: Dictionary) -> void:
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 38.0, rect.position.y + 27.0), str(entry.get("key", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(UiKit.UI_MIST, 0.62))
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 152.0, rect.position.y + 27.0), str(entry.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(UiKit.UI_BONE, 0.76))
	canvas.draw_line(Vector2(rect.position.x + 38.0, rect.end.y + 1.0), Vector2(rect.end.x - 14.0, rect.end.y + 1.0), Color(UiKit.UI_BONE, 0.04), 1.0, true)


func _setting_static_row(canvas: CanvasItem, rect: Rect2, entry: Dictionary) -> void:
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 38.0, rect.position.y + 24.0), str(entry.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(UiKit.UI_BONE, 0.86))
	canvas.draw_string(UiKit.font(500), Vector2(rect.position.x + 39.0, rect.position.y + 38.0), str(entry.get("en", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(UiKit.UI_MIST, 0.38))
	_right(canvas, UiKit.font(500), Vector2(rect.end.x - 12.0, rect.position.y + 28.0), str(entry.get("value", "当前")), 12, Color(UiKit.UI_GOLD, 0.56))


# ---------------------------------------------------------------- 地图

func _draw_map_page() -> void:
	if _map == null:
		return
	_map.visible = true
	_fit()


# ---------------------------------------------------------------- 底栏 / 动效

func _footer(show_brand := true) -> void:
	var font := UiKit.font(500)
	var y := _ls().y - 28.0
	if _message_left > 0.0 and _message != "":
		draw_string(UiKit.font(500), Vector2(BODY_SIDE, y), _message, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(UiKit.UI_GOLD, 0.84))
	elif show_brand:
		Lily.flower(self, Vector2(BODY_SIDE + 3.0, y - 5.0), 3.2, Color(UiKit.UI_BONE, 0.52))
		draw_string(font, Vector2(BODY_SIDE + 16.0, y), "不 查 小 镇  ·  伪 书", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(UiKit.UI_DIM, 0.72))
	_prompts(y)


func _prompts(y: float) -> void:
	var font := UiKit.font(500)
	if page == PAGE_MAP:
		var x_map := _ls().x - BODY_SIDE
		var map_hints := [["Esc", "关闭"], ["Q / Tab", "页签"], ["滚轮", "缩放"], ["拖动", "平移"]]
		for mi in range(map_hints.size() - 1, -1, -1):
			var item: Array = map_hints[mi]
			var lw := font.get_string_size(str(item[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			var kw := font.get_string_size(str(item[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			x_map -= lw
			draw_string(font, Vector2(x_map, y), str(item[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_MIST, 0.62))
			x_map -= 8.0 + kw
			draw_string(font, Vector2(x_map, y), str(item[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(UiKit.UI_BONE, 0.82))
			draw_line(Vector2(x_map, y + 4.0), Vector2(x_map + kw, y + 4.0), Color(UiKit.UI_BONE, 0.20), 1.0, true)
			x_map -= 22.0
		return
	var hints: Array = [["Esc", "返回"], ["Q / Tab", "页签"]]
	match page:
		PAGE_BAG:
			hints.append(["W / S", "选择"])
			hints.append(["A / D", "分类"])
			hints.append(["E", "装备"])
			hints.append(["X", "战技组"])
			hints.append(["F", "筛选"])
		PAGE_ARCHIVE:
			hints.append(["W / S", "条目"])
			hints.append(["A / D", "分类"])
			if archive_cat == 2:
				hints.append(["F", "图鉴分类"])
		PAGE_SETTINGS:
			hints.append(["W / S", "选择"])
			hints.append(["A / D", "调整"])
			hints.append(["E", "变更"])
		PAGE_MAP:
			hints.append(["滚轮", "缩放"])
			hints.append(["拖动", "平移"])
	var x := _ls().x - BODY_SIDE
	for i in range(hints.size() - 1, -1, -1):
		var key := str(hints[i][0])
		var label := str(hints[i][1])
		var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var kw := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		x -= lw
		draw_string(font, Vector2(x, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_MIST, 0.72))
		x -= 8.0
		x -= kw
		draw_string(font, Vector2(x, y), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(UiKit.UI_BONE, 0.88))
		draw_line(Vector2(x, y + 4.0), Vector2(x + kw, y + 4.0), Color(UiKit.UI_BONE, 0.26), 1.0, true)
		x -= 22.0


func _draw_drag() -> void:
	if not _dragging or _press_row.is_empty():
		return
	var row: Dictionary = _press_row
	var name := str(row.get("name", ""))
	draw_circle(_mouse + Vector2(0, 14), 18.0, Color(0.02, 0.024, 0.028, 0.72))
	_icon(_mouse + Vector2(0, 14), str(row.get("glyph", "")), 13.0, Color(UiKit.UI_BONE, 0.86))
	draw_string(UiKit.font(500), _mouse + Vector2(26, 20), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_BONE, 0.86))


func _sync_layers() -> void:
	var clip_on := _clip_mode != ""
	if _clip != null:
		_clip.visible = clip_on
		if clip_on:
			_clip.position = _clip_region.position * UiKit.FROM_720
			_clip.size = _clip_region.size * UiKit.FROM_720
			_clip.queue_redraw()
	_fade_alpha = 0.0 if _anim >= 1.0 else 1.0 - _ease(_anim)
	if _veil != null:
		_veil.visible = _fade_alpha > 0.001
		if _veil.visible:
			_veil.queue_redraw()


func _paint_clip() -> void:
	match _clip_mode:
		"bag":
			_paint_bag_rows()
		"archive":
			_paint_archive_rows()
		"settings":
			_paint_settings_rows()


func _paint_veil(canvas: Control) -> void:
	if _fade_alpha <= 0.001:
		return
	var L := _ls()
	canvas.draw_rect(Rect2(0, 104, L.x, L.y - 104), Color(0.010, 0.013, 0.016, _fade_alpha * 0.34))


func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


# ---------------------------------------------------------------- 输入

func _handle_key(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action("ui_cancel") or event.is_action("pause"):
		return
	var key := KEY_NONE
	if event is InputEventKey:
		key = (event as InputEventKey).physical_keycode
	elif event is InputEventJoypadButton:
		var button := (event as InputEventJoypadButton).button_index
		if button == JOY_BUTTON_LEFT_SHOULDER:
			key = KEY_Q
		elif button == JOY_BUTTON_RIGHT_SHOULDER:
			key = KEY_TAB
		elif button == JOY_BUTTON_A:
			key = KEY_ENTER
		elif button == JOY_BUTTON_START:
			return
	var handled := true
	if key == KEY_TAB or event.is_action("ui_focus_next"):
		_tab(1)
	elif key == KEY_Q:
		_tab(-1)
	elif key == KEY_BRACKETLEFT:
		_tab(-1)
	elif key == KEY_BRACKETRIGHT:
		_tab(1)
	elif key == KEY_E or key == KEY_ENTER or event.is_action("ui_accept"):
		_confirm()
	elif key == KEY_W or event.is_action("ui_up"):
		_step(-1)
	elif key == KEY_S or event.is_action("ui_down"):
		_step(1)
	elif key == KEY_A or event.is_action("ui_left"):
		_move_horizontal(-1)
	elif key == KEY_D or event.is_action("ui_right"):
		_move_horizontal(1)
	elif key == KEY_X:
		_switch_set()
	elif key == KEY_F:
		_secondary()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if page == PAGE_MAP and _map != null and _forward_map_input(event):
		accept_event()
		return
	if event is InputEventMouseMotion:
		_on_motion(UiKit.to_720((event as InputEventMouseMotion).position))
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var at := UiKit.to_720(mb.position)
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_wheel_at(at, -1)
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_wheel_at(at, 1)
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press_at(at)
			else:
				_release_at(at)
			accept_event()
			return
	if event is InputEventKey or event is InputEventJoypadButton:
		_handle_key(event)


func _forward_map_input(event: InputEvent) -> bool:
	if _map == null or not _map.visible:
		return false
	if not event is InputEventMouse:
		return false
	var mouse := event as InputEventMouse
	var local := mouse.position - _map.position
	var over := Rect2(Vector2.ZERO, _map.size).grow(8.0).has_point(local)
	var dragging := bool(_map.get("_drag"))
	if not over and not dragging:
		return false
	var copy := event.duplicate()
	if copy is InputEventMouse:
		(copy as InputEventMouse).position = local
	_map._gui_input(copy)
	return true


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree():
		return
	if event is InputEventMouse:
		return
	_handle_key(event)


func _on_motion(pos: Vector2) -> void:
	_mouse = pos
	if _drag_pending and _press_row.size() > 0 and pos.distance_to(_press_pos) > 8.0:
		_dragging = true
		queue_redraw()
	_hover_at(pos)


func _press_at(pos: Vector2) -> void:
	_mouse = pos
	_press_pos = pos
	_drag_pending = false
	_dragging = false
	_press_row = {}
	_press_item = -1
	_press_same = false
	if _clip_region.has_point(pos):
		for idx in _item_rects.keys():
			if (_item_rects[idx] as Rect2).has_point(pos):
				_press_item = int(idx)
				_press_same = cursor == int(idx)
				if page == PAGE_BAG:
					var rows := _bag_rows(bag_cat)
					if int(idx) < rows.size():
						_press_row = rows[int(idx)]
						_drag_pending = true
				break
	_click_at(pos)


func _release_at(pos: Vector2) -> void:
	if _dragging:
		for item in _slot_rects:
			var rect: Rect2 = item["rect"]
			if rect.has_point(pos):
				_equip_row(_press_row, int(item["slot"]))
				break
	elif _press_item >= 0 and _press_same:
		_confirm()
	_dragging = false
	_drag_pending = false
	_press_row = {}
	_press_item = -1
	_press_same = false
	queue_redraw()


func _wheel_at(pos: Vector2, direction: int) -> void:
	if _clip_mode == "":
		return
	if not _clip_region.has_point(pos):
		return
	_scroll_target = clampf(_scroll_target + float(direction) * _rows_row_h * 0.75, 0.0, _max_scroll())
	queue_redraw()


func _hover_at(pos: Vector2) -> void:
	var tab := -1
	for i in _tab_rects.size():
		if _tab_rects[i].has_point(pos):
			tab = i
	var rail := -1
	for i in _rail_rects.size():
		if _rail_rects[i].has_point(pos):
			rail = i
	var item := -1
	if _clip_region.has_point(pos):
		for idx in _item_rects.keys():
			if (_item_rects[idx] as Rect2).has_point(pos):
				item = int(idx)
	var action := -1
	for i in _action_rects.size():
		if (_action_rects[i]["rect"] as Rect2).has_point(pos):
			action = i
	if tab != _tab_hover or rail != _rail_hover or item != _item_hover or action != _action_hover:
		_tab_hover = tab
		_rail_hover = rail
		_item_hover = item
		_action_hover = action
		queue_redraw()


func _click_at(pos: Vector2) -> void:
	for i in _tab_rects.size():
		if _tab_rects[i].has_point(pos):
			_goto(i)
			return
	for i in _rail_rects.size():
		if _rail_rects[i].has_point(pos):
			_select_rail(i)
			return
	for i in _action_rects.size():
		if (_action_rects[i]["rect"] as Rect2).has_point(pos):
			_do_action(str(_action_rects[i]["id"]))
			return
	if _clip_region.has_point(pos):
		for idx in _item_rects.keys():
			if (_item_rects[idx] as Rect2).has_point(pos):
				_select_item(int(idx))
				return


func _select_item(index: int) -> void:
	cursor = index
	_scroll_to_cursor()
	queue_redraw()


func _select_rail(index: int) -> void:
	if page == PAGE_BAG:
		if index == bag_cat:
			return
		bag_cat = index
	elif page == PAGE_ARCHIVE:
		if index == archive_cat:
			return
		archive_cat = index
	else:
		return
	cursor = 0
	_scroll = 0.0
	_scroll_target = 0.0
	queue_redraw()


func _do_action(id: String) -> void:
	if id.begins_with("filter_"):
		bag_filter = clampi(int(id.substr(7)), 0, FILTERS.size() - 1)
		cursor = 0
		_scroll = 0.0
		_scroll_target = 0.0
		queue_redraw()
	elif id == "set_i" or id == "set_ii":
		var want := 0 if id == "set_i" else 1
		if Game.set_index != want:
			_switch_set()
	elif id == "equip":
		_equip_selected()
	elif id.begins_with("codex_"):
		collection_cat = clampi(int(id.substr(6)), 0, _collection_categories().size() - 1)
		cursor = 0
		_scroll = 0.0
		_scroll_target = 0.0
		queue_redraw()


func _tab(delta: int) -> void:
	_goto(posmod(page + delta, TABS.size()))


func _goto(next: int) -> void:
	if next < 0 or next >= TABS.size():
		return
	if next != page:
		_anim_from = page
		_anim = 0.0
	page = next
	cursor = 0
	_scroll = 0.0
	_scroll_target = 0.0
	_title_confirm_left = 0.0
	if _map:
		_map.visible = page == PAGE_MAP
		if page == PAGE_MAP:
			_fit()
			_map.call_deferred("frame_on_player")
	queue_redraw()


func _move_horizontal(delta: int) -> void:
	match page:
		PAGE_BAG:
			bag_cat = posmod(bag_cat + delta, BAG_CATS.size())
			cursor = 0
			_scroll = 0.0
			_scroll_target = 0.0
			queue_redraw()
		PAGE_ARCHIVE:
			archive_cat = posmod(archive_cat + delta, ARCHIVE_CATS.size())
			cursor = 0
			_scroll = 0.0
			_scroll_target = 0.0
			queue_redraw()
		PAGE_SETTINGS:
			_setting_tweak(delta)
		_:
			pass


func _step(delta: int) -> void:
	var count := _row_count()
	if count <= 0:
		return
	cursor = posmod(cursor + delta, count)
	_title_confirm_left = 0.0
	_scroll_to_cursor()
	queue_redraw()


func _row_count() -> int:
	match page:
		PAGE_BAG:
			return _bag_rows(bag_cat).size()
		PAGE_ARCHIVE:
			match archive_cat:
				1:
					return _story_records().size()
				2:
					return (_collection_categories()[collection_cat]["rows"] as Array).size()
				3:
					return _glossary_rows().size()
				_:
					return 0
		PAGE_SETTINGS:
			return _setting_rows().size()
		_:
			return 0


func _confirm() -> void:
	match page:
		PAGE_BAG:
			_equip_selected()
		PAGE_SETTINGS:
			_setting_tweak(0)
		PAGE_ARCHIVE:
			if archive_cat == 2:
				var rows: Array = _collection_categories()[collection_cat]["rows"]
				if not rows.is_empty() and not bool((rows[cursor] as Dictionary).get("have", false)):
					_show_message("这一页还是空白。", 1.4)
		_:
			pass
	queue_redraw()


func _switch_set() -> void:
	if page != PAGE_BAG:
		return
	if not Game.switch_set():
		_show_message("另一组还没有装备武器。", 1.6)
		return
	for i in Game.SET_SIZE:
		_flash[i] = 0.7
	_show_message("已切换到武器组 %s" % ("I" if Game.set_index == 0 else "II"), 1.4)


func _secondary() -> void:
	if page == PAGE_BAG:
		bag_filter = (bag_filter + 1) % FILTERS.size()
		cursor = 0
		_scroll = 0.0
		_scroll_target = 0.0
		_show_message("筛选：%s" % FILTERS[bag_filter], 1.0)
		queue_redraw()
	elif page == PAGE_ARCHIVE and archive_cat == 2:
		collection_cat = (collection_cat + 1) % _collection_categories().size()
		cursor = 0
		_scroll = 0.0
		_scroll_target = 0.0
		queue_redraw()


func _equip_selected() -> void:
	var rows := _bag_rows(bag_cat)
	if cursor < 0 or cursor >= rows.size():
		return
	_equip_row(rows[cursor])


func _equip_row(entry: Dictionary, slot := -1) -> void:
	if entry.is_empty():
		return
	if not bool(entry.get("owned", false)):
		_show_message("还没有找到它。", 1.4)
		return
	var kind := str(entry.get("equip", "none"))
	var id: StringName = entry.get("id", &"")
	if slot >= 0:
		if kind == "charm":
			_show_message("护符放在下面的护符槽。", 1.3)
			return
		if kind == "weapon" and slot != 0:
			_show_message("武器只能放在主手。", 1.3)
			return
		if kind == "sub" and slot == 0:
			_show_message("战斗技能要放进三个技能槽。", 1.3)
			return
	match kind:
		"weapon":
			var err := Game.equip_spirit(0, id)
			if err != "":
				_show_message(err, 1.6)
			else:
				_flash[0] = 0.8
				_show_message("已换上 %s" % str(entry.get("name", "")), 1.5)
		"sub":
			var target := slot
			if target < 1 or target >= Game.SET_SIZE:
				# 按顺序找第一个空技能槽；全都满了就替换当前激活的技能槽。
				var row := Game.current_set()
				target = -1
				for i in range(1, Game.SET_SIZE):
					if row[i] == &"" or row[i] == id:
						target = i
						break
				if target < 0:
					target = 1 + clampi(Game.sub_index, 0, Game.SKILL_SLOTS - 1)
			var err2 := Game.equip_spirit(target, id)
			if err2 != "":
				_show_message(err2, 1.6)
			else:
				_flash[target] = 0.8
				_show_message("已换上 %s" % str(entry.get("name", "")), 1.5)
		"charm":
			var err3 := Game.toggle_equipment(id)
			if err3 != "":
				_show_message(err3, 1.8)
			else:
				var on: bool = id in Game.equipped_equipment
				for i in Game.equipment_slots:
					_flash[10 + i] = 0.8
				_show_message("%s 已%s" % [str(entry.get("name", "")), "装备" if on else "卸下"], 1.5)
		_:
			_show_message("这件东西不用装备。", 1.3)
	queue_redraw()


func _show_message(text: String, time := 1.6) -> void:
	_message = text
	_message_left = time


# ---------------------------------------------------------------- 设定数据

func _setting_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for gi in SETTING_GROUPS.size():
		var group: Dictionary = SETTING_GROUPS[gi]
		var open : bool = bool(_setting_open.get(gi, false))
		rows.append({
			"kind": "group",
			"id": str(group["id"]),
			"group": gi,
			"label": str(group["label"]),
			"en": str(group["en"]),
			"open": open,
		})
		if not open:
			continue
		match str(group["id"]):
			"game":
				rows.append({"kind": "toggle", "id": "shake", "group": gi, "label": "屏幕摇动", "en": "SCREEN SHAKE", "value": SettingsStore.shake})
				rows.append({"kind": "action", "id": "title", "group": gi, "label": "回到标题", "en": "RETURN TO TITLE"})
			"av":
				rows.append({"kind": "volume", "id": "master", "group": gi, "label": "总音量", "en": "MASTER VOLUME", "value": SettingsStore.master})
				rows.append({"kind": "volume", "id": "music", "group": gi, "label": "音乐", "en": "MUSIC", "value": SettingsStore.music})
				rows.append({"kind": "volume", "id": "effects", "group": gi, "label": "音效", "en": "EFFECTS", "value": SettingsStore.effects})
				rows.append({"kind": "toggle", "id": "fullscreen", "group": gi, "label": "全屏", "en": "FULLSCREEN", "value": SettingsStore.fullscreen})
			"keys":
				for key in _key_rows():
					rows.append({"kind": "key", "group": gi, "label": str(key["label"]), "key": str(key["key"])})
			"lang":
				rows.append({"kind": "static", "id": "language", "group": gi, "label": "简体中文", "en": "SIMPLIFIED CHINESE", "value": "当前"})
	return rows


func _setting_row_index(id: String) -> int:
	var rows := _setting_rows()
	for i in rows.size():
		if str(rows[i].get("id", "")) == id:
			return i
	return -1


func _open_setting_group(id: String) -> void:
	for i in SETTING_GROUPS.size():
		if str(SETTING_GROUPS[i]["id"]) == id:
			_setting_open[i] = true
			return


func _setting_tweak(direction: int) -> void:
	var rows := _setting_rows()
	if rows.is_empty():
		return
	cursor = clampi(cursor, 0, rows.size() - 1)
	var entry: Dictionary = rows[cursor]
	var kind := str(entry.get("kind", ""))
	if kind == "group":
		var gi := int(entry.get("group", 0))
		_setting_open[gi] = not bool(_setting_open.get(gi, false))
		var gid := str(entry.get("id", ""))
		var index := _setting_row_index(gid)
		if index >= 0:
			cursor = index
		queue_redraw()
		return
	var id := str(entry.get("id", ""))
	match kind:
		"volume":
			if direction == 0:
				direction = 1
			if id == "master":
				SettingsStore.master = SettingsStore.step_volume(SettingsStore.master, direction)
			elif id == "music":
				SettingsStore.music = SettingsStore.step_volume(SettingsStore.music, direction)
			else:
				SettingsStore.effects = SettingsStore.step_volume(SettingsStore.effects, direction)
			SettingsStore.save_settings()
			SettingsStore.apply(false)
			Audio.apply_volumes()
			_show_message("音量已调整。", 0.9)
		"toggle":
			if id == "fullscreen":
				SettingsStore.fullscreen = not SettingsStore.fullscreen
				SettingsStore.save_settings()
				SettingsStore.apply(true)
				_show_message("全屏：%s" % ("开" if SettingsStore.fullscreen else "关"), 1.2)
			else:
				SettingsStore.shake = not SettingsStore.shake
				SettingsStore.save_settings()
				_show_message("屏幕摇动：%s" % ("开" if SettingsStore.shake else "关"), 1.2)
		"action":
			if id == "title":
				if _title_confirm_left > 0.0:
					title_requested.emit()
				else:
					_title_confirm_left = 3.0
					_show_message("再按一次 E 回到标题。", 3.0)
		_:
			_show_message("这一项只读。", 1.0)
	queue_redraw()


# ---------------------------------------------------------------- 行囊数据

func _bag_categories() -> Array[Dictionary]:
	var cats: Array[Dictionary] = []
	for i in BAG_CATS.size():
		var def: Dictionary = BAG_CATS[i]
		cats.append({
			"id": str(def["id"]),
			"label": str(def["label"]),
			"en": str(def["en"]),
			"glyph": str(def["glyph"]),
			"grid": i <= 2,
			"rows": _bag_rows(i),
		})
	return cats


func _bag_rows(index: int) -> Array[Dictionary]:
	var all := _bag_all_rows(index)
	var out: Array[Dictionary] = []
	for entry in all:
		var owned : bool = bool(entry.get("owned", false))
		var equipped : bool = bool(entry.get("equipped", false))
		if index == 5:
			if bag_filter == 1:
				continue
			if bag_filter == 2 and owned:
				continue
		else:
			if bag_filter == 0 and not owned:
				continue
			if bag_filter == 1 and not equipped:
				continue
			if bag_filter == 2 and owned:
				continue
		out.append(entry)
	return out


func _bag_all_rows(index: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	match index:
		0:
			for id in ALL_SPIRITS:
				var data := SpiritCatalog.get_spirit(id)
				if data == null or data.role != &"main":
					continue
				var owned: bool = id in Game.weapons
				var equipped: bool = Game.current_set()[0] == id
				rows.append({
					"id": id,
					"name": data.display_name,
					"kind": "武器",
					"kind_en": "WEAPON",
					"glyph": String(id),
					"text": data.blurb,
					"tag": "已装备" if equipped else "备用武器",
					"state": "装备中" if equipped else "",
					"owned": owned,
					"equipped": equipped,
					"equip": "weapon",
					"meta": [
						{"icon": "attack", "label": "攻击", "value": "%d" % _weapon_power(id)},
						{"icon": "uses", "label": "使用次数", "value": "无限制"},
					],
				})
		1:
			for id in ALL_SPIRITS:
				var data := SpiritCatalog.get_spirit(id)
				if data == null or data.role != &"sub":
					continue
				var owned: bool = id in Game.owned_spirits
				var equipped: bool = id in Game.current_set()
				var uses: int = Game.spirit_uses_left(id)
				rows.append({
					"id": id,
					"name": data.display_name,
					"kind": "战技",
					"kind_en": "SPIRIT",
					"glyph": String(id),
					"text": data.blurb,
					"tag": "已装备" if equipped else "副战技",
					"state": "装备中" if equipped else "",
					"owned": owned,
					"equipped": equipped,
					"equip": "sub",
					"meta": [
						{"icon": "cooldown", "label": "冷却", "value": "%.2fs" % data.cooldown},
						{"icon": "uses", "label": "使用次数", "value": "%d / %d" % [maxi(uses, 0), data.uses_max]},
					],
				})
		2:
			for id in InventoryCatalog.equipment_ids():
				var info := InventoryCatalog.equipment(id)
				if info.is_empty():
					continue
				var owned: bool = id in Game.owned_equipment
				var equipped: bool = id in Game.equipped_equipment
				rows.append({
					"id": id,
					"name": str(info.get("name", String(id))),
					"kind": "护符",
					"kind_en": "CHARM",
					"glyph": str(info.get("glyph", "charm")),
					"text": str(info.get("text", "")),
					"tag": "COST %d" % int(info.get("cost", 1)),
					"state": "装备中" if equipped else "",
					"owned": owned,
					"equipped": equipped,
					"equip": "charm",
					"meta": [
						{"icon": "cost", "label": "占用格", "value": "COST %d" % int(info.get("cost", 1))},
						{"icon": "slot", "label": "更换地点", "value": "休息点"},
					],
				})
		3:
			for id in InventoryCatalog.all_items():
				var info := InventoryCatalog.item(id)
				if info.is_empty() or str(info.get("kind", "")) != "素材":
					continue
				rows.append(_bag_item_row(id, info, "素材", "MATERIAL"))
		4:
			for id in InventoryCatalog.all_items():
				var info := InventoryCatalog.item(id)
				if info.is_empty():
					continue
				var kind := str(info.get("kind", ""))
				if kind != "信物" and kind != "工具":
					continue
				if id in Game.weapons:
					continue
				rows.append(_bag_item_row(id, info, kind, "TOOL" if kind == "工具" else "KEY ITEM"))
		5:
			var lore := _Notes.lore()
			for i in lore.size():
				var entry: Dictionary = lore[i]
				var have : bool = bool(entry.get("have", false))
				rows.append({
					"id": str(entry.get("id", "")),
					"name": str(entry.get("name", "")) if have else "未记录",
					"kind": "残篇",
					"kind_en": "LORE",
					"glyph": "shard",
					"text": str(entry.get("text", "")) if have else "这一页还是空白。",
					"tag": "残篇 %02d" % (i + 1),
					"state": "已记" if have else "",
					"owned": have,
					"equipped": false,
					"equip": "none",
					"meta": [
						{"icon": "slot", "label": "收录", "value": "%d / %d" % [_lore_found(), lore.size()]},
					],
				})
	return rows


func _bag_item_row(id: StringName, info: Dictionary, kind: String, kind_en: String) -> Dictionary:
	var owned: bool = id in Game.held_items()
	return {
		"id": id,
		"name": str(info.get("name", String(id))),
		"kind": kind,
		"kind_en": kind_en,
		"glyph": str(info.get("glyph", String(id))),
		"text": str(info.get("text", "")),
		"tag": kind,
		"state": "持有" if owned else "",
		"owned": owned,
		"equipped": false,
		"equip": "none",
		"meta": [
			{"icon": "uses", "label": "数量", "value": "1"},
			{"icon": "slot", "label": "处理", "value": "不能丢弃"},
		],
	}


func _weapon_power(id: StringName) -> int:
	var ratio := 0.55 if id == &"shovel" else 0.4
	return maxi(int(Game.attack * ratio), 1)


# ---------------------------------------------------------------- 档案数据

func _story_records() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in _Notes.records():
		out.append({
			"name": str(entry.get("name", "")),
			"text": str(entry.get("text", "")),
			"have": true,
			"glyph": "book",
		})
	return out


func _archive_categories() -> Array:
	return ARCHIVE_CATS.duplicate()


func _collection_categories() -> Array[Dictionary]:
	return [
		{"id": "lore", "label": "残篇", "en": "LORE", "rows": _tag_rows(_Notes.lore(), "shard")},
		{"id": "people", "label": "人物", "en": "PERSONAE", "rows": _tag_rows(_Notes.people(), "person")},
		{"id": "evidence", "label": "证物", "en": "EVIDENCE", "rows": _tag_rows(_Notes.evidence(), "tag")},
		{"id": "memory", "label": "记忆", "en": "MEMORY", "rows": _tag_rows(_Notes.memory(), "book")},
		{"id": "weapon", "label": "武器", "en": "WEAPONS", "rows": _weapon_codex()},
		{"id": "charm", "label": "护符", "en": "CHARMS", "rows": _charm_codex()},
		{"id": "place", "label": "场景", "en": "PLACES", "rows": _place_codex()},
	]


func _tag_rows(source: Array, glyph: String) -> Array:
	var out: Array = []
	for raw in source:
		var entry: Dictionary = (raw as Dictionary).duplicate()
		entry["glyph"] = glyph
		out.append(entry)
	return out


func _weapon_codex() -> Array:
	var rows: Array = []
	for id in ALL_SPIRITS:
		var data := SpiritCatalog.get_spirit(id)
		if data == null or data.role != &"main":
			continue
		var have: bool = id in Game.weapons
		rows.append({
			"id": id,
			"name": data.display_name,
			"text": data.blurb,
			"have": have,
			"glyph": String(id),
			"en": "WEAPON",
			"meta": [{"icon": "attack", "label": "攻击", "value": "%d" % _weapon_power(id)}],
		})
	return rows


func _charm_codex() -> Array:
	var rows: Array = []
	for id in InventoryCatalog.equipment_ids():
		var info := InventoryCatalog.equipment(id)
		if info.is_empty():
			continue
		rows.append({
			"id": id,
			"name": str(info.get("name", String(id))),
			"text": str(info.get("text", "")),
			"have": id in Game.owned_equipment,
			"glyph": str(info.get("glyph", "charm")),
			"en": "CHARM",
			"meta": [{"icon": "cost", "label": "占用格", "value": "COST %d" % int(info.get("cost", 1))}],
		})
	return rows


func _place_codex() -> Array:
	var rows: Array = []
	for room in Chart.ROOMS:
		var rid := StringName(str(room["id"]))
		var have: bool = rid in Game.visited
		rows.append({
			"id": rid,
			"name": str(room["name"]) if have else "未踏足",
			"text": "已经走过这一带。" if have else "地图上还没有走到这里。",
			"have": have,
			"glyph": "place",
			"en": "PLACE",
		})
	return rows


func _glossary_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for entry in GLOSSARY:
		rows.append({
			"name": str(entry["name"]),
			"en": str(entry["en"]),
			"text": str(entry["text"]),
			"have": true,
			"glyph": "book",
		})
	return rows


func _collection_stats() -> Array[Dictionary]:
	var stats: Array[Dictionary] = []
	for cat in _collection_categories():
		var rows: Array = cat["rows"]
		var open := 0
		for entry in rows:
			if bool((entry as Dictionary).get("have", false)):
				open += 1
		stats.append({"label": str(cat["label"]), "open": open, "total": rows.size()})
	return stats


func _lore_found() -> int:
	var count := 0
	for entry in _Notes.lore():
		if bool(entry.get("have", false)):
			count += 1
	return count


func _story_steps() -> Array[Dictionary]:
	return [
		{"label": "苏醒", "have": true},
		{"label": "雪原", "have": Game.has_flag(&"cellar_open") or Game.has_flag(&"talked")},
		{"label": "壁炉", "have": Game.has_flag(&"soup")},
		{"label": "办事处", "have": Game.has_flag(&"key") or Game.has_flag(&"met_lorinda")},
		{"label": "空屋", "have": Game.has_flag(&"pursuit")},
		{"label": "暖炉", "have": Game.has_flag(&"boss_down")},
	]


func _bag_stats() -> Array[Dictionary]:
	var materials := 0
	var key_items := 0
	for id in Game.held_items():
		if InventoryCatalog.is_material(id):
			materials += 1
		elif id not in Game.weapons:
			key_items += 1
	return [
		{"label": "武器", "value": "%d" % Game.weapons.size()},
		{"label": "护符", "value": "%d" % Game.owned_equipment.size()},
		{"label": "关键物品", "value": "%d" % key_items},
		{"label": "素材", "value": "%d" % materials},
		{"label": "残篇", "value": "%d / %d" % [_lore_found(), _Notes.lore().size()]},
		{"label": "房间", "value": "%d / %d" % [Chart.charted_count(), maxi(Chart.ROOMS.size(), 1)]},
	]


func _key_rows() -> Array[Dictionary]:
	return [
		{"key": "A / D", "label": "移动"},
		{"key": "W", "label": "跳跃"},
		{"key": "J", "label": "普通攻击"},
		{"key": "1 / 2 / 3", "label": "选择战斗技能"},
		{"key": "I", "label": "施放战斗技能"},
		{"key": "Space", "label": "冲刺"},
		{"key": "R", "label": "余温"},
		{"key": "F", "label": "互动"},
		{"key": "E", "label": "确认 / 装备"},
		{"key": "Q", "label": "与备用武器交替"},
		{"key": "M", "label": "地图"},
		{"key": "Esc", "label": "暂停"},
	]


func _time_text(seconds: float) -> String:
	var total := int(seconds)
	var hours := total / 3600
	var minutes := (total % 3600) / 60
	if hours > 0:
		return "%d:%02d" % [hours, minutes]
	return "%02d:%02d" % [minutes, total % 60]


func _scroll_to_cursor() -> void:
	var cols := maxi(_rows_cols, 1)
	var item_row := cursor / cols
	var top := float(item_row) * _rows_row_h
	if top < _scroll_target:
		_scroll_target = top
	elif top + _rows_row_h > _scroll_target + _rows_view_h:
		_scroll_target = top + _rows_row_h - _rows_view_h
	_scroll_target = clampf(_scroll_target, 0.0, _max_scroll())


func _max_scroll() -> float:
	var cols := maxi(_rows_cols, 1)
	var total_rows := int(ceil(float(_rows_count) / float(cols)))
	return maxf(float(total_rows) * _rows_row_h - _rows_view_h + 6.0, 0.0)


func _icon(center: Vector2, glyph: String, radius: float, tint: Color) -> void:
	_icon_on(self, center, glyph, radius, tint)


func _icon_on(canvas: CanvasItem, center: Vector2, glyph: String, radius: float, tint: Color) -> void:
	canvas.draw_circle(center, radius + 7.0, Color(UiKit.UI_BONE, 0.018))
	canvas.draw_arc(center, radius, 0, TAU, 40, Color(tint, tint.a * 0.55), 1.0, true)
	canvas.draw_arc(center, radius - 4.5, 0, TAU, 40, Color(tint, tint.a * 0.16), 1.0, true)
	var ink := Color(tint, minf(tint.a + 0.14, 1.0))
	match glyph:
		"knife":
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(0, -radius * 0.60),
				center + Vector2(radius * 0.16, radius * 0.06),
				center + Vector2(-radius * 0.16, radius * 0.06),
			]), ink)
			canvas.draw_line(center + Vector2(-radius * 0.34, radius * 0.12), center + Vector2(radius * 0.34, radius * 0.12), ink, 1.3, true)
			canvas.draw_line(center + Vector2(0, radius * 0.12), center + Vector2(0, radius * 0.52), ink, 1.1, true)
		"shovel":
			canvas.draw_line(center + Vector2(0, -radius * 0.58), center + Vector2(0, radius * 0.54), ink, 1.5, true)
			canvas.draw_line(center + Vector2(-radius * 0.22, -radius * 0.44), center + Vector2(radius * 0.22, -radius * 0.44), ink, 1.2, true)
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-radius * 0.24, radius * 0.26),
				center + Vector2(radius * 0.24, radius * 0.26),
				center + Vector2(radius * 0.12, radius * 0.60),
				center + Vector2(-radius * 0.12, radius * 0.60),
			]), Color(ink, 0.28))
			canvas.draw_polyline(PackedVector2Array([
				center + Vector2(-radius * 0.24, radius * 0.26),
				center + Vector2(radius * 0.24, radius * 0.26),
				center + Vector2(radius * 0.12, radius * 0.60),
				center + Vector2(-radius * 0.12, radius * 0.60),
				center + Vector2(-radius * 0.24, radius * 0.26),
			]), ink, 1.1, true)
		"lantern_wisp", "lantern":
			canvas.draw_circle(center, radius * 0.17, Color(ink, 0.82))
			canvas.draw_arc(center, radius * 0.42, -0.8, 2.3, 20, ink, 1.2, true)
			for i in 4:
				var a := float(i) * PI * 0.5 + 0.5
				canvas.draw_line(center + Vector2.from_angle(a) * radius * 0.54, center + Vector2.from_angle(a) * radius * 0.76, Color(ink, 0.58), 1.0, true)
		"withered_edge":
			canvas.draw_arc(center + Vector2(-2, 2), radius * 0.58, -0.9, 2.2, 20, ink, 1.5, true)
			canvas.draw_line(center + Vector2(-radius * 0.42, radius * 0.38), center + Vector2(radius * 0.48, -radius * 0.40), Color(ink, 0.72), 1.0, true)
		"dogtag", "tag":
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-radius * 0.28, -radius * 0.42),
				center + Vector2(radius * 0.28, -radius * 0.42),
				center + Vector2(radius * 0.38, radius * 0.44),
				center + Vector2(0, radius * 0.60),
				center + Vector2(-radius * 0.38, radius * 0.44),
			]), Color(ink, 0.16))
			canvas.draw_polyline(PackedVector2Array([
				center + Vector2(-radius * 0.28, -radius * 0.42),
				center + Vector2(radius * 0.28, -radius * 0.42),
				center + Vector2(radius * 0.38, radius * 0.44),
				center + Vector2(0, radius * 0.60),
				center + Vector2(-radius * 0.38, radius * 0.44),
				center + Vector2(-radius * 0.28, -radius * 0.42),
			]), ink, 1.1, true)
			canvas.draw_arc(center + Vector2(0, -radius * 0.42), radius * 0.20, PI, TAU, 12, ink, 1.0, true)
		"map", "map_scrap":
			canvas.draw_polyline(PackedVector2Array([
				center + Vector2(-radius * 0.42, -radius * 0.32),
				center + Vector2(-radius * 0.10, -radius * 0.44),
				center + Vector2(radius * 0.16, -radius * 0.24),
				center + Vector2(radius * 0.42, -radius * 0.34),
				center + Vector2(radius * 0.42, radius * 0.34),
				center + Vector2(radius * 0.16, radius * 0.44),
				center + Vector2(-radius * 0.10, radius * 0.24),
				center + Vector2(-radius * 0.42, radius * 0.34),
				center + Vector2(-radius * 0.42, -radius * 0.32),
			]), ink, 1.1, true)
			canvas.draw_line(center + Vector2(-radius * 0.10, -radius * 0.44), center + Vector2(-radius * 0.10, radius * 0.24), Color(ink, 0.45), 1.0, true)
			canvas.draw_line(center + Vector2(radius * 0.16, -radius * 0.24), center + Vector2(radius * 0.16, radius * 0.44), Color(ink, 0.45), 1.0, true)
		"key":
			canvas.draw_arc(center + Vector2(-radius * 0.20, -radius * 0.14), radius * 0.22, 0, TAU, 20, ink, 1.3, true)
			canvas.draw_line(center + Vector2(-radius * 0.04, radius * 0.02), center + Vector2(radius * 0.42, radius * 0.48), ink, 1.4, true)
			canvas.draw_line(center + Vector2(radius * 0.26, radius * 0.32), center + Vector2(radius * 0.42, radius * 0.16), ink, 1.2, true)
		"shard", "amulet_fragment":
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(0, -radius * 0.62),
				center + Vector2(radius * 0.42, -radius * 0.05),
				center + Vector2(radius * 0.10, radius * 0.58),
				center + Vector2(-radius * 0.36, radius * 0.18),
			]), Color(ink, 0.24))
			canvas.draw_polyline(PackedVector2Array([
				center + Vector2(0, -radius * 0.62),
				center + Vector2(radius * 0.42, -radius * 0.05),
				center + Vector2(radius * 0.10, radius * 0.58),
				center + Vector2(-radius * 0.36, radius * 0.18),
				center + Vector2(0, -radius * 0.62),
			]), ink, 1.1, true)
			canvas.draw_line(center + Vector2(0, -radius * 0.62), center + Vector2(radius * 0.02, radius * 0.10), Color(ink, 0.45), 1.0, true)
		"beads":
			for i in 5:
				var a := -PI * 0.78 + float(i) * PI * 0.39
				canvas.draw_circle(center + Vector2.from_angle(a) * radius * 0.42, 2.7, ink)
			canvas.draw_arc(center + Vector2(0, radius * 0.58), radius * 0.24, PI, TAU, 12, Color(ink, 0.5), 1.0, true)
		"charm", "sigil":
			canvas.draw_polyline(PackedVector2Array([
				center + Vector2(0, -radius * 0.56),
				center + Vector2(radius * 0.42, 0),
				center + Vector2(0, radius * 0.58),
				center + Vector2(-radius * 0.42, 0),
				center + Vector2(0, -radius * 0.56),
			]), ink, 1.2, true)
			Lily.flower(canvas, center, radius * 0.24, Color(ink, 0.76))
		"clock":
			canvas.draw_arc(center, radius * 0.56, 0, TAU, 24, ink, 1.2, true)
			canvas.draw_line(center, center + Vector2(0, -radius * 0.36), ink, 1.1, true)
			canvas.draw_line(center, center + Vector2(radius * 0.24, radius * 0.10), ink, 1.0, true)
		"person":
			canvas.draw_arc(center + Vector2(0, -radius * 0.18), radius * 0.24, 0, TAU, 18, ink, 1.1, true)
			canvas.draw_arc(center + Vector2(0, radius * 0.52), radius * 0.44, PI, TAU, 18, ink, 1.1, true)
		"book":
			canvas.draw_polyline(PackedVector2Array([
				center + Vector2(-radius * 0.34, -radius * 0.44),
				center + Vector2(radius * 0.34, -radius * 0.44),
				center + Vector2(radius * 0.34, radius * 0.48),
				center + Vector2(-radius * 0.34, radius * 0.48),
				center + Vector2(-radius * 0.34, -radius * 0.44),
			]), ink, 1.1, true)
			canvas.draw_line(center + Vector2(0, -radius * 0.44), center + Vector2(0, radius * 0.48), Color(ink, 0.55), 1.0, true)
		"place":
			canvas.draw_arc(center + Vector2(0, -radius * 0.10), radius * 0.32, 0, TAU, 20, ink, 1.1, true)
			canvas.draw_line(center + Vector2(0, radius * 0.22), center + Vector2(0, radius * 0.52), Color(ink, 0.7), 1.2, true)
		_:
			Lily.flower(canvas, center, radius * 0.36, Color(ink, 0.78))


# ---------------------------------------------------------------- 兼容接口

func _draw_equipment() -> void:
	_draw_bag()


class ClipBox extends Control:
	var host: Control

	func _draw() -> void:
		if host != null:
			UiKit.begin_720(self)
			host.call("_paint_clip")


class VeilBox extends Control:
	var host: Control

	func _draw() -> void:
		if host != null:
			UiKit.begin_720(self)
			host.call("_paint_veil", self)

