class_name Vignette
extends CanvasLayer
## The corners of the picture a touch darker, so the eye rests on the kitten. Under all
## menus and buttons, and it never takes a tap. One cheap full-screen blend: it doesn't
## read the screen, so the tablet needn't copy the picture.

const CODE := "
shader_type canvas_item;
render_mode unshaded;
uniform float strength = 0.08;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	COLOR = vec4(0.05, 0.04, 0.12, smoothstep(0.8, 2.0, dot(p, p)) * strength);
}
"


func _ready() -> void:
	layer = 0
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = CODE
	r.material = m
	add_child(r)
