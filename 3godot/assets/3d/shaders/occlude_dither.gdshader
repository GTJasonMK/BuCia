shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(0.78, 0.82, 0.88, 1.0);
uniform float uv_scale = 0.50;
uniform vec3 player_pos = vec3(0.0);
// 这面墙自己的范围。人走进这个范围（横版 Z 锁死，所以用 X/Y 判断在不在屋里）后，整面墙一起虚化。
uniform vec2 wall_x = vec2(-4.0, 4.0);
uniform vec2 wall_y = vec2(-2.0, 4.0);
uniform float inside_pad = 0.35;
uniform float fade = 1.0;

varying vec3 w_pos;
varying vec3 w_nrm;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(w_nrm);
	vec3 w = n / max(n.x + n.y + n.z, 0.001);
	vec3 p = w_pos * uv_scale;
	vec3 alb = texture(tex_albedo, p.zy).rgb * w.x
		+ texture(tex_albedo, p.xz).rgb * w.y
		+ texture(tex_albedo, p.xy).rgb * w.z;
	ALBEDO = alb * tint.rgb;
	ROUGHNESS = 0.90;
	SPECULAR = 0.28;

	float behind = step(player_pos.z + 0.04, w_pos.z);
	float x0 = wall_x.x - inside_pad;
	float x1 = wall_x.y + inside_pad;
	float y0 = wall_y.x - 0.35;
	float y1 = wall_y.y + 0.25;
	float inside_x = smoothstep(x0 - 0.18, x0 + 0.12, player_pos.x)
		* (1.0 - smoothstep(x1 - 0.12, x1 + 0.18, player_pos.x));
	float inside_y = step(y0, player_pos.y) * step(player_pos.y, y1);
	float cover = behind * inside_x * inside_y * fade;

	int bx = int(mod(floor(FRAGCOORD.x), 4.0));
	int by = int(mod(floor(FRAGCOORD.y), 4.0));
	float bayer = float(bx * 4 + by) / 16.0;
	if (cover > 0.08 && bayer > mix(1.02, 0.12, cover)) {
		discard;
	}
}
