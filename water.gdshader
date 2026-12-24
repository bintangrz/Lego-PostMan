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
	float depth_mix = smoothstep(0.24, 0.76, n1 + n2 * 0.3);
	vec3 c = mix(deep_color, shallow_color, depth_mix);
	float crest = smoothstep(0.58, 0.78, n2 + ripple * 0.14);
	c = mix(c, foam_color, crest * foam);
	float spec = pow(max(0.0, ripple * 0.5 + 0.5), 18.0);
	c += sky_tint * spec * 0.36;
	ALBEDO = c;
	EMISSION = c * 0.12;
	ROUGHNESS = 0.10;
	METALLIC = 0.18;
	SPECULAR = 0.80;
}
