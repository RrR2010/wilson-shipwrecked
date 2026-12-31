shader_type spatial;
// The sea: COLOR.r is how far from the shore, 0 at it and 1 where it is deep.

uniform vec3 shallow : source_color = vec3(0.45, 0.83, 0.80);
uniform vec3 deep : source_color = vec3(0.07, 0.42, 0.56);
uniform vec3 foam : source_color = vec3(0.95, 0.98, 0.96);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float out_there = COLOR.r;
	float wave = sin(at.x * 0.9 + at.z * 0.5 + TIME * 0.6) * 0.5 + sin(at.z * 1.3 - at.x * 0.4 - TIME * 0.45) * 0.5;
	vec3 tint = mix(shallow, deep, smoothstep(0.02, 0.75, out_there + wave * 0.012));
	float reach = 0.055 + 0.018 * sin(TIME * 0.7 + at.x * 0.15 + at.z * 0.2) + wave * 0.008;
	float edge = 1.0 - smoothstep(reach - 0.018, reach, out_there);
	float line = smoothstep(reach + 0.05, reach + 0.06, out_there + wave * 0.01) * (1.0 - smoothstep(reach + 0.07, reach + 0.08, out_there + wave * 0.01));
	float glint = step(0.985, wave * sin(at.x * 2.1 - TIME * 0.4) * sin(at.z * 1.9 + TIME * 0.3) + 0.12) * step(0.2, out_there);
	ALBEDO = mix(tint, foam, clamp(edge * 0.85 + line * 0.45 + glint * 0.25, 0.0, 1.0));
	ALPHA = mix(0.72, 1.0, smoothstep(0.0, 0.35, out_there));
	ROUGHNESS = 0.25;
	SPECULAR = 0.35;
}
