shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "char.gdshaderinc"
void fragment() {
	vec3 a; float r; float s; float al; shade(UV, COLOR, a, r, s, al);
	ALBEDO = a; ROUGHNESS = r; SPECULAR = s; ALPHA = al; ALPHA_SCISSOR_THRESHOLD = 0.4;
}
