shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_draw_never;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float cracked = 0.0;
varying vec3 wp;
global uniform float rain_amt;
uniform float outdoor = 1.0;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = vec2(wp.x + wp.z, wp.y); float d = texture(noise_tex, u * 0.7).r; float dirt = smoothstep(0.45, 0.8, d); vec4 dr = texture(noise_tex, vec2(u.x * 2.2, u.y * 0.35 + TIME * 0.06 * rain_amt)); float drop = smoothstep(0.62, 0.70, dr.g) * rain_amt * outdoor;
	float cr = texture(noise_tex, u * 1.7).a * cracked; ALBEDO = mix(vec3(0.02), vec3(0.32, 0.31, 0.28), dirt * 0.6 + cr); ROUGHNESS = mix(0.03, 0.4, dirt); SPECULAR = 0.6; ALPHA = clamp(0.07 + dirt * 0.22 + drop * 0.18 + cr * 0.8, 0.0, 0.9); NORMAL += (drop * 0.4) * vec3(dr.r - 0.5, dr.b - 0.5, 0.0);
}
