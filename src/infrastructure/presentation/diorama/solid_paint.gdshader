shader_type spatial;
// The flat paint of everything solid in the diorama. What stands between the camera
// and the one it watches is let through in a dither, but still casts its shadow.

uniform vec3 paint : source_color = vec3(0.6);
uniform float roughness_value = 0.92;
uniform float sway = 0.0;
// How hard it blows: 1 on a clear day.
uniform float wind = 1.0;
// Each placed copy differs this much in lightness.
uniform float variety = 0.08;
uniform vec3 camera_at;
uniform vec3 watched_at;
uniform float clearing = 0.0;

varying vec3 at;
varying float shade;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	shade = 1.0 + (hash(floor(origin.xz * 8.0)) - 0.5) * 2.0 * variety;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway > 0.0) {
		float height = max(world.y - 0.05, 0.0);
		float gust = sin(TIME * 1.3 + origin.x * 0.35 + origin.z * 0.27) + 0.4 * sin(TIME * 3.1 + world.x * 1.7 + world.z);
		VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(gust, 0.0, gust * 0.5)) * sway * wind * height;
	}
	at = world;
}

float threshold(vec2 pixel) {
	int x = int(pixel.x) % 4;
	int y = int(pixel.y) % 4;
	float grid[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (grid[x + y * 4] + 0.5) / 16.0;
}

void fragment() {
	// Only the camera that clears is let through: the one on his face sees things whole.
	if (clearing > 0.0 && !IN_SHADOW_PASS && distance(CAMERA_POSITION_WORLD, camera_at) < 0.5) {
		vec3 line = watched_at - camera_at;
		float along = dot(at - camera_at, line) / dot(line, line);
		float aside = distance(at, camera_at + line * along);
		float hidden = (1.0 - smoothstep(clearing * 0.6, clearing, aside)) * smoothstep(0.7, 1.6, (1.0 - along) * length(line));
		if (hidden * 0.85 > threshold(FRAGCOORD.xy)) {
			discard;
		}
	}
	ALBEDO = paint * shade;
	ROUGHNESS = roughness_value;
	SPECULAR = 0.2;
}
