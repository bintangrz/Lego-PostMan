shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Air laut & sungai: ombak bergerak, buih, dan kilau.

uniform vec3 deep_color : source_color = vec3(0.02, 0.18, 0.42);
uniform vec3 shallow_color : source_color = vec3(0.06, 0.5, 0.72);
uniform vec3 foam_color : source_color = vec3(0.82, 0.95, 1.0);
uniform vec3 sky_tint : source_color = vec3(0.45, 0.65, 0.9);
uniform float wave_amp = 0.16;
uniform float speed = 0.7;
uniform float scale = 0.1;
uniform float foam = 0.55;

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
		p = p * 2.1 + vec2(5.2, 1.3);
		a *= 0.5;
	}
	return v;
}

float wave(vec2 p, float t) {
	return sin(p.x * 0.33 + t * 1.1) * 0.5
		+ sin(p.y * 0.41 - t * 0.9 + 1.3) * 0.3
		+ sin((p.x + p.y) * 0.21 + t * 0.6) * 0.2;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wpos = wp;
	VERTEX.y += wave(wp.xz, TIME * speed) * wave_amp;
}

void fragment() {
	vec2 p = wpos.xz;
	float t = TIME * speed;
	float n1 = fbm3(p * scale + vec2(t * 0.08, t * 0.05));
	float n2 = fbm3(p * scale * 2.3 - vec2(t * 0.11, t * 0.07) + n1 * 1.5);
	float ripple = sin(p.x * 0.6 + p.y * 0.35 + t * 2.0 + n1 * 6.0);
	float depth_mix = smoothstep(0.22, 0.78, n1 + n2 * 0.35);
	vec3 c = mix(deep_color, shallow_color, depth_mix);
	// Caustic shimmer tropis bergerak di bawah permukaan air
	float c1 = abs(sin((p.x * 0.55 + t * 0.6) + n1 * 4.2));
	float c2 = abs(sin((p.y * 0.62 - t * 0.5) + n2 * 4.0));
	float caustic = smoothstep(0.76, 0.98, 1.0 - min(c1, c2));
	c += shallow_color * caustic * 0.28;
	float crest = smoothstep(0.56, 0.76, n2 + ripple * 0.14);
	c = mix(c, foam_color, crest * foam);
	// Fresnel pantulan langit lembut
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	c = mix(c, sky_tint * 1.15, fres * 0.38);
	float spec = pow(max(0.0, ripple * 0.5 + 0.5), 22.0);
	c += sky_tint * spec * 0.45;
	// Normal riak air agar kilau matahari lebih hidup
	float rx = cos(p.x * 0.7 + t * 1.8 + n1 * 5.0) * 0.14;
	float rz = cos(p.y * 0.65 - t * 1.5 + n2 * 5.0) * 0.14;
	vec3 wn = normalize(vec3(rx, 1.0, rz));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = c;
	EMISSION = c * 0.14;
	ROUGHNESS = 0.08;
	METALLIC = 0.22;
	SPECULAR = 0.88;
}
