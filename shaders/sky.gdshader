shader_type sky;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 horizon : source_color = vec3(.3, .32, .35);
uniform vec3 zenith : source_color = vec3(.12, .14, .17);
uniform vec3 glow_col : source_color = vec3(.3, .2, .12);
uniform vec3 glow_dir = vec3(1.0, .05, .3);
uniform float energy = 1.0;
uniform float flash = 0.0;
void sky() {
	vec3 d = EYEDIR; float h = clamp(d.y, 0.0, 1.0);
	vec2 uv = d.xz / (h + .16);
	float n = texture(noise_tex, uv * .035).r * .6 + texture(noise_tex, uv * .11 + .37).r * .3 + texture(noise_tex, uv * .29 + .11).r * .1;
	float c = smoothstep(.28, .72, n);
	vec3 col = mix(horizon, zenith, pow(h, .45));
	col *= mix(.62, 1.35, c) * mix(1.0, .92, h);
	float g = pow(max(dot(normalize(vec3(d.x, max(d.y, 0.0) * 1.8, d.z)), normalize(glow_dir)), 0.0), 5.0);
	col += glow_col * g * mix(1.2, .5, c) * (1.0 - h);
	col += vec3(.75, .82, 1.0) * flash * (.35 + c);
	COLOR = col * energy;
}
