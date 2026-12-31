shader_type canvas_item;
// Screen grade: vignette, film grain, low-health desaturation and blood at the edges.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D splat : repeat_enable, filter_linear_mipmap;
uniform float hurt = 0.0;
uniform float low = 0.0;
uniform float sick = 0.0;
uniform float grain = 1.0;
uniform float fade = 0.0;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - .5;
	float r = dot(c, c) * 2.0;
	vec2 off = c * r * (.004 + hurt * .012 + sick * .010);
	vec3 col = vec3(texture(screen, uv + off).r, texture(screen, uv).g, texture(screen, uv - off).b);
	float l = dot(col, vec3(.3, .59, .11));
	col = mix(col, vec3(l) * vec3(1.0, .93, .90), low * .65);
	col = mix(col, vec3(l * .95, l * 1.02, l * .82), sick * .45);
	col *= 1.0 - smoothstep(.18, 1.15, r) * (.55 + low * .35);
	float n = texture(splat, uv * vec2(1.6, 1.0)).r;
	float edge = smoothstep(.30, 1.0, r + n * .35 - .12);
	float b = clamp(edge * (hurt * 1.2 + low * .8), 0.0, .88);
	col = mix(col, vec3(.16, .006, .004) * (.5 + n), b);
	col += (h(uv * 913.0 + fract(TIME) * 7.0) - .5) * .035 * grain * (1.0 - l * .6);
	COLOR = vec4(col * (1.0 - fade), 1.0);
}
