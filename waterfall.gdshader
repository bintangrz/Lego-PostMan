shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Air terjun: aliran vertikal berbusa.

uniform vec3 water_color : source_color = vec3(0.35, 0.72, 0.95);
uniform vec3 foam_color : source_color = vec3(0.92, 0.98, 1.0);
uniform float speed = 0.8;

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
		p = p * 2.0 + vec2(3.1, 8.7);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV * vec2(4.0, 1.0);
	float flow = fbm3(vec2(uv.x * 2.2, uv.y * 3.0 - TIME * speed * 2.4));
	float streak = smoothstep(0.42, 0.72, flow + UV.y * 0.12);
	float edge = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	vec3 c = mix(water_color, foam_color, streak);
	ALBEDO = c;
	EMISSION = c * 0.3;
	ROUGHNESS = 0.25;
	SPECULAR = 0.6;
	ALPHA = (0.55 + 0.45 * streak) * (0.35 + 0.65 * edge);
}
