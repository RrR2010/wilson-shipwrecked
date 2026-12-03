shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform bool open_water = false;
uniform vec3 ocean_tint;
uniform vec2 camp_center = vec2(3.2, 4.5);
uniform vec2 roof_min = vec2(-1.63, -1.15);
uniform vec2 roof_max = vec2(1.57, 1.22);
uniform float surface_wetness : hint_range(0.0, 1.0) = 0.0;
uniform bool roof_complete = false;
uniform vec4 footpath_tint : source_color = vec4(0.64, 0.52, 0.34, 1.0);
varying vec3 island_point;

float segment_distance(vec2 p, vec2 a, vec2 b) {
	vec2 direction = b - a;
	return length(p - a - direction * clamp(dot(p - a, direction) / dot(direction, direction), 0.0, 1.0));
}

void vertex() {
	island_point = VERTEX;
}

void fragment() {
	vec2 p = island_point.xz;
	vec2 local = p - camp_center;
	float land = smoothstep(-0.56, -0.23, island_point.y);
	float grain = sin(p.x * 3.4 + p.y * 1.8) * cos(p.y * 3.1 - p.x * 1.45);
	float color_break = sin(p.x * 1.74 + p.y * 0.56) * cos(p.y * 1.5) * 0.05 + grain * 0.022;
	float dist = min(segment_distance(local, vec2(0.57, 0.54), vec2(2.62, 0.54)),
		min(segment_distance(local, vec2(2.62, 0.54), vec2(3.62, 1.77)),
		segment_distance(local, vec2(3.62, 1.77), vec2(4.52, 4.29))));
	float trail = 1.0 - smoothstep(0.27, 0.68, dist + grain * 0.14);
	float clearing = 1.0 - smoothstep(0.66, 1.04, length(local / vec2(2.1, 1.58)) + grain * 0.08);
	float worn = max(trail * 0.77, clearing * 0.92) * land;

	vec2 roof_gap = max(roof_min - local, local - roof_max);
	float roof_edge = max(roof_gap.x, roof_gap.y);
	float under_roof = roof_complete ? 1.0 - smoothstep(-0.24, 0.12, roof_edge + grain * 0.07) : 0.0;
	float exposed = land * (1.0 - under_roof);
	float wet = surface_wetness * exposed;
	vec3 dry = mix(open_water ? ocean_tint : COLOR.rgb, footpath_tint.rgb, worn);
	dry *= 1.0 + color_break * land;
	// A pale, interrupted wash line just above the lagoon, not a hard stripe.
	float wash_y = island_point.y + grain * 0.009;
	float foam = smoothstep(-0.581, -0.558, wash_y) * (1.0 - smoothstep(-0.549, -0.530, wash_y));
	foam *= mix(0.20, 0.76, smoothstep(-0.6, 0.5, sin(p.x * 1.1 - p.y * 0.8) + grain * 0.25));
	dry = mix(dry, vec3(0.58, 0.72, 0.64), foam);
	ALBEDO = dry * mix(vec3(1.0), vec3(0.57, 0.62, 0.65), wet);
	ROUGHNESS = mix(0.94, 0.48, wet * mix(0.65, 1.0, worn));
	SPECULAR = mix(0.13, 0.27, wet);
}
