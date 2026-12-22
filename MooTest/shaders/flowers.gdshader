shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "paint.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float fade_in = 0.0;
uniform float fade_out = 40.0;
uniform float size = 1.0;
varying float v_cloud;
varying float v_h;

void vertex() {
	// daisy, poppy, lupine, cornflower, buttercup, pink, seed grass
	const float tall[7] = {0.52, 0.58, 0.98, 0.64, 0.52, 0.68, 0.92};
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 off = VERTEX - base;
	float r = hash12(base.xz * 5.7);
	float r2 = hash12(base.zx * 9.1 + 4.0);
	vec3 g = ground_at(base.xz);
	int kind = flower_kind(base.xz, vec2(r, r2));
	if (r2 > 0.95) { kind = 6; }
	if (r2 < 0.10) { kind = 0; }
	bool lawn = g.g < 0.42;
	if (lawn) { kind = r > 0.4 ? 0 : 4; }
	float d = distance(base.xz, CAMERA_POSITION_WORLD.xz);
	float fade = 1.0 - smoothstep(fade_out * (0.6 + r * 0.3), fade_out * (0.7 + r * 0.3), d);
	if (fade_in > 0.0) { fade *= smoothstep(fade_in * 0.5, fade_in * 0.9, d); }
	float alive = step(fract(r * 17.0 + r2 * 5.0), g.b * 1.05) * step(0.02, fade) * step(0.06, g.g)
			* step(max(abs(base.x), abs(base.z)), MAP_SIZE * 0.5 - 4.0);
	float h = tall[kind] * size * fade * mix(0.8, 1.25, r2) * (lawn ? 0.42 : 1.0);
	base.y = land_height(base.xz);
	vec2 wind = wind_at(base.xz, TIME);
	vec3 p = off * h;
	p.xz += wind * p.y * UV.y * 0.55;
	VERTEX = base + p * alive;
	v_h = UV.y;
	UV = (vec2(UV.x, 1.0 - UV.y) + vec2(float(kind % 4), float(kind / 4))) / vec2(4.0, 2.0);
	NORMAL = vec3(0.0, 1.0, 0.0);
	v_cloud = cloud_light(base.xz, TIME);
}

void fragment() {
	vec4 t = texture(atlas, UV);
	float mip = textureQueryLod(atlas, UV).x;
	ALBEDO = t.rgb * mix(vec3(0.62, 0.74, 0.62), vec3(1.08), smoothstep(0.0, 0.55, v_h));
	ALPHA = t.a * (1.0 + max(mip, 0.0) * 0.28);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float through = pow(max(dot(-VIEW, LIGHT), 0.0), 3.0) * 0.4;
	DIFFUSE_LIGHT += (paint_ramp(dot(NORMAL, LIGHT), 0.12) + through) * ATTENUATION * v_cloud * LIGHT_COLOR / PI;
}
