shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Permukaan tanah prosedural: rumput, paving, aspal, pasir, papan kayu, dan ubin kuil berlumut.

uniform int kind = 0;
uniform vec3 base_color : source_color = vec3(0.16, 0.45, 0.14);
uniform vec3 accent_color : source_color = vec3(0.28, 0.58, 0.2);
uniform float roughness_value = 0.86;

varying vec3 wpos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm3(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.3);
		a *= 0.5;
	}
	return v;
}

float tile_grout(vec2 f, float edge) {
	return smoothstep(0.0, edge, f.x) * smoothstep(0.0, edge, f.y)
		* smoothstep(1.0, 1.0 - edge, f.x) * smoothstep(1.0, 1.0 - edge, f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	vec3 c = base_color;
	float n_big = fbm3(p * 0.075);
	float n_mid = fbm3(p * 0.33 + 11.0);
	float n_fine = vnoise(p * 3.4);

	if (kind == 0 || kind == 1) {
		float patch = smoothstep(0.32, 0.68, n_big);
		c = mix(base_color, accent_color, patch * 0.9);
		float blades = smoothstep(0.56, 0.82, vnoise(p * 8.5)) * smoothstep(0.22, 0.7, n_mid);
		c += vec3(0.045, 0.09, 0.02) * blades;
		c *= 0.88 + 0.22 * n_fine;
		if (kind == 1) {
			c = mix(c, vec3(0.44, 0.64, 0.23), smoothstep(0.6, 0.82, n_mid) * 0.14);
		}
	} else if (kind == 2) {
		vec2 ts = p * 0.5;
		vec2 id = floor(ts);
		vec2 f = fract(ts);
		float grout = tile_grout(f, 0.045);
		float tile = hash21(id);
		c = mix(base_color, accent_color, tile * 0.85);
		c *= 0.9 + 0.16 * n_fine;
		c = mix(base_color * 0.42, c, grout);
	} else if (kind == 3) {
		float patch = smoothstep(0.42, 0.72, n_big);
		c = mix(base_color, accent_color, patch * 0.6);
		c *= 0.84 + 0.26 * n_fine;
		float crack = smoothstep(0.035, 0.0, abs(vnoise(p * 0.9 + 3.0) - 0.5));
		c = mix(c, base_color * 0.45, crack * 0.45);
	} else if (kind == 4) {
		float ripple = sin(p.x * 1.6 + sin(p.y * 0.7) * 1.2) * 0.5 + 0.5;
		c = mix(base_color, accent_color, n_big * 0.7 + ripple * 0.18);
		c *= 0.9 + 0.16 * n_fine;
	} else if (kind == 5) {
		vec2 ts = vec2(p.x * 0.26, p.y * 0.52);
		vec2 id = floor(ts);
		vec2 f = fract(ts);
		float seam = smoothstep(0.0, 0.05, f.y) * smoothstep(1.0, 0.95, f.y)
			* smoothstep(0.0, 0.018, f.x) * smoothstep(1.0, 0.982, f.x);
		float grain = fbm3(vec2(p.x * 0.5, p.y * 5.0) + vec2(id.x * 3.7, id.y * 1.9));
		c = mix(base_color, accent_color, grain);
		c *= 0.82 + 0.26 * hash21(id + 4.0);
		c = mix(base_color * 0.35, c, seam);
	} else {
		vec2 ts = p * 0.42;
		vec2 id = floor(ts);
		vec2 f = fract(ts);
		float grout = tile_grout(f, 0.05);
		float tile = hash21(id);
		c = mix(base_color, accent_color, tile * 0.8);
		float moss = smoothstep(0.52, 0.72, n_big) * smoothstep(0.35, 0.65, n_mid);
		c = mix(c, vec3(0.22, 0.36, 0.16), moss * 0.55);
		c *= 0.9 + 0.16 * n_fine;
		c = mix(base_color * 0.4, c, grout);
	}

	ALBEDO = c;
	ROUGHNESS = roughness_value;
	SPECULAR = 0.35;
}
