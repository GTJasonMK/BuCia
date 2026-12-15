class_name FieldHud
extends Control
## 终焉之莉莉丝 × 东欧黑童话哥特局内 HUD：
## 左上：茨贝拉徽记、等级、枯血滞后血条与余温灯火；
## 左下：双武器切换组（SET I / SET II）+ 主武器普攻环 [J] + 三个专属战斗技能槽 [U / I / O]；
## 上中：头目血条；右上：哥特线框小地图；下中：房间名、交互提示与通知。

const Lily := preload("res://scripts/ui/lily_mark.gd")
const Chart := preload("res://scripts/core/story_chart.gd")

const _MAP := Vector2(236, 134)
const _SKILL_KEYS := ["1", "2", "3"]

var prompt := ""
var _place := ""
var _place_left := 0.0
var _place_total := 4.8
var _toast := ""
var _toast_left := 0.0
var _hint_left := 12.0
var _hurt := 0.0
var _swap_flash := 0.0
var _time := 0.0
var _shown_hp := -1
var _hp_lag := 1.0
var _boss_lag := 1.0
var _boss_seen: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_fit_view)
	_fit_view()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit_view()


func _fit_view() -> void:
	UiKit.fit_design(self)


func show_place(text: String) -> void:
	text = text.strip_edges()
	if text == "":
		return
	if _place == text and _place_left > 1.0:
		return
	_place = text
	_place_total = 4.8
	_place_left = _place_total
	queue_redraw()


func show_toast(text: String) -> void:
	_toast = text
	_toast_left = 3.2
	queue_redraw()


func note_health(current: int) -> void:
	if _shown_hp >= 0 and current < _shown_hp:
		_hurt = 0.65
	_shown_hp = current
	if Game.max_health > 0:
		var ratio := clampf(float(current) / float(Game.max_health), 0.0, 1.0)
		if ratio > _hp_lag:
			_hp_lag = ratio
	queue_redraw()


func note_weapon_swap() -> void:
	_swap_flash = 0.55
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _place_left > 0.0:
		_place_left = maxf(_place_left - delta, 0.0)
	if _toast_left > 0.0:
		_toast_left = maxf(_toast_left - delta, 0.0)
	if _hint_left > 0.0:
		_hint_left = maxf(_hint_left - delta, 0.0)
	if _hurt > 0.0:
		_hurt = maxf(_hurt - delta, 0.0)
	if _swap_flash > 0.0:
		_swap_flash = maxf(_swap_flash - delta, 0.0)
	var hp_ratio := 0.0 if Game.max_health <= 0 else clampf(float(Game.health) / float(Game.max_health), 0.0, 1.0)
	if _hp_lag > hp_ratio:
		_hp_lag = lerpf(_hp_lag, hp_ratio, 1.0 - exp(-3.4 * delta))
	else:
		_hp_lag = hp_ratio
	var boss := _boss()
	if boss != _boss_seen:
		_boss_seen = boss
		var health = boss.get("health") if boss != null else null
		_boss_lag = 1.0 if health == null or health.max_health <= 0 else float(health.current) / float(health.max_health)
	elif boss != null:
		var health = boss.get("health")
		if health != null and health.max_health > 0:
			var life := float(health.current) / float(health.max_health)
			_boss_lag = lerpf(_boss_lag, life, 1.0 - exp(-2.6 * delta))
	queue_redraw()


func _ls() -> Vector2:
	return UiKit.layout_size(self)


func _draw() -> void:
	UiKit.begin_720(self)
	_draw_status()
	_draw_boss()
	_draw_weapon()
	_draw_place()
	_draw_toast()
	_draw_prompt()
	_draw_hint()
	_draw_minimap()


## 文字直接画在世界上了：底衬撤掉以后，靠一层极淡的投影（1.3 px）保住可读性。
func _ink(font: Font, at: Vector2, text: String, size: int, color: Color) -> void:
	draw_string(font, at + Vector2(0.0, 1.3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.0, 0.0, 0.0, color.a * 0.5))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _ink_clipped(font: Font, at: Vector2, text: String, width: float, size: int, color: Color) -> void:
	draw_string(font, at + Vector2(0.0, 1.3), text, HORIZONTAL_ALIGNMENT_LEFT, width, size, Color(0.0, 0.0, 0.0, color.a * 0.5))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, size, color)


func _ink_tracked(font: Font, at: Vector2, text: String, size: int, color: Color, gap: float) -> float:
	Lily.tracked(self, font, at + Vector2(0.0, 1.3), text, size, Color(0.0, 0.0, 0.0, color.a * 0.5), gap)
	return Lily.tracked(self, font, at, text, size, color, gap)


# ---------------------------------------------------------------- 左上：生命、等级与余温

func _draw_status() -> void:
	var hurt := clampf(_hurt / 0.65, 0.0, 1.0)
	var ratio := 0.0 if Game.max_health <= 0 else clampf(float(Game.health) / float(Game.max_health), 0.0, 1.0)
	var low_hp := ratio > 0.0 and ratio <= 0.28
	var pulse := 0.86 + 0.14 * sin(_time * (4.2 if low_hp else 1.8))

	var font := UiKit.serif(300)
	var sans := UiKit.font(500)
	var en := UiKit.title(300)

	# 不再垫深色背板：只留一条极细的分隔线，其余交给文字自己的投影
	draw_line(Vector2(16.0, 14.0), Vector2(360.0, 14.0), Color(UiKit.UI_BONE, 0.10), 1.0, true)

	# 茨贝拉哥特菱形徽记
	var crest := Vector2(38.0, 42.0)
	var crest_accent := Color(UiKit.UI_BLOOD, 0.88 * pulse) if (hurt > 0.05 or low_hp) else Color(UiKit.UI_GOLD, 0.56)
	Lily.diamond(self, crest, 15.0, 15.0, Color(UiKit.UI_OBSIDIAN, 0.82), Color(UiKit.UI_BONE, 0.44), 1.1)
	Lily.diamond(self, crest, 11.2, 11.2, Color(crest_accent, 0.14), crest_accent, 1.0)
	Lily.flower(self, crest, 5.2, Color(UiKit.UI_BONE, 0.90).lerp(UiKit.UI_BLOOD, hurt * 0.55))

	# 角色名与等级
	_ink_tracked(en, Vector2(62.0, 32.0), "ZIBELA", 8, Color(UiKit.UI_MIST, 0.54), 2.0)
	_ink(font, Vector2(62.0, 49.0), "茨 贝 拉", 13, Color(UiKit.UI_BONE, 0.92))

	var hp_text := "%d / %d" % [Game.health, Game.max_health]
	var hp_w := font.get_string_size(hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	_ink(font, Vector2(288.0 - hp_w, 48.0), hp_text, 11, Color(UiKit.UI_BLOOD if low_hp else UiKit.UI_MIST, 0.82 if low_hp else 0.62))

	# 主血条（带枯血滞后伤害轨）
	var bar_origin := Vector2(62.0, 60.0)
	var bar_w := 228.0
	var fill_ink := Color(UiKit.UI_BONE, 0.96).lerp(Color.WHITE, hurt)
	if low_hp:
		fill_ink = fill_ink.lerp(UiKit.UI_BLOOD, 0.42 * pulse)
	_gothic_bar(bar_origin, bar_w, 6.0, ratio, _hp_lag, fill_ink, Color(UiKit.UI_BLOOD, 0.84))

	# 等级与经验槽
	var lv_x := 304.0
	draw_line(Vector2(lv_x - 8.0, 26.0), Vector2(lv_x - 8.0, 72.0), Color(UiKit.UI_BONE, 0.10), 1.0, true)
	_ink_tracked(en, Vector2(lv_x, 34.0), "LV", 7, Color(UiKit.UI_MIST, 0.46), 1.6)
	_ink(font, Vector2(lv_x + 2.0, 58.0), "%02d" % Game.level, 20, Color(UiKit.UI_BONE, 0.92))
	var need := Game.xp_to_next()
	var xp_ratio := 0.0 if need <= 0 else clampf(float(Game.xp) / float(need), 0.0, 1.0)
	draw_line(Vector2(lv_x, 66.0), Vector2(lv_x + 48.0, 66.0), Color(UiKit.UI_BONE, 0.12), 1.5, true)
	if xp_ratio > 0.01:
		draw_line(Vector2(lv_x, 66.0), Vector2(lv_x + 48.0 * xp_ratio, 66.0), Color(UiKit.UI_GOLD_WARM, 0.78), 1.8, true)

	# 余温灯火槽（Healing Vessels）
	var wy := 84.0
	for i in Game.WARMTH_MAX:
		var wc := Vector2(72.0 + float(i) * 20.0, wy)
		Lily.warmth_vessel(self, wc, i < Game.warmth, 0.88 + 0.12 * sin(_time * 2.2 + float(i) * 0.9))
	var kw := Lily.keycap(self, Vector2(132.0, wy - 9.0), "R", sans, 9, Game.warmth > 0 and ratio < 0.75)
	_ink(sans, Vector2(138.0 + kw, wy + 4.0), "余温", 10, Color(UiKit.UI_MIST, 0.64))
	_ink_tracked(en, Vector2(168.0 + kw, wy + 3.0), "WARMTH", 7, Color(UiKit.UI_MIST, 0.34), 1.5)


func _gothic_bar(origin: Vector2, width: float, height: float, ratio: float, lag: float, fill: Color, lag_ink: Color) -> void:
	var half_h := height * 0.5
	var y := origin.y
	var track_rect := Rect2(origin.x + 5.0, y - half_h, width - 10.0, height)
	# 深岩槽底 + 细银框（血条自身的凹槽，保留但压淡）
	draw_rect(track_rect, Color(UiKit.UI_OBSIDIAN, 0.55), true)
	draw_rect(track_rect, Color(UiKit.UI_BONE, 0.24), false, 1.0)
	# 左右哥特尖角
	Lily.diamond(self, Vector2(origin.x + 3.0, y), 4.0, half_h + 1.8, Color(UiKit.UI_OBSIDIAN, 0.55), Color(UiKit.UI_BONE, 0.45), 1.0)
	Lily.diamond(self, Vector2(origin.x + width - 3.0, y), 4.0, half_h + 1.8, Color(UiKit.UI_OBSIDIAN, 0.55), Color(UiKit.UI_BONE, 0.45), 1.0)
	var inner_w := width - 12.0
	# 枯血滞后伤害条
	if lag > ratio + 0.005:
		var lag_rect := Rect2(origin.x + 6.0, y - half_h + 1.0, inner_w * clampf(lag, 0.0, 1.0), height - 2.0)
		draw_rect(lag_rect, lag_ink, true)
	# 当前生命填充 + 顶部微高光
	if ratio > 0.005:
		var fw := inner_w * clampf(ratio, 0.0, 1.0)
		var fill_rect := Rect2(origin.x + 6.0, y - half_h + 1.0, fw, height - 2.0)
		draw_rect(fill_rect, fill, true)
		draw_line(Vector2(fill_rect.position.x, fill_rect.position.y), Vector2(fill_rect.end.x, fill_rect.position.y), Color(1.0, 1.0, 1.0, 0.42), 1.0, true)
	# 中央装饰菱
	var mid := Vector2(origin.x + width * 0.5, y)
	Lily.diamond(self, mid, 2.6, half_h + 2.2, Color(UiKit.UI_GOLD_WARM, 0.85))


# ---------------------------------------------------------------- 上中：头目血条

func _draw_boss() -> void:
	var boss := _boss()
	if boss == null:
		return
	var health = boss.get("health")
	if health == null:
		return
	var font := UiKit.serif(300)
	var raw_title := str(boss.get("bar_name")) if "bar_name" in boss else ""
	var title := raw_title if raw_title != "" else "头目"
	var title_w := Lily.tracked_width(font, title, 18, 4.0)
	var width := 468.0
	var cx := _ls().x * 0.5
	var origin := Vector2(cx - width * 0.5, 42.0)

	# 头目条不再垫黑底：标题与血条直接浮在场景上
	_ink_tracked(font, Vector2(cx - title_w * 0.5, 31.0), title, 18, Color(UiKit.UI_BONE, 0.95), 4.0)
	Lily.diamond(self, Vector2(cx - title_w * 0.5 - 16.0, 25.0), 3.0, 3.0, Color(UiKit.UI_BLOOD, 0.85))
	Lily.diamond(self, Vector2(cx + title_w * 0.5 + 16.0, 25.0), 3.0, 3.0, Color(UiKit.UI_BLOOD, 0.85))

	var life := 0.0 if health.max_health <= 0 else float(health.current) / float(health.max_health)
	_gothic_bar(origin, width, 7.0, life, _boss_lag, Color(UiKit.UI_BLOOD, 0.92).lerp(UiKit.UI_BONE, 0.28), Color(UiKit.UI_GOLD, 0.52))


func _boss() -> Node:
	var player := get_tree().get_first_node_in_group("player")
	var best: Node = null
	var best_d := 1100.0 * 1100.0
	for node in get_tree().get_nodes_in_group("boss"):
		if node == null or not node.is_inside_tree():
			continue
		if bool(node.get("dead")):
			continue
		if node.get("health") == null:
			continue
		if player == null:
			return node
		var away := 0.0
		if node is Node3D and player is Node3D:
			away = (node as Node3D).global_position.distance_squared_to((player as Node3D).global_position)
		elif node is Node2D and player is Node2D:
			away = (node as Node2D).global_position.distance_squared_to((player as Node2D).global_position)
		if away < best_d:
			best = node
			best_d = away
	return best


# ---------------------------------------------------------------- 左下：双武器组 × 三技能槽

func _draw_weapon() -> void:
	var font := UiKit.serif(300)
	var sans := UiKit.font(500)
	var en := UiKit.title(300)

	var row := Game.current_set()
	var alt_row := Game.other_set()
	var main_id: StringName = row[0]
	var alt_id: StringName = alt_row[0]
	var main_data := SpiritCatalog.get_spirit(main_id) if main_id != &"" else null
	var alt_data := SpiritCatalog.get_spirit(alt_id) if alt_id != &"" else null
	var swap_glow := clampf(_swap_flash / 0.55, 0.0, 1.0)

	var base_y := _ls().y - 18.0
	var panel_rect := Rect2(18.0, base_y - 118.0, 380.0, 108.0)
	draw_line(Vector2(panel_rect.position.x, panel_rect.position.y), Vector2(panel_rect.end.x, panel_rect.position.y), Color(UiKit.UI_BONE, 0.11), 1.0, true)
	draw_line(Vector2(panel_rect.position.x, panel_rect.position.y), Vector2(panel_rect.position.x, panel_rect.position.y + 14.0), Color(UiKit.UI_BLOOD, 0.65), 1.5, true)

	# 顶部双武器组指示（武器组 I / II + 备用武器预览 + [Q] 切换）
	var top_y := panel_rect.position.y + 15.0
	for set_i in 2:
		var is_cur := Game.set_index == set_i
		var tag_x := 28.0 + float(set_i) * 56.0
		var tag := "SET I" if set_i == 0 else "SET II"
		var col := Color(UiKit.UI_GOLD_WARM, 0.94) if is_cur else Color(UiKit.UI_MIST, 0.38)
		_ink_tracked(en, Vector2(tag_x, top_y), tag, 8, col, 1.4)
		if is_cur:
			draw_line(Vector2(tag_x, top_y + 4.0), Vector2(tag_x + 40.0, top_y + 4.0), Color(UiKit.UI_BLOOD, 0.88), 1.5, true)

	# 备用武器小徽章（直观展示最多同时装备的另一把武器）
	var alt_x := 156.0
	var kw_q := Lily.keycap(self, Vector2(alt_x, top_y - 11.0), "Q", sans, 8, swap_glow > 0.05)
	var alt_label := ("备用: " + alt_data.display_name) if alt_data != null else "备用: 空置"
	_ink(sans, Vector2(alt_x + kw_q + 6.0, top_y), alt_label, 10, Color(UiKit.UI_MIST, 0.66 if alt_data != null else 0.36))

	# 主武器普攻大环（左侧锚点，[J] 普通攻击）
	var main_center := Vector2(64.0, base_y - 54.0)
	var main_accent := Color(UiKit.UI_BLOOD, 0.86).lerp(UiKit.UI_GOLD_WARM, 0.35 + swap_glow * 0.65)
	Lily.medallion(self, main_center, 27.0, true, main_accent, true)
	if swap_glow > 0.02:
		Lily.ring(self, main_center, 27.0 + 7.0 * (1.0 - swap_glow), Color(UiKit.UI_GOLD_WARM, swap_glow * 0.65), 1.4)
	_draw_glyph(main_center, main_id, 17.5, Color(UiKit.UI_BONE, 0.96))

	# 普攻按键徽章 [J]
	Lily.keycap(self, Vector2(main_center.x - 10.0, main_center.y + 20.0), "J", sans, 9, true)

	# 连接主武器与三技能槽的细银弧线
	draw_line(Vector2(main_center.x + 28.0, main_center.y), Vector2(118.0, main_center.y), Color(UiKit.UI_BONE, 0.24), 1.0, true)
	Lily.diamond(self, Vector2(105.0, main_center.y), 2.5, 2.5, Color(UiKit.UI_GOLD, 0.65))

	# 三个专属战斗技能槽（终焉之莉莉丝三灵技槽布局）
	var skill_y := main_center.y + 4.0
	var skill_xs := [136.0, 192.0, 248.0]
	var cooldown_ratio := _sub_cooldown_ratio()
	for i in Game.SKILL_SLOTS:
		var sc := Vector2(skill_xs[i], skill_y - (4.0 if i == 1 else 0.0))
		var sid: StringName = row[1 + i]
		var is_active := Game.sub_index == i
		_draw_skill_slot(sc, 20.0, sid, is_active, _SKILL_KEYS[i], cooldown_ratio if is_active else 1.0)
		if i < Game.SKILL_SLOTS - 1:
			draw_line(Vector2(sc.x + 21.0, skill_y), Vector2(skill_xs[i + 1] - 21.0, skill_y), Color(UiKit.UI_BONE, 0.14), 1.0, true)

	# 当前武器名称 + 普攻标注
	var weapon_title := main_data.display_name if main_data != null else "未装备武器"
	_ink(font, Vector2(280.0, base_y - 62.0), weapon_title, 15, Color(UiKit.UI_BONE, 0.92))
	var i_key := Lily.keycap(self, Vector2(280.0, base_y - 52.0), "I", sans, 8, true)
	_ink(sans, Vector2(286.0 + i_key, base_y - 42.0), "施放战技", 10, Color(UiKit.UI_MIST, 0.58))


func _draw_skill_slot(center: Vector2, radius: float, id: StringName, active: bool, key_label: String, ready_ratio: float) -> void:
	var sans := UiKit.font(500)
	var data := SpiritCatalog.get_spirit(id) if id != &"" else null
	var accent := UiKit.UI_GOLD_WARM if active else UiKit.UI_MIST
	if data != null and active:
		accent = UiKit.UI_BLOOD.lerp(UiKit.UI_GOLD_WARM, 0.55)
	Lily.medallion(self, center, radius, active and data != null, accent, true)

	# 冷却进度弧
	if data != null and ready_ratio < 0.995:
		draw_arc(center, radius - 2.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(ready_ratio, 0.0, 1.0), 32, Color(UiKit.UI_GOLD_WARM, 0.72), 2.0, true)

	if data != null:
		var left := Game.spirit_uses_left(id)
		var depleted := left == 0
		var icon_col := Color(UiKit.UI_BONE, 0.34 if depleted else (0.96 if active else 0.74))
		_draw_glyph(center, id, radius * 0.68, icon_col)
		# 右上角次数小徽章
		if left >= 0:
			var badge := Vector2(center.x + radius * 0.68, center.y - radius * 0.68)
			draw_circle(badge, 7.5, Color(UiKit.UI_OBSIDIAN, 0.90))
			Lily.ring(self, badge, 7.5, Color(UiKit.UI_BLOOD if depleted else UiKit.UI_GOLD, 0.62), 1.0)
			var u_str := str(left)
			var uw := sans.get_string_size(u_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			draw_string(sans, badge + Vector2(-uw * 0.5, 3.2), u_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(UiKit.UI_BLOOD if depleted else UiKit.UI_BONE, 0.92))
	else:
		# 空技能槽：极简菱形虚印
		Lily.diamond(self, center, 4.2, 4.2, Color(0, 0, 0, 0), Color(UiKit.UI_MIST, 0.24), 1.0)

	# 下方按键小徽章
	Lily.keycap(self, Vector2(center.x - 10.0, center.y + radius - 4.0), key_label, sans, 8, active and data != null)


func _draw_glyph(center: Vector2, id: StringName, span: float, ink: Color) -> void:
	match id:
		&"knife":
			var s := span / 15.0
			var blade := PackedVector2Array([
				center + Vector2(0, -14.5) * s,
				center + Vector2(2.6, 1.5) * s,
				center + Vector2(-2.6, 1.5) * s,
			])
			draw_colored_polygon(blade, ink)
			draw_line(center + Vector2(-6.5, 2.5) * s, center + Vector2(6.5, 2.5) * s, ink, 1.25, true)
			draw_line(center + Vector2(0.0, 2.5) * s, center + Vector2(0.0, 11.5) * s, ink, 1.6, true)
		&"shovel":
			var s := span / 15.0
			draw_line(center + Vector2(0, -12.0) * s, center + Vector2(0, 5.0) * s, ink, 1.8, true)
			draw_line(center + Vector2(-4.5, -10.0) * s, center + Vector2(4.5, -10.0) * s, ink, 1.4, true)
			var head := PackedVector2Array([
				center + Vector2(-5.5, 4.5) * s,
				center + Vector2(5.5, 4.5) * s,
				center + Vector2(3.2, 13.0) * s,
				center + Vector2(-3.2, 13.0) * s,
			])
			draw_colored_polygon(head, Color(ink, 0.35))
			draw_polyline(PackedVector2Array([head[0], head[1], head[2], head[3], head[0]]), ink, 1.2, true)
		&"withered_edge":
			draw_arc(center + Vector2(-2.0, 2.0), span * 0.72, -1.0, 2.1, 20, ink, 1.7, true)
			draw_line(center + Vector2(-span * 0.55, span * 0.45), center + Vector2(span * 0.62, -span * 0.52), Color(UiKit.UI_GOLD_WARM, ink.a * 0.9), 1.3, true)
		&"lantern_wisp":
			draw_circle(center, span * 0.24, Color(Palette.SPIRIT, ink.a))
			draw_arc(center, span * 0.52, -0.7, 2.4, 18, ink, 1.3, true)
			for i in 4:
				var a := float(i) * PI * 0.5 + 0.45
				draw_line(center + Vector2.from_angle(a) * span * 0.58, center + Vector2.from_angle(a) * span * 0.85, Color(Palette.SPIRIT, ink.a * 0.72), 1.1, true)
		&"ash_veil":
			draw_arc(center, span * 0.62, PI * 0.15, PI * 1.65, 22, Color(Palette.WITHER.lerp(UiKit.UI_BONE, 0.45), ink.a), 1.4, true)
			Lily.diamond(self, center, span * 0.32, span * 0.32, Color(Palette.WITHER, ink.a * 0.45), ink, 1.0)
		_:
			if id != &"":
				Lily.star(self, center, span * 0.45, ink)


# ---------------------------------------------------------------- 房间名 / 通知 / 提示

func _draw_place() -> void:
	if _place == "" or _place_left <= 0.0:
		return
	var elapsed := _place_total - _place_left
	var fade_in := clampf(elapsed / 0.55, 0.0, 1.0)
	var fade_out := clampf(_place_left / 1.4, 0.0, 1.0)
	var alpha := fade_in * fade_out
	var font := UiKit.serif(300)
	var font_size := 28
	var gap := 8.0
	var width := Lily.tracked_width(font, _place, font_size, gap)
	var cx := _ls().x * 0.5
	# 房间名不再垫一条黑带：字 + 分隔线直接落在画面上
	_ink_tracked(font, Vector2(cx - width * 0.5, 94.0), _place, font_size, Color(UiKit.UI_BONE, 0.96 * alpha), gap)
	Lily.filigree_rule(self, Vector2(cx, 110.0), clampf(width * 0.56, 56.0, 140.0), Color(UiKit.UI_BONE, 0.42 * alpha), Color(UiKit.UI_BLOOD, 0.72 * alpha))


func _draw_toast() -> void:
	if _toast == "" or _toast_left <= 0.0:
		return
	var alpha := clampf(_toast_left / 0.75, 0.0, 1.0)
	var font := UiKit.serif(300)
	var text_size := font.get_string_size(_toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	var cx := _ls().x * 0.5
	var y := _ls().y - 166.0
	var pill := Rect2(cx - text_size.x * 0.5 - 24.0, y - 20.0, text_size.x + 48.0, 30.0)
	# 通知条只留上下两道细金线（撤掉原来的深色药丸底）
	draw_line(pill.position, Vector2(pill.end.x, pill.position.y), Color(UiKit.UI_GOLD, 0.34 * alpha), 1.0, true)
	draw_line(Vector2(pill.position.x, pill.end.y), pill.end, Color(UiKit.UI_GOLD, 0.34 * alpha), 1.0, true)
	_ink(font, Vector2(cx - text_size.x * 0.5, y), _toast, 16, Color(UiKit.UI_BONE, 0.94 * alpha))


func _draw_prompt() -> void:
	if prompt == "":
		return
	var font := UiKit.serif(300)
	var sans := UiKit.font(500)
	var text_size := font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
	var cx := _ls().x * 0.5
	var y := _ls().y - 120.0
	var total_w := 26.0 + text_size.x + 34.0
	var box := Rect2(cx - total_w * 0.5, y - 20.0, total_w, 30.0)
	# 交互提示只留线框 + 两端菱饰（不再垫黑底）
	UiKit.frame(self, box, Color(UiKit.UI_BONE, 0.24), 1.0)
	Lily.diamond(self, Vector2(box.position.x, box.get_center().y), 3.0, 3.0, Color(UiKit.UI_BLOOD, 0.85))
	Lily.diamond(self, Vector2(box.end.x, box.get_center().y), 3.0, 3.0, Color(UiKit.UI_BLOOD, 0.85))
	var kw := Lily.keycap(self, Vector2(box.position.x + 10.0, box.position.y + 5.0), "F", sans, 9, true)
	_ink(font, Vector2(box.position.x + 18.0 + kw, y), prompt, 15, Color(UiKit.UI_BONE, 0.94))


func _draw_hint() -> void:
	if _hint_left <= 0.0:
		return
	var alpha := clampf(_hint_left / 2.2, 0.0, 0.62)
	var sans := UiKit.font(500)
	var text := "A/D 移动   W 跳跃   空格 冲刺   J 普攻   1/2/3 选技   I 施放   Q 换武器   R 余温   F 交互   M 地图   Esc 菜单"
	var text_size := sans.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	var rx := _ls().x - text_size.x - 24.0
	_ink(sans, Vector2(rx, _ls().y - 21.0), text, 11, Color(UiKit.UI_MIST, alpha))


# ---------------------------------------------------------------- 右上：哥特小地图

func _draw_minimap() -> void:
	var focus := Chart.resolve(Game.chart_focus())
	var box := Rect2(Vector2(_ls().x - 18.0 - _MAP.x, 16.0), _MAP)
	# 小地图不垫黑底：房间自己带半透明填充，外框保持哥特线
	Chart.paint_minimap(self, box.grow(-2.0), focus)
	Lily.gothic_frame(self, box, Color(UiKit.UI_BONE, 0.24), Color(UiKit.UI_GOLD, 0.56), 12.0)

	# 小地图底栏：当前区域名 + [M] 提示
	var bar := Rect2(box.position.x, box.end.y + 4.0, box.size.x, 22.0)
	draw_line(Vector2(bar.position.x, bar.end.y), Vector2(bar.end.x, bar.end.y), Color(UiKit.UI_BONE, 0.14), 1.0, true)
	var room_name := Chart.display_name(focus)
	if room_name == "":
		room_name = "不查小镇"
	_ink(UiKit.serif(300), Vector2(bar.position.x + 8.0, bar.position.y + 15.0), room_name, 12, Color(UiKit.UI_BONE, 0.84))
	var sans := UiKit.font(500)
	var map_tag := "地图"
	var mw := sans.get_string_size(map_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	_ink(sans, Vector2(bar.end.x - mw - 6.0, bar.position.y + 14.5), map_tag, 10, Color(UiKit.UI_MIST, 0.58))
	Lily.keycap(self, Vector2(bar.end.x - mw - 30.0, bar.position.y + 2.0), "M", sans, 8, false)


func _sub_cooldown_ratio() -> float:
	var data := SpiritCatalog.get_spirit(Game.active_sub())
	if data == null or data.cooldown <= 0.0:
		return 1.0
	var player := get_tree().get_first_node_in_group("player")
	var left := 0.0
	if player != null and "spirit_cooldown" in player:
		left = float(player.spirit_cooldown)
	return clampf(1.0 - left / data.cooldown, 0.0, 1.0)


func _arc_ratio() -> float:
	if Game.has_flag(&"chapter"):
		var need := Game.xp_to_next()
		return 0.0 if need <= 0 else clampf(float(Game.xp) / float(need), 0.0, 1.0)
	return _sub_cooldown_ratio()


func _spirit_name() -> String:
	var data := SpiritCatalog.get_spirit(Game.equipped_spirit())
	return data.display_name if data else ""
