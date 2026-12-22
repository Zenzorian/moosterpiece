shader_type spatial;
#include "paint.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.95;
uniform float specular : hint_range(0.0, 1.0) = 0.15;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
varying float v_cloud;

void vertex() {
	v_cloud = cloud_light((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz, TIME);
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb * tint * COLOR.rgb * 2.0; // vertex colour is stored halved
	float s = texture(paint_strokes, UV * 0.43).g - 0.5;           // broad strokes over the detail
	ALBEDO = c * (1.0 + s * 0.35) * mix(vec3(1.0), vec3(1.06, 1.0, 0.90), s + 0.5);
	ROUGHNESS = roughness;
	SPECULAR = specular;
	METALLIC = metallic;
}

void light() {
	DIFFUSE_LIGHT += paint_ramp(dot(NORMAL, LIGHT), 0.12) * ATTENUATION * v_cloud * LIGHT_COLOR / PI;
	float h = pow(max(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0), mix(90.0, 6.0, ROUGHNESS));
	SPECULAR_LIGHT += h * SPECULAR_AMOUNT * (1.0 - ROUGHNESS) * ATTENUATION * v_cloud * LIGHT_COLOR;
}
