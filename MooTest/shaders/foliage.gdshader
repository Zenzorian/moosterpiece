shader_type spatial;
render_mode cull_disabled;
#include "paint.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float sway = 0.05;
varying float v_cloud;
varying vec3 v_tint;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float up = max(w.y - base.y, 0.0);
	vec2 wind = wind_at(w.xz, TIME);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(wind.x, sin(TIME * 2.3 + dot(w, vec3(3.1))) * 0.15, wind.y, 0.0)).xyz * sway * min(up * 0.45, 2.0);
	v_cloud = cloud_light(w.xz, TIME);
	float r = hash12(floor(base.xz * 3.0));
	v_tint = mix(vec3(0.82, 0.93, 0.98), vec3(1.10, 1.02, 0.82), r);
}

void fragment() {
	vec4 t = texture(atlas, UV);
	float mip = textureQueryLod(atlas, UV).x;
	ALBEDO = t.rgb * COLOR.rgb * 2.0 * v_tint;
	float edge = abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), VIEW)); // hide cards seen edge-on
	ALPHA = t.a * (1.0 + max(mip, 0.0) * 0.28) * smoothstep(0.16, 0.46, edge);  // and keep crowns full in the distance
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;   // keep the painted lump normals on both sides
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float d = paint_ramp(dot(NORMAL, LIGHT), 0.30);
	float through = pow(max(dot(-VIEW, LIGHT), 0.0), 3.0) * 0.55;   // sun behind the leaves
	DIFFUSE_LIGHT += (d * vec3(1.06, 1.0, 0.86) + through * vec3(0.9, 1.0, 0.35)) * ATTENUATION * v_cloud * LIGHT_COLOR / PI;
}
