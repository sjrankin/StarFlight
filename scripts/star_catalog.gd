class_name StarCatalog
extends RefCounted
## Star data parsed from the HYG database CSV (Hipparcos + Yale Bright Star + Gliese).
##
## Positions are in parsecs. They are converted from the catalogue's equatorial frame
## (x to the vernal equinox, z to the north celestial pole) into Godot's Y-up frame,
## with Sol at the origin.

## Path of the catalogue inside the project.
const DEFAULT_PATH := "res://data/stars.dat"

## Rows with this distance (parsecs) or more have no usable parallax.
const UNKNOWN_DISTANCE := 99999.0

var positions := PackedVector3Array()
var colors := PackedColorArray()
var absolute_magnitudes := PackedFloat32Array()
var load_error := ""


var count: int:
	get: return positions.size()


## Loads and parses the catalogue. On failure the result is empty and `load_error` is set.
static func load_from(path: String = DEFAULT_PATH) -> StarCatalog:
	var catalog := StarCatalog.new()
	catalog._parse(path)
	return catalog


func _parse(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		load_error = "Could not open %s (error %d).\nRun tools/fetch_data.sh to rebuild the star catalogue." % [
			path, FileAccess.get_open_error()]
		return

	var header := file.get_csv_line()
	var columns := {}
	for index in header.size():
		columns[header[index]] = index
	for required in ["dist", "absmag", "ci", "x", "y", "z"]:
		if not columns.has(required):
			load_error = "Catalogue %s has no '%s' column." % [path, required]
			return

	var dist_col: int = columns["dist"]
	var absmag_col: int = columns["absmag"]
	var ci_col: int = columns["ci"]
	var x_col: int = columns["x"]
	var y_col: int = columns["y"]
	var z_col: int = columns["z"]
	var needed := maxi(maxi(dist_col, absmag_col), maxi(maxi(ci_col, x_col), maxi(y_col, z_col)))

	# Colours depend only on the index, so cache by quantised value (about 0.01 steps).
	var color_cache := {}

	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() <= needed:
			continue
		if row[dist_col].to_float() >= UNKNOWN_DISTANCE:
			continue

		# Catalogue (x, y, z) -> Godot (x, z, -y): keeps handedness, makes the pole point up.
		var x := row[x_col].to_float()
		var y := row[y_col].to_float()
		var z := row[z_col].to_float()
		positions.append(Vector3(x, z, -y))

		var color_index: float = StarColor.DEFAULT_COLOR_INDEX
		if not row[ci_col].is_empty():
			color_index = row[ci_col].to_float()
		var key := roundi(color_index * 100.0)
		if not color_cache.has(key):
			color_cache[key] = StarColor.from_color_index(key / 100.0).srgb_to_linear()
		colors.append(color_cache[key])

		absolute_magnitudes.append(row[absmag_col].to_float())

	if positions.is_empty():
		load_error = "Catalogue %s contained no usable stars." % path
