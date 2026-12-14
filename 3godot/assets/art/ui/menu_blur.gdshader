shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float blur_pixels : hint_range(0.0, 12.0) = 2.4;
uniform float veil_alpha : hint_range(0.0, 0.9) = 0.46;
uniform vec4 veil_color : source_color = vec4(0.055, 0.062, 0.068, 1.0);
uniform float grayscale_amount : hint_range(0.0, 1.0) = 0.52;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE * blur_pixels;

	vec3 col = texture(screen_texture, uv).rgb * 0.16;
	col += texture(screen_texture, uv + vec2(px.x, 0.0)).rgb * 0.10;
	col += texture(screen_texture, uv - vec2(px.x, 0.0)).rgb * 0.10;
	col += texture(screen_texture, uv + vec2(0.0, px.y)).rgb * 0.10;
	col += texture(screen_texture, uv - vec2(0.0, px.y)).rgb * 0.10;
	col += texture(screen_texture, uv + vec2(px.x, px.y) * 0.72).rgb * 0.07;
	col += texture(screen_texture, uv + vec2(-px.x, px.y) * 0.72).rgb * 0.07;
	col += texture(screen_texture, uv + vec2(px.x, -px.y) * 0.72).rgb * 0.07;
	col += texture(screen_texture, uv + vec2(-px.x, -px.y) * 0.72).rgb * 0.07;
	col += texture(screen_texture, uv + vec2(px.x, 0.0) * 2.1).rgb * 0.04;
	col += texture(screen_texture, uv - vec2(px.x, 0.0) * 2.1).rgb * 0.04;
	col += texture(screen_texture, uv + vec2(0.0, px.y) * 2.1).rgb * 0.04;
	col += texture(screen_texture, uv - vec2(0.0, px.y) * 2.1).rgb * 0.04;

	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(luma), grayscale_amount);
	col *= vec3(0.84, 0.88, 0.95);

	vec2 edge = uv - 0.5;
	float vignette = smoothstep(0.24, 0.78, length(edge * vec2(0.86, 1.0)));
	col *= 1.0 - vignette * 0.42;

	float grain = hash(floor(uv * vec2(1920.0, 1080.0))) - 0.5;
	col += grain * 0.010;

	col = mix(col, veil_color.rgb, veil_alpha);
	COLOR = vec4(col, 1.0);
}
