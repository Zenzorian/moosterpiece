// Shared painterly helpers: ground lookup, meadow colours, flower drifts, wind, cloud shadows, soft light ramp.
global uniform sampler2D paint_strokes : filter_linear_mipmap, repeat_enable;
global uniform sampler2D ground_map : filter_linear_mipmap, repeat_disable;
global uniform sampler2D height_map : filter_linear, repeat_disable;

const float MAP_SIZE = 512.0;

float hash12(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float land_height(vec2 xz) {
	return textureLod(height_map, xz / MAP_SIZE + 0.5, 0.0).r;
}

// r: bare dirt, g: grass height, b: flower density
vec3 ground_at(vec2 xz) {
	return textureLod(ground_map, xz / MAP_SIZE + 0.5, 0.0).rgb;
}

float blob(vec2 uv) {
	return textureLod(paint_strokes, uv, 0.0).b;
}

// Large colour patches of the meadow, a multiplier over the green.
vec3 meadow_tint(vec2 xz) {
	float a = blob(xz / 190.0);
	float b = blob(xz / 67.0 + 0.31);
	vec3 t = mix(vec3(0.80, 0.94, 0.94), vec3(1.26, 1.05, 0.72), smoothstep(0.25, 0.85, a * 0.6 + b * 0.4));
	return t * mix(0.88, 1.12, b);
}

// Flowers grow in drifts of one kind. jitter blends neighbouring drifts.
int flower_kind(vec2 xz, vec2 jitter) {
	vec2 v = vec2(blob(xz / 71.0), blob(xz / 83.0 + vec2(0.37, 0.71))) - 0.5 + (jitter - 0.5) * 0.16;
	return int(floor(fract(atan(v.y, v.x) / TAU + 1.0) * 6.0));
}

// daisy, poppy, lupine, cornflower, buttercup, pink (linear colour)
vec3 flower_color(int kind) {
	const vec3 c[6] = {
		vec3(0.88, 0.87, 0.80), vec3(0.80, 0.07, 0.02), vec3(0.27, 0.13, 0.60),
		vec3(0.10, 0.19, 0.78), vec3(0.95, 0.60, 0.03), vec3(0.85, 0.20, 0.46)
	};
	return c[kind];
}

vec2 wind_at(vec2 xz, float t) {
	float gust = blob(xz / 46.0 - vec2(t * 0.035, t * 0.012));
	vec2 flutter = vec2(sin(t * 1.9 + xz.x * 0.9 + xz.y * 0.4), cos(t * 1.6 + xz.y * 1.1)) * 0.10;
	return vec2(0.95, 0.35) * (gust - 0.32) * 0.75 + flutter;
}

// Slow light and shade from the clouds drifting over the land.
float cloud_light(vec2 xz, float t) {
	float n = blob(xz / 620.0 + vec2(t * 0.0011, t * 0.0004));
	return mix(0.48, 1.0, smoothstep(0.33, 0.52, n + 0.35 * (1.0 - smoothstep(15.0, 60.0, length(xz)))));
}

// Light falls in soft but readable steps, like mixed paint rather than a gradient.
float paint_ramp(float ndl, float wrap) {
	float x = clamp((ndl + wrap) / (1.0 + wrap), 0.0, 1.0);
	return mix(x, smoothstep(0.12, 0.62, x), 0.6);
}
