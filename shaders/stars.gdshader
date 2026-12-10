shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, cull_disabled, fog_disabled, skip_vertex_transform;

// Draws every star as a round, additive point. Apparent magnitude is worked out per
// vertex from the star's absolute magnitude (UV.x) and its distance from the camera,
// so stars brighten and grow as you fly toward them. Stars that are far from the camera
// compared with the orbit distance are also faded, which gives depth when zoomed out.
//
// When `beta` is above zero the camera is treated as moving along `heading` (view space; straight
// ahead, -Z, unless the camera is turned away from its direction of travel) at that fraction of the speed of light, and special relativity is applied:
//   - aberration: each star's direction is shifted toward the direction of travel,
//   - Doppler shift: the star's temperature (UV.y, kelvin) is scaled by the Doppler
//     factor, so stars ahead turn blue and stars behind turn red,
//   - searchlight effect: brightness scales with the square of the Doppler factor.

uniform float limiting_magnitude = 8.0;
uniform float focus_distance = 30.0;
uniform float max_point_size = 14.0;
uniform float size_scale = 1.0;
uniform float depth_fade_scale = 5.0;
uniform float beta = 0.0;
uniform vec3 heading = vec3(0.0, 0.0, -1.0);  // Direction of travel in view space.
uniform float aberration_scale = 0.5;  // Fraction of the true aberration to show.
uniform float star_brightness = 1.0;  // User brightness control, 0 to 2.

varying float brightness;
varying vec3 tint;

// Approximate sRGB color of a blackbody, returned in linear space.
vec3 blackbody(float kelvin) {
	float t = clamp(kelvin, 1000.0, 40000.0) / 100.0;
	float hot = max(t - 60.0, 0.001);
	float red = t <= 66.0 ? 255.0 : 329.698727446 * pow(hot, -0.1332047592);
	float green = t <= 66.0 ? 99.4708025861 * log(t) - 161.1195681661
		: 288.1221695283 * pow(hot, -0.0755148492);
	float blue = t >= 66.0 ? 255.0
		: (t <= 19.0 ? 0.0 : 138.5177312231 * log(max(t - 10.0, 0.001)) - 305.0447927307);
	return pow(clamp(vec3(red, green, blue) / 255.0, 0.0, 1.0), vec3(2.2));
}

void vertex() {
	vec3 view_position = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float parsecs = max(length(view_position), 0.0005);

	float doppler = 1.0;
	float shift = 1.0;  // Perceived color shift derived from `doppler`.
	float glow = 1.0;  // Perceived brightness change derived from `doppler`.
	tint = COLOR.rgb;
	float visibility = 1.0;
	float size_limit = max_point_size;
	if (beta > 0.0) {
		// Ahead, the beaming makes thousands of stars overlap; keep them small and dim
		// enough that the crowd stays readable instead of saturating to white.
		size_limit = 4.0;
		vec3 photon = -view_position / parsecs;
		float along = dot(photon, heading);
		float gamma = inversesqrt(1.0 - beta * beta);

		// Aberration: Lorentz-transform the star's incoming photon into the camera's frame.
		// At full speed nearly the whole sky is squeezed into a small disk ahead and the
		// sides and rear are empty, so the bunching is eased by `aberration_scale`. That
		// keeps stars at the sides and behind in view while they still crowd ahead.
		float beta_view = beta * aberration_scale;
		float gamma_view = inversesqrt(1.0 - beta_view * beta_view);
		vec3 shifted = photon + ((gamma_view - 1.0) * along - gamma_view * beta_view) * heading;
		view_position = -normalize(shifted) * parsecs;

		// Doppler factor from where the star appears in the camera's frame: above one
		// within about 25 degrees of the direction of travel (blue), below one everywhere
		// else (red), and smallest directly behind.
		float cos_view = dot(normalize(view_position), heading);
		doppler = 1.0 / (gamma * (1.0 - beta * cos_view));

		// At 0.995 c the true shift is a factor of ten or more, which pushes nearly every
		// star outside the forward disk into the infrared and out of sight. Compress it
		// (a power below one keeps its direction) so stars at the sides and behind still
		// show a clear red shift while stars ahead turn blue.
		// Blue shift is kept strong so stars ahead are clearly blue, while red shift is
		// compressed harder because the full effect would erase the sides and rear.
		shift = doppler > 1.0 ? pow(doppler, 0.75) : pow(doppler, 0.4);
		glow = doppler > 1.0 ? pow(doppler, 0.3) : pow(doppler, 0.2);
		// Only the blue-shifted crowd ahead needs dimming; the red-shifted rest stays visible.
		visibility = mix(1.0, 0.6, smoothstep(0.8, 2.0, shift));
		float kelvin = UV.y * shift;
		tint = blackbody(kelvin);
		visibility *= smoothstep(400.0, 1400.0, kelvin);  // Shifted into the infrared.
	}
	VERTEX = view_position;

	float magnitude = UV.x + 5.0 * log(parsecs / 10.0) / log(10.0)
		- 5.0 * log(glow) / log(10.0);
	// The brightness control shifts the faintest visible magnitude by up to 3 either way.
	float excess = limiting_magnitude + (star_brightness - 1.0) * 3.0 - magnitude;

	float fade_range = focus_distance * depth_fade_scale + 150.0;
	float depth_fade = 1.0 / (1.0 + pow(parsecs / fade_range, 2.0));

	POINT_SIZE = clamp(1.0 + max(excess, 0.0) * 0.6, 1.0, size_limit) * size_scale;
	brightness = clamp(0.3 + excess * 0.18, 0.0, 1.0) * depth_fade * visibility * star_brightness;
}

void fragment() {
	vec2 offset = POINT_COORD * 2.0 - 1.0;
	float falloff = smoothstep(1.0, 0.0, dot(offset, offset));
	ALBEDO = tint;
	ALPHA = falloff * brightness;
}
