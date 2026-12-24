shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Permukaan tanah prosedural: rumput rimba, paving hangat, aspal basah, pasir pantai, papan kayu, dan ubin kuil berlumut.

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

float height_at(vec2 p) {
	if (kind == 0 || kind == 1) {
		return fbm3(p * 0.45) * 0.7 + vnoise(p * 5.2) * 0.3;
	} else if (kind == 2) {
		vec2 f = fract(p * 0.5);
		return tile_grout(f, 0.07) * (0.85 + 0.15 * vnoise(p * 3.8));
	} else if (kind == 3) {
		float crack = smoothstep(0.04, 0.0, abs(vnoise(p * 0.9 + 3.0) - 0.5));
		return 0.75 + 0.25 * vnoise(p * 4.5) - crack * 0.55;
	} else if (kind == 4) {
		return sin(p.x * 1.6 + sin(p.y * 0.7) * 1.2) * 0.35 + vnoise(p * 4.0) * 0.25;
	} else if (kind == 5) {
		vec2 ts = vec2(p.x * 0.26, p.y * 0.52);
		vec2 f = fract(ts);
		float seam = smoothstep(0.0, 0.06, f.y) * smoothstep(1.0, 0.94, f.y)
			* smoothstep(0.0, 0.025, f.x) * smoothstep(1.0, 0.975, f.x);
		return seam * (0.82 + 0.18 * vnoise(vec2(p.x * 1.2, p.y * 8.0)));
	}
	vec2 f = fract(p * 0.42);
	return tile_grout(f, 0.065) * (0.8 + 0.2 * vnoise(p * 3.4));
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	vec3 c = base_color;
	float rough = roughness_value;
	float spec = 0.36;
	float ao = 1.0;

	float n_big = fbm3(p * 0.075);
	float n_mid = fbm3(p * 0.33 + 11.0);
	float n_fine = vnoise(p * 3.4);

	if (kind == 0 || kind == 1) {
		float patch = smoothstep(0.30, 0.68, n_big);
		c = mix(base_color, accent_color, patch * 0.92);
		// Bercak tanah hangat rimba agar tidak monoton hijau polos
		if (kind == 0) {
			float soil = smoothstep(0.64, 0.84, fbm3(p * 0.14 + vec2(4.2, -2.7)));
			c = mix(c, vec3(0.34, 0.25, 0.14), soil * 0.45);
		}
		float blades = smoothstep(0.52, 0.82, vnoise(p * 9.0)) * smoothstep(0.20, 0.72, n_mid);
		c += vec3(0.06, 0.11, 0.02) * blades;
		// Variasi bunga liar mini / lumut terang
		float speckle = smoothstep(0.92, 0.97, vnoise(p * 4.5 + 19.0));
		c = mix(c, vec3(0.75, 0.72, 0.24), speckle * (kind == 0 ? 0.35 : 0.22));
		c *= 0.86 + 0.24 * n_fine;
		rough = mix(0.92, 0.72, n_mid);
		ao = mix(0.82, 1.0, n_mid);
		if (kind == 1) {
			c = mix(c, vec3(0.46, 0.68, 0.26), smoothstep(0.58, 0.84, n_mid) * 0.18);
		}
	} else if (kind == 2) {
		vec2 ts = p * 0.5;
		vec2 id = floor(ts);
		vec2 f = fract(ts);
		float grout = tile_grout(f, 0.055);
		float tile = hash21(id);
		c = mix(base_color, accent_color, tile * 0.85);
		// Hangatkan sebagian ubin batu alun-alun
		c = mix(c, c * vec3(1.06, 0.99, 0.88), step(0.65, hash21(id + 7.1)));
		c *= 0.9 + 0.18 * n_fine;
		c = mix(base_color * 0.38, c, grout);
		ao = mix(0.55, 1.0, grout);
		rough = mix(0.95, 0.58, grout);
		spec = mix(0.18, 0.48, grout);
	} else if (kind == 3) {
		float patch = smoothstep(0.40, 0.72, n_big);
		c = mix(base_color, accent_color, patch * 0.65);
		c *= 0.84 + 0.24 * n_fine;
		float crack = smoothstep(0.035, 0.0, abs(vnoise(p * 0.9 + 3.0) - 0.5));
		c = mix(c, base_color * 0.4, crack * 0.5);
		// Genangan tipis aspal malam yang memantulkan cahaya
		float puddle = smoothstep(0.66, 0.80, fbm3(p * 0.18 + vec2(-6.4, 3.1)));
		rough = mix(0.84, 0.14, puddle);
		spec = mix(0.35, 0.92, puddle);
		c = mix(c, c * 0.72 + vec3(0.04, 0.06, 0.12), puddle * 0.55);
		ao = mix(0.62, 1.0, 1.0 - crack);
	} else if (kind == 4) {
		float ripple = sin(p.x * 1.6 + sin(p.y * 0.7) * 1.2) * 0.5 + 0.5;
		c = mix(base_color, accent_color, n_big * 0.65 + ripple * 0.24);
		float sparkle = smoothstep(0.94, 0.99, vnoise(p * 12.0));
		c += vec3(0.16, 0.14, 0.08) * sparkle;
		c *= 0.9 + 0.16 * n_fine;
		rough = mix(0.86, 0.62, sparkle);
	} else if (kind == 5) {
		vec2 ts = vec2(p.x * 0.26, p.y * 0.52);
		vec2 id = floor(ts);
		vec2 f = fract(ts);
		float seam = smoothstep(0.0, 0.055, f.y) * smoothstep(1.0, 0.945, f.y)
			* smoothstep(0.0, 0.02, f.x) * smoothstep(1.0, 0.98, f.x);
		float grain = fbm3(vec2(p.x * 0.5, p.y * 5.0) + vec2(id.x * 3.7, id.y * 1.9));
		c = mix(base_color, accent_color, grain);
		c *= 0.8 + 0.28 * hash21(id + 4.0);
		c = mix(base_color * 0.3, c, seam);
		ao = mix(0.48, 1.0, seam);
		rough = mix(0.92, 0.64, grain);
	} else {
		vec2 ts = p * 0.42;
		vec2 id = floor(ts);
		vec2 f = fract(ts);
		float grout = tile_grout(f, 0.055);
		float tile = hash21(id);
		c = mix(base_color, accent_color, tile * 0.82);
		float moss = smoothstep(0.48, 0.72, n_big) * smoothstep(0.32, 0.65, n_mid);
		c = mix(c, vec3(0.20, 0.38, 0.14), moss * 0.6);
		c *= 0.88 + 0.18 * n_fine;
		c = mix(base_color * 0.36, c, grout);
		ao = mix(0.5, 1.0, grout);
		rough = mix(0.94, 0.66, grout);
	}

	// Normal bump prosedural halus agar cahaya matahari membentuk relief tanah
	float eps = 0.08;
	float h0 = height_at(p);
	float hx = height_at(p + vec2(eps, 0.0));
	float hz = height_at(p + vec2(0.0, eps));
	float bump_s = (kind == 2 || kind == 5 || kind == 6) ? 1.65 : (kind == 3 ? 1.15 : 0.9);
	vec3 n_tan = normalize(vec3((h0 - hx) * bump_s, 1.0, (h0 - hz) * bump_s));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_tan, 0.0)).xyz);

	ALBEDO = c;
	AO = ao;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
