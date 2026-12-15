shader_type canvas_item;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(tex.rgb, vec3(luma * 0.34, luma * 0.37, luma * 0.43), 0.90);
	col *= vec3(0.82, 0.84, 0.86);
	float low = smoothstep(0.58, 0.98, UV.y);
	col = mix(col, vec3(0.040, 0.044, 0.048), low * 0.38);
	float high = smoothstep(0.48, 0.02, UV.y);
	col = mix(col, vec3(0.070, 0.078, 0.090), high * 0.16);
	float grain = fract(sin(dot(UV, vec2(1229.7, 911.3))) * 43758.5) - 0.5;
	col += grain * 0.010;
	COLOR = vec4(col * 0.82, tex.a);
}
