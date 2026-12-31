shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// UV 0..1 over the opening. COLOR: r seed, g width/8, b height/8, a type (0 sash, .3 shop, .6 office, .9 gothic)
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D wood : source_color, filter_linear_mipmap, repeat_enable;
global uniform float wetness;
uniform float lit_chance = 0.012;
float h1(float x) { return fract(sin(x * 127.1) * 43758.5453); }
float bar(float x, float c, float w) { float f = fwidth(x) * 0.75; return smoothstep(w + f, w - f, abs(x - c)); }
void fragment() {
	float seed = COLOR.r; float W = COLOR.g * 8.0; float H = COLOR.b * 8.0; float ty = COLOR.a; float x = UV.x * W; float y = (1.0 - UV.y) * H;
	vec3 v = normalize(-VIEW); vec3 d = vec3(dot(v, TANGENT), dot(v, BINORMAL), -dot(v, NORMAL)); d.z = max(d.z, 0.05);
	float dep = ty > 0.2 && ty < 0.5 ? 6.0 : 3.6; float rw = max(W, 2.6); float rh = max(H, 2.6);
	vec3 p = vec3(x + (rw - W) * 0.5, y + (rh - H) * 0.5, 0.0); vec3 inv = 1.0 / d; vec3 hi = vec3(rw, rh, dep);
	float tx = ((d.x > 0.0 ? hi.x : 0.0) - p.x) * inv.x; float tyy = ((d.y > 0.0 ? hi.y : 0.0) - p.y) * inv.y; float tz = hi.z * inv.z; float t = min(min(abs(tx), abs(tyy)), tz); vec3 q = p + d * t;
	vec3 wall = mix(vec3(0.30, 0.27, 0.22), vec3(0.20, 0.24, 0.25), h1(seed * 9.0)); vec3 c = wall;
	if (t == abs(tyy)) c = d.y > 0.0 ? vec3(0.42) : vec3(0.13, 0.09, 0.06);
	vec2 nq = t == tz ? q.xy : q.zy; c *= 0.55 + 0.7 * texture(noise_tex, nq * 0.23 + seed).r;
	if (t == tz) { float f = step(0.25, fract(q.x * 0.7 + seed * 5.0)) * step(q.y, 0.9 + h1(seed * 3.0 + floor(q.x * 0.7)) * 1.2); c *= mix(1.0, 0.28, f); }
	float fall = exp(-q.z * 0.62); vec3 room = c * fall * 0.16; vec3 em = vec3(0.0); float lit = step(1.0 - lit_chance, h1(seed * 77.7 + 1.3)) * step(ty, 0.2);
	float fl = 0.82 + 0.18 * sin(TIME * 9.0 + seed * 60.0) * sin(TIME * 5.3); em += lit * c * vec3(1.0, 0.52, 0.18) * 1.6 * fl * (0.4 + 0.6 * exp(-length(q - vec3(rw * 0.5, 0.9, 1.8)) * 0.7));
	vec3 a = room; float rough = 0.06; float metal = 0.0; float glass = 1.0;
	if (ty < 0.2) { // curtains, blinds, boards
		float k = h1(seed * 31.0); float fold = 0.72 + 0.28 * sin(x * 42.0 + sin(y * 2.0) * 1.2); float cw = k < 0.35 ? 0.24 : (k < 0.5 ? 0.62 : 0.0); float cc = max(step(x / W, cw * (0.7 + 0.5 * h1(seed * 4.0))), step(1.0 - cw * (0.6 + 0.5 * h1(seed * 6.0)), x / W));
		vec3 cur = mix(vec3(0.30, 0.28, 0.24), vec3(0.20, 0.10, 0.09), h1(seed * 13.0)) * fold; a = mix(a, cur * 0.42, cc); em *= mix(1.0, 0.30, cc);
		if (k > 0.86) { float by = fract(y / 0.23 + h1(floor(y / 0.23)) * 0.1); float bd = step(0.06, by) * step(h1(floor(y / 0.23) + seed * 9.0), 0.86); vec3 wd = texture(wood, vec2(x * 0.4, y * 2.0 + seed)).rgb * 0.42; a = mix(a, wd, bd); rough = mix(rough, 0.85, bd); glass = 1.0 - bd; em *= 1.0 - bd; }
	}
	float g2 = texture(noise_tex, UV * vec2(W, H) * 0.35 + seed * 3.0).r; float dirt = smoothstep(0.40, 0.75, g2) * 0.45 + smoothstep(0.25, 0.0, y) * 0.35; a = mix(a, vec3(0.16, 0.15, 0.13), dirt * 0.5 * glass); rough = mix(rough, 0.45, dirt * glass);
	// frame
	float fr = 0.0; float bw = 0.028; vec3 fc = vec3(0.30, 0.29, 0.26);
	if (ty < 0.2) { fr = max(max(bar(x, 0.0, 0.07), bar(x, W, 0.07)), max(bar(y, 0.0, 0.09), bar(y, H, 0.07))); fr = max(fr, bar(y, H * 0.5, 0.035)); if (H > 1.3) fr = max(fr, max(bar(x, W * 0.5, 0.013), W > 1.25 ? max(bar(x, W * 0.25, 0.012), bar(x, W * 0.75, 0.012)) : 0.0)); }
	else if (ty < 0.5) { fc = mix(vec3(0.05, 0.07, 0.06), vec3(0.18, 0.05, 0.04), step(0.5, h1(seed * 21.0))); fr = max(max(bar(x, 0.0, 0.08), bar(x, W, 0.08)), max(bar(y, 0.0, 0.08), bar(y, H, 0.08))); fr = max(fr, bar(fract(x / 1.5 + 0.5) * 1.5, 0.75, 0.035)); fr = max(fr, bar(y, H - 0.62, 0.03)); }
	else if (ty < 0.8) { fc = vec3(0.12, 0.125, 0.13); fr = max(max(bar(x, 0.0, 0.06), bar(x, W, 0.06)), max(bar(y, 0.0, 0.06), bar(y, H, 0.06))); fr = max(fr, bar(fract(x / 0.9) * 0.9, 0.45, 0.022)); fr = max(fr, bar(y, H * 0.33, 0.022)); }
	else { fc = vec3(0.30, 0.27, 0.21); float ax = abs(x / W - 0.5) * 2.0; float ar = step(y, H - ax * ax * W * 0.75); fr = 1.0 - ar; fr = max(fr, bar(fract(x / W * 3.0), 0.5, 0.44) * 0.0); fr = max(fr, max(bar(x, W * 0.333, 0.06), bar(x, W * 0.667, 0.06))); fr = max(fr, bar(fract(y / 1.9) * 1.9, 0.95, 0.05)); }
	float edge = texture(noise_tex, vec2(x, y) * 1.7).g; vec3 fcol = fc * mix(1.0, 0.45, smoothstep(0.45, 0.75, edge)) * mix(1.0, 0.6, wetness);
	a = mix(a, fcol, fr); rough = mix(rough, mix(0.6, 0.3, wetness), fr); em *= 1.0 - fr;
	ALBEDO = a; ROUGHNESS = rough; METALLIC = metal; SPECULAR = mix(0.75, 0.4, fr); EMISSION = em;
}
