shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 grid_color : source_color = vec4(0.12, 0.85, 1.0, 0.55);
uniform float cells = 9.0;

void fragment() {
	vec2 p = UV * cells;
	vec2 g = abs(fract(p - 0.5) - 0.5) / fwidth(p);
	float line = 1.0 - smoothstep(0.0, 1.4, min(g.x, g.y));
	float r = distance(UV, vec2(0.5));
	float circle = smoothstep(0.5, 0.455, r);
	ALBEDO = grid_color.rgb * 1.6;
	ALPHA = line * grid_color.a * circle;
}
