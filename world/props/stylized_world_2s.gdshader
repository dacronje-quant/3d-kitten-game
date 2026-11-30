// Double-sided variant of stylized_world.gdshader (leaves, flags, thin props).
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;

#include "res://world/props/stylized_world.gdshaderinc"
