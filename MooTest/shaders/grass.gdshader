shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "paint.gdshaderinc"

uniform float fade_in = 0.0;      // the layer starts here, metres from the camera
uniform float fade_out = 26.0;    // and is gone here
uniform float blade_height = 0.62;
uniform float widen = 1.0;
uniform vec3 root_color : source_color = vec3(0.24, 0.39, 0.17);
uniform vec3 tip_color : source_color = vec3(0.60, 0.69, 0.31);
varying vec3 v_color;
varying float v_cloud;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 off = VERTEX - base;
	float t = UV.y;                                              // 0 root, 1 tip
	float r = hash12(base.xz * 7.3);
	vec3 g = ground_at(base.xz);
	float d = distance(base.xz, CAMERA_POSITION_WORLD.xz);
	float fade = 1.0 - smoothstep(fade_out * (0.62 + r * 0.25), fade_out * (0.75 + r * 0.25), d);
	if (fade_in > 0.0) { fade *= smoothstep(fade_in * 0.55, fade_in * 0.95, d); }
	float h = g.g * mix(0.65, 1.25, r) * fade;
	float alive = step(0.035, h) * step(max(abs(base.x), abs(base.z)), MAP_SIZE * 0.5 - 4.0);
	base.y = land_height(base.xz);
	vec2 wind = wind_at(base.xz, TIME);
	float tall = off.y * blade_height * h;
	vec3 p = vec3(off.x * widen * mix(0.45, 1.0, g.g), tall, off.z * widen * mix(0.45, 1.0, g.g));
	p.xz += wind * tall * t * 0.9;
	p.y -= dot(wind, wind) * tall * t * 0.35;
	VERTEX = base + p * alive;
	vec3 tint = meadow_tint(base.xz);
	float lawn = 1.0 - smoothstep(0.18, 0.45, g.g);
	v_color = mix(root_color, mix(tip_color, tip_color * vec3(0.72, 0.92, 0.85), lawn), pow(t, 1.3));
	v_color *= tint * mix(0.80, 1.22, hash12(base.zx * 3.1)) * mix(vec3(1.0), vec3(1.25, 1.02, 0.6), step(0.86, r) * t);
	v_cloud = cloud_light(base.xz, TIME);
	NORMAL = normalize(vec3(0.0, 1.0, 0.0) + NORMAL * 0.22);
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = v_color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float through = pow(max(dot(-VIEW, LIGHT), 0.0), 4.0) * 0.45;
	DIFFUSE_LIGHT += (paint_ramp(dot(NORMAL, LIGHT), 0.12) + through) * ATTENUATION * v_cloud * LIGHT_COLOR / PI;
}
