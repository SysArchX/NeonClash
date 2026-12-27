shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 shaft_color : source_color = vec4(1.0, 0.72, 0.38, 1.0);
uniform float intensity = 0.16;
uniform float phase = 0.0;

void fragment() {
	// soft beam: bright core along X, fading at both edges and top/bottom
	float edge_x = smoothstep(0.0, 0.35, UV.x) * (1.0 - smoothstep(0.65, 1.0, UV.x));
	float edge_y = smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.72, 1.0, UV.y));
	float streak = 0.72 + 0.28 * sin(UV.x * 22.0 + TIME * 0.6 + phase) * sin(UV.y * 5.0 - TIME * 0.3 + phase);
	float shimmer = 0.85 + 0.15 * sin(TIME * 0.9 + phase * 3.0);
	float a = edge_x * edge_y * streak * shimmer * intensity;
	ALBEDO = shaft_color.rgb;
	ALPHA = clamp(a, 0.0, 1.0);
}
