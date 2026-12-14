extends Control
## 哥特制图全屏地图：左侧暗岩制图床（惯性缩放/拖动/悬停房间高亮）+ 右侧信息栏（当前区域、悬停详情、探索度、图例、交互按钮）。

const Lily := preload("res://scripts/ui/lily_mark.gd")
const Chart := preload("res://scripts/core/story_chart.gd")

const RAIL_LEFT := 16.0
const RAIL_TOP := 14.0
const RAIL_GAP := 22.0
const RAIL_RIGHT := 16.0

var embedded := false
var reveal_all := true
var _chart: Control
var _chart_layer: ChartLayer
var _scale := 1.0
var _target_scale := 1.0
var _center := Vector2.ZERO
var _target_center := Vector2.ZERO
var _drag := false
var _hovered_room := ""
var _selected_room := ""
var _btn_hover := ""
var _buttons: Array[Dictionary] = []
var _time := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_chart = Control.new()
	_chart.name = "ChartClip"
	_chart.clip_contents = true
	_chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chart)
	_chart_layer = ChartLayer.new()
	_chart_layer.host = self
	_chart_layer.name = "ChartLayer"
	_chart_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chart.add_child(_chart_layer)
	_chart_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fit_view()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit_view()
		queue_redraw()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		call_deferred("frame_on_player")


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var k := 1.0 - exp(-14.0 * delta)
	var moved := false
	if absf(_scale - _target_scale) > 0.0005:
		_scale = lerpf(_scale, _target_scale, k)
		moved = true
	else:
		_scale = _target_scale
	if _center.distance_to(_target_center) > 0.25:
		_center = _center.lerp(_target_center, k)
		moved = true
	else:
		_center = _target_center
	if moved or _chart_layer != null:
		if _chart_layer != null:
			_chart_layer.queue_redraw()
		if moved:
			queue_redraw()


func frame_on_player(smooth := false) -> void:
	if size.y < 64.0 or size.x < 64.0:
		if is_inside_tree() and is_visible_in_tree():
			call_deferred("frame_on_player", smooth)
		return
	var focus := Chart.resolve(Game.chart_focus())
	var view := _chart_view()
	var near := Chart.neighborhood_bounds(focus)
	var room := Chart.room_box(focus)
	if room.size.x < 1.0:
		room = near
	_target_scale = clampf(_fit_scale(near, view) * 0.90, _min_scale(), _max_scale())
	_target_center = room.get_center()
	if not smooth:
		_scale = _target_scale
		_center = _target_center
	_selected_room = ""
	_layout_chart()
	queue_redraw()


func _ls() -> Vector2:
	return UiKit.layout_size(self)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var at := UiKit.to_720(mb.position)
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP and _view().has_point(at):
				_zoom_at(at, 1.15)
				accept_event()
				return
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and _view().has_point(at):
				_zoom_at(at, 1.0 / 1.15)
				accept_event()
				return
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				for b in _buttons:
					if (b["rect"] as Rect2).has_point(at):
						_trigger_button(str(b["id"]))
						accept_event()
						return
				if _view().has_point(at):
					var hit := Chart.room_at_chart(_to_chart(at))
					if hit != "":
						_selected_room = hit
					_drag = true
					queue_redraw()
					accept_event()
					return
			elif mb.button_index == MOUSE_BUTTON_MIDDLE and _view().has_point(at):
				_drag = true
				accept_event()
				return
		else:
			_drag = false
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _drag:
			_target_center -= UiKit.to_720(mm.relative) / maxf(_scale, 0.001)
			_center = _target_center
			if _chart_layer != null:
				_chart_layer.queue_redraw()
			queue_redraw()
			accept_event()
		else:
			_update_hover(UiKit.to_720(mm.position))


func _update_hover(pos: Vector2) -> void:
	var next_btn := ""
	for b in _buttons:
		if (b["rect"] as Rect2).has_point(pos):
			next_btn = str(b["id"])
			break
	var next_room := ""
	if next_btn == "" and _chart_view().has_point(pos):
		next_room = Chart.room_at_chart(_to_chart(pos))
	if next_btn != _btn_hover or next_room != _hovered_room:
		_btn_hover = next_btn
		_hovered_room = next_room
		if _chart_layer != null:
			_chart_layer.queue_redraw()
		queue_redraw()


func _trigger_button(id: String) -> void:
	match id:
		"toggle_unseen":
			reveal_all = not reveal_all
			if _chart_layer != null:
				_chart_layer.queue_redraw()
			queue_redraw()
		"recenter":
			frame_on_player(true)
		"fit_all":
			var view := _chart_view()
			var all_b := Chart.atlas_bounds()
			_target_scale = clampf(_fit_scale(all_b, view) * 0.94, _min_scale(), _max_scale())
			_target_center = all_b.get_center()
			queue_redraw()


func _zoom_at(screen: Vector2, factor: float) -> void:
	var before := _to_chart(screen)
	_target_scale = clampf(_target_scale * factor, _min_scale(), _max_scale())
	var view := _chart_view()
	var origin := screen - before * _target_scale
	_target_center = (view.position + view.size * 0.5 - origin) / _target_scale
	queue_redraw()


func _to_chart(screen: Vector2) -> Vector2:
	var view := _chart_view()
	var origin := view.position + view.size * 0.5 - _center * _scale
	return (screen - origin) / maxf(_scale, 0.001)


func _rail_width() -> float:
	var rail := clampf(_ls().x * 0.22, 232.0, 290.0)
	var limit := _ls().x - RAIL_LEFT - RAIL_GAP - 160.0 - RAIL_RIGHT
	if limit < rail:
		rail = maxf(limit, 160.0)
	return rail


func _view() -> Rect2:
	var rail_w := _rail_width()
	var map_w := maxf(_ls().x - RAIL_LEFT - RAIL_GAP - rail_w - RAIL_RIGHT, 120.0)
	var map_h := maxf(_ls().y - RAIL_TOP * 2.0, 96.0)
	return Rect2(RAIL_LEFT, RAIL_TOP, map_w, map_h)


func _fit_scale(bounds: Rect2, view: Rect2) -> float:
	return minf(view.size.x / maxf(bounds.size.x, 1.0), view.size.y / maxf(bounds.size.y, 1.0))


func _chart_view() -> Rect2:
	var view := _view()
	return Rect2(view.position + Vector2(8, 8), (view.size - Vector2(16, 16)).max(Vector2(48, 48)))


func _layout_chart() -> void:
	if _chart == null:
		return
	var view := _chart_view()
	_chart.position = view.position * UiKit.FROM_720
	_chart.size = view.size * UiKit.FROM_720
	if _chart_layer != null:
		_chart_layer.queue_redraw()


func _paint_chart(canvas: CanvasItem) -> void:
	var highlight := _hovered_room if _hovered_room != "" else _selected_room
	Chart.paint(canvas, Rect2(Vector2.ZERO, _chart.size / UiKit.FROM_720), Chart.resolve(Game.chart_focus()), false, _scale, _center, reveal_all, highlight, _time)


func _min_scale() -> float:
	return _fit_scale(Chart.atlas_bounds(), _chart_view()) * 0.88


func _max_scale() -> float:
	var focus := Chart.resolve(Game.chart_focus())
	var near := _fit_scale(Chart.neighborhood_bounds(focus), _chart_view())
	return maxf(near * 3.2, _min_scale() * 6.0)


func _fit_view() -> void:
	if embedded:
		return
	var view := get_viewport_rect().size
	if view.y < 64.0:
		return
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 0.0
	anchor_bottom = 0.0
	if position == Vector2.ZERO and is_equal_approx(size.x, view.x) and is_equal_approx(size.y, view.y):
		return
	position = Vector2.ZERO
	size = view


func _draw() -> void:
	UiKit.begin_720(self)
	_buttons.clear()
	if not embedded:
		draw_rect(Rect2(Vector2.ZERO, _ls()), Color(0.036, 0.042, 0.050, 0.90))
	var view := _view()
	var focus := Chart.resolve(Game.chart_focus())
	_draw_map_bed(view)
	_layout_chart()
	_draw_sidebar(view, focus)


func _draw_map_bed(view: Rect2) -> void:
	# 地图床只留一层很淡的暗雾（原来是 0.72 的黑底），网格线自己撑住版面
	draw_rect(view, Color(UiKit.UI_OBSIDIAN, 0.34), true)
	var step := 56.0
	var x := view.position.x + step
	while x < view.end.x:
		draw_line(Vector2(x, view.position.y), Vector2(x, view.end.y), Color(UiKit.UI_BONE, 0.028), 1.0)
		x += step
	var y := view.position.y + step
	while y < view.end.y:
		draw_line(Vector2(view.position.x, y), Vector2(view.end.x, y), Color(UiKit.UI_BONE, 0.028), 1.0)
		y += step
	# 中心十字准星淡线
	var c := view.get_center()
	draw_line(Vector2(c.x, view.position.y), Vector2(c.x, view.end.y), Color(UiKit.UI_BONE, 0.035), 1.0)
	draw_line(Vector2(view.position.x, c.y), Vector2(view.end.x, c.y), Color(UiKit.UI_BONE, 0.035), 1.0)
	Lily.gothic_frame(self, view, Color(UiKit.UI_BONE, 0.16), Color(UiKit.UI_GOLD, 0.44), 16.0)


func _draw_sidebar(view: Rect2, focus: String) -> void:
	var rail_x := view.end.x + RAIL_GAP
	var rail_w := maxf(_ls().x - rail_x - RAIL_RIGHT, 140.0)
	var rail_rect := Rect2(rail_x, view.position.y, rail_w, view.size.y)
	draw_rect(rail_rect, Color(UiKit.UI_OBSIDIAN, 0.30), true)
	Lily.gothic_frame(self, rail_rect, Color(UiKit.UI_BONE, 0.14), Color(UiKit.UI_BONE, 0.32), 12.0)

	var x := rail_rect.position.x + 16.0
	var w := rail_rect.size.x - 32.0
	var y := rail_rect.position.y + 22.0
	var serif := UiKit.serif(300)
	var sans := UiKit.font(500)
	var title_font := UiKit.title(300)

	# 1. 当前/悬停区域详情
	var inspect := _hovered_room if _hovered_room != "" else (_selected_room if _selected_room != "" else focus)
	var is_current := inspect == focus
	var caption := "CURRENT LOCATION" if is_current else "INSPECTING"
	Lily.tracked(self, title_font, Vector2(x, y), caption, 8, Color(UiKit.UI_BLOOD if is_current else UiKit.UI_GOLD, 0.85), 1.8)
	var room_title := Chart.display_name(inspect)
	if room_title == "":
		room_title = "未知区域"
	draw_string(serif, Vector2(x, y + 30.0), room_title, HORIZONTAL_ALIGNMENT_LEFT, w, 24, Color(UiKit.UI_BONE, 0.96))
	draw_string(sans, Vector2(x, y + 48.0), Chart.zone_name(inspect), HORIZONTAL_ALIGNMENT_LEFT, w, 10, Color(UiKit.UI_MIST, 0.56))

	# 房间状态小标签
	var status_y := y + 66.0
	var status_text := "当前所在" if is_current else ("已踏足" if StringName(inspect) in Game.visited else "尚未探索")
	if Chart.is_rest(inspect):
		status_text += "  ·  休息灯火"
	elif Game.room_pending(StringName(inspect)):
		status_text += "  ·  仍有遗物"
	draw_string(sans, Vector2(x, status_y), status_text, HORIZONTAL_ALIGNMENT_LEFT, w, 11, Color(UiKit.UI_GOLD_WARM if is_current or Chart.is_rest(inspect) else UiKit.UI_MIST, 0.78))
	Lily.filigree_rule(self, Vector2(x + w * 0.5, status_y + 14.0), w * 0.48, Color(UiKit.UI_BONE, 0.14), Color(UiKit.UI_BLOOD, 0.58))

	# 2. 探索进度
	var prog_y := status_y + 38.0
	Lily.tracked(self, title_font, Vector2(x, prog_y), "CHARTED", 8, Color(UiKit.UI_MIST, 0.46), 1.8)
	var seen := Chart.charted_count()
	var total := maxi(Chart.ROOMS.size(), 1)
	var ratio := clampf(float(seen) / float(total), 0.0, 1.0)
	draw_string(serif, Vector2(x, prog_y + 28.0), "%d / %d" % [seen, total], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(UiKit.UI_BONE, 0.92))
	var pct := "%d%%" % int(round(ratio * 100.0))
	draw_string(serif, Vector2(x, prog_y + 26.0), pct, HORIZONTAL_ALIGNMENT_RIGHT, w, 14, Color(UiKit.UI_GOLD_WARM, 0.84))
	var bar_y := prog_y + 38.0
	draw_line(Vector2(x, bar_y), Vector2(x + w, bar_y), Color(UiKit.UI_BONE, 0.12), 2.0, true)
	if ratio > 0.005:
		draw_line(Vector2(x, bar_y), Vector2(x + w * ratio, bar_y), Color(UiKit.UI_GOLD_WARM, 0.84), 2.2, true)
		Lily.diamond(self, Vector2(x + w * ratio, bar_y), 3.0, 3.0, Color(UiKit.UI_BONE, 0.95))

	# 3. 制图图例
	var leg_y := bar_y + 28.0
	Lily.tracked(self, title_font, Vector2(x, leg_y), "LEGEND", 8, Color(UiKit.UI_MIST, 0.46), 1.8)
	var rows := [
		["current", "当前位置"],
		["rest", "休息的灯火"],
		["pending", "尚有遗物未拾"],
		["unseen", "未踏足区域"],
	]
	for i in rows.size():
		var ry := leg_y + 24.0 + float(i) * 26.0
		_legend(Vector2(x + 8.0, ry - 4.0), str(rows[i][0]))
		draw_string(sans, Vector2(x + 26.0, ry), str(rows[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_BONE, 0.72))

	# 4. 交互功能按钮（真正可点击！）
	var btn_y := rail_rect.end.y - 122.0
	_draw_action_btn(Rect2(x, btn_y, w, 30.0), "recenter", "回到当前位置", "CENTER", false)
	_draw_action_btn(Rect2(x, btn_y + 36.0, w, 30.0), "fit_all", "全览不查全境", "ATLAS", false)
	_draw_action_btn(Rect2(x, btn_y + 72.0, w, 30.0), "toggle_unseen", "显示未探索区域" if not reveal_all else "隐藏未探索区域", "ON" if reveal_all else "OFF", reveal_all)


func _draw_action_btn(rect: Rect2, id: String, label: String, badge: String, active: bool) -> void:
	_buttons.append({"rect": rect, "id": id})
	var hot := _btn_hover == id
	var bg := Color(UiKit.UI_BONE, 0.08) if hot else (Color(UiKit.UI_BLOOD, 0.14) if active else Color(UiKit.UI_SLATE, 0.20))
	draw_rect(rect, bg, true)
	var border := Color(UiKit.UI_GOLD_WARM, 0.72) if hot else (Color(UiKit.UI_BLOOD, 0.62) if active else Color(UiKit.UI_BONE, 0.16))
	UiKit.frame(self, rect, border, 1.0)
	if hot or active:
		draw_rect(Rect2(rect.position.x, rect.position.y + 4.0, 2.0, rect.size.y - 8.0), Color(UiKit.UI_BLOOD if active else UiKit.UI_GOLD_WARM, 0.90), true)
	var sans := UiKit.font(500)
	var title_font := UiKit.title(300)
	draw_string(sans, Vector2(rect.position.x + 12.0, rect.position.y + 19.5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiKit.UI_BONE, 0.94 if (hot or active) else 0.74))
	var bw := title_font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	draw_string(title_font, Vector2(rect.end.x - bw - 10.0, rect.position.y + 18.0), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(UiKit.UI_GOLD_WARM if (hot or active) else UiKit.UI_MIST, 0.78))


func _legend(at: Vector2, kind: String) -> void:
	match kind:
		"current":
			var box := Rect2(at - Vector2(7.0, 4.4), Vector2(14.0, 8.8))
			draw_rect(box.grow(1.5), Color(0.36, 0.80, 0.92, 0.95), false, 1.1)
			draw_rect(box, Color(0.145, 0.090, 0.048, 0.97))
			draw_rect(box, Color(0.86, 0.60, 0.26, 0.96), false, 1.1)
			draw_arc(box.get_center(), 2.1, 0.0, TAU, 16, Color(0.96, 0.88, 0.62, 0.96), 0.9, true)
			draw_circle(box.get_center(), 0.9, Color(0.96, 0.88, 0.62, 0.96))
		"rest":
			draw_circle(at, 2.5, Color(0.86, 0.18, 0.16, 0.96))
		"pending":
			draw_circle(at, 2.5, Color(UiKit.UI_GOLD_WARM, 0.92))
		_:
			draw_rect(Rect2(at - Vector2(6.0, 3.6), Vector2(12.0, 7.2)), Color(0.58, 0.40, 0.20, 0.55), false, 1.1)


class ChartLayer extends Control:
	var host: Control

	func _draw() -> void:
		if host != null:
			UiKit.begin_720(self)
			host._paint_chart(self)
