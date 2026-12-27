shader_type sky;

uniform vec3 top_color : source_color = vec3(0.09, 0.07, 0.27);
uniform vec3 mid_color : source_color = vec3(0.58, 0.21, 0.44);
uniform vec3 horizon_color : source_color = vec3(1.0, 0.56, 0.24);
uniform vec3 low_color : source_color = vec3(0.42, 0.18, 0.30);
uniform vec3 sun_color : source_color = vec3(1.0, 0.86, 0.58);
uniform vec3 sun_dir = vec3(0.18, 0.10, -1.0);
uniform float sun_size = 0.060;
uniform vec3 cloud_dark : source_color = vec3(0.20, 0.11, 0.30);
uniform vec3 cloud_lit_a : source_color = vec3(0.90, 0.42, 0.36);
uniform vec3 cloud_lit_b : source_color = vec3(1.0, 0.74, 0.48);
uniform float cloud_amount = 0.88;
uniform float cloud_speed = 0.004;
uniform float star_amount = 0.0;
uniform float moon_amount = 0.0;
uniform vec3 moon_color : source_color = vec3(0.86, 0.92, 1.0);
uniform vec3 star_color : source_color = vec3(0.9, 0.94, 1.0);
uniform float shadow_mix = 0.0;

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

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 5; i++) {
		v += amp * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		amp *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 col;
	if (h >= 0.0) {
		float e = clamp(h, 0.0, 1.0);
		col = mix(horizon_color, mid_color, smoothstep(0.015, 0.085, e));
		col = mix(col, top_color, smoothstep(0.085, 0.34, e));
	} else {
		col = mix(horizon_color, low_color, clamp(-h * 3.0, 0.0, 1.0));
	}

	// stars (visible on night / dawn themes)
	if (star_amount > 0.001 && h > 0.02) {
		vec2 suv = d.xz / (d.y + 0.35);
		vec2 grid = floor(suv * 34.0);
		vec2 f = fract(suv * 34.0);
		float rnd = hash21(grid);
		float tw = 0.65 + 0.35 * sin(TIME * (1.2 + rnd * 2.5) + rnd * 40.0);
		float star = smoothstep(0.13, 0.0, length(f - 0.5)) * step(0.90, rnd);
		float fogfade = smoothstep(0.02, 0.28, h);
		col += star_color * star * tw * star_amount * fogfade * 1.6;
	}

	vec3 sd = normalize(sun_dir);
	float s = max(dot(d, sd), 0.0);
	float glow = pow(s, 40.0) * 0.55 + pow(s, 9.0) * 0.16;
	col += sun_color * glow * (1.0 - shadow_mix * 0.7) * mix(1.0, 0.35, moon_amount);

	if (h >= 0.0) {
		float top_mask = 1.0 - smoothstep(0.62, 0.95, h);
		if (h > 0.02 && cloud_amount > 0.01) {
			vec2 uv = d.xz / (d.y + 0.16);
			vec2 wind = vec2(TIME * cloud_speed, TIME * cloud_speed * 0.35);
			float n = fbm(uv * 0.75 + wind);
			float n2 = fbm(uv * 1.9 + wind * 1.6 + 3.7);
			float dens = smoothstep(0.48, 0.78, n * 0.8 + n2 * 0.28);
			float side = dens * top_mask;
			float lit = smoothstep(0.35, 0.80, n2) * (0.30 + 0.70 * pow(s, 2.5));
			vec3 lit_cloud = mix(cloud_lit_a, cloud_lit_b, lit);
			vec3 ccol = mix(cloud_dark, lit_cloud, lit);
			ccol += sun_color * pow(s, 6.0) * 0.45 * mix(1.0, 0.4, moon_amount);
			col = mix(col, ccol, side * cloud_amount);
		}
		float size_n = mix(sun_size, sun_size * 0.62, moon_amount);
		float disc = smoothstep(cos(size_n), cos(size_n * 0.84), s);
		col += mix(sun_color, moon_color, moon_amount) * disc * mix(2.4, 1.9, moon_amount) * (1.0 - shadow_mix * 0.8);
	}

	// shadow form: deep indigo night with pale moon
	vec3 shadow_col = mix(vec3(0.10, 0.09, 0.26), vec3(0.02, 0.02, 0.08), clamp(h, 0.0, 1.0));
	shadow_col += vec3(0.55, 0.62, 1.0) * pow(s, 30.0) * 0.8;
	col = mix(col, shadow_col, clamp(shadow_mix, 0.0, 1.0));
	COLOR = col;
}
