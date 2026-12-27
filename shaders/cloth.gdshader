shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform vec3 base_color : source_color = vec3(0.62, 0.07, 0.10);
uniform vec3 trim_color : source_color = vec3(0.95, 0.72, 0.28);
uniform float wave_amp = 0.10;
uniform float wave_speed = 3.2;
uniform float phase = 0.0;

void vertex() {
	float w = UV.y;
	float wave = sin(TIME * wave_speed + UV.y * 6.0 + UV.x * 2.4 + phase);
	float wave2 = sin(TIME * wave_speed * 1.7 + UV.y * 11.0 + phase * 2.0);
	VERTEX.z += (wave * 0.75 + wave2 * 0.25) * wave_amp * w;
	VERTEX.x += wave * wave_amp * 0.25 * w;
}

void fragment() {
	float border = step(0.90, UV.x) + step(UV.x, 0.10) + step(0.93, UV.y);
	vec3 c = mix(base_color, trim_color, clamp(border, 0.0, 1.0));
	float weave = 0.92 + 0.08 * sin(UV.y * 160.0) * sin(UV.x * 60.0);
	ALBEDO = c * weave;
	ROUGHNESS = 0.95;
	EMISSION = c * 0.10;
}
