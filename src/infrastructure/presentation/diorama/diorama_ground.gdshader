shader_type spatial;
// The ground: colours by vertex with a little grain so that wide patches are not flat.

varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 9631.77);
}

float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1, 0)), f.x), mix(hash(cell + vec2(0, 1)), hash(cell + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float tone = grain(at.xz * 0.45) * 0.6 + grain(at.xz * 2.3) * 0.4;
	ALBEDO = COLOR.rgb * (0.9 + 0.2 * tone);
	ROUGHNESS = 0.96;
	SPECULAR = 0.1;
}
