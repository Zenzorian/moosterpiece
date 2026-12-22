shader_type sky;

uniform sampler2D clouds : source_color, filter_linear, repeat_enable;
uniform sampler2D strokes : filter_linear, repeat_enable;
uniform vec3 zenith : source_color = vec3(0.13, 0.36, 0.70);
uniform vec3 middle : source_color = vec3(0.33, 0.62, 0.88);
uniform vec3 horizon : source_color = vec3(0.80, 0.91, 0.95);
uniform vec3 bounce : source_color = vec3(0.50, 0.56, 0.36);
uniform float drift = 0.00012;

void sky() {
	float el = asin(clamp(EYEDIR.y, -1.0, 1.0)) / (PI * 0.5);
	float az = atan(EYEDIR.x, -EYEDIR.z) / TAU;
	vec2 suv = vec2(az * 7.0, el * 2.2);
	float s = textureLod(strokes, suv, 0.0).r - 0.5;            // the blue itself is brushed on
	float s2 = textureLod(strokes, suv * 1.9 + 0.3, 0.0).g - 0.5;
	float e = clamp(el + s * 0.13 + s2 * 0.05, 0.0, 1.0);
	vec3 c = mix(horizon, middle, smoothstep(0.0, 0.26, e));
	c = mix(c, zenith, smoothstep(0.18, 0.78, e));
	c *= 1.0 + s2 * 0.10;
	float sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	c += vec3(1.0, 0.82, 0.52) * (pow(sun, 24.0) * 0.16 + pow(sun, 420.0) * 0.7);
	if (EYEDIR.y > 0.0) {
		vec4 k = textureLod(clouds, vec2(az + TIME * drift, 1.0 - el), 0.0);
		c = mix(c, k.rgb * (1.0 + pow(sun, 10.0) * 0.12), k.a);
	}
	COLOR = AT_CUBEMAP_PASS && EYEDIR.y < 0.0 ? bounce : c;
}
