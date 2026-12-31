shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "char.gdshaderinc"
void fragment() {
	vec3 a; float r; float s; float al; shade(UV, COLOR, a, r, s, al);
	ALBEDO = a; ROUGHNESS = r; SPECULAR = s;
	if (has_normal > 0.5) { NORMAL_MAP = texture(normal_tex, UV).xyz; NORMAL_MAP_DEPTH = 1.1; }
	if (kind == 1) { SSS_STRENGTH = 0.0; }
}
