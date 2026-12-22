shader_type canvas_item;
// Light oil-paint pass: a Kuwahara filter whose brush turns along the edges, so detail merges into directed dabs.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D canvas_tex : filter_linear_mipmap, repeat_enable;
uniform float strength : hint_range(0.0, 1.0) = 0.85;
uniform float brush = 1.35;         // step between samples in 1080p pixels
uniform float canvas : hint_range(0.0, 0.2) = 0.035;

float luma(vec2 uv) {
	return dot(texture(screen, uv).rgb, vec3(0.30, 0.59, 0.11));
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * max(1.0, 1.0 / SCREEN_PIXEL_SIZE.y / 1080.0);
	vec3 src = texture(screen, SCREEN_UV).rgb;
	vec2 e = px * 2.2;
	vec2 g = vec2(luma(SCREEN_UV + vec2(e.x, 0.0)) - luma(SCREEN_UV - vec2(e.x, 0.0)),
			luma(SCREEN_UV + vec2(0.0, e.y)) - luma(SCREEN_UV - vec2(0.0, e.y)));
	vec2 along = normalize(vec2(-g.y, g.x) + vec2(0.012, 0.007));
	vec2 a = along * brush * 1.35 * px, b = vec2(-along.y, along.x) * brush * 0.85 * px;
	vec3 sum = vec3(0.0);
	float total = 0.0;
	for (int q = 0; q < 4; q++) {
		vec2 sa = q % 2 == 0 ? a : -a, sb = q < 2 ? b : -b;
		vec3 m = vec3(0.0), v = vec3(0.0);
		for (int i = 0; i < 3; i++) {
			for (int j = 0; j < 3; j++) {
				vec3 c = texture(screen, SCREEN_UV + sa * float(i) + sb * float(j)).rgb;
				m += c;
				v += c * c;
			}
		}
		m /= 9.0;
		v = abs(v / 9.0 - m * m);
		float w = 1.0 / (1.0 + pow(1400.0 * (v.r + v.g + v.b), 3.0));
		sum += m * w;
		total += w;
	}
	vec3 c = mix(src, sum / total, strength);
	float grain = texture(canvas_tex, FRAGCOORD.xy / vec2(900.0)).r - 0.5;
	c *= 1.0 + grain * canvas;
	vec2 r = SCREEN_UV - 0.5;
	c *= 1.0 - dot(r, r) * 0.22;
	COLOR = vec4(c, 1.0);
}
