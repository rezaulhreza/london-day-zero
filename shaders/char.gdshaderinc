uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform int kind = 0; // 0 cloth 1 skin 2 hair 3 eyes 4 teeth
uniform float has_normal = 0.0;
uniform float desat = 0.0;
instance uniform float infection = 0.0;
instance uniform float blood = 0.0;
instance uniform float seed = 0.0;
instance uniform float wet = 0.0;
global uniform float rain_amt;
void shade(vec2 uv, vec4 vc, out vec3 alb, out float rough, out float spec, out float a) {
	vec4 t = texture(albedo_tex, uv);
	vec4 n1 = texture(noise_tex, uv * 2.3 + seed * 0.37);
	vec4 n2 = texture(noise_tex, uv * 7.0 + seed * 0.71);
	vec3 c = t.rgb; a = t.a; rough = 0.85; spec = 0.3;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), desat) * tint;
	if (kind == 1) {
		float l = dot(c, vec3(0.3, 0.59, 0.11));
		vec3 sick = mix(vec3(l), c, 0.38) * vec3(0.45, 0.475, 0.41);
		sick = mix(sick, sick * vec3(0.62, 0.60, 0.70), smoothstep(0.45, 0.75, n1.r));       // mottled lividity
		float vein = texture(noise_tex, uv * 5.0 + seed).a * smoothstep(0.35, 0.65, n1.g);
		sick = mix(sick, sick * vec3(0.42, 0.40, 0.52), vein * 0.75);
		sick *= mix(vec3(1.0), vec3(0.30, 0.20, 0.21), clamp(vc.g * 1.05, 0.0, 1.0));      // sunken eyes
		sick *= mix(1.0, 0.72, smoothstep(0.5, 0.8, n2.g) * 0.8);
		sick = mix(sick, sick * vec3(0.45, 0.36, 0.34), vc.b * smoothstep(0.35, 0.7, n2.r + vc.b * 0.25)); // filthy hands
		c = mix(c, sick, infection); rough = mix(0.58, 0.66, infection); spec = 0.4;
	} else if (kind == 3) {
		vec3 milk = mix(vec3(0.50, 0.47, 0.40), c, 0.22); milk = mix(milk, vec3(0.33, 0.05, 0.04), n1.a * 0.7);
		c = mix(c, milk, infection); rough = 0.12; spec = 0.6;
	} else if (kind == 4) { c *= mix(vec3(0.9), vec3(0.50, 0.40, 0.26), infection); rough = 0.35; }
	else if (kind == 2) { c *= mix(1.0, 0.62, infection); rough = 0.6; }
	else { c *= mix(vec3(1.0), vec3(0.50, 0.46, 0.41) * mix(1.0, 0.55, smoothstep(0.42, 0.7, n1.r)), infection); }
	// blood: mouth, chest dribble, hands and fresh wounds
	float m = smoothstep(0.54, 0.59, vc.r * 0.80 + n2.r * 0.32 + (n1.g - 0.5) * 0.3) * infection;
	if (kind != 3 && kind != 2) {
		m = max(m, smoothstep(0.60, 0.70, vc.b * 0.42 + n1.b * 0.5 + (n2.g - 0.5) * 0.5) * infection);
		m = max(m, smoothstep(0.0, 0.07, blood * 0.62 - n1.r - (n2.r - 0.5) * 0.25 + 0.02) * step(0.01, blood));
	}
	vec3 bl = mix(vec3(0.062, 0.0035, 0.003), vec3(0.022, 0.005, 0.004), smoothstep(0.3, 0.7, n1.g));
	c = mix(c, bl, m * 0.94); rough = mix(rough, 0.42, m); spec = mix(spec, 0.5, m);
	float w = wet * rain_amt; c *= mix(1.0, 0.62, w * (kind == 0 ? 1.0 : 0.35)); rough = mix(rough, rough * 0.45, w);
	alb = c;
}
