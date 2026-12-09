shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, cull_disabled, fog_disabled;

// Draws every star as a round, additive point. Apparent magnitude is worked out per
// vertex from the star's absolute magnitude (UV.x) and its distance from the camera,
// so stars brighten and grow as you fly toward them. Stars that are far from the camera
// compared with the orbit distance are also faded, which gives depth when zoomed out.

uniform float limiting_magnitude = 8.0;
uniform float focus_distance = 30.0;
uniform float max_point_size = 14.0;
uniform float size_scale = 1.0;
uniform float depth_fade_scale = 5.0;

varying float brightness;

void vertex() {
	vec3 view_position = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float parsecs = max(length(view_position), 0.0005);
	float magnitude = UV.x + 5.0 * log(parsecs / 10.0) / log(10.0);
	float excess = limiting_magnitude - magnitude;

	float fade_range = focus_distance * depth_fade_scale + 150.0;
	float depth_fade = 1.0 / (1.0 + pow(parsecs / fade_range, 2.0));

	POINT_SIZE = clamp(1.0 + max(excess, 0.0) * 0.6, 1.0, max_point_size) * size_scale;
	brightness = clamp(0.3 + excess * 0.18, 0.0, 1.0) * depth_fade;
}

void fragment() {
	vec2 offset = POINT_COORD * 2.0 - 1.0;
	float falloff = smoothstep(1.0, 0.0, dot(offset, offset));
	ALBEDO = COLOR.rgb;
	ALPHA = falloff * brightness;
}
