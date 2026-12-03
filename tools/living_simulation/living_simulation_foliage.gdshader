shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform float wind_phase = 0.0;
uniform float storm = 0.0;

void vertex() {
	// Authored flexibility in UV.x keeps trunks and the base of leaves fixed.
	float gust = sin(wind_phase * 1.7 + UV.y) + 0.36 * sin(wind_phase * 3.2 - UV.y);
	float bend = UV.x * mix(0.046, 0.15, storm);
	VERTEX.x += bend * gust;
	VERTEX.z -= bend * (0.36 * gust + 0.18 * cos(wind_phase + UV.y));
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.92;
	SPECULAR = 0.16;
	BACKLIGHT = COLOR.rgb * 0.18;
}
