shader_type spatial;
// Water lying in or on a thing: its own colour, a slow ripple of light and a surface
// that rises and falls a little. Every surface the look file calls water gets it.

uniform vec3 paint : source_color = vec3(0.25, 0.65, 0.75);
uniform float ripple = 0.008;
// Water paler than this range (linear luminance) is deepened, so that full daylight does
// not wash it out to white; darker water keeps its own colour.
uniform vec2 pale_from_to = vec2(0.35, 0.55);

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
	// The colour times itself drops the weakest channel most: deeper, with the same hue.
	float pale = smoothstep(pale_from_to.x, pale_from_to.y, dot(paint, vec3(0.2126, 0.7152, 0.0722)));
	vec3 body = mix(paint, paint * paint, pale);
	ALBEDO = mix(body * (1.0 + wave * 0.12), vec3(0.93, 0.98, 1.0), ring * 0.5);
	ROUGHNESS = 0.18;
	SPECULAR = 0.5;
}
