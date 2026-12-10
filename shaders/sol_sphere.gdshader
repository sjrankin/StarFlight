shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, cull_back, fog_disabled;
// A glowing geodesic sphere that keeps a constant size on screen.

uniform float radius_pixels = 20.0;
uniform vec3 fill_color : source_color = vec3(1.0, 0.8, 0.35);
uniform vec3 edge_color : source_color = vec3(1.0, 0.97, 0.8);

varying vec3 view_position;

void vertex() {
	vec3 center = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float depth = max(-center.z, 0.0001);
	// Convert the pixel radius to a world-space radius at this depth.
	float world_radius = radius_pixels * 2.0 * depth / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	VERTEX *= world_radius;
	view_position = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Flat per-facet normal from screen-space derivatives.
	vec3 face_normal = normalize(cross(dFdx(view_position), dFdy(view_position)));
	float facing = abs(dot(face_normal, normalize(view_position)));
	float shade = 0.35 + 0.65 * facing;

	// Bright edges along the facets.
	float edge_distance = min(COLOR.r, min(COLOR.g, COLOR.b));
	float edge_width = fwidth(edge_distance) * 1.5;
	float edge = 1.0 - smoothstep(0.0, max(edge_width, 0.0001), edge_distance);

	ALBEDO = fill_color * shade * 0.45 + edge_color * edge * 0.9;
}
