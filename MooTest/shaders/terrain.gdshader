shader_type spatial;
#include "paint.gdshaderinc"

uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 w_pos;
varying vec3 w_nrm;
varying float v_cloud;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nrm = NORMAL;
	v_cloud = cloud_light(w_pos.xz, TIME);
}

// Brush strokes keep roughly the same size on screen at any distance, as on a canvas.
vec3 strokes_lod(sampler2D tex, vec2 uv, float level, vec2 dx, vec2 dy) {
	float l = floor(level);
	float a = exp2(-l), b = a * 0.5;
	return mix(textureGrad(tex, uv * a, dx * a, dy * a).rgb, textureGrad(tex, uv * b + 0.37, dx * b, dy * b).rgb,
			smoothstep(0.2, 0.8, level - l));
}

vec3 noise_lod(vec2 uv, float level, vec2 dx, vec2 dy) {
	float l = floor(level);
	float a = exp2(-l), b = a * 0.5;
	return mix(textureGrad(paint_strokes, uv * a, dx * a, dy * a).rgb,
			textureGrad(paint_strokes, uv * b + 0.37, dx * b, dy * b).rgb, smoothstep(0.2, 0.8, level - l));
}

void fragment() {
	float dist = distance(CAMERA_POSITION_WORLD, w_pos);
	vec2 xz = w_pos.xz;
	vec2 dx = dFdx(xz), dy = dFdy(xz);
	float lv = max(log2(dist / 16.0), 0.0);
	vec3 n = normalize(w_nrm);
	vec3 st = noise_lod(xz * 0.11, lv, dx * 0.11, dy * 0.11);

	vec3 g = vec3(0.0, 0.85, 0.5);
	if (max(abs(xz.x), abs(xz.y)) < MAP_SIZE * 0.5 - 2.0) { g = texture(ground_map, xz / MAP_SIZE + 0.5).rgb; }

	// meadow
	vec3 c = strokes_lod(grass_tex, xz * 0.19, lv, dx * 0.19, dy * 0.19) * meadow_tint(xz);
	c *= mix(0.72, 1.0, smoothstep(6.0, 45.0, dist));                     // darker under the standing grass
	// flower drifts seen from afar: dabs of one main colour per field with a second mixed in
	float far = smoothstep(26.0, 70.0, dist) * (1.0 - smoothstep(1300.0, 2400.0, dist));
	if (far > 0.0) {
		float bloom = COLOR.g * smoothstep(110.0, 190.0, length(xz));
		int kind = bloom > 0.02 ? flower_kind(xz / 11.0, vec2(0.5) + (st.r > 0.78 ? 1.2 : 0.0)) : flower_kind(xz, st.rg);
		vec3 fc = flower_color(kind);
		float cover = mix(0.28 * g.b, 0.46, bloom);
		float dab = smoothstep(0.78 - cover * 0.55, 0.86 - cover * 0.50, st.g);
		c = mix(c, mix(c * 1.5, fc, 0.58) * (0.75 + 0.5 * st.r), dab * far * smoothstep(0.04, 0.2, cover));
	}
	// woods: floor near the trees, painted crowns far away
	float high = smoothstep(60.0, 150.0, w_pos.y) * (1.0 - smoothstep(330.0, 470.0, w_pos.y + (st.b - 0.5) * 160.0));
	float woods = max(COLOR.r * smoothstep(120.0, 420.0, dist), high * smoothstep(0.36, 0.52, blob(xz / 1300.0) + (st.r - 0.5) * 0.3));
	if (woods > 0.01) {
		vec3 wood = strokes_lod(forest_tex, xz * 0.020, max(log2(dist / 260.0), 0.0), dx * 0.020, dy * 0.020);
		c = mix(c, wood * mix(vec3(0.72, 0.88, 0.92), vec3(1.0, 0.98, 0.82), blob(xz / 800.0)), woods);
	}
	// crags and the last snow
	if (w_pos.y > 100.0) {
		float slope = 1.0 - n.y;
		float crag = smoothstep(0.20, 0.36, slope + (st.g - 0.5) * 0.18) * smoothstep(110.0, 260.0, w_pos.y);
		crag = max(crag, smoothstep(360.0, 540.0, w_pos.y + (st.r - 0.5) * 170.0));
		vec3 rock = strokes_lod(rock_tex, xz * 0.012 + w_pos.y * vec2(0.006, 0.010), max(log2(dist / 420.0), 0.0), dx * 0.012, dy * 0.012);
		c = mix(c, rock * vec3(0.60, 0.68, 0.86), crag);
		float snow = smoothstep(590.0, 700.0, w_pos.y + (st.g - 0.5) * 220.0) * (1.0 - smoothstep(0.30, 0.52, slope));
		c = mix(c, vec3(0.80, 0.86, 0.95), snow);
	}
	// trodden earth
	float d = smoothstep(0.30, 0.62, g.r + (st.g - 0.5) * 0.45);
	if (d > 0.01) {
		c = mix(c, strokes_lod(dirt_tex, xz * 0.33, lv, dx * 0.33, dy * 0.33) * mix(vec3(0.92, 0.88, 0.86), vec3(1.08, 1.0, 0.90), st.b), d);
	}

	ALBEDO = c * (1.0 + (st.r - 0.5) * 0.22);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT += paint_ramp(dot(NORMAL, LIGHT), 0.12) * ATTENUATION * v_cloud * LIGHT_COLOR / PI;
}
