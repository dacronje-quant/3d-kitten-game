class_name CloudSea
extends MeshInstance3D
## A soft sea of cloud under a floating arena (the Paw Prix courses, the Sky
## Schoolyard): it floats above something, the island peeks through the gaps, and
## the far edge of the real sea never shows as a hard line.

const CLOUD_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 light_col : source_color = vec3(1.0);
uniform vec3 shade_col : source_color = vec3(0.80, 0.88, 1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float puffs(vec2 p) {
	float a = texture(noise_tex, p * 0.0021 + TIME * vec2(0.0007, 0.0003)).r;
	float b = texture(noise_tex, p * 0.0064 - TIME * vec2(0.0005, 0.0009)).r;
	float c = texture(noise_tex, p * 0.019 + TIME * vec2(0.0012, -0.0006)).r;
	return a * 0.55 + b * 0.31 + c * 0.14;
}
void fragment() {
	vec2 p = wp.xz;
	float r = length(UV - 0.5) * 2.0;
	float far_k = smoothstep(0.06, 0.42, r);
	float n = puffs(p);
	// Lit from one side, so each bank of cloud has a bright shoulder and a blue hollow.
	float lit = clamp((n - puffs(p + vec2(9.0, 7.0))) * 7.0 + 0.55, 0.0, 1.0);
	float cover = smoothstep(mix(0.46, 0.10, far_k), mix(0.58, 0.30, far_k), n);
	ALBEDO = mix(shade_col, light_col, mix(lit, 0.75, far_k * 0.6));
	ALPHA = cover * mix(0.90, 1.0, far_k) * (1.0 - smoothstep(0.80, 1.0, r));
}
"""

## A gentle wash over the clouds (each Paw Prix course has its own colour).
var wash := Color.WHITE
var _mat: ShaderMaterial
var _t := 0.0


func _ready() -> void:
	name = "CloudSea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(3600.0, 3600.0)
	mesh = pm
	var sh := Shader.new()
	sh.code = CLOUD_SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("noise_tex", MeshKit.DETAIL_TEX)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tint()


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.4
		tint()


## Follows the time of day (it can change while she's up there).
func tint() -> void:
	var dn := get_tree().get_first_node_in_group("day_night") as DayNight
	var k := dn.amount if dn else 0.0
	var lit := Color(1.0, 1.0, 1.0).lerp(Color(1.0, 0.82, 0.74), k * 2.0) if k < 0.5 else Color(1.0, 0.82, 0.74).lerp(Color(0.34, 0.38, 0.62), k * 2.0 - 1.0)
	var shade := Color(0.78, 0.88, 1.0).lerp(Color(0.86, 0.60, 0.72), k * 2.0) if k < 0.5 else Color(0.86, 0.60, 0.72).lerp(Color(0.16, 0.19, 0.40), k * 2.0 - 1.0)
	_mat.set_shader_parameter("light_col", lit.lerp(lit * wash, 0.35))
	_mat.set_shader_parameter("shade_col", shade.lerp(shade * wash, 0.5))
