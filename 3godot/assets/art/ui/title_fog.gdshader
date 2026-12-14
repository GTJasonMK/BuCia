shader_type canvas_item;
render_mode blend_mix, unshaded;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float amp = 0.62;
	for (int i = 0; i < 3; i++) {
		value += noise(p) * amp;
		p = p * 2.07 + vec2(13.7, 7.1);
		amp *= 0.52;
	}
	return value;
}

void fragment() {
	vec2 uv = UV;
	float slow = TIME * 0.006;
	float broad = fbm(uv * vec2(1.9, 1.15) + vec2(slow, 0.0));
	float thin = noise(uv * vec2(4.6, 0.78) + vec2(-TIME * 0.012, 2.7));
	float fog = smoothstep(0.34, 0.82, broad * 0.62 + thin * 0.38);
	fog *= smoothstep(0.02, 0.34, uv.y);
	fog *= 1.0 - smoothstep(0.76, 1.0, uv.y) * 0.32;
	float horizon = smoothstep(0.55, 0.92, uv.y) * (1.0 - smoothstep(0.9, 1.0, uv.y));
	vec3 tint = mix(vec3(0.68, 0.72, 0.76), vec3(0.42, 0.48, 0.54), horizon);
	COLOR = vec4(tint, fog * 0.19 + horizon * 0.035);
}
