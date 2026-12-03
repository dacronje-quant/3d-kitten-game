// The world shader for shapes that make room for the camera: treetops, bushes...
// Each shrinks away as the camera comes up to it (see MeshKit.shy).
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

#define SHY
#include "res://world/props/stylized_world.gdshaderinc"
