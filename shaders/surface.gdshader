shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float size = 2.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float outdoor = 1.0;
uniform float puddle = 0.0;
uniform float grime = 0.35;
uniform float rough_mul = 1.0;
uniform float metal = 0.0;
uniform float nstr = 1.0;
global uniform float wetness;
global uniform float rain_amt;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
vec2 ripple(vec2 p, float t) {
	vec2 c = floor(p); vec2 f = fract(p) - 0.5; vec4 r = texture(noise_tex, (c + 0.5) * 0.173); vec2 o = (r.xy - 0.5) * 0.5; float ph = fract(t * (0.8 + r.z * 0.5) + r.y * 7.0); vec2 d = f - o; float l = length(d);
	float w = sin((l - ph * 0.5) * 60.0) * smoothstep(0.09, 0.0, abs(l - ph * 0.5)) * (1.0 - ph); return normalize(d + 1e-4) * w;
}
void fragment() {
	vec2 uv = UV / size;
	vec3 a = texture(alb, uv).rgb; vec3 r = texture(arm, uv).rgb; vec3 n = texture(nrm, uv).xyz;
	vec4 m1 = texture(noise_tex, wp.xz * 0.031 + wp.y * 0.027); vec4 m2 = texture(noise_tex, wp.xz * 0.21 + vec2(wp.y * 0.09, wp.y * 0.17));
	a *= tint * COLOR.rgb;
	a *= mix(1.0, mix(0.62, 1.12, m1.r), 0.75); // large scale tone breakup
	float up = clamp(wn.y, 0.0, 1.0);
	float streak = texture(noise_tex, vec2((wp.x + wp.z) * 0.55, wp.y * 0.035)).g;
	a *= mix(1.0, mix(1.0, 0.42, smoothstep(0.42, 0.72, streak) * (1.0 - up)), grime);
	a *= mix(1.0, 0.55, grime * smoothstep(0.55, 0.8, m2.r) * up);
	float rough = clamp(r.g * rough_mul, 0.05, 1.0); float w = wetness * outdoor;
	float damp = w * mix(0.55, 1.0, up); a *= mix(1.0, mix(0.58, 0.85, metal), damp); rough = mix(rough, max(0.16, rough * 0.42), damp);
	float pm = 0.0; vec2 rip = vec2(0.0);
	if (puddle > 0.0) {
		float h = m1.g * 0.62 + m2.b * 0.38 + (1.0 - r.g) * 0.05; pm = smoothstep(0.50 - w * 0.05, 0.66, h) * up * puddle * smoothstep(0.15, 0.6, w);
		float dist = length(VERTEX); if (dist < 26.0 && rain_amt > 0.02) { rip = (ripple(wp.xz * 5.0, TIME * 1.6) + ripple(wp.xz * 7.3 + 3.7, TIME * 1.9)) * rain_amt * (1.0 - dist / 26.0); }
		a = mix(a, a * 0.50, pm); rough = mix(rough, 0.035, pm);
	}
	ALBEDO = a; ROUGHNESS = rough; METALLIC = metal * r.b; AO = r.r; AO_LIGHT_AFFECT = 0.35; SPECULAR = 0.5;
	vec3 nn = mix(n, vec3(0.5, 0.5, 1.0), pm * 0.96); nn.xy += rip * (0.10 + 0.30 * pm) ; NORMAL_MAP = nn; NORMAL_MAP_DEPTH = nstr * mix(1.0, 0.7, damp);
}
