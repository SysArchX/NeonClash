shader_type canvas_item;

uniform float strength = 0.0;
uniform vec4 line_color : source_color = vec4(1.0, 0.86, 0.55, 1.0);
uniform vec4 bg_color : source_color = vec4(0.05, 0.02, 0.12, 1.0);
uniform float density = 46.0;
uniform float inner = 0.34;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	vec2 uv = UV - 0.5;
	uv.x *= 1.78;
	float d = length(uv);
	float ang = atan(uv.y, uv.x);
	float a01 = (ang + 3.14159265) / 6.2831853;
	float cell = floor(a01 * density);
	float rnd = hash11(cell);
	float rnd2 = hash11(cell + 7.3);
	float spin = TIME * (1.5 + rnd * 2.0);
	float sector = fract(a01 * density + spin * (0.08 + rnd2 * 0.10));
	float line = smoothstep(0.42, 0.5, sector) * (1.0 - smoothstep(0.5, 0.58, sector));
	float flick = 0.55 + 0.45 * sin(TIME * (6.0 + rnd * 9.0) + rnd2 * 20.0);
	float falloff = smoothstep(inner, inner + 0.32, d);
	float alpha = line * flick * falloff * strength;
	float dark = (1.0 - smoothstep(inner - 0.05, inner + 0.45, d)) * strength;
	vec3 col = mix(bg_color.rgb, line_color.rgb, clamp(line * falloff * 1.2, 0.0, 1.0));
	COLOR = vec4(col, clamp(alpha * 0.85 + dark * 0.72 * strength, 0.0, 0.95));
}
