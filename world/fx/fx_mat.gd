class_name FxMat
extends RefCounted
## Soft particle sprites: turns a CPUParticles3D quad into a round soft dot
## (droplets, pollen, snow, embers, fireflies) or a four-point twinkle
## (magic, rewards, golden yarn) instead of a hard-edged square.
## Textures are baked by tools/make_textures.gd.

const DOT := preload("res://world/fx/soft_dot.png")
const SPARKLE := preload("res://world/fx/sparkle.png")


## Sets up `m` as a soft sprite of `kind` ("dot" or "sparkle") on `qm`.
## The quad grows a little, since a soft sprite fills less of it than a square.
static func sprite(qm: QuadMesh, m: StandardMaterial3D, kind := "dot") -> void:
	m.albedo_texture = SPARKLE if kind == "sparkle" else DOT
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.disable_receive_shadows = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	qm.size *= 2.2 if kind == "sparkle" else 1.6
	qm.material = m
