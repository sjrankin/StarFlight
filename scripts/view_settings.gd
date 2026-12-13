class_name ViewSettings
extends RefCounted
## The Names, Constellations and Brightness choices, remembered between runs.

const PATH := "user://settings.cfg"
const SECTION := "view"

var names_mode := StarLabels.Mode.ALL
var constellations_on := true
var sol_shape_on := true
var brightness := 1.0


## Loads the saved choices. Anything missing or unreadable keeps its default.
static func load_saved() -> ViewSettings:
	var settings := ViewSettings.new()
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		# Older files stored Names as on or off.
		var saved_names: Variant = file.get_value(SECTION, "names", settings.names_mode)
		if saved_names is bool:
			settings.names_mode = StarLabels.Mode.ALL if saved_names else StarLabels.Mode.NONE
		else:
			settings.names_mode = clampi(int(saved_names), StarLabels.Mode.ALL, StarLabels.Mode.NONE) as StarLabels.Mode
		settings.constellations_on = bool(file.get_value(SECTION, "constellations", settings.constellations_on))
		settings.sol_shape_on = bool(file.get_value(SECTION, "sol_shape", settings.sol_shape_on))
		settings.brightness = clampf(float(file.get_value(SECTION, "brightness", settings.brightness)), 0.0, 2.0)
	return settings


func save() -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "names", names_mode)
	file.set_value(SECTION, "constellations", constellations_on)
	file.set_value(SECTION, "sol_shape", sol_shape_on)
	file.set_value(SECTION, "brightness", brightness)
	file.save(PATH)
