shader_type spatial;
// Water lying in or on a thing: its own colour, a slow ripple of light and a surface
// that rises and falls a little. Every surface the look file calls water gets it.

uniform vec3 paint : source_color = vec3(0.25, 0.65, 0.75);
uniform float ripple = 0.008;

varying vec3 at;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (NORMAL.y > 0.5) {
		VERTEX.y += (sin(world.x * 5.0 + TIME * 1.7) + sin(world.z * 6.3 - TIME * 1.3)) * ripple;
	}
	at = world;
}

void fragment() {
	float wave = sin(at.x * 7.0 + at.z * 3.0 + TIME * 1.4) * sin(at.z * 8.0 - at.x * 2.0 - TIME * 1.1);
	float ring = smoothstep(0.55, 0.75, sin(length(at.xz * 6.0) * 1.7 - TIME * 2.0) * wave + wave * 0.4);
	ALBEDO = mix(paint * (1.0 + wave * 0.12), vec3(0.93, 0.98, 1.0), ring * 0.5);
	ROUGHNESS = 0.18;
	SPECULAR = 0.5;
}
