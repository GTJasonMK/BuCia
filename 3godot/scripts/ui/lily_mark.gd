class_name LilyMark
extends Object
## 终焉之莉莉的界面零件：细线、菱形花瓣、圆环、一朵四瓣的标记。


static func petal(canvas: CanvasItem, origin: Vector2, filled: bool, tint: Color) -> void:
	var pts := PackedVector2Array([
		origin,
		origin + Vector2(4.4, 7.0),
		origin + Vector2(0.0, 16.0),
		origin + Vector2(-4.4, 7.0),
	])
	if filled:
		canvas.draw_colored_polygon(pts, Color(tint, 0.16))
		var tight := PackedVector2Array([
			origin + Vector2(0, 1.2),
			origin + Vector2(3.1, 7.0),
			origin + Vector2(0, 14.6),
			origin + Vector2(-3.1, 7.0),
		])
		canvas.draw_colored_polygon(tight, tint)
		canvas.draw_line(tight[0], tight[2], Color(1, 1, 1, 0.42), 1.0, true)
	else:
		var ink := Color(Palette.MIST, 0.42)
		for i in 4:
			canvas.draw_line(pts[i], pts[(i + 1) % 4], ink, 1.0, true)


static func star(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var ang := -PI * 0.5 + float(i) * PI * 0.25
		var reach := radius if i % 2 == 0 else radius * 0.36
		pts.append(center + Vector2.from_angle(ang) * reach)
	canvas.draw_colored_polygon(pts, color)


static func flower(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	for i in 4:
		var dir := Vector2.from_angle(float(i) * PI * 0.5 - PI * 0.5)
		var side := Vector2(-dir.y, dir.x)
		var tip := center + dir * radius
		var waist := center + dir * radius * 0.28
		canvas.draw_colored_polygon(PackedVector2Array([
			waist + side * radius * 0.28,
			tip,
			waist - side * radius * 0.28,
		]), color)
	canvas.draw_circle(center, maxf(radius * 0.16, 1.2), color)


static func rule(canvas: CanvasItem, center: Vector2, half: float, color: Color) -> void:
	canvas.draw_line(center + Vector2(-half, 0), center + Vector2(-7, 0), color, 1.0, true)
	canvas.draw_line(center + Vector2(7, 0), center + Vector2(half, 0), color, 1.0, true)
	flower(canvas, center, 4.2, Color(Palette.LILY, 0.88))


static func ring(canvas: CanvasItem, center: Vector2, radius: float, color: Color, width: float) -> void:
	canvas.draw_arc(center, radius, 0.0, TAU, 72, color, width, true)


static func tracked(canvas: CanvasItem, font: Font, baseline: Vector2, text: String, size: int, color: Color, gap: float) -> float:
	var x := baseline.x
	for i in text.length():
		var ch := text.substr(i, 1)
		canvas.draw_string(font, Vector2(x, baseline.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + gap
	return x


static func tracked_width(font: Font, text: String, size: int, gap: float) -> float:
	var width := 0.0
	for i in text.length():
		width += font.get_string_size(text.substr(i, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if i < text.length() - 1:
			width += gap
	return width


static func diamond(canvas: CanvasItem, center: Vector2, rx: float, ry: float, fill: Color, stroke := Color(0, 0, 0, 0), stroke_w := 1.0) -> void:
	var pts := PackedVector2Array([
		center + Vector2(0.0, -ry),
		center + Vector2(rx, 0.0),
		center + Vector2(0.0, ry),
		center + Vector2(-rx, 0.0),
	])
	if fill.a > 0.001:
		canvas.draw_colored_polygon(pts, fill)
	if stroke.a > 0.001:
		var loop := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
		canvas.draw_polyline(loop, stroke, stroke_w, true)


static func gothic_frame(canvas: CanvasItem, rect: Rect2, line_color: Color, accent_color: Color, corner_arm := 16.0) -> void:
	canvas.draw_rect(rect, line_color, false, 1.0)
	if rect.size.x > 24.0 and rect.size.y > 24.0:
		canvas.draw_rect(rect.grow(-4.0), Color(line_color.r, line_color.g, line_color.b, line_color.a * 0.42), false, 1.0)
	var arm := minf(corner_arm, minf(rect.size.x, rect.size.y) * 0.25)
	var corners := [
		[rect.position, Vector2(1.0, 1.0)],
		[Vector2(rect.end.x, rect.position.y), Vector2(-1.0, 1.0)],
		[Vector2(rect.position.x, rect.end.y), Vector2(1.0, -1.0)],
		[rect.end, Vector2(-1.0, -1.0)],
	]
	for item in corners:
		var at: Vector2 = item[0]
		var dir: Vector2 = item[1]
		canvas.draw_line(at, at + Vector2(arm * dir.x, 0.0), accent_color, 1.3, true)
		canvas.draw_line(at, at + Vector2(0.0, arm * dir.y), accent_color, 1.3, true)
		diamond(canvas, at + Vector2(4.0 * dir.x, 4.0 * dir.y), 2.0, 2.0, Color(accent_color, accent_color.a * 0.72))


static func filigree_rule(canvas: CanvasItem, center: Vector2, half_w: float, line_color: Color, accent_color: Color) -> void:
	var gap := 10.0
	if half_w > gap + 4.0:
		canvas.draw_line(center + Vector2(-half_w, 0.0), center + Vector2(-gap, 0.0), line_color, 1.0, true)
		canvas.draw_line(center + Vector2(gap, 0.0), center + Vector2(half_w, 0.0), line_color, 1.0, true)
		canvas.draw_line(center + Vector2(-half_w * 0.55, 0.0), center + Vector2(-gap, 0.0), Color(accent_color, accent_color.a * 0.45), 1.0, true)
		canvas.draw_line(center + Vector2(gap, 0.0), center + Vector2(half_w * 0.55, 0.0), Color(accent_color, accent_color.a * 0.45), 1.0, true)
		diamond(canvas, center + Vector2(-half_w, 0.0), 2.2, 2.2, Color(line_color, line_color.a * 0.85))
		diamond(canvas, center + Vector2(half_w, 0.0), 2.2, 2.2, Color(line_color, line_color.a * 0.85))
	diamond(canvas, center, 4.4, 4.4, Color(accent_color, accent_color.a * 0.25), accent_color, 1.0)
	diamond(canvas, center, 1.8, 1.8, accent_color)


static func medallion(canvas: CanvasItem, center: Vector2, radius: float, active: bool, accent: Color, filled := true) -> void:
	if filled:
		# 盘面只留一层很薄的暗色（原来是 0.82/0.66 的实心黑盘）
		canvas.draw_circle(center, radius, Color(0.032, 0.038, 0.048, 0.50 if active else 0.32))
	if active:
		canvas.draw_circle(center, radius + 5.5, Color(accent.r, accent.g, accent.b, 0.065))
		canvas.draw_circle(center, radius + 2.5, Color(accent.r, accent.g, accent.b, 0.11))
	var rim := Color(0.925, 0.918, 0.902, 0.92 if active else 0.36)
	var inner_rim := Color(accent.r, accent.g, accent.b, 0.68 if active else 0.22)
	ring(canvas, center, radius, rim, 1.35 if active else 1.0)
	ring(canvas, center, radius * 0.82, inner_rim, 1.0)
	var tick_in := radius * 0.84
	var tick_out := radius + (3.2 if active else 1.8)
	for i in 4:
		var ang := float(i) * PI * 0.5
		var dir := Vector2.from_angle(ang)
		canvas.draw_line(center + dir * tick_in, center + dir * tick_out, Color(rim, 0.72 if active else 0.28), 1.0, true)
	if active:
		diamond(canvas, center + Vector2(0.0, -radius), 2.8, 2.8, accent)
		diamond(canvas, center + Vector2(0.0, radius), 2.4, 2.4, Color(rim, 0.85))


static func keycap(canvas: CanvasItem, top_left: Vector2, text: String, font: Font, font_size := 10, active := false) -> float:
	var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var w := maxf(ts.x + 12.0, 20.0)
	var h := float(font_size) + 8.0
	var rect := Rect2(top_left, Vector2(w, h))
	canvas.draw_rect(rect, Color(0.045, 0.052, 0.064, 0.46 if active else 0.30), true)
	var border := Color(0.845, 0.765, 0.585, 0.78) if active else Color(0.925, 0.918, 0.902, 0.44)
	canvas.draw_rect(rect, border, false, 1.0)
	canvas.draw_line(rect.position + Vector2(2.0, 1.0), Vector2(rect.end.x - 2.0, rect.position.y + 1.0), Color(1.0, 1.0, 1.0, 0.14), 1.0, true)
	var tx := rect.position.x + (w - ts.x) * 0.5
	var ty := rect.position.y + h * 0.5 + float(font_size) * 0.36
	canvas.draw_string(font, Vector2(tx, ty), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.95, 0.93, 0.88, 0.98 if active else 0.90))
	return w


static func warmth_vessel(canvas: CanvasItem, center: Vector2, lit: bool, pulse := 1.0) -> void:
	if lit:
		canvas.draw_circle(center, 9.5, Color(0.86, 0.72, 0.44, 0.10 * pulse))
		canvas.draw_circle(center, 6.2, Color(0.62, 0.16, 0.16, 0.16 * pulse))
		diamond(canvas, center, 5.2, 6.8, Color(0.86, 0.76, 0.55, 0.24), Color(0.93, 0.88, 0.76, 0.85), 1.05)
		diamond(canvas, center, 2.7, 3.8, Color(0.97, 0.91, 0.76, 0.95 * pulse))
		canvas.draw_circle(center + Vector2(0.0, -0.5), 1.3, Color(1.0, 0.98, 0.92, 0.98))
	else:
		diamond(canvas, center, 4.8, 6.2, Color(0.05, 0.055, 0.065, 0.55), Color(0.66, 0.67, 0.70, 0.26), 1.0)
		diamond(canvas, center, 1.4, 2.0, Color(0.55, 0.56, 0.60, 0.18))
