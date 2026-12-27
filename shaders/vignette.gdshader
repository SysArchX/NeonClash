shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.01, 0.0, 0.04, 0.62);
uniform float inner = 0.30;
uniform float outer = 0.82;

void fragment() {
	vec2 uv = UV - 0.5;
	uv.x *= 1.25;
	float d = length(uv);
	float v = smoothstep(inner, outer, d);
	COLOR = vec4(tint.rgb, v * tint.a);
}
