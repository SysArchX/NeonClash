shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

// Clean floor that runs from the far horizon to the bottom edge of the screen.
// It carries the mood of the current theme (stone, snow, leaves, night) and
// melts into the horizon haze so there is never a visible stage edge.

uniform vec3 base_color : source_color = vec3(0.20, 0.13, 0.17);
uniform vec3 mid_color : source_color = vec3(0.42, 0.25, 0.24);
uniform vec3 far_color : source_color = vec3(0.95, 0.56, 0.32);
uniform vec3 sun_color : source_color = vec3(1.0, 0.74, 0.42);
uniform vec3 line_color : source_color = vec3(0.07, 0.04, 0.07);
uniform float tile_size = 2.6;
uniform float pattern = 1.0;
uniform float glow = 1.0;
uniform float sun_x = 1.4;
uniform float shadow_mix = 0.0;
uniform vec3 shadow_color : source_color = vec3(0.05, 0.06, 0.16);

varying vec3 wp;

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

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// distance from the fighters (z=0) towards the horizon
	float depth = clamp((-wp.z + 2.0) / 34.0, 0.0, 1.0);
	vec3 col = mix(base_color, mid_color, smoothstep(0.0, 0.42, depth));
	col = mix(col, far_color, smoothstep(0.30, 1.0, depth));

	// large stone slabs (pattern=1) or soft ripples (pattern=0)
	vec2 uv = wp.xz / tile_size;
	float row = mod(floor(uv.y), 2.0) * 0.5;
	vec2 cuv = vec2(uv.x + row, uv.y);
	vec2 cell = floor(cuv);
	vec2 f = fract(cuv);
	float ex = smoothstep(0.0, 0.055, f.x) * smoothstep(0.0, 0.055, 1.0 - f.x);
	float ey = smoothstep(0.0, 0.045, f.y) * smoothstep(0.0, 0.045, 1.0 - f.y);
	float edge = ex * ey;
	float tile_n = hash21(cell);
	float wear = vnoise(wp.xz * 1.7) * 0.16 + vnoise(wp.xz * 5.3) * 0.06;
	vec3 tile_col = col * (0.84 + 0.22 * tile_n + wear);
	tile_col = mix(tile_col, tile_col * vec3(1.08, 1.0, 0.94), smoothstep(0.55, 0.9, vnoise(wp.xz * 0.6 + 7.0)));
	vec3 grout = mix(col * 0.62, line_color, 0.55);
	vec3 pat = mix(grout, tile_col, edge);
	col = mix(col, pat, pattern * (1.0 - smoothstep(0.55, 0.95, depth)));

	// fine grain
	float grain = (hash21(floor(wp.xz * 14.0)) - 0.5) * 0.045;
	col += grain * (1.0 - depth * 0.6);

	// sun / moon reflection column on the floor
	float sx = exp(-pow((wp.x - sun_x) / (3.2 + depth * 5.0), 2.0));
	float shimmer = 0.65 + 0.35 * sin(wp.z * 1.9 + TIME * 0.7);
	col += sun_color * sx * glow * (0.10 + 0.42 * smoothstep(0.05, 0.95, depth)) * shimmer;

	// darken the nearest strip under the HUD so fighters read clearly
	col *= mix(0.84, 1.04, smoothstep(-0.15, 0.25, depth));

	// super / shadow mode
	col = mix(col, shadow_color * (0.7 + 0.5 * tile_n), clamp(shadow_mix, 0.0, 1.0) * 0.82);

	ALBEDO = col;
}
