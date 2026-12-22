shader_type spatial;
#include "paint.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.16, 0.42, 0.62);
uniform vec3 light_blue : source_color = vec3(0.62, 0.82, 0.92);
varying vec3 w_pos;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = vec2(dot(w_pos.xz, vec2(0.36, -0.93)), dot(w_pos.xz, vec2(0.93, 0.36)));   // strokes lie across the view from the farm
	float a = texture(paint_strokes, uv * vec2(0.012, 0.045) + vec2(TIME * 0.0016, 0.0)).r;
	float b = texture(paint_strokes, uv * vec2(0.021, 0.090) - vec2(TIME * 0.0024, 0.0)).r;
	float f = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	ALBEDO = vec3(0.0);
	EMISSION = mix(deep, light_blue, clamp(f * 0.55 + (a - 0.5) * 0.9, 0.0, 1.0)) + smoothstep(0.72, 0.82, b) * 0.30;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
