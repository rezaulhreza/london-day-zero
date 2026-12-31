shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/char.gdshaderinc"
void vertex() { Z_CLIP_SCALE = 0.35; }
void fragment() {
	vec3 al; float r; float s; float a; shade(UV, COLOR, al, r, s, a);
	if (kind == 1) al *= vec3(0.70, 0.61, 0.57); // hands sit close to the eye: keep them no brighter than the scene
	ALBEDO = al; ROUGHNESS = r; SPECULAR = s;
	if (has_normal > 0.5) { NORMAL_MAP = texture(normal_tex, UV).rgb; NORMAL_MAP_DEPTH = 0.9; }
}
