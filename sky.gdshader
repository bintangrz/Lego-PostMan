shader_type sky;
// Langit prosedural: gradasi, matahari, awan bergerak, dan bintang saat malam.

uniform vec3 top_color : source_color = vec3(0.10, 0.33, 0.75);
uniform vec3 horizon_color : source_color = vec3(0.72, 0.88, 1.0);
uniform vec3 ground_color : source_color = vec3(0.30, 0.45, 0.62);
uniform vec3 sun_tint : source_color = vec3(1.0, 0.9, 0.72);
uniform vec3 cloud_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cloud_shadow_color : source_color = vec3(0.62, 0.72, 0.86);
uniform float cloud_cover = 0.42;
uniform float cloud_speed = 0.008;
uniform float stars = 0.0;
uniform float sun_size = 0.045;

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
		p = p * 2.07 + vec2(13.7, 7.1);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float y = dir.y;
	vec3 col = mix(horizon_color, top_color, pow(clamp(y, 0.0, 1.0), 0.48));
	col = mix(col, horizon_color * 1.06, (1.0 - smoothstep(0.0, 0.32, abs(y))) * 0.22);
	col = mix(col, ground_color, smoothstep(0.0, -0.16, y));

	float sd = max(dot(dir, LIGHT0_DIRECTION), 0.0);
	float disc = smoothstep(1.0 - sun_size * 0.02, 1.0 - sun_size * 0.006, sd);
	col += sun_tint * (disc * 2.4 + pow(sd, 64.0) * 0.55 + pow(sd, 8.0) * 0.14);

	if (y > -0.03) {
		vec2 uv = dir.xz / (max(y, 0.0) + 0.22) * 0.55;
		uv += TIME * cloud_speed * vec2(1.0, 0.35);
		float n = fbm3(uv * 1.7);
		float n2 = fbm3(uv * 4.2 + 7.0);
		float density = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.26, n + n2 * 0.18);
		float fade = smoothstep(-0.01, 0.18, y);
		vec3 cc = mix(cloud_shadow_color, cloud_color, smoothstep(0.3, 0.75, n2 + n * 0.3));
		cc += sun_tint * pow(sd, 6.0) * 0.35;
		col = mix(col, cc, density * fade * (1.0 - stars * 0.55));
	}

	if (stars > 0.01 && y > 0.02) {
		vec2 suv = dir.xz / (abs(dir.y) + 0.35) * 55.0;
		vec2 cell = floor(suv);
		vec2 f = fract(suv) - 0.5;
		float rnd = hash21(cell);
		float star = step(0.972, rnd) * smoothstep(0.17, 0.0, length(f + (vec2(hash21(cell + 1.0), hash21(cell + 2.0)) - 0.5) * 0.5));
		star *= 0.65 + 0.35 * sin(TIME * (2.0 + rnd * 4.0) + rnd * 30.0);
		col += vec3(0.9, 0.95, 1.0) * star * stars * smoothstep(0.02, 0.25, y) * 1.6;
	}

	COLOR = col;
}
