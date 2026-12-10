class_name ViewSettings
extends RefCounted
## The Names, Constellations and Brightness choices, remembered between runs.

const PATH := "user://settings.cfg"
const SECTION := "view"

var names_on := true
var constellations_on := true
var sol_shape_on := true
var brightness := 1.0


## Loads the saved choices. Anything missing or unreadable keeps its default.
static func load_saved() -> ViewSettings:
	var settings := ViewSettings.new()
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		settings.names_on = bool(file.get_value(SECTION, "names", settings.names_on))
		settings.constellations_on = bool(file.get_value(SECTION, "constellations", settings.constellations_on))
		settings.sol_shape_on = bool(file.get_value(SECTION, "sol_shape", settings.sol_shape_on))
		settings.brightness = clampf(float(file.get_value(SECTION, "brightness", settings.brightness)), 0.0, 2.0)
	return settings


func save() -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "names", names_on)
	file.set_value(SECTION, "constellations", constellations_on)
	file.set_value(SECTION, "sol_shape", sol_shape_on)
	file.set_value(SECTION, "brightness", brightness)
	file.save(PATH)
