// A layer laid over any model to show a state of its surface (wet, rotten, dirty, burnt, worn).
// It is a second material drawn on top (GeometryInstance3D.material_overlay), so no model needs
// a variant, a UV or a texture: the blotches are noise in the model's own space.
shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;

// Two tones of the layer, mixed in patches; alpha is how much of the model they hide.
uniform vec4 first : source_color = vec4(0.1, 0.1, 0.1, 0.8);
uniform vec4 second : source_color = vec4(0.2, 0.2, 0.2, 0.8);
// How much of the first tone lies evenly everywhere, under the blotches.
uniform float wash : hint_range(0.0, 1.0) = 0.0;
// Share of the surface covered, blotches per metre, their stretch and how soft their edge is.
uniform float cover : hint_range(0.0, 1.0) = 0.5;
uniform float scale = 9.0;
uniform vec3 stretch = vec3(1.0);
uniform float soft = 0.04;
// 1 gathers it near the ground, -1 near the top; "height" is where that fades out, in metres.
uniform float from_ground : hint_range(-1.0, 1.0) = 0.0;
uniform float height = 0.5;
uniform float roughness_of : hint_range(0.0, 1.0) = 0.9;
// How far the state has come, so that it can fade in.
uniform float amount : hint_range(0.0, 1.0) = 1.0;
// The see-through hole of solid_paint.gdshader, kept the same so the layer opens with it.
uniform vec3 camera_at;
uniform vec3 watched_at;
uniform float clearing = 0.0;

varying vec3 local;
varying float risen;
varying vec3 at;

void vertex() {
	local = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	risen = at.y - NODE_POSITION_WORLD.y;
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3)) * 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

// Value noise: the eight corners of the cell, blended.
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float threshold(vec2 pixel) {
	int x = int(pixel.x) % 4;
	int y = int(pixel.y) % 4;
	float grid[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (grid[x + y * 4] + 0.5) / 16.0;
}

void fragment() {
	if (clearing > 0.0) {
		vec3 line = watched_at - camera_at;
		float along = dot(at - camera_at, line) / dot(line, line);
		float aside = distance(at, camera_at + line * along);
		float hidden = (1.0 - smoothstep(clearing * 0.6, clearing, aside)) * smoothstep(0.7, 1.6, (1.0 - along) * length(line));
		if (hidden * 0.85 > threshold(FRAGCOORD.xy)) {
			discard;
		}
	}
	vec3 p = local * scale * stretch;
	float n = noise(p) * 0.65 + noise(p * 2.7) * 0.35;
	float low = 0.5 - clamp(risen / height, 0.0, 1.0);
	// Noise gathers around one half, so the threshold moves in a narrower band than "cover".
	float limit = mix(0.82, 0.18, cover);
	float mask = smoothstep(limit - soft, limit + soft, n + from_ground * low * 0.5);
	vec4 tone = mix(first, second, smoothstep(0.42, 0.58, noise(p * 1.9 + vec3(7.0))));
	float patch = tone.a * mask;
	ALBEDO = mix(first.rgb, tone.rgb, mask);
	ALPHA = (wash + patch * (1.0 - wash)) * amount;
	ROUGHNESS = roughness_of;
}
