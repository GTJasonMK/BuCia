shader_type canvas_item;
render_mode blend_mix, unshaded;

void fragment() {
	vec2 p = UV - vec2(0.5, 0.46);
	float vig = smoothstep(0.18, 0.92, length(p * vec2(1.02, 1.22)));
	float column = smoothstep(0.30, 0.02, abs(UV.x - 0.5));
	float band = smoothstep(0.10, 0.28, UV.y) * smoothstep(0.92, 0.58, UV.y);
	float edge = smoothstep(0.12, 0.0, UV.y) + smoothstep(0.88, 1.0, UV.y);
	float alpha = vig * 0.48 + column * band * 0.16 + edge * 0.18;
	COLOR = vec4(0.018, 0.020, 0.026, clamp(alpha, 0.0, 0.78));
}
