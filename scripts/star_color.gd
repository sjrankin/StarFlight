class_name StarColor
extends RefCounted
## Converts a star's B-V color index into the display color used for its point.
##
## B-V runs from about -0.4 (hot, blue-white) to +2.0 (cool, deep orange-red).
## The index is turned into a blackbody temperature (Ballesteros' formula) and then
## into RGB, which gives the familiar blue / white / yellow / orange / red progression.

const DEFAULT_COLOR_INDEX := 0.65  # Sun-like, used when the catalog has no value.


## Returns the sRGB color for a B-V color index.
static func from_color_index(color_index: float) -> Color:
	return from_temperature(temperature_from_color_index(color_index))


## Returns the blackbody temperature in kelvin for a B-V color index (Ballesteros' formula).
static func temperature_from_color_index(color_index: float) -> float:
	var bv := clampf(color_index, -0.4, 2.0)
	return 4600.0 * (1.0 / (0.92 * bv + 1.7) + 1.0 / (0.92 * bv + 0.62))


## Returns the approximate sRGB color of a blackbody at the given temperature.
static func from_temperature(kelvin: float) -> Color:
	var t := clampf(kelvin, 1000.0, 40000.0) / 100.0
	var red: float
	var green: float
	var blue: float

	if t <= 66.0:
		red = 255.0
		green = 99.4708025861 * log(t) - 161.1195681661
	else:
		red = 329.698727446 * pow(t - 60.0, -0.1332047592)
		green = 288.1221695283 * pow(t - 60.0, -0.0755148492)

	if t >= 66.0:
		blue = 255.0
	elif t <= 19.0:
		blue = 0.0
	else:
		blue = 138.5177312231 * log(t - 10.0) - 305.0447927307

	return Color(
		clampf(red, 0.0, 255.0) / 255.0,
		clampf(green, 0.0, 255.0) / 255.0,
		clampf(blue, 0.0, 255.0) / 255.0)
