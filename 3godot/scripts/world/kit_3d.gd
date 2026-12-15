class_name Kit3D
extends RefCounted
## Poly Haven PBR / 空间着色器 / 程序化几何（倒角石块、拱顶、岩石、车削器皿、树干枝条）/ 粒子。
## 房屋和内饰走现成 glTF，不手搓家具。街上外景、进屋另切室内图；Bayer 只给同一切片的拐角遮挡。

const DITHER_SH := preload("res://assets/3d/shaders/occlude_dither.gdshader")
const PROP_DIR := "res://assets/3d/polyhaven/models/"

static var _dot: ImageTexture
static var _ramp_tex: ImageTexture
static var _tex_cache := {}
static var _rot_tex_cache := {}
static var _cellar_shader: Shader
static var _cellar_shader_open: Shader
static var _snow_shader: Shader
static var _snow_shader_open: Shader
static var _dither_mats: Array[ShaderMaterial] = []
static var _prop_cache := {}


# ---------------------------------------------------------------- 贴图与 PBR 材质

static func pbr(folder: String, stem: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	var diff := _find_diff(folder, stem)
	mat.albedo_texture = diff
	mat.normal_enabled = true
	mat.normal_texture = _tex("%s/%s_nor_gl_1k.jpg" % [folder, stem])
	mat.roughness_texture = _tex("%s/%s_rough_1k.jpg" % [folder, stem])
	mat.ao_enabled = true
	mat.ao_texture = _tex("%s/%s_ao_1k.jpg" % [folder, stem])
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_triplanar_sharpness = 4.0
	mat.uv1_scale = Vector3(0.35, 0.35, 0.35)
	return mat


## 完整分级 PBR：当 rot90=true 时，同步旋转 albedo / normal / roughness / ao 四张贴图，
## 彻底避免"漫反射横纹、法线竖纹"导致的塑料假质感。
## roughness 保持在 (0, 1] 合法区间，保留贴图微表面对比；specular 回到物理合理的 0.32~0.50。
static func pbr_graded(folder: String, stem: String, uv: float, tint: Color, sat := 1.0, rot90 := false, specular := 0.36, rough := 0.90) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	var diff := _find_diff(folder, stem)
	var nor := _tex("%s/%s_nor_gl_1k.jpg" % [folder, stem])
	var rgh := _tex("%s/%s_rough_1k.jpg" % [folder, stem])
	var ao := _tex("%s/%s_ao_1k.jpg" % [folder, stem])
	if sat != 1.0 or rot90:
		diff = _grade_tex(diff, sat, rot90)
	if rot90:
		nor = _grade_tex(nor, 1.0, true)
		rgh = _grade_tex(rgh, 1.0, true)
		ao = _grade_tex(ao, 1.0, true)
	mat.albedo_texture = diff
	mat.albedo_color = tint
	if nor != null:
		mat.normal_enabled = true
		mat.normal_texture = nor
		mat.normal_scale = 1.15
	if rgh != null:
		mat.roughness_texture = rgh
	if ao != null:
		mat.ao_enabled = true
		mat.ao_texture = ao
		mat.ao_light_affect = 0.65
	mat.metallic_specular = clampf(specular, 0.05, 1.0)
	mat.roughness = clampf(rough, 0.05, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_triplanar_sharpness = 4.5
	mat.uv1_scale = Vector3(uv, uv, uv)
	return mat


static func _find_diff(folder: String, stem: String) -> Texture2D:
	for suffix in ["_diff_1k.jpg", "_diffuse_1k.jpg", "_col_01_1k.jpg", "_col_1k.jpg"]:
		var t := _tex("%s/%s%s" % [folder, stem, suffix])
		if t != null:
			return t
	return null


static func _tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var imported := load(path) as Texture2D
		if imported != null:
			_tex_cache[path] = imported
			return imported
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null:
			img.generate_mipmaps()
			var it := ImageTexture.create_from_image(img)
			_tex_cache[path] = it
			return it
	return null


static func _grade_tex(tex: Texture2D, sat: float, rot90: bool) -> Texture2D:
	if tex == null:
		return null
	var key := "%s|%.2f|%s" % [str(tex.get_rid()), sat, str(rot90)]
	if _rot_tex_cache.has(key):
		return _rot_tex_cache[key] as Texture2D
	var img := tex.get_image()
	if img == null:
		return tex
	img = img.duplicate()
	if rot90:
		img.rotate_90(ClockDirection.CLOCKWISE)
	if not is_equal_approx(sat, 1.0):
		img.adjust_bcs(1.0, 1.0, sat)
	img.generate_mipmaps()
	var out := ImageTexture.create_from_image(img)
	_rot_tex_cache[key] = out
	return out


# ---------------------------------------------------------------- 空间三平面混合着色器
#
# 解决"积木贴平铺墙纸"的核心：
# 1. 地窖风化着色器：世界坐标宏观明暗变化（破除平铺感） + 底部湿气泛潮高光 + 顶缘微磨亮；
# 2. 雪原覆雪着色器：世界坐标法线朝上(+Y)与风化噪声自然积雪，不再在石头顶上硬贴白方块！

static func _get_cellar_shader(open_shell := false) -> Shader:
	if open_shell and _cellar_shader_open != null:
		return _cellar_shader_open
	if not open_shell and _cellar_shader != null:
		return _cellar_shader
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, CULL_MODE, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_normal : hint_roughness_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rough : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_ao : filter_linear_mipmap, repeat_enable;

uniform float uv_scale = 0.45;
uniform vec4 tint : source_color = vec4(0.85, 0.89, 0.94, 1.0);
uniform float rough_mult = 0.90;
uniform float spec_val = 0.36;
uniform float normal_str = 1.25;
uniform float damp_height = 0.85;
uniform float damp_strength = 0.48;
uniform vec3 moss_tint : source_color = vec3(0.24, 0.30, 0.27);
uniform float moss_amount = 0.14;
uniform float macro_contrast = 0.22;

varying vec3 w_pos;
varying vec3 w_nrm;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash3(i + vec3(0,0,0)), hash3(i + vec3(1,0,0)), f.x),
			mix(hash3(i + vec3(0,1,0)), hash3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0,0,1)), hash3(i + vec3(1,0,1)), f.x),
			mix(hash3(i + vec3(0,1,1)), hash3(i + vec3(1,1,1)), f.x), f.y),
		f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	v += 0.55 * noise3(p);
	v += 0.30 * noise3(p * 2.13 + vec3(4.1, 1.7, 2.9));
	v += 0.15 * noise3(p * 4.47 + vec3(9.2, 5.4, 1.3));
	return v;
}

vec4 tri_sample(sampler2D t, vec3 p, vec3 w) {
	vec4 x_s = texture(t, p.zy);
	vec4 y_s = texture(t, p.xz);
	vec4 z_s = texture(t, p.xy);
	return x_s * w.x + y_s * w.y + z_s * w.z;
}

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(w_nrm);
	vec3 w = pow(n, vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	vec3 p = w_pos * uv_scale;

	vec3 alb = tri_sample(tex_albedo, p, w).rgb * tint.rgb;
	vec3 nrm_tex = tri_sample(tex_normal, p, w).rgb;
	float rgh = tri_sample(tex_rough, p, w).r * rough_mult;
	float ao_v = tri_sample(tex_ao, p, w).r;

	float macro = fbm(w_pos * 0.28);
	float fine = noise3(w_pos * 1.45);
	alb *= mix(1.0 - macro_contrast, 1.0 + macro_contrast * 0.75, macro);

	// 靠底湿气与苔痕：贴近 Y=0 地面与暗缝时变深、变润、微泛青苔
	float damp = (1.0 - smoothstep(-0.2, damp_height, w_pos.y)) * damp_strength;
	damp *= smoothstep(0.25, 0.85, macro * 0.75 + fine * 0.35);
	alb = mix(alb, alb * 0.62, damp);
	float moss_mask = smoothstep(0.56, 0.82, macro * 0.65 + fine * 0.45) * moss_amount * (0.4 + 0.6 * clamp(w_nrm.y + 0.3, 0.0, 1.0));
	alb = mix(alb, moss_tint, moss_mask);

	// 站立顶面微磨损提亮（让平台顶沿不用贴假亮条也能被读出）
	float top_wear = smoothstep(0.65, 0.92, w_nrm.y) * smoothstep(0.35, 0.8, fine);
	alb = mix(alb, alb * 1.18 + vec3(0.025, 0.03, 0.035), top_wear * 0.45);

	ALBEDO = alb;
	NORMAL_MAP = nrm_tex;
	NORMAL_MAP_DEPTH = normal_str;
	ROUGHNESS = clamp(mix(rgh, 0.34, damp * 0.85) + (macro - 0.5) * 0.10, 0.18, 0.98);
	SPECULAR = mix(spec_val, 0.56, damp);
	AO = mix(1.0, ao_v, 0.72);
	AO_LIGHT_AFFECT = 0.65;
}
""".replace("CULL_MODE", "cull_disabled" if open_shell else "cull_back")
	if open_shell:
		_cellar_shader_open = sh
	else:
		_cellar_shader = sh
	return sh


static func _get_snow_shader(open_shell := false) -> Shader:
	if open_shell and _snow_shader_open != null:
		return _snow_shader_open
	if not open_shell and _snow_shader != null:
		return _snow_shader
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, CULL_MODE, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_base : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_base_nor : hint_roughness_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_base_rough : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_base_ao : filter_linear_mipmap, repeat_enable;

uniform sampler2D tex_snow : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_snow_nor : hint_roughness_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_snow_rough : hint_roughness_r, filter_linear_mipmap, repeat_enable;

uniform float base_uv = 0.34;
uniform float snow_uv = 0.34;
uniform vec4 base_tint : source_color = vec4(0.68, 0.74, 0.82, 1.0);
uniform vec4 snow_tint : source_color = vec4(0.95, 0.98, 1.06, 1.0);
uniform float snow_threshold = 0.36;
uniform float snow_softness = 0.24;
uniform float snow_cover = 1.0;
uniform float base_rough = 0.90;
uniform float snow_rough = 0.78;
uniform float normal_str = 1.25;

varying vec3 w_pos;
varying vec3 w_nrm;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash3(i + vec3(0,0,0)), hash3(i + vec3(1,0,0)), f.x),
			mix(hash3(i + vec3(0,1,0)), hash3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0,0,1)), hash3(i + vec3(1,0,1)), f.x),
			mix(hash3(i + vec3(0,1,1)), hash3(i + vec3(1,1,1)), f.x), f.y),
		f.z);
}

vec4 tri_sample(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(w_nrm);
	vec3 w = pow(n, vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);

	vec3 pb = w_pos * base_uv;
	vec3 ps = w_pos * snow_uv;

	vec3 b_alb = tri_sample(tex_base, pb, w).rgb * base_tint.rgb;
	vec3 b_nor = tri_sample(tex_base_nor, pb, w).rgb;
	float b_rgh = tri_sample(tex_base_rough, pb, w).r * base_rough;
	float b_ao = tri_sample(tex_base_ao, pb, w).r;

	vec3 s_alb = tri_sample(tex_snow, ps, w).rgb * snow_tint.rgb;
	vec3 s_nor = tri_sample(tex_snow_nor, ps, w).rgb;
	float s_rgh = tri_sample(tex_snow_rough, ps, w).r * snow_rough;

	float macro = noise3(w_pos * 0.42);
	float fine = noise3(w_pos * 2.40);
	b_alb *= mix(0.82, 1.12, macro);

	// 朝上/迎风面的自然积雪混合：边缘带碎雪碴，绝无硬矩形接缝
	float up_score = w_nrm.y + (macro - 0.5) * 0.45 + (fine - 0.5) * 0.22;
	float snow_mask = smoothstep(snow_threshold - snow_softness, snow_threshold + snow_softness, up_score) * snow_cover;

	// 雪微闪：高光微粒只在雪面上出现
	float sparkle = smoothstep(0.84, 0.98, noise3(w_pos * 18.0)) * snow_mask;

	ALBEDO = mix(b_alb, s_alb, snow_mask);
	NORMAL_MAP = mix(b_nor, s_nor, snow_mask);
	NORMAL_MAP_DEPTH = mix(normal_str, 0.95, snow_mask);
	ROUGHNESS = clamp(mix(b_rgh, s_rgh, snow_mask) - sparkle * 0.35, 0.16, 0.96);
	SPECULAR = mix(0.36, 0.52, snow_mask) + sparkle * 0.25;
	AO = mix(mix(1.0, b_ao, 0.72), 1.0, snow_mask * 0.65);
	AO_LIGHT_AFFECT = 0.65;
}
""".replace("CULL_MODE", "cull_disabled" if open_shell else "cull_back")
	if open_shell:
		_snow_shader_open = sh
	else:
		_snow_shader = sh
	return sh


static func cellar_mat(folder: String, stem: String, uv: float, tint: Color, sat := 1.0, damp_h := 0.85, damp_str := 0.48, moss := 0.14, rough := 0.90, open_shell := false) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _get_cellar_shader(open_shell)
	var diff := _find_diff(folder, stem)
	if not is_equal_approx(sat, 1.0):
		diff = _grade_tex(diff, sat, false)
	sm.set_shader_parameter("tex_albedo", diff)
	sm.set_shader_parameter("tex_normal", _tex("%s/%s_nor_gl_1k.jpg" % [folder, stem]))
	sm.set_shader_parameter("tex_rough", _tex("%s/%s_rough_1k.jpg" % [folder, stem]))
	sm.set_shader_parameter("tex_ao", _tex("%s/%s_ao_1k.jpg" % [folder, stem]))
	sm.set_shader_parameter("uv_scale", uv)
	sm.set_shader_parameter("tint", tint)
	sm.set_shader_parameter("rough_mult", rough)
	sm.set_shader_parameter("damp_height", damp_h)
	sm.set_shader_parameter("damp_strength", damp_str)
	sm.set_shader_parameter("moss_amount", moss)
	return sm


static func snow_capped_mat(base_folder: String, base_stem: String, base_uv: float, base_tint: Color, snow_folder: String, snow_stem: String, snow_tint: Color, cover := 1.0, threshold := 0.34, sat := 0.45, open_shell := false) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _get_snow_shader(open_shell)
	var diff := _find_diff(base_folder, base_stem)
	if not is_equal_approx(sat, 1.0):
		diff = _grade_tex(diff, sat, false)
	sm.set_shader_parameter("tex_base", diff)
	sm.set_shader_parameter("tex_base_nor", _tex("%s/%s_nor_gl_1k.jpg" % [base_folder, base_stem]))
	sm.set_shader_parameter("tex_base_rough", _tex("%s/%s_rough_1k.jpg" % [base_folder, base_stem]))
	sm.set_shader_parameter("tex_base_ao", _tex("%s/%s_ao_1k.jpg" % [base_folder, base_stem]))
	sm.set_shader_parameter("tex_snow", _find_diff(snow_folder, snow_stem))
	sm.set_shader_parameter("tex_snow_nor", _tex("%s/%s_nor_gl_1k.jpg" % [snow_folder, snow_stem]))
	sm.set_shader_parameter("tex_snow_rough", _tex("%s/%s_rough_1k.jpg" % [snow_folder, snow_stem]))
	sm.set_shader_parameter("base_uv", base_uv)
	sm.set_shader_parameter("snow_uv", 0.34)
	sm.set_shader_parameter("base_tint", base_tint)
	sm.set_shader_parameter("snow_tint", snow_tint)
	sm.set_shader_parameter("snow_cover", cover)
	sm.set_shader_parameter("snow_threshold", threshold)
	return sm


# ---------------------------------------------------------------- 环境 / 灯

static func environment(parent: Node3D, hdri: String, ambient: Color, ambient_energy: float, fog: Color, fog_density: float) -> WorldEnvironment:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky_mat := PanoramaSkyMaterial.new()
	if ResourceLoader.exists(hdri):
		sky_mat.panorama = load(hdri)
		var sky := Sky.new()
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = ambient_energy
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.02, 0.02, 0.03)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = ambient
		env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = fog
	env.fog_density = fog_density
	env.fog_aerial_perspective = 0.35
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.ssao_enabled = true
	world.environment = env
	parent.add_child(world)
	return world


static func moon(parent: Node3D, energy: float, color: Color, degrees: Vector3) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = degrees
	sun.light_color = color
	sun.light_energy = energy
	sun.shadow_enabled = true
	parent.add_child(sun)
	return sun


static func omni(parent: Node3D, at: Vector3, color: Color, energy: float, dist: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = dist
	light.shadow_enabled = true
	parent.add_child(light)
	return light


# ---------------------------------------------------------------- 程序化造型工具（去积木化）

## 倒角长方体：每条棱都有斜切倒角，能吃到高光边线，彻底摆脱"90度直角积木"观感。
static func bevel_box_mesh(size: Vector3, bevel := 0.035) -> ArrayMesh:
	var hx := maxf(size.x * 0.5, 0.005)
	var hy := maxf(size.y * 0.5, 0.005)
	var hz := maxf(size.z * 0.5, 0.005)
	var b := minf(bevel, minf(hx, minf(hy, hz)) * 0.35)
	if b < 0.003:
		var box := BoxMesh.new()
		box.size = size
		var st_b := SurfaceTool.new()
		st_b.create_from(box, 0)
		return st_b.commit()
	var ix := hx - b
	var iy := hy - b
	var iz := hz - b
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 6 个主面（内缩后的矩形）
	var faces := [
		# +X, -X
		[Vector3(hx, -iy, -iz), Vector3(hx, -iy, iz), Vector3(hx, iy, iz), Vector3(hx, iy, -iz)],
		[Vector3(-hx, -iy, iz), Vector3(-hx, -iy, -iz), Vector3(-hx, iy, -iz), Vector3(-hx, iy, iz)],
		# +Y, -Y
		[Vector3(-ix, hy, -iz), Vector3(ix, hy, -iz), Vector3(ix, hy, iz), Vector3(-ix, hy, iz)],
		[Vector3(-ix, -hy, iz), Vector3(ix, -hy, iz), Vector3(ix, -hy, -iz), Vector3(-ix, -hy, -iz)],
		# +Z, -Z
		[Vector3(-ix, -iy, hz), Vector3(-ix, iy, hz), Vector3(ix, iy, hz), Vector3(ix, -iy, hz)],
		[Vector3(ix, -iy, -hz), Vector3(ix, iy, -hz), Vector3(-ix, iy, -hz), Vector3(-ix, -iy, -hz)],
	]
	for q in faces:
		_quad(st, q[0], q[1], q[2], q[3])
	# 12 条倒角斜棱
	var edges := [
		# 顶部 4 条
		[Vector3(-ix, hy, iz), Vector3(ix, hy, iz), Vector3(ix, iy, hz), Vector3(-ix, iy, hz)],
		[Vector3(ix, hy, -iz), Vector3(-ix, hy, -iz), Vector3(-ix, iy, -hz), Vector3(ix, iy, -hz)],
		[Vector3(ix, hy, iz), Vector3(ix, hy, -iz), Vector3(hx, iy, -iz), Vector3(hx, iy, iz)],
		[Vector3(-ix, hy, -iz), Vector3(-ix, hy, iz), Vector3(-hx, iy, iz), Vector3(-hx, iy, -iz)],
		# 底部 4 条
		[Vector3(-ix, -iy, hz), Vector3(ix, -iy, hz), Vector3(ix, -hy, iz), Vector3(-ix, -hy, iz)],
		[Vector3(ix, -iy, -hz), Vector3(-ix, -iy, -hz), Vector3(-ix, -hy, -iz), Vector3(ix, -hy, -iz)],
		[Vector3(hx, -iy, iz), Vector3(hx, -iy, -iz), Vector3(ix, -hy, -iz), Vector3(ix, -hy, iz)],
		[Vector3(-hx, -iy, -iz), Vector3(-hx, -iy, iz), Vector3(-ix, -hy, iz), Vector3(-ix, -hy, -iz)],
		# 四角竖棱
		[Vector3(ix, -iy, hz), Vector3(ix, iy, hz), Vector3(hx, iy, iz), Vector3(hx, -iy, iz)],
		[Vector3(-hx, -iy, iz), Vector3(-hx, iy, iz), Vector3(-ix, iy, hz), Vector3(-ix, -iy, hz)],
		[Vector3(hx, -iy, -iz), Vector3(hx, iy, -iz), Vector3(ix, iy, -hz), Vector3(ix, -iy, -hz)],
		[Vector3(-ix, -iy, -hz), Vector3(-ix, iy, -hz), Vector3(-hx, iy, -iz), Vector3(-hx, -iy, -iz)],
	]
	for q in edges:
		_quad(st, q[0], q[1], q[2], q[3])
	# 8 个斜切角三角面
	var corners := [
		[Vector3(ix, hy, iz), Vector3(hx, iy, iz), Vector3(ix, iy, hz)],
		[Vector3(-ix, hy, iz), Vector3(-ix, iy, hz), Vector3(-hx, iy, iz)],
		[Vector3(ix, hy, -iz), Vector3(ix, iy, -hz), Vector3(hx, iy, -iz)],
		[Vector3(-ix, hy, -iz), Vector3(-hx, iy, -iz), Vector3(-ix, iy, -hz)],
		[Vector3(ix, -hy, iz), Vector3(ix, -iy, hz), Vector3(hx, -iy, iz)],
		[Vector3(-ix, -hy, iz), Vector3(-hx, -iy, iz), Vector3(-ix, -iy, hz)],
		[Vector3(ix, -hy, -iz), Vector3(hx, -iy, -iz), Vector3(ix, -iy, -hz)],
		[Vector3(-ix, -hy, -iz), Vector3(-ix, -iy, -hz), Vector3(-hx, -iy, -iz)],
	]
	for tri in corners:
		st.set_uv(Vector2(0, 0))
		st.add_vertex(tri[0])
		st.set_uv(Vector2(1, 0))
		st.add_vertex(tri[1])
		st.set_uv(Vector2(0.5, 1))
		st.add_vertex(tri[2])
	st.generate_normals()
	return st.commit()


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.set_uv(Vector2(0, 0)); st.add_vertex(a)
	st.set_uv(Vector2(1, 0)); st.add_vertex(b)
	st.set_uv(Vector2(1, 1)); st.add_vertex(c)
	st.set_uv(Vector2(0, 0)); st.add_vertex(a)
	st.set_uv(Vector2(1, 1)); st.add_vertex(c)
	st.set_uv(Vector2(0, 1)); st.add_vertex(d)


## 有机岩石网格：细分球体经过 3D 噪波挤压与岩层切削，彻底取代旋转方块。
static func rock_mesh(seed_val: int, size: Vector3, rough := 0.34, flat_top := false, flat_bottom := true) -> ArrayMesh:
	var n := FastNoiseLite.new()
	n.seed = seed_val
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 1.65
	n.fractal_octaves = 3
	var n2 := FastNoiseLite.new()
	n2.seed = seed_val + 31
	n2.noise_type = FastNoiseLite.TYPE_CELLULAR
	n2.frequency = 1.25

	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 14
	sphere.rings = 8
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var half := size * 0.5
	for i in verts.size():
		var dir: Vector3 = verts[i].normalized()
		var v := dir * 2.0
		var disp := 1.0 + n.get_noise_3dv(v) * rough + (n2.get_noise_3dv(v * 1.4) + 0.5) * rough * 0.45
		# 略微切出岩面棱角感
		var p := Vector3(dir.x * half.x, dir.y * half.y, dir.z * half.z) * disp
		if flat_bottom and p.y < -half.y * 0.55:
			p.y = lerpf(p.y, -half.y * 0.55, 0.72)
		if flat_top and p.y > half.y * 0.55:
			p.y = lerpf(p.y, half.y * 0.55, 0.78)
		verts[i] = p
	arrays[Mesh.ARRAY_VERTEX] = verts
	var raw := ArrayMesh.new()
	raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var st := SurfaceTool.new()
	st.create_from(raw, 0)
	st.generate_normals()
	return st.commit()


## 有机雪堆 / 土丘网格：平滑半球体 + 吹雪波纹。
static func mound_mesh(radius: float, height: float, seed_val: int) -> ArrayMesh:
	var n := FastNoiseLite.new()
	n.seed = seed_val
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 1.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	var segs := 14
	var ring_verts := []
	for r in rings + 1:
		var t := float(r) / float(rings)
		var rad := radius * cos(t * PI * 0.5)
		var y := height * sin(t * PI * 0.5)
		var row := []
		for s in segs + 1:
			var ang := float(s) / float(segs) * TAU
			var dx := cos(ang) * rad
			var dz := sin(ang) * rad
			var jitter := 1.0 + n.get_noise_2d(dx * 1.5, dz * 1.5) * 0.22 * (1.0 - t * 0.6)
			var p := Vector3(dx * jitter, y * (0.9 + 0.18 * jitter), dz * jitter)
			row.append(p)
		ring_verts.append(row)
	for r in rings:
		for s in segs:
			var p0: Vector3 = ring_verts[r][s]
			var p1: Vector3 = ring_verts[r][s + 1]
			var p2: Vector3 = ring_verts[r + 1][s + 1]
			var p3: Vector3 = ring_verts[r + 1][s]
			_quad(st, p0, p1, p2, p3)
	st.generate_normals()
	return st.commit()


## 真实石拱 / 筒形拱顶网格：跨度 span，拱高 rise，进深 depth，拱厚 thickness。
## 拱脚在 y=0 处，拱顶最高在 y=rise（外缘到 rise+thickness）。
static func arch_segment_mesh(span: float, rise: float, depth: float, thickness: float, segs := 12) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_w := span * 0.5
	var z0 := -depth * 0.5
	var z1 := depth * 0.5
	var inner := []
	var outer := []
	for i in segs + 1:
		var ang := lerpf(PI, 0.0, float(i) / float(segs))
		var ca := cos(ang)
		var sa := sin(ang)
		inner.append(Vector2(ca * half_w, sa * rise))
		outer.append(Vector2(ca * (half_w + thickness), sa * (rise + thickness)))
	for i in segs:
		var i0: Vector2 = inner[i]
		var i1: Vector2 = inner[i + 1]
		var o0: Vector2 = outer[i]
		var o1: Vector2 = outer[i + 1]
		# 内拱面（朝下、朝内）
		_quad(st, Vector3(i0.x, i0.y, z0), Vector3(i1.x, i1.y, z0), Vector3(i1.x, i1.y, z1), Vector3(i0.x, i0.y, z1))
		# 外背面（朝外）
		_quad(st, Vector3(o0.x, o0.y, z1), Vector3(o1.x, o1.y, z1), Vector3(o1.x, o1.y, z0), Vector3(o0.x, o0.y, z0))
		# 前立面（+Z 剖切面）
		_quad(st, Vector3(i0.x, i0.y, z1), Vector3(o0.x, o0.y, z1), Vector3(o1.x, o1.y, z1), Vector3(i1.x, i1.y, z1))
		# 后立面（-Z）
		_quad(st, Vector3(i1.x, i1.y, z0), Vector3(o1.x, o1.y, z0), Vector3(o0.x, o0.y, z0), Vector3(i0.x, i0.y, z0))
	st.generate_normals()
	return st.commit()


## 拱券外框：外沿做平（直接嵌进顶部矩形墙体，不留三角形漏缝），内沿是半圆/坦弧拱门。
static func spandrel_arch_mesh(span: float, rise: float, top_y: float, depth: float, segs := 14) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_w := span * 0.5
	var z0 := -depth * 0.5
	var z1 := depth * 0.5
	for i in segs:
		var a0 := lerpf(PI, 0.0, float(i) / float(segs))
		var a1 := lerpf(PI, 0.0, float(i + 1) / float(segs))
		var ix0 := cos(a0) * half_w
		var iy0 := sin(a0) * rise
		var ix1 := cos(a1) * half_w
		var iy1 := sin(a1) * rise
		var ox0 := clampf(ix0, -half_w, half_w)
		var ox1 := clampf(ix1, -half_w, half_w)
		# 内拱面（朝内）
		_quad(st, Vector3(ix0, iy0, z0), Vector3(ix1, iy1, z0), Vector3(ix1, iy1, z1), Vector3(ix0, iy0, z1))
		# 前立面
		_quad(st, Vector3(ix0, iy0, z1), Vector3(ox0, top_y, z1), Vector3(ox1, top_y, z1), Vector3(ix1, iy1, z1))
		# 后立面
		_quad(st, Vector3(ix1, iy1, z0), Vector3(ox1, top_y, z0), Vector3(ox0, top_y, z0), Vector3(ix0, iy0, z0))
	st.generate_normals()
	return st.commit()


## 车削旋转体（酒桶、陶罐、酒瓶、铁锅、麻袋、冰柱）：profile 为 (半径, y) 列表。
static func lathe_mesh(profile: PackedVector2Array, segments := 14, wobble_seed := 0, wobble := 0.0) -> ArrayMesh:
	var n := FastNoiseLite.new()
	if wobble > 0.0:
		n.seed = wobble_seed
		n.frequency = 2.6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for p in profile:
		var rad := p.x
		var y := p.y
		var row := []
		for s in segments + 1:
			var ang := float(s) / float(segments) * TAU
			var rr := rad
			if wobble > 0.0 and rad > 0.01:
				rr *= 1.0 + n.get_noise_3d(cos(ang) * 1.5, y * 2.2, sin(ang) * 1.5) * wobble
			row.append(Vector3(cos(ang) * rr, y, sin(ang) * rr))
		rings.append(row)
	for i in profile.size() - 1:
		for s in segments:
			var a: Vector3 = rings[i][s]
			var b: Vector3 = rings[i][s + 1]
			var c: Vector3 = rings[i + 1][s + 1]
			var d: Vector3 = rings[i + 1][s]
			_quad(st, a, b, c, d)
	st.generate_normals()
	return st.commit()


## 沿多段折线扫掠出的渐变树干 / 树枝 / 树根 / 铁管。
static func tapered_limb_mesh(points: PackedVector3Array, radii: PackedFloat32Array, segments := 8, seed_val := 0, bark_wobble := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if points.size() < 2 or points.size() != radii.size():
		return st.commit()
	var n := FastNoiseLite.new()
	n.seed = seed_val
	n.frequency = 2.4
	var rings := []
	for i in points.size():
		var p: Vector3 = points[i]
		var tang: Vector3
		if i == 0:
			tang = (points[1] - points[0]).normalized()
		elif i == points.size() - 1:
			tang = (points[i] - points[i - 1]).normalized()
		else:
			tang = (points[i + 1] - points[i - 1]).normalized()
		var up_ref := Vector3.FORWARD if absf(tang.dot(Vector3.UP)) > 0.9 else Vector3.UP
		var right := tang.cross(up_ref).normalized()
		var fwd := right.cross(tang).normalized()
		var r := radii[i]
		var row := []
		for s in segments + 1:
			var ang := float(s) / float(segments) * TAU
			var dir := right * cos(ang) + fwd * sin(ang)
			var rr := r
			if bark_wobble > 0.0 and r > 0.01:
				rr *= 1.0 + n.get_noise_3dv(p * 1.6 + dir) * bark_wobble
			row.append(p + dir * rr)
		rings.append(row)
	for i in points.size() - 1:
		for s in segments:
			_quad(st, rings[i][s], rings[i][s + 1], rings[i + 1][s + 1], rings[i + 1][s])
	# 封住两端
	for end_i in [0, points.size() - 1]:
		var center: Vector3 = points[end_i]
		for s in segments:
			st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center)
			if end_i == 0:
				st.set_uv(Vector2(1, 0)); st.add_vertex(rings[0][s + 1])
				st.set_uv(Vector2(0, 0)); st.add_vertex(rings[0][s])
			else:
				st.set_uv(Vector2(0, 0)); st.add_vertex(rings[end_i][s])
				st.set_uv(Vector2(1, 0)); st.add_vertex(rings[end_i][s + 1])
	st.generate_normals()
	return st.commit()


## 实体石台阶可见网格（碰撞仍用平顺斜坡，既好走又看着像真台阶）。
static func steps_mesh(x0: float, y0: float, x1: float, y1: float, depth: float, step_count: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z0 := -depth * 0.5
	var z1 := depth * 0.5
	var base_y := minf(y0, y1) - 0.35
	for i in step_count:
		var t0 := float(i) / float(step_count)
		var t1 := float(i + 1) / float(step_count)
		var xa := lerpf(x0, x1, t0)
		var xb := lerpf(x0, x1, t1)
		var top := lerpf(y0, y1, t1) if y1 >= y0 else lerpf(y0, y1, t0)
		var lo := minf(xa, xb)
		var hi := maxf(xa, xb)
		# 每阶带 2.5cm 踏面出挑与前缘小倒角
		var nosing := 0.03
		_add_box_to_st(st, Vector3((lo + hi) * 0.5, (base_y + top) * 0.5, 0.0), Vector3(hi - lo + nosing, top - base_y, depth))
	st.generate_normals()
	return st.commit()


static func _add_box_to_st(st: SurfaceTool, at: Vector3, size: Vector3) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var p000 := at + Vector3(-hx, -hy, -hz)
	var p100 := at + Vector3(hx, -hy, -hz)
	var p110 := at + Vector3(hx, hy, -hz)
	var p010 := at + Vector3(-hx, hy, -hz)
	var p001 := at + Vector3(-hx, -hy, hz)
	var p101 := at + Vector3(hx, -hy, hz)
	var p111 := at + Vector3(hx, hy, hz)
	var p011 := at + Vector3(-hx, hy, hz)
	_quad(st, p010, p110, p111, p011) # +Y
	_quad(st, p001, p101, p100, p000) # -Y
	_quad(st, p001, p011, p111, p101) # +Z
	_quad(st, p100, p110, p010, p000) # -Z
	_quad(st, p101, p111, p110, p100) # +X
	_quad(st, p000, p010, p011, p001) # -X


## 挂一张程序化 MeshInstance3D 到 parent 下。
static func put_mesh(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material, node_name: StringName, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = String(node_name)
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## 远景山脊剪影：沿 X 的一条锯齿山线，向下拉成一块薄板。
## 室外远景最忌讳"一条平直的地平线"，山脊是唯一能把天空和地面分开的东西。
static func ridge_mesh(x0: float, x1: float, base_y: float, peak_h: float, seed_val: int, segs := 56, jag := 0.55, bottom_drop := 10.0) -> ArrayMesh:
	var n := FastNoiseLite.new()
	n.seed = seed_val
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.9
	n.fractal_octaves = 4
	n.fractal_gain = 0.52
	var fine := FastNoiseLite.new()
	fine.seed = seed_val + 17
	fine.noise_type = FastNoiseLite.TYPE_SIMPLEX
	fine.frequency = 3.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tops := []
	for i in segs + 1:
		var t := float(i) / float(segs)
		var x := lerpf(x0, x1, t)
		var h := peak_h * (0.40 + 0.60 * absf(n.get_noise_1d(x * 0.85)))
		h *= 1.0 - jag * 0.35 * absf(fine.get_noise_1d(x))
		# 两端收窄：山脊别在房间边上突然断成一根烟囱
		var edge := smoothstep(0.0, 0.16, t) * smoothstep(1.0, 0.84, t)
		tops.append(Vector2(x, base_y + maxf(h * (0.35 + 0.65 * edge), 0.25)))
	var bottom := base_y - bottom_drop
	for i in segs:
		var a: Vector2 = tops[i]
		var b: Vector2 = tops[i + 1]
		_quad(st, Vector3(a.x, bottom, 0.0), Vector3(b.x, bottom, 0.0), Vector3(b.x, b.y, 0.0), Vector3(a.x, a.y, 0.0))
	st.generate_normals()
	return st.commit()


## 远景剪影材质：不吃光的平色板，只靠色相和雾分层。
static func silhouette_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	return mat


## 三向星形交叉广告牌树（12°/72°/132°）：侧看不再变成一条纸片黑线；
## 根部改用有机丘堆 mound_mesh + 接触暗部，不再是平头圆柱体。
## 后两片压暗 6% / 12% —— 三片叠起来才有厚度，不是三张一模一样的纸。
static func pine(parent: Node3D, tex: Texture2D, at: Vector3, height: float, crossed := true, tint := Color(0.48, 0.54, 0.5), shaded := true, mound: Material = null, mound_radius := 0.0, sink := 0.0, shade := 0.0, lean_deg := 0.0) -> Node3D:
	if tex == null:
		return null
	var root := Node3D.new()
	root.position = at - Vector3(0.0, sink, 0.0)
	parent.add_child(root)
	if mound != null and mound_radius > 0.0:
		var foot := MeshInstance3D.new()
		foot.name = "RootMound"
		foot.mesh = mound_mesh(mound_radius * 1.15, maxf(mound_radius * 0.36, 0.14), int(absf(at.x * 37.0 + at.z * 13.0)))
		foot.material_override = mound
		foot.position = Vector3(0.0, sink * 0.35, 0.0)
		foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(foot)
	if shade > 0.0:
		contact_shadow(parent, at + Vector3(0.0, 0.014, 0.0), shade, 0.48)
	var aspect := float(tex.get_width()) / float(maxi(tex.get_height(), 1))
	var width := height * aspect
	var yaws := [12.0, 72.0, 132.0] if crossed else [0.0]
	for pi in yaws.size():
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex
		var plane_tint := tint if pi == 0 else tint * (0.94 if pi == 1 else 0.88)
		mat.albedo_color = Color(plane_tint.r, plane_tint.g, plane_tint.b, tint.a)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.24
		# 叶缘抗锯齿：scissor 的硬边在 1080p 上是一排锯齿，alpha-to-coverage 能吃掉
		mat.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.roughness = 0.98
		mat.metallic_specular = 0.12
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if shaded else BaseMaterial3D.SHADING_MODE_UNSHADED
		var mi := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(width, height)
		mi.mesh = quad
		mi.material_override = mat
		mi.position.y = height * 0.5
		mi.rotation_degrees = Vector3(0.0, float(yaws[pi]), lean_deg)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return root


static func slab(parent: Node3D, at: Vector3, size: Vector3, mat: Material, node_name: StringName, bevel := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = at
	var shown := MeshInstance3D.new()
	if bevel > 0.002:
		shown.mesh = bevel_box_mesh(size, bevel)
	else:
		var box := BoxMesh.new()
		box.size = size
		shown.mesh = box
	shown.material_override = mat
	body.add_child(shown)
	var shape := CollisionShape3D.new()
	var collision := BoxShape3D.new()
	collision.size = size
	shape.shape = collision
	body.add_child(shape)
	parent.add_child(body)
	return body


# ---------------------------------------------------------------- 氛围粒子（光尘 / 飘雪）

static func dust_particles(parent: Node3D, at: Vector3, extents: Vector3, count := 36, color := Color(0.75, 0.84, 0.96, 0.42)) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.position = at
	p.amount = count
	p.lifetime = 5.5
	p.preprocess = 2.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.gravity = Vector3(0.0, -0.02, 0.0)
	pm.initial_velocity_min = 0.04
	pm.initial_velocity_max = 0.14
	pm.direction = Vector3(0.2, 0.4, 0.0)
	pm.spread = 180.0
	pm.scale_min = 0.7
	pm.scale_max = 1.4
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.045, 0.045)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = soft_dot()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = mat
	p.draw_pass_1 = quad
	parent.add_child(p)
	return p


static func snow_particles(parent: Node3D, at: Vector3, extents: Vector3, count := 90) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.position = at
	p.amount = count
	p.lifetime = 4.2
	p.preprocess = 2.5
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.gravity = Vector3(-0.35, -0.65, 0.05)
	pm.initial_velocity_min = 0.55
	pm.initial_velocity_max = 1.35
	pm.direction = Vector3(-1.0, -0.8, 0.1)
	pm.spread = 22.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.055, 0.055)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = soft_dot()
	mat.albedo_color = Color(0.84, 0.90, 0.98, 0.52)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = mat
	p.draw_pass_1 = quad
	parent.add_child(p)
	return p


# ---------------------------------------------------------------- 接地阴影与渐变

static func soft_dot() -> ImageTexture:
	if _dot != null:
		return _dot
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half := float(size) * 0.5
	for y in size:
		for x in size:
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	img.generate_mipmaps()
	_dot = ImageTexture.create_from_image(img)
	return _dot


static func contact_shadow(parent: Node3D, at: Vector3, radius: float, strength := 0.5) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = soft_dot()
	mat.albedo_color = Color(0.0, 0.0, 0.0, strength)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Contact"
	var quad := QuadMesh.new()
	quad.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	parent.add_child(mi)
	return mi


static func wall_wash(parent: Node3D, at: Vector3, size: Vector2, color: Color, strength := 0.5) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = soft_dot()
	mat.albedo_color = Color(color.r, color.g, color.b, strength)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Wash"
	var quad := QuadMesh.new()
	quad.size = size
	mi.mesh = quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	parent.add_child(mi)
	return mi


static func ramp_texture() -> ImageTexture:
	if _ramp_tex != null:
		return _ramp_tex
	var h := 128
	var img := Image.create(4, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var t := float(y) / float(h - 1)
		var a := t * t * (3.0 - 2.0 * t)
		img.set_pixel(0, y, Color(1.0, 1.0, 1.0, a))
		img.set_pixel(1, y, Color(1.0, 1.0, 1.0, a))
		img.set_pixel(2, y, Color(1.0, 1.0, 1.0, a))
		img.set_pixel(3, y, Color(1.0, 1.0, 1.0, a))
	img.generate_mipmaps()
	_ramp_tex = ImageTexture.create_from_image(img)
	return _ramp_tex


static func grad_quad(parent: Node3D, at: Vector3, size: Vector2, color: Color, strength := 0.6, flip := false) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ramp_texture()
	mat.albedo_color = Color(color.r, color.g, color.b, strength)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Grad"
	var quad := QuadMesh.new()
	quad.size = size
	mi.mesh = quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	if flip:
		mi.rotation_degrees = Vector3(180.0, 0.0, 0.0)
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- 现成模型 / 进屋虚化

static func occlude_begin() -> void:
	_dither_mats.clear()


static func occlude_mat(albedo_path: String, tint: Color, uv_scale := 0.42, wall_x0 := -4.0, wall_x1 := 4.0, wall_y0 := -2.0, wall_y1 := 4.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = DITHER_SH
	if ResourceLoader.exists(albedo_path):
		var tex := load(albedo_path) as Texture2D
		if tex:
			mat.set_shader_parameter("tex_albedo", tex)
	mat.set_shader_parameter("tint", Color(tint.r, tint.g, tint.b, 1.0))
	mat.set_shader_parameter("uv_scale", uv_scale)
	mat.set_shader_parameter("wall_x", Vector2(wall_x0, wall_x1))
	mat.set_shader_parameter("wall_y", Vector2(wall_y0, wall_y1))
	mat.set_shader_parameter("fade", 1.0)
	_dither_mats.append(mat)
	return mat


static func occlude_box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, node_name: StringName) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = String(node_name)
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi


static func occlude_tick(player_pos: Vector3) -> void:
	for mat in _dither_mats:
		if mat:
			mat.set_shader_parameter("player_pos", player_pos)


static func prop_path(id: String) -> String:
	return "%s%s/%s_1k.gltf" % [PROP_DIR, id, id]


static func has_prop(id: String) -> bool:
	return ResourceLoader.exists(prop_path(id))


static func _packed_prop(id: String) -> PackedScene:
	var path := prop_path(id)
	if not ResourceLoader.exists(path):
		return null
	var packed = _prop_cache.get(id)
	if packed == null:
		packed = load(path)
		_prop_cache[id] = packed
	if packed is PackedScene:
		return packed
	return null


static func prop(parent: Node3D, id: String, at: Vector3, yaw_deg := 0.0, scale := 1.0, node_name := "") -> Node3D:
	var packed := _packed_prop(id)
	if packed == null:
		return null
	var n: Node3D = packed.instantiate()
	n.name = node_name if node_name != "" else id
	n.position = at
	n.rotation_degrees.y = yaw_deg
	if not is_equal_approx(scale, 1.0):
		n.scale = Vector3.ONE * scale
	parent.add_child(n)
	return n


## 从模块化套件里抽出一块，摆到 at。套件原布局坐标清掉。
static func prop_piece(parent: Node3D, id: String, piece_name: String, at: Vector3, yaw_deg := 0.0, scale := 1.0, node_name := "") -> Node3D:
	var packed := _packed_prop(id)
	if packed == null:
		return null
	var kit: Node3D = packed.instantiate()
	var piece := kit.find_child(piece_name, true, false)
	if piece == null or not (piece is Node3D):
		kit.free()
		return null
	var mesh := piece as Node3D
	var old_parent := mesh.get_parent()
	if old_parent:
		old_parent.remove_child(mesh)
	mesh.owner = null
	kit.free()
	mesh.position = Vector3.ZERO
	mesh.rotation = Vector3.ZERO
	var holder := Node3D.new()
	holder.name = node_name if node_name != "" else piece_name
	holder.position = at
	holder.rotation_degrees.y = yaw_deg
	if not is_equal_approx(scale, 1.0):
		holder.scale = Vector3.ONE * scale
	holder.add_child(mesh)
	parent.add_child(holder)
	return holder


## 抽出名字带前缀的一组零件（例如电线杆 preset_01_*），按套件内相对位置组装。
static func prop_group(parent: Node3D, id: String, prefix: String, kit_origin: Vector3, at: Vector3, yaw_deg := 0.0, scale := 1.0, node_name := "") -> Node3D:
	var packed := _packed_prop(id)
	if packed == null:
		return null
	var kit: Node3D = packed.instantiate()
	var holder := Node3D.new()
	holder.name = node_name if node_name != "" else prefix
	var kids: Array[Node] = kit.get_children()
	for child in kids:
		if child.name.begins_with(prefix) and child is Node3D:
			kit.remove_child(child)
			child.owner = null
			holder.add_child(child)
			(child as Node3D).position -= kit_origin
	kit.free()
	if holder.get_child_count() == 0:
		holder.free()
		return null
	holder.position = at
	holder.rotation_degrees.y = yaw_deg
	if not is_equal_approx(scale, 1.0):
		holder.scale = Vector3.ONE * scale
	parent.add_child(holder)
	return holder


# ---------------------------------------------------------------- 进阶材质（金属 / 发光窗 / 积水 / 雾片）

## 金属与锈铁材质：保持合理金属度与高光对比，避免过度光滑塑料感。
static func pbr_metal(folder: String, stem: String, uv: float, tint: Color, metallic := 0.62, rough := 0.72, sat := 0.70, rot90 := false) -> StandardMaterial3D:
	var mat := pbr_graded(folder, stem, uv, tint, sat, rot90, 0.44, rough)
	mat.metallic = clampf(metallic, 0.0, 1.0)
	return mat


## 窗户玻璃材质：配合真实 OmniLight3D 使用，可做冷暗窗或微暖透光窗。
static func window_glass_mat(albedo: Color, emission_col := Color.BLACK, emission_energy := 0.0, rough := 0.16) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.roughness = clampf(rough, 0.05, 0.95)
	mat.metallic = 0.08
	mat.metallic_specular = 0.65
	if emission_energy > 0.001:
		mat.emission_enabled = true
		mat.emission = emission_col
		mat.emission_energy_multiplier = emission_energy
	return mat


## 浅积水/薄冰反光材质（用于地下锈管与湿冷街道）。
static func puddle_mat(tint := Color(0.08, 0.11, 0.14, 0.86), rough := 0.09) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = clampf(rough, 0.03, 0.40)
	mat.metallic = 0.18
	mat.metallic_specular = 0.78
	return mat


# ---------------------------------------------------------------- 进阶建筑程序化几何（去积木化东欧小镇套件）

## 真实人字坡屋顶（带前后坡面、出挑檐口、山墙封头和底部封板，不再用平盒子当屋顶）。
static func gable_roof_mesh(width: float, depth: float, ridge_h: float, overhang_x := 0.35, overhang_z := 0.32, thickness := 0.14) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0 := -width * 0.5 - overhang_x
	var x1 := width * 0.5 + overhang_x
	var zf := depth * 0.5 + overhang_z
	var zb := -depth * 0.5 - overhang_z
	var zc := 0.0
	var y_eave := 0.0
	var y_ridge := maxf(ridge_h, 0.35)
	var yt := thickness
	# 前坡上表面 (+Z 朝向镜头)
	_quad(st, Vector3(x0, y_ridge + yt, zc), Vector3(x1, y_ridge + yt, zc), Vector3(x1, y_eave + yt, zf), Vector3(x0, y_eave + yt, zf))
	# 后坡上表面 (-Z)
	_quad(st, Vector3(x1, y_ridge + yt, zc), Vector3(x0, y_ridge + yt, zc), Vector3(x0, y_eave + yt, zb), Vector3(x1, y_eave + yt, zb))
	# 前坡底面
	_quad(st, Vector3(x0, y_eave, zf), Vector3(x1, y_eave, zf), Vector3(x1, y_ridge, zc), Vector3(x0, y_ridge, zc))
	# 后坡底面
	_quad(st, Vector3(x1, y_eave, zb), Vector3(x0, y_eave, zb), Vector3(x0, y_ridge, zc), Vector3(x1, y_ridge, zc))
	# 前后封檐板 (Fascia)
	_quad(st, Vector3(x0, y_eave, zf), Vector3(x0, y_eave + yt, zf), Vector3(x1, y_eave + yt, zf), Vector3(x1, y_eave, zf))
	_quad(st, Vector3(x1, y_eave, zb), Vector3(x1, y_eave + yt, zb), Vector3(x0, y_eave + yt, zb), Vector3(x0, y_eave, zb))
	# 左右山墙斜封檐 (Bargeboard)
	_quad(st, Vector3(x0, y_eave, zf), Vector3(x0, y_ridge, zc), Vector3(x0, y_ridge + yt, zc), Vector3(x0, y_eave + yt, zf))
	_quad(st, Vector3(x0, y_ridge, zc), Vector3(x0, y_eave, zb), Vector3(x0, y_eave + yt, zb), Vector3(x0, y_ridge + yt, zc))
	_quad(st, Vector3(x1, y_ridge, zc), Vector3(x1, y_eave, zf), Vector3(x1, y_eave + yt, zf), Vector3(x1, y_ridge + yt, zc))
	_quad(st, Vector3(x1, y_eave, zb), Vector3(x1, y_ridge, zc), Vector3(x1, y_ridge + yt, zc), Vector3(x1, y_eave + yt, zb))
	st.generate_normals()
	return st.commit()


## 侧向人字坡屋顶（山墙朝 +Z 镜头方向，形成强烈东欧尖顶轮廓，参考《银松镇》与《双屋》）。
static func front_gable_roof_mesh(width: float, depth: float, ridge_h: float, overhang_x := 0.34, overhang_z := 0.36, thickness := 0.14) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0 := -width * 0.5 - overhang_x
	var x1 := width * 0.5 + overhang_x
	var zf := depth * 0.5 + overhang_z
	var zb := -depth * 0.5 - overhang_z
	var yt := thickness
	var yr := maxf(ridge_h, 0.45)
	# 左坡上表面 (-X)
	_quad(st, Vector3(0.0, yr + yt, zb), Vector3(0.0, yr + yt, zf), Vector3(x0, yt, zf), Vector3(x0, yt, zb))
	# 右坡上表面 (+X)
	_quad(st, Vector3(0.0, yr + yt, zf), Vector3(0.0, yr + yt, zb), Vector3(x1, yt, zb), Vector3(x1, yt, zf))
	# 左右坡底面
	_quad(st, Vector3(x0, 0.0, zb), Vector3(x0, 0.0, zf), Vector3(0.0, yr, zf), Vector3(0.0, yr, zb))
	_quad(st, Vector3(x1, 0.0, zf), Vector3(x1, 0.0, zb), Vector3(0.0, yr, zb), Vector3(0.0, yr, zf))
	# 前山墙斜封檐 (+Z)
	_quad(st, Vector3(x0, 0.0, zf), Vector3(x0, yt, zf), Vector3(0.0, yr + yt, zf), Vector3(0.0, yr, zf))
	_quad(st, Vector3(0.0, yr, zf), Vector3(0.0, yr + yt, zf), Vector3(x1, yt, zf), Vector3(x1, 0.0, zf))
	# 后山墙斜封檐 (-Z)
	_quad(st, Vector3(0.0, yr, zb), Vector3(0.0, yr + yt, zb), Vector3(x0, yt, zb), Vector3(x0, 0.0, zb))
	_quad(st, Vector3(x1, 0.0, zb), Vector3(x1, yt, zb), Vector3(0.0, yr + yt, zb), Vector3(0.0, yr, zb))
	# 左右檐口封板
	_quad(st, Vector3(x0, 0.0, zb), Vector3(x0, yt, zb), Vector3(x0, yt, zf), Vector3(x0, 0.0, zf))
	_quad(st, Vector3(x1, 0.0, zf), Vector3(x1, yt, zf), Vector3(x1, yt, zb), Vector3(x1, 0.0, zb))
	st.generate_normals()
	return st.commit()


## 三角山墙实体（用于填满人字坡屋顶下方的三角形墙面，front_facing=true 时山墙正对 +Z 镜头）。
static func gable_wall_mesh(width: float, height: float, depth: float, front_facing := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx := width * 0.5
	var hz := depth * 0.5
	if front_facing:
		# 三角面朝 +Z 和 -Z
		_tri(st, Vector3(-hx, 0.0, hz), Vector3(0.0, height, hz), Vector3(hx, 0.0, hz))
		_tri(st, Vector3(hx, 0.0, -hz), Vector3(0.0, height, -hz), Vector3(-hx, 0.0, -hz))
		# 两侧斜边
		_quad(st, Vector3(-hx, 0.0, -hz), Vector3(-hx, 0.0, hz), Vector3(0.0, height, hz), Vector3(0.0, height, -hz))
		_quad(st, Vector3(0.0, height, -hz), Vector3(0.0, height, hz), Vector3(hx, 0.0, hz), Vector3(hx, 0.0, -hz))
	else:
		# 三角面朝 -X 和 +X（屋脊沿 X 轴）
		_tri(st, Vector3(-hx, 0.0, -hz), Vector3(-hx, height, 0.0), Vector3(-hx, 0.0, hz))
		_tri(st, Vector3(hx, 0.0, hz), Vector3(hx, height, 0.0), Vector3(hx, 0.0, -hz))
		_quad(st, Vector3(-hx, 0.0, hz), Vector3(-hx, height, 0.0), Vector3(hx, height, 0.0), Vector3(hx, 0.0, hz))
		_quad(st, Vector3(hx, 0.0, -hz), Vector3(hx, height, 0.0), Vector3(-hx, height, 0.0), Vector3(-hx, 0.0, -hz))
	st.generate_normals()
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.set_uv(Vector2(0, 0)); st.add_vertex(a)
	st.set_uv(Vector2(0.5, 1)); st.add_vertex(b)
	st.set_uv(Vector2(1, 0)); st.add_vertex(c)


## 单坡屋顶（适用于门廊雨棚、铁皮棚、附属耳房）。
static func shed_roof_mesh(width: float, depth: float, back_h: float, front_h: float, thickness := 0.10) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx := width * 0.5
	var hz := depth * 0.5
	var yt := thickness
	_quad(st, Vector3(-hx, back_h + yt, -hz), Vector3(hx, back_h + yt, -hz), Vector3(hx, front_h + yt, hz), Vector3(-hx, front_h + yt, hz))
	_quad(st, Vector3(-hx, front_h, hz), Vector3(hx, front_h, hz), Vector3(hx, back_h, -hz), Vector3(-hx, back_h, -hz))
	_quad(st, Vector3(-hx, front_h, hz), Vector3(-hx, front_h + yt, hz), Vector3(hx, front_h + yt, hz), Vector3(hx, front_h, hz))
	_quad(st, Vector3(hx, back_h, -hz), Vector3(hx, back_h + yt, -hz), Vector3(-hx, back_h + yt, -hz), Vector3(-hx, back_h, -hz))
	_quad(st, Vector3(-hx, back_h, -hz), Vector3(-hx, back_h + yt, -hz), Vector3(-hx, front_h + yt, hz), Vector3(-hx, front_h, hz))
	_quad(st, Vector3(hx, front_h, hz), Vector3(hx, front_h + yt, hz), Vector3(hx, back_h + yt, -hz), Vector3(hx, back_h, -hz))
	st.generate_normals()
	return st.commit()


## 完整立体窗户组件：外框 + 突出窗台 + 顶楣 + 十字/田字窗棂 + 凹进玻璃 + 可选百叶窗。
## 合并窗框网格以减少 DrawCall。
static func window_assembly(
	parent: Node3D, at: Vector3, size: Vector2,
	frame_mat: Material, glass_mat: Material,
	mullions_x := 1, mullions_y := 1,
	shutter_mat: Material = null,
	node_name: StringName = &"Window"
) -> Node3D:
	var root := Node3D.new()
	root.name = String(node_name)
	root.position = at
	parent.add_child(root)

	var w := size.x
	var h := size.y
	var fw := 0.085
	var fd := 0.14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 上下左右窗框
	_add_box_to_st(st, Vector3(-w * 0.5 + fw * 0.5, 0.0, 0.0), Vector3(fw, h, fd))
	_add_box_to_st(st, Vector3(w * 0.5 - fw * 0.5, 0.0, 0.0), Vector3(fw, h, fd))
	_add_box_to_st(st, Vector3(0.0, h * 0.5 - fw * 0.5, 0.0), Vector3(w, fw, fd))
	_add_box_to_st(st, Vector3(0.0, -h * 0.5 + fw * 0.5, 0.0), Vector3(w, fw, fd))
	# 突出石/木窗台（Sill）与顶楣（Header）
	_add_box_to_st(st, Vector3(0.0, -h * 0.5 - 0.045, 0.05), Vector3(w + 0.22, 0.09, fd + 0.12))
	_add_box_to_st(st, Vector3(0.0, h * 0.5 + 0.055, 0.03), Vector3(w + 0.18, 0.10, fd + 0.08))
	# 窗棂格条（Mullions）
	for ix in mullions_x:
		var tx := lerpf(-w * 0.5 + fw, w * 0.5 - fw, float(ix + 1) / float(mullions_x + 1))
		_add_box_to_st(st, Vector3(tx, 0.0, 0.015), Vector3(0.042, h - fw * 1.6, 0.06))
	for iy in mullions_y:
		var ty := lerpf(-h * 0.5 + fw, h * 0.5 - fw, float(iy + 1) / float(mullions_y + 1))
		_add_box_to_st(st, Vector3(0.0, ty, 0.015), Vector3(w - fw * 1.6, 0.042, 0.06))
	st.generate_normals()
	put_mesh(root, st.commit(), Vector3.ZERO, frame_mat, &"Frame", true)

	# 凹进玻璃面
	var pane := MeshInstance3D.new()
	pane.name = "Glass"
	var quad := QuadMesh.new()
	quad.size = Vector2(maxf(w - fw * 1.5, 0.1), maxf(h - fw * 1.5, 0.1))
	pane.mesh = quad
	pane.material_override = glass_mat
	pane.position = Vector3(0.0, 0.0, -0.025)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pane)

	# 可选两侧木质百叶窗板
	if shutter_mat != null:
		var st_sh := SurfaceTool.new()
		st_sh.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sw := w * 0.36
		_add_box_to_st(st_sh, Vector3(-w * 0.5 - sw * 0.5 - 0.03, 0.0, 0.03), Vector3(sw, h - 0.04, 0.045))
		_add_box_to_st(st_sh, Vector3(w * 0.5 + sw * 0.5 + 0.03, 0.0, 0.03), Vector3(sw, h - 0.04, 0.045))
		st_sh.generate_normals()
		put_mesh(root, st_sh.commit(), Vector3.ZERO, shutter_mat, &"Shutters", true)
	return root


## 完整立体门洞组件：厚门套 + 门楣 + 凹进镶板门扇 + 门槛石阶 + 可选小雨棚。
static func door_assembly(
	parent: Node3D, at: Vector3, size: Vector2,
	frame_mat: Material, door_mat: Material, step_mat: Material = null,
	awning_mat: Material = null, steps := 2,
	node_name: StringName = &"Door"
) -> Node3D:
	var root := Node3D.new()
	root.name = String(node_name)
	root.position = at
	parent.add_child(root)

	var w := size.x
	var h := size.y
	var fw := 0.11
	var st_f := SurfaceTool.new()
	st_f.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_box_to_st(st_f, Vector3(-w * 0.5 - fw * 0.5, h * 0.5, 0.02), Vector3(fw, h + 0.08, 0.18))
	_add_box_to_st(st_f, Vector3(w * 0.5 + fw * 0.5, h * 0.5, 0.02), Vector3(fw, h + 0.08, 0.18))
	_add_box_to_st(st_f, Vector3(0.0, h + 0.08, 0.04), Vector3(w + fw * 2.6, 0.16, 0.24))
	st_f.generate_normals()
	put_mesh(root, st_f.commit(), Vector3.ZERO, frame_mat, &"Frame", true)

	# 凹进镶板门扇（带上下凸框线和把手）
	var st_d := SurfaceTool.new()
	st_d.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_box_to_st(st_d, Vector3(0.0, h * 0.5, -0.03), Vector3(w, h, 0.07))
	_add_box_to_st(st_d, Vector3(0.0, h * 0.26, 0.01), Vector3(w * 0.68, h * 0.34, 0.035))
	_add_box_to_st(st_d, Vector3(0.0, h * 0.70, 0.01), Vector3(w * 0.68, h * 0.34, 0.035))
	_add_box_to_st(st_d, Vector3(w * 0.34, h * 0.48, 0.045), Vector3(0.06, 0.14, 0.06))
	st_d.generate_normals()
	put_mesh(root, st_d.commit(), Vector3.ZERO, door_mat, &"Leaf", true)

	if step_mat != null and steps > 0:
		var st_s := SurfaceTool.new()
		st_s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in steps:
			var sh := 0.13 * float(steps - i)
			var sd := 0.34 + 0.28 * float(i)
			_add_box_to_st(st_s, Vector3(0.0, sh * 0.5 - 0.02, 0.08 + sd * 0.5), Vector3(w + 0.44 + 0.14 * float(i), sh, sd))
		st_s.generate_normals()
		put_mesh(root, st_s.commit(), Vector3.ZERO, step_mat, &"Steps", true)

	if awning_mat != null:
		put_mesh(root, shed_roof_mesh(w + 0.85, 0.72, 0.22, 0.0, 0.07), Vector3(0.0, h + 0.16, 0.34), awning_mat, &"Awning", true)
		var st_b := SurfaceTool.new()
		st_b.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_box_to_st(st_b, Vector3(-w * 0.5 - 0.22, h - 0.04, 0.28), Vector3(0.07, 0.42, 0.07))
		_add_box_to_st(st_b, Vector3(w * 0.5 + 0.22, h - 0.04, 0.28), Vector3(0.07, 0.42, 0.07))
		st_b.generate_normals()
		put_mesh(root, st_b.commit(), Vector3.ZERO, frame_mat, &"AwningBrackets", true)
	return root


## 砖石烟囱（带收分帽沿与可选积雪）。
static func chimney_assembly(parent: Node3D, at: Vector3, width: float, height: float, depth: float, brick_mat: Material, cap_mat: Material, snow_mat: Material = null, node_name: StringName = &"Chimney") -> Node3D:
	var root := Node3D.new()
	root.name = String(node_name)
	root.position = at
	parent.add_child(root)
	put_mesh(root, bevel_box_mesh(Vector3(width, height, depth), 0.02), Vector3(0.0, height * 0.5, 0.0), brick_mat, &"Shaft", true)
	put_mesh(root, bevel_box_mesh(Vector3(width + 0.16, 0.14, depth + 0.16), 0.02), Vector3(0.0, height + 0.06, 0.0), cap_mat, &"Cap", true)
	put_mesh(root, bevel_box_mesh(Vector3(width * 0.56, 0.24, depth * 0.56), 0.015), Vector3(0.0, height + 0.20, 0.0), cap_mat, &"Flue", true)
	if snow_mat != null:
		put_mesh(root, mound_mesh(width * 0.58, 0.11, int(absf(at.x * 41.0 + at.z * 19.0))), Vector3(0.0, height + 0.12, 0.0), snow_mat, &"SnowCap", false)
	return root


## 参数化东欧小镇建筑生成器：
## 通过配置字典生成独具个性的建筑——石基座 + 一/二层墙体分区 + 墙角立柱(Quoins/Pilasters) + 腰线 + 人字/正面山墙坡顶 +
## 檐口椽木 + 烟囱 + 立体门窗 + 落水管 + 门廊/雨棚 + 局部窗光，彻底告别方盒子模板。
static func east_euro_building(parent: Node3D, cfg: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = String(cfg.get("name", "Building"))
	var x0: float = float(cfg.get("x0", 0.0))
	var x1: float = float(cfg.get("x1", 6.5))
	var y0: float = float(cfg.get("y0", 0.0))
	var zf: float = float(cfg.get("zf", -1.4))
	var zb: float = float(cfg.get("zb", -4.8))
	var width := absf(x1 - x0)
	var depth := absf(zf - zb)
	var cx := (x0 + x1) * 0.5
	var cz := (zf + zb) * 0.5
	root.position = Vector3(cx, y0, cz)
	parent.add_child(root)

	var plinth_h: float = float(cfg.get("plinth_h", 0.58))
	var floor1_h: float = float(cfg.get("floor1_h", 2.85))
	var floor2_h: float = float(cfg.get("floor2_h", 0.0))
	var ridge_h: float = float(cfg.get("ridge_h", 1.85))
	var front_gable: bool = bool(cfg.get("front_gable", false))
	var flat_parapet: bool = bool(cfg.get("flat_parapet", false))

	var mat_plinth: Material = cfg.get("mat_plinth")
	var mat_wall1: Material = cfg.get("mat_wall1")
	var mat_wall2: Material = cfg.get("mat_wall2", mat_wall1)
	var mat_trim: Material = cfg.get("mat_trim", mat_plinth)
	var mat_roof: Material = cfg.get("mat_roof")
	var mat_door: Material = cfg.get("mat_door", mat_trim)
	var mat_glass_dark: Material = cfg.get("mat_glass_dark")
	var mat_glass_warm: Material = cfg.get("mat_glass_warm", mat_glass_dark)
	var mat_shutter: Material = cfg.get("mat_shutter", null)
	var mat_snow: Material = cfg.get("mat_snow", null)
	var mat_metal: Material = cfg.get("mat_metal", mat_trim)

	var total_h := plinth_h + floor1_h + floor2_h

	# 1. 石材基座（微微外凸 6cm，消除墙壁直接插地面的纸片感）
	if plinth_h > 0.05 and mat_plinth != null:
		put_mesh(root, bevel_box_mesh(Vector3(width + 0.14, plinth_h, depth + 0.14), 0.025), Vector3(0.0, plinth_h * 0.5, 0.0), mat_plinth, &"Plinth", true)

	# 2. 一层主墙体
	if mat_wall1 != null:
		put_mesh(root, bevel_box_mesh(Vector3(width, floor1_h, depth), 0.02), Vector3(0.0, plinth_h + floor1_h * 0.5, 0.0), mat_wall1, &"Wall1", true)

	# 3. 二层主墙体 + 层间腰线饰带
	if floor2_h > 0.2 and mat_wall2 != null:
		put_mesh(root, bevel_box_mesh(Vector3(width - 0.04, floor2_h, depth - 0.04), 0.02), Vector3(0.0, plinth_h + floor1_h + floor2_h * 0.5, 0.0), mat_wall2, &"Wall2", true)
		if mat_trim != null:
			put_mesh(root, bevel_box_mesh(Vector3(width + 0.18, 0.16, depth + 0.16), 0.02), Vector3(0.0, plinth_h + floor1_h, 0.0), mat_trim, &"BeltCourse", true)

	# 4. 四角壁柱 / 墙角结构线与顶檐压条
	if mat_trim != null:
		var st_t := SurfaceTool.new()
		st_t.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pw := 0.22
		for sx in [-1.0, 1.0]:
			_add_box_to_st(st_t, Vector3(sx * (width * 0.5 - 0.04), plinth_h + (floor1_h + floor2_h) * 0.5, depth * 0.5 + 0.02), Vector3(pw, floor1_h + floor2_h, 0.10))
		# 屋檐下线脚
		_add_box_to_st(st_t, Vector3(0.0, total_h - 0.06, depth * 0.5 + 0.06), Vector3(width + 0.24, 0.14, 0.16))
		# 屋檐椽木尾端（Rafter tails）
		var r_count := maxi(4, int(width / 0.72))
		for ri in r_count + 1:
			var rx := lerpf(-width * 0.5 - 0.18, width * 0.5 + 0.18, float(ri) / float(r_count))
			_add_box_to_st(st_t, Vector3(rx, total_h - 0.08, depth * 0.5 + 0.20), Vector3(0.075, 0.09, 0.34))
		st_t.generate_normals()
		put_mesh(root, st_t.commit(), Vector3.ZERO, mat_trim, &"TrimAndRafters", true)

	# 5. 屋顶结构（人字横坡 / 正面山墙坡 / 女儿墙平坡）
	if flat_parapet:
		if mat_roof != null:
			put_mesh(root, shed_roof_mesh(width + 0.24, depth + 0.24, 0.38, 0.06, 0.12), Vector3(0.0, total_h, 0.0), mat_roof, &"ParapetRoof", true)
		if mat_trim != null:
			put_mesh(root, bevel_box_mesh(Vector3(width + 0.22, 0.48, 0.22), 0.02), Vector3(0.0, total_h + 0.24, depth * 0.5 + 0.02), mat_trim, &"ParapetWall", true)
	else:
		if mat_wall2 != null:
			put_mesh(root, gable_wall_mesh(width - 0.04, ridge_h, depth - 0.04, front_gable), Vector3(0.0, total_h, 0.0), mat_wall2, &"GableWall", true)
		if mat_roof != null:
			var rmesh := front_gable_roof_mesh(width, depth, ridge_h, 0.36, 0.38, 0.14) if front_gable else gable_roof_mesh(width, depth, ridge_h, 0.38, 0.36, 0.14)
			put_mesh(root, rmesh, Vector3(0.0, total_h - 0.04, 0.0), mat_roof, &"Roof", true)
		if front_gable and mat_trim != null and mat_glass_dark != null and ridge_h >= 1.25:
			# 正面山墙小阁楼气窗
			window_assembly(root, Vector3(0.0, total_h + ridge_h * 0.44, depth * 0.5 + 0.01), Vector2(0.72, 0.78), mat_trim, mat_glass_dark, 1, 1, null, &"GableAtticWin")

	# 6. 烟囱（按需布置）
	if bool(cfg.get("chimney", true)) and mat_plinth != null:
		var ch_x := float(cfg.get("chimney_x_rel", 0.24)) * width
		var ch_z := -depth * 0.16
		var ch_y := total_h + ridge_h * 0.58 if not flat_parapet else total_h + 0.22
		chimney_assembly(root, Vector3(ch_x, ch_y, ch_z), 0.68, 1.35, 0.68, mat_wall1 if mat_wall1 != null else mat_plinth, mat_trim if mat_trim != null else mat_plinth, mat_snow, &"Chimney")

	# 7. 门（相对中心 X 或世界 X）
	var front_z := depth * 0.5
	if cfg.has("door_x"):
		var dx := float(cfg["door_x"]) - cx
		var d_size: Vector2 = cfg.get("door_size", Vector2(1.06, 2.24))
		var d_steps: int = int(cfg.get("door_steps", 2))
		var d_awning: Material = mat_roof if bool(cfg.get("door_awning", true)) else null
		door_assembly(root, Vector3(dx, 0.0, front_z + 0.02), d_size, mat_trim, mat_door, mat_plinth, d_awning, d_steps, &"MainDoor")

	# 8. 门廊（可选，例如特莉娜家、双屋、罗琳达宅邸）
	if bool(cfg.get("porch", false)) and mat_trim != null and mat_roof != null:
		var px0 := float(cfg.get("porch_x0", x0 + 0.4)) - cx
		var px1 := float(cfg.get("porch_x1", x0 + 3.1)) - cx
		var pw := absf(px1 - px0)
		var pcx := (px0 + px1) * 0.5
		var pd := float(cfg.get("porch_depth", 1.15))
		var ph := float(cfg.get("porch_h", 2.55))
		put_mesh(root, bevel_box_mesh(Vector3(pw, 0.22, pd), 0.02), Vector3(pcx, 0.11, front_z + pd * 0.5), mat_plinth if mat_plinth != null else mat_trim, &"PorchDeck", true)
		put_mesh(root, shed_roof_mesh(pw + 0.28, pd + 0.26, 0.44, 0.06, 0.09), Vector3(pcx, ph, front_z + pd * 0.5), mat_roof, &"PorchRoof", true)
		var st_p := SurfaceTool.new()
		st_p.begin(Mesh.PRIMITIVE_TRIANGLES)
		for sx in [-1.0, 1.0]:
			_add_box_to_st(st_p, Vector3(pcx + sx * (pw * 0.5 - 0.10), ph * 0.5, front_z + pd - 0.08), Vector3(0.11, ph, 0.11))
		_add_box_to_st(st_p, Vector3(pcx, ph - 0.06, front_z + pd - 0.08), Vector3(pw, 0.12, 0.11))
		st_p.generate_normals()
		put_mesh(root, st_p.commit(), Vector3.ZERO, mat_trim, &"PorchPosts", true)

	# 9. 窗户阵列（可分别指定一层/二层及哪几扇透出微弱暖光）
	var wins: Array = cfg.get("windows", [])
	for wi in wins.size():
		var wdef: Dictionary = wins[wi]
		var wx := float(wdef.get("x", cx)) - cx
		var wy := float(wdef.get("y", plinth_h + 1.55))
		var ws: Vector2 = wdef.get("size", Vector2(1.08, 1.34))
		var lit := bool(wdef.get("lit", false))
		var gmat := mat_glass_warm if lit else mat_glass_dark
		window_assembly(root, Vector3(wx, wy, front_z + 0.02), ws, mat_trim, gmat, int(wdef.get("mx", 1)), int(wdef.get("my", 1)), mat_shutter if bool(wdef.get("shutters", false)) else null, StringName("Win%d" % wi))
		if lit:
			var lcol: Color = wdef.get("light_color", Color(1.16, 0.80, 0.44))
			var lenergy: float = float(wdef.get("light_energy", 1.15))
			var lrange: float = float(wdef.get("light_range", 4.2))
			omni(root, Vector3(wx, wy, front_z + 0.35), lcol, lenergy, lrange)

	# 10. 屋侧排水落水管（金属管 + 固定卡箍，增强建筑真实感）
	if bool(cfg.get("downspout", true)) and mat_metal != null:
		var side := -1.0 if bool(cfg.get("downspout_left", false)) else 1.0
		var gx := side * (width * 0.5 - 0.12)
		var gz := front_z + 0.10
		var pts := PackedVector3Array([
			Vector3(gx, total_h + 0.02, gz + 0.12),
			Vector3(gx, total_h - 0.28, gz),
			Vector3(gx, 0.32, gz),
			Vector3(gx + side * 0.18, 0.12, gz + 0.14),
		])
		var rads := PackedFloat32Array([0.055, 0.048, 0.048, 0.052])
		put_mesh(root, tapered_limb_mesh(pts, rads, 8, 101, 0.0), Vector3.ZERO, mat_metal, &"Downspout", true)

	# 11. 墙脚自然积雪堆（打破墙根与地面硬直交线）
	if mat_snow != null:
		for si in 3:
			var sx := lerpf(-width * 0.42, width * 0.42, float(si) / 2.0)
			if cfg.has("door_x") and absf((cx + sx) - float(cfg["door_x"])) < 1.1:
				continue
			put_mesh(root, mound_mesh(0.75 + 0.18 * float(si % 2), 0.18, int(absf((cx + sx) * 29.0)) + si), Vector3(sx, -0.02, front_z + 0.25), mat_snow, StringName("BaseSnow%d" % si), false)

	return root


## 东欧锻铁围栏 + 砖石立柱（合并网格，高性能、轮廓锐利）。
static func iron_fence_run(parent: Node3D, x0: float, x1: float, y_fn: Callable, z: float, height: float, iron_mat: Material, pillar_mat: Material = null, pillar_step := 4.4, node_name: StringName = &"IronFence") -> Node3D:
	var root := Node3D.new()
	root.name = String(node_name)
	parent.add_child(root)
	var st_i := SurfaceTool.new()
	st_i.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_p := SurfaceTool.new()
	st_p.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span := absf(x1 - x0)
	var lo := minf(x0, x1)
	var hi := maxf(x0, x1)
	var bar_step := 0.20
	var count := maxi(2, int(span / bar_step))
	for i in count + 1:
		var t := float(i) / float(count)
		var x := lerpf(lo, hi, t)
		var y: float = float(y_fn.call(x))
		# 竖杆 + 矛尖
		_add_box_to_st(st_i, Vector3(x, y + height * 0.5, z), Vector3(0.024, height, 0.024))
		_add_box_to_st(st_i, Vector3(x, y + height + 0.055, z), Vector3(0.044, 0.09, 0.028))
	# 上下横梁按分段贴合地形起伏
	var segs := maxi(1, int(ceil(span / 1.4)))
	for s in segs:
		var xa := lerpf(lo, hi, float(s) / float(segs))
		var xb := lerpf(lo, hi, float(s + 1) / float(segs))
		var ya: float = float(y_fn.call(xa))
		var yb: float = float(y_fn.call(xb))
		var ym := (ya + yb) * 0.5
		var xm := (xa + xb) * 0.5
		var dx := xb - xa
		_add_box_to_st(st_i, Vector3(xm, ym + height * 0.84, z), Vector3(dx + 0.04, 0.042, 0.04))
		_add_box_to_st(st_i, Vector3(xm, ym + height * 0.16, z), Vector3(dx + 0.04, 0.042, 0.04))
	st_i.generate_normals()
	put_mesh(root, st_i.commit(), Vector3.ZERO, iron_mat, &"IronBars", true)

	if pillar_mat != null and pillar_step > 0.5:
		var pcount := maxi(1, int(round(span / pillar_step)))
		for pi in pcount + 1:
			var px := lerpf(lo, hi, float(pi) / float(pcount))
			var py: float = float(y_fn.call(px))
			_add_box_to_st(st_p, Vector3(px, py + height * 0.54, z), Vector3(0.32, height * 1.12, 0.32))
			_add_box_to_st(st_p, Vector3(px, py + height * 1.12 + 0.05, z), Vector3(0.40, 0.10, 0.40))
		st_p.generate_normals()
		put_mesh(root, st_p.commit(), Vector3.ZERO, pillar_mat, &"Pillars", true)
	return root


## 东欧旧木板篱笆（自然微歪、高低错落、合并网格）。
static func wooden_fence_run(parent: Node3D, x0: float, x1: float, y_fn: Callable, z: float, height: float, wood_mat: Material, seed_val := 101, node_name: StringName = &"WoodFence") -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lo := minf(x0, x1)
	var hi := maxf(x0, x1)
	var span := hi - lo
	var slats := maxi(3, int(span / 0.18))
	for i in slats + 1:
		var x := lerpf(lo, hi, float(i) / float(slats))
		if rng.randf() < 0.08:
			continue
		var y: float = float(y_fn.call(x))
		var h := height * rng.randf_range(0.84, 1.08)
		var zj := rng.randf_range(-0.025, 0.025)
		_add_box_to_st(st, Vector3(x, y + h * 0.5, z + zj), Vector3(0.13, h, 0.032))
	var posts := maxi(2, int(span / 2.2))
	for pi in posts + 1:
		var px := lerpf(lo, hi, float(pi) / float(posts))
		var py: float = float(y_fn.call(px))
		_add_box_to_st(st, Vector3(px, py + height * 0.52, z - 0.05), Vector3(0.11, height * 1.06, 0.11))
	# 两道背后横档
	var segs := maxi(1, int(ceil(span / 2.2)))
	for s in segs:
		var xa := lerpf(lo, hi, float(s) / float(segs))
		var xb := lerpf(lo, hi, float(s + 1) / float(segs))
		var ym := (float(y_fn.call(xa)) + float(y_fn.call(xb))) * 0.5
		_add_box_to_st(st, Vector3((xa + xb) * 0.5, ym + height * 0.72, z - 0.04), Vector3(xb - xa + 0.04, 0.075, 0.045))
		_add_box_to_st(st, Vector3((xa + xb) * 0.5, ym + height * 0.26, z - 0.04), Vector3(xb - xa + 0.04, 0.075, 0.045))
	st.generate_normals()
	return put_mesh(parent, st.commit(), Vector3.ZERO, wood_mat, node_name, true)


## 自然悬垂架空电线（悬链线扫掠）。
static func catenary_cable(parent: Node3D, p0: Vector3, p1: Vector3, radius: float, sag: float, mat: Material, node_name: StringName = &"Cable", segs := 10) -> MeshInstance3D:
	var pts := PackedVector3Array()
	var rads := PackedFloat32Array()
	for i in segs + 1:
		var t := float(i) / float(segs)
		var p := p0.lerp(p1, t)
		p.y -= 4.0 * sag * t * (1.0 - t)
		pts.append(p)
		rads.append(radius)
	return put_mesh(parent, tapered_limb_mesh(pts, rads, 5, 7, 0.0), Vector3.ZERO, mat, node_name, false)


# ---------------------------------------------------------------- 连续地形、有机植被与四层景深工具

## 连续噪声地形带 + 同步生成无卡顿碰撞代理（保证脚踩面与视觉完全吻合）。
static func terrain_ribbon(
	parent: Node3D, x0: float, x1: float, y_fn: Callable,
	z_back: float, z_front: float, bottom_y: float,
	top_mat: Material, cliff_mat: Material,
	seed_val := 17, step := 0.24, lip_thick := 0.20,
	with_collision := true, node_name: StringName = &"Terrain"
) -> Node3D:
	var root := Node3D.new()
	root.name = String(node_name)
	parent.add_child(root)

	var noise := FastNoiseLite.new()
	noise.seed = seed_val
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.95

	var n := maxi(2, int(ceil(absf(x1 - x0) / step)) + 1)
	var xs: Array[float] = []
	var ys: Array[float] = []
	var zs: Array[float] = []
	var lows: Array[float] = []
	for i in n:
		var t := float(i) / float(n - 1)
		var x := lerpf(x0, x1, t)
		var y: float = float(y_fn.call(x))
		xs.append(x)
		ys.append(y)
		zs.append(z_front + noise.get_noise_2d(x * 1.1, 4.0) * 0.09)
		lows.append(y - (lip_thick * 0.72 + lip_thick * 0.56 * (0.5 + 0.5 * noise.get_noise_2d(x * 1.9, 11.0))))

	var st_top := SurfaceTool.new()
	var st_cliff := SurfaceTool.new()
	st_top.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_cliff.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n - 1:
		var ax := xs[i]
		var bx := xs[i + 1]
		var ay := ys[i]
		var by := ys[i + 1]
		var az := zs[i]
		var bz := zs[i + 1]
		var al := lows[i]
		var bl := lows[i + 1]
		# 顶面 (+Y 朝上，顺时针绕序)
		_quad(st_top, Vector3(ax, ay, z_back), Vector3(bx, by, z_back), Vector3(bx, by, bz), Vector3(ax, ay, az))
		# 顶层前雪檐 (+Z)
		_quad(st_top, Vector3(ax, al, az + 0.05), Vector3(ax, ay, az), Vector3(bx, by, bz), Vector3(bx, bl, bz + 0.05))
		# 下方岩土剖切面 (+Z)
		_quad(st_cliff, Vector3(ax, bottom_y, az + 0.01), Vector3(ax, al, az + 0.05), Vector3(bx, bl, bz + 0.05), Vector3(bx, bottom_y, bz + 0.01))
	st_top.generate_normals()
	st_cliff.generate_normals()
	put_mesh(root, st_top.commit(), Vector3.ZERO, top_mat, &"TopSurface", true)
	put_mesh(root, st_cliff.commit(), Vector3.ZERO, cliff_mat, &"CliffFace", false)

	if with_collision:
		terrain_collision(root, x0, x1, y_fn, z_back, z_front + 0.15, 0.85, 0.65, &"GroundCol")
	return root


## 沿连续剖面生成平滑斜板碰撞代理（safe_margin=0.001 友好，角色行走上坡顺滑不卡顿）。
static func terrain_collision(
	parent: Node3D, x0: float, x1: float, y_fn: Callable,
	z_back: float, z_front: float, seg_len := 0.85, thick := 0.65,
	node_name: StringName = &"GroundCol"
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = String(node_name)
	parent.add_child(body)
	var span := absf(x1 - x0)
	var count := maxi(1, int(ceil(span / seg_len)))
	var zc := (z_back + z_front) * 0.5
	var zd := maxf(absf(z_front - z_back), 1.6)
	for i in count:
		var xa := lerpf(x0, x1, float(i) / float(count))
		var xb := lerpf(x0, x1, float(i + 1) / float(count))
		var ya: float = float(y_fn.call(xa))
		var yb: float = float(y_fn.call(xb))
		var a := Vector2(xa, ya)
		var b := Vector2(xb, yb)
		var d := b - a
		var length := d.length()
		if length < 0.01:
			continue
		var dir := d / length
		var down := Vector2(dir.y, -dir.x)
		var mid := (a + b) * 0.5 + down * (thick * 0.5)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(length + 0.06, thick, zd)
		cs.shape = box
		cs.position = Vector3(mid.x, mid.y, zc)
		cs.rotation.z = atan2(d.y, d.x)
		body.add_child(cs)
	return body


## 多级分叉有机枯树（主干 + 3~4 主枝 + 次级枝 + 盘根 + 雪丘，绝无积木感）。
static func dead_tree(parent: Node3D, at: Vector3, height: float, bark_mat: Material, snow_mat: Material, seed_val: int, node_name: StringName = &"DeadTree") -> Node3D:
	var root := Node3D.new()
	root.name = String(node_name)
	root.position = at
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lean_x := rng.randf_range(-0.65, 0.65)
	var lean_z := rng.randf_range(-0.22, 0.22)
	var base_r := clampf(height * 0.036, 0.10, 0.34)
	var trunk_pts := PackedVector3Array([
		Vector3(0.0, -0.10, 0.0),
		Vector3(lean_x * 0.22, height * 0.30, lean_z * 0.3),
		Vector3(lean_x * 0.58, height * 0.64, lean_z * 0.7),
		Vector3(lean_x * 0.92, height * 0.88, lean_z),
		Vector3(lean_x, height, lean_z * 1.1),
	])
	var trunk_r := PackedFloat32Array([base_r * 1.28, base_r * 0.92, base_r * 0.64, base_r * 0.34, 0.035])
	put_mesh(root, tapered_limb_mesh(trunk_pts, trunk_r, 8, seed_val, 0.16), Vector3.ZERO, bark_mat, &"Trunk", true)

	# 3 根抓地树根
	for ri in 3:
		var ang := float(ri) * (TAU / 3.0) + rng.randf_range(-0.35, 0.35)
		var rdir := Vector3(cos(ang), 0.0, sin(ang) * 0.55)
		var rpts := PackedVector3Array([
			Vector3(0.0, base_r * 1.4, 0.0),
			rdir * (base_r * 2.2) + Vector3(0.0, 0.08, 0.0),
			rdir * (base_r * 3.8) + Vector3(0.0, -0.10, 0.0),
		])
		put_mesh(root, tapered_limb_mesh(rpts, PackedFloat32Array([base_r * 0.52, base_r * 0.28, 0.04]), 6, seed_val + 10 + ri, 0.15), Vector3.ZERO, bark_mat, StringName("Root%d" % ri), false)

	# 3~4 根不对称主枝与次级枝
	var bcount := 3 + (seed_val % 2)
	for bi in bcount:
		var frac := lerpf(0.44, 0.82, float(bi) / float(maxi(bcount - 1, 1)))
		var origin := Vector3(lean_x * frac, height * frac, lean_z * frac)
		var side := -1.0 if (bi % 2 == 0) else 1.0
		var reach := height * rng.randf_range(0.24, 0.38)
		var lift := height * rng.randf_range(0.12, 0.26)
		var mid := origin + Vector3(side * reach * 0.54, lift * 0.58, rng.randf_range(-0.28, 0.28))
		var tip := origin + Vector3(side * reach, lift, rng.randf_range(-0.42, 0.42))
		var br := base_r * (1.0 - frac * 0.52) * 0.65
		put_mesh(root, tapered_limb_mesh(PackedVector3Array([origin, mid, tip]), PackedFloat32Array([br, br * 0.55, 0.018]), 6, seed_val + 30 + bi, 0.16), Vector3.ZERO, bark_mat, StringName("Branch%d" % bi), false)
		# 次级细枝
		var twig_tip := mid + Vector3(side * reach * 0.36, lift * 0.55, rng.randf_range(-0.25, 0.25))
		put_mesh(root, tapered_limb_mesh(PackedVector3Array([mid, twig_tip]), PackedFloat32Array([br * 0.44, 0.012]), 5, seed_val + 50 + bi, 0.18), Vector3.ZERO, bark_mat, StringName("Twig%d" % bi), false)

	if snow_mat != null:
		put_mesh(root, mound_mesh(base_r * 3.4, maxf(base_r * 0.85, 0.14), seed_val + 77), Vector3(0.0, -0.02, 0.0), snow_mat, &"RootSnow", false)
	return root


## 冬季枯灌木丛 + 根部积雪。
static func winter_shrub(parent: Node3D, at: Vector3, bark_mat: Material, snow_mat: Material, seed_val: int, scale := 1.0, node_name: StringName = &"Shrub") -> Node3D:
	var root := Node3D.new()
	root.name = String(node_name)
	root.position = at
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i in 7:
		var lean_x := rng.randf_range(-0.46, 0.46) * scale
		var lean_z := rng.randf_range(-0.22, 0.22) * scale
		var h := rng.randf_range(0.36, 1.05) * scale
		var pts := PackedVector3Array([
			Vector3(rng.randf_range(-0.12, 0.12) * scale, -0.04, rng.randf_range(-0.08, 0.08) * scale),
			Vector3(lean_x * 0.45, h * 0.48, lean_z * 0.5),
			Vector3(lean_x, h, lean_z),
		])
		put_mesh(root, tapered_limb_mesh(pts, PackedFloat32Array([0.026 * scale, 0.015 * scale, 0.005]), 5, seed_val + i, 0.18), Vector3.ZERO, bark_mat, StringName("Stem%d" % i), false)
	if snow_mat != null:
		put_mesh(root, mound_mesh(0.42 * scale, 0.11 * scale, seed_val + 19), Vector3.ZERO, snow_mat, &"Snow", false)
	return root


## 《终焉之莉莉丝》式前景高处垂枝画框（挂在 Z=+2.1~+2.5 高空，压住屏幕顶角制造极强纵深，不遮挡玩家通道）。
static func fg_overhang_branch(parent: Node3D, at: Vector3, span: float, dir_x: float, bark_mat: Material, seed_val := 303, node_name: StringName = &"FgBranch") -> Node3D:
	var root := Node3D.new()
	root.name = String(node_name)
	root.position = at
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var s := 1.0 if dir_x >= 0.0 else -1.0
	var main_pts := PackedVector3Array([
		Vector3(0.0, 0.25, 0.0),
		Vector3(s * span * 0.35, -0.18, 0.06),
		Vector3(s * span * 0.72, -0.42, -0.04),
		Vector3(s * span, -0.58, 0.05),
	])
	put_mesh(root, tapered_limb_mesh(main_pts, PackedFloat32Array([0.15, 0.10, 0.055, 0.018]), 6, seed_val, 0.14), Vector3.ZERO, bark_mat, &"Main", false)
	for i in 5:
		var t := lerpf(0.20, 0.88, float(i) / 4.0)
		var orig := Vector3(s * span * t, -0.18 - 0.34 * t, 0.0)
		var drop := rng.randf_range(0.45, 1.05)
		var drift := s * rng.randf_range(0.25, 0.68)
		var pts := PackedVector3Array([
			orig,
			orig + Vector3(drift * 0.5, -drop * 0.52, rng.randf_range(-0.08, 0.08)),
			orig + Vector3(drift, -drop, rng.randf_range(-0.12, 0.12)),
		])
		put_mesh(root, tapered_limb_mesh(pts, PackedFloat32Array([0.036, 0.020, 0.007]), 5, seed_val + 11 + i, 0.16), Vector3.ZERO, bark_mat, StringName("Sub%d" % i), false)
	return root


## 远景东欧小镇屋脊、尖顶、烟囱剪影层（替代单调空平地平线）。
static func far_town_silhouettes(parent: Node3D, x0: float, x1: float, base_y: float, z: float, color: Color, seed_val := 501, node_name: StringName = &"FarTown") -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := x0
	var bottom := base_y - 4.0
	while x < x1:
		var bw := rng.randf_range(2.6, 5.4)
		var bh := rng.randf_range(3.2, 7.6)
		var roof_h := rng.randf_range(1.1, 2.8)
		var style := rng.randi() % 3
		var x_mid := x + bw * 0.5
		var x_end := x + bw
		# 建筑主体剪影
		_quad(st, Vector3(x, bottom, 0.0), Vector3(x_end, bottom, 0.0), Vector3(x_end, base_y + bh, 0.0), Vector3(x, base_y + bh, 0.0))
		if style == 0:
			# 尖顶山墙
			_tri(st, Vector3(x - 0.15, base_y + bh, 0.0), Vector3(x_mid, base_y + bh + roof_h, 0.0), Vector3(x_end + 0.15, base_y + bh, 0.0))
		elif style == 1:
			# 梯形坡顶 + 烟囱
			_quad(st, Vector3(x - 0.12, base_y + bh, 0.0), Vector3(x_end + 0.12, base_y + bh, 0.0), Vector3(x_end - bw * 0.20, base_y + bh + roof_h * 0.85, 0.0), Vector3(x + bw * 0.20, base_y + bh + roof_h * 0.85, 0.0))
			var cx := x + bw * 0.70
			_quad(st, Vector3(cx, base_y + bh + 0.2, 0.0), Vector3(cx + 0.48, base_y + bh + 0.2, 0.0), Vector3(cx + 0.48, base_y + bh + roof_h + 0.85, 0.0), Vector3(cx, base_y + bh + roof_h + 0.85, 0.0))
		else:
			# 多层公寓楼 + 阶梯女儿墙
			_quad(st, Vector3(x + bw * 0.15, base_y + bh, 0.0), Vector3(x + bw * 0.85, base_y + bh, 0.0), Vector3(x + bw * 0.85, base_y + bh + 0.85, 0.0), Vector3(x + bw * 0.15, base_y + bh + 0.85, 0.0))
		x += bw + rng.randf_range(0.4, 2.2)
	st.generate_normals()
	return put_mesh(parent, st.commit(), Vector3(0.0, 0.0, z), silhouette_mat(color), node_name, false)


## 多层松/冷杉远景林带批量布置。
static func far_forest_band(parent: Node3D, textures: Array[Texture2D], x0: float, x1: float, base_y: float, z_min: float, z_max: float, count: int, h_min: float, h_max: float, tint: Color, shaded: bool, snow_mat: Material, seed_val: int) -> void:
	if textures.is_empty() or count <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i in count:
		var t := float(i) / float(maxi(count - 1, 1))
		var x := lerpf(x0, x1, t) + rng.randf_range(-0.9, 0.9)
		var z := rng.randf_range(z_min, z_max)
		var h := rng.randf_range(h_min, h_max)
		var tex := textures[(i + seed_val) % textures.size()]
		pine(parent, tex, Vector3(x, base_y, z), h, shaded, tint, shaded, snow_mat, 0.42 if snow_mat != null else 0.0, 0.16, 0.48 if shaded else 0.0, rng.randf_range(-3.0, 3.0))


## 地下大型锈蚀圆管段（含法兰环与支撑托架，用于 boles / pipe / mouth）。
static func rust_pipe_segment(parent: Node3D, p0: Vector3, p1: Vector3, radius: float, pipe_mat: Material, flange_mat: Material, with_flanges := true, node_name: StringName = &"RustPipe") -> Node3D:
	var root := Node3D.new()
	root.name = String(node_name)
	parent.add_child(root)
	put_mesh(root, tapered_limb_mesh(PackedVector3Array([p0, p1]), PackedFloat32Array([radius, radius]), 14, 17, 0.012), Vector3.ZERO, pipe_mat, &"Body", true)
	if with_flanges:
		var dir := (p1 - p0).normalized()
		var length := p0.distance_to(p1)
		var rings := maxi(2, int(length / 3.2) + 1)
		for i in rings:
			var t := float(i) / float(rings - 1)
			var c := p0.lerp(p1, t)
			var fa := c - dir * 0.06
			var fb := c + dir * 0.06
			put_mesh(root, tapered_limb_mesh(PackedVector3Array([fa, fb]), PackedFloat32Array([radius * 1.14, radius * 1.14]), 14, 23 + i, 0.0), Vector3.ZERO, flange_mat, StringName("Flange%d" % i), true)
	return root


## 地下拱形混凝土管廊段（外圆内拱，侧面透视纵深强，带压迫感加强肋）。
static func tunnel_vault_run(parent: Node3D, x0: float, x1: float, floor_y: float, wall_h: float, vault_rise: float, z_back: float, z_front: float, concrete_mat: Material, rib_mat: Material, rib_step := 4.0, node_name: StringName = &"TunnelVault") -> Node3D:
	var root := Node3D.new()
	root.name = String(node_name)
	parent.add_child(root)
	var span := absf(x1 - x0)
	var cx := (x0 + x1) * 0.5
	var depth := absf(z_front - z_back)
	var cz := (z_back + z_front) * 0.5
	# 后墙与拱顶曲线壳体
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 10
	for i in segs:
		var a0 := lerpf(0.0, PI * 0.65, float(i) / float(segs))
		var a1 := lerpf(0.0, PI * 0.65, float(i + 1) / float(segs))
		var z0 := cz - cos(a0) * (depth * 0.52)
		var y0 := floor_y + wall_h + sin(a0) * vault_rise
		var z1 := cz - cos(a1) * (depth * 0.52)
		var y1 := floor_y + wall_h + sin(a1) * vault_rise
		_quad(st, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1))
		_quad(st, Vector3(x0, y1 + 0.35, z1), Vector3(x1, y1 + 0.35, z1), Vector3(x1, y0 + 0.35, z0), Vector3(x0, y0 + 0.35, z0))
	st.generate_normals()
	put_mesh(root, st.commit(), Vector3.ZERO, concrete_mat, &"VaultShell", true)
	# 竖向后墙
	put_mesh(root, bevel_box_mesh(Vector3(span, wall_h + 0.4, 0.35), 0.02), Vector3(cx, floor_y + wall_h * 0.5, z_back - 0.16), concrete_mat, &"BackWall", true)
	# 加强混凝土肋柱
	var rcount := maxi(2, int(span / rib_step))
	var st_r := SurfaceTool.new()
	st_r.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ri in rcount + 1:
		var rx := lerpf(x0 + 0.5, x1 - 0.5, float(ri) / float(rcount))
		_add_box_to_st(st_r, Vector3(rx, floor_y + wall_h * 0.5, z_back + 0.14), Vector3(0.32, wall_h + 0.2, 0.32))
		_add_box_to_st(st_r, Vector3(rx, floor_y + wall_h + vault_rise * 0.78, cz - 0.18), Vector3(0.28, 0.32, depth * 0.78))
	st_r.generate_normals()
	put_mesh(root, st_r.commit(), Vector3.ZERO, rib_mat, &"VaultRibs", true)
	return root
