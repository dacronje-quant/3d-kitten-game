// Storybook stylized world shader for MeshKit geometry and island terrain
// (one-sided). The shading lives in stylized_world.gdshaderinc.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

#include "res://world/props/stylized_world.gdshaderinc"
