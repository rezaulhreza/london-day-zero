shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float rain_amt;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = wp.xz; vec3 a = texture(nrm, u * 0.021 + vec2(TIME * 0.004, TIME * 0.012)).xyz; vec3 b = texture(nrm, u * 0.057 - vec2(TIME * 0.007, TIME * 0.018)).xyz; vec3 c = texture(nrm, u * 0.31 + vec2(TIME * 0.03, -TIME * 0.05)).xyz;
	float far = clamp(length(VERTEX) / 220.0, 0.0, 1.0); NORMAL_MAP = normalize(vec3(a.xy + b.xy + c.xy * (0.5 + rain_amt) - vec2(1.25 + 0.5 * rain_amt), 1.0)) * 0.5 + 0.5; NORMAL_MAP_DEPTH = mix(0.75, 0.25, far);
	ALBEDO = vec3(0.022, 0.024, 0.018); ROUGHNESS = mix(0.09, 0.22, far); SPECULAR = 0.55; METALLIC = 0.0;
}
