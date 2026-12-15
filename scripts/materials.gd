class_name DefenseMaterials
extends RefCounted


const TERRAIN_SHADER_CODE: String = """
shader_type spatial;
uniform int season = 0;
uniform vec3 reach = vec3(0.0);
uniform vec3 ink : source_color = vec3(1.0);
varying vec3 world_position;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise2d(vec2 p) {
	vec2 cell = floor(p), t = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1,0)), t.x),
		mix(hash(cell + vec2(0,1)), hash(cell + vec2(1,1)), t.x), t.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	float tuft = noise2d(p * 4.0);
	float grain = noise2d(p * 22.0);
	float light = smoothstep(.18,.89,noise2d(p * .33)*.6 + noise2d(p*1.4)*.25 + tuft*.15 + world_position.y*.14);
	vec3 grass = mix(vec3(.045,.18,.105), vec3(.38,.59,.115), light);
	if (season == 1) grass = mix(vec3(.11,.23,.06),vec3(.69,.59,.12),light);
	if (season == 2) grass = mix(vec3(.14,.12,.08),vec3(.68,.34,.075),light);
	if (season == 3) grass = mix(vec3(.14,.26,.36),vec3(.84,.94,1.), smoothstep(.03,.66,light + tuft*.23));
	float edge = UV.x + (tuft-.5)*.23 + (grain-.5)*.1;
	float road = 1.0 - smoothstep(-.06, .06, edge);
	vec3 earth = mix(vec3(.36,.165,.065),vec3(.83,.51,.225), smoothstep(-.06,.53,-edge));
	if (season == 3) earth = mix(earth,vec3(.35,.35,.43),.6);
	float ruts = smoothstep(.04,.09,abs(UV.y-.44));
	earth *= .76 + .18*ruts + .14*tuft;
	ALBEDO = mix(grass,earth,road) * (.78 + .24*tuft + .14*grain);
	float foam = 1.0-smoothstep(-.76,-.66,world_position.y + .055*tuft);
	ALBEDO = mix(ALBEDO,vec3(.46,.83,.78),foam);
	ROUGHNESS = .96;
	if (reach.z > 0.0) {
		float d = distance(p, reach.xy)-reach.z;
		EMISSION = ink * ((1.0-smoothstep(.018,.047,abs(d))) + (1.0-step(0.0,d))*(.055+.22*road));
	}
}
"""

const FOG_BANK_SHADER_CODE: String = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

varying vec3 world_position;
varying vec3 local_position;

float hash(vec2 point) {
	return fract(sin(dot(point, vec2(41.7, 289.3))) * 19341.37);
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 local = fract(point);
	vec2 curve = local * local * (3.0 - 2.0 * local);
	float a = hash(cell);
	float b = hash(cell + vec2(1.0, 0.0));
	float c = hash(cell + vec2(0.0, 1.0));
	float d = hash(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, curve.x), mix(c, d, curve.x), curve.y);
}

void vertex() {
	float swell = sin(TIME * 0.19 + VERTEX.x * 2.1 + VERTEX.z * 1.7) * 0.035;
	VERTEX += NORMAL * swell;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_position = VERTEX;
}

void fragment() {
	float body = 1.0 - smoothstep(0.26, 1.0, length(local_position));
	float underbelly = 1.0 - smoothstep(-0.18, 0.92, local_position.y);
	vec2 slow_drift = vec2(TIME * 0.018, TIME * -0.011);
	vec2 cross_drift = vec2(TIME * -0.031, TIME * 0.024);
	float broad_noise = value_noise(world_position.xz * 0.18 + slow_drift);
	float torn_noise = value_noise(world_position.xz * 0.62 + cross_drift);
	float rolling_noise = broad_noise * 0.68 + torn_noise * 0.32;
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.6);
	float pulse = 0.84 + sin(TIME * 0.27 + world_position.x * 0.17) * 0.08;
	float opacity = body * underbelly * smoothstep(0.28, 0.86, rolling_noise) * pulse;
	vec3 cool_shadow = vec3(0.055, 0.085, 0.078);
	vec3 lit_mist = vec3(0.18, 0.22, 0.20);
	ALBEDO = mix(cool_shadow, lit_mist, rim * 0.75 + broad_noise * 0.18);
	ALPHA = opacity * (0.17 + rim * 0.13);
}
"""


static func standard(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.75
	material.metallic_specular = 0.25
	return material


static func transparent(color: Color) -> StandardMaterial3D:
	var material := standard(color)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


static func unshaded(color: Color) -> StandardMaterial3D:
	var material := standard(color)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


static func vertex_colored() -> StandardMaterial3D:
	var material := standard(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.92
	return material


static func terrain() -> Material:
	if DisplayServer.get_name() == "headless":
		return vertex_colored()

	var shader := Shader.new()
	shader.code = TERRAIN_SHADER_CODE
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


static func fog_bank() -> Material:
	if DisplayServer.get_name() == "headless":
		return transparent(Color(0.08, 0.10, 0.09, 0.22))

	var shader := Shader.new()
	shader.code = FOG_BANK_SHADER_CODE
	var material := ShaderMaterial.new()
	material.shader = shader
	return material
