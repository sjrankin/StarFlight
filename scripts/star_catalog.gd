class_name StarCatalog
extends RefCounted
## Star data parsed from the HYG database CSV (Hipparcos + Yale Bright Star + Gliese).
##
## Positions are in parsecs. They are converted from the catalog's equatorial frame
## (x to the vernal equinox, z to the north celestial pole) into Godot's Y-up frame,
## with Sol at the origin.

## Path of the catalog inside the project.
const DEFAULT_PATH := "res://data/stars.dat"

## Rows with this distance (parsecs) or more have no usable parallax.
const UNKNOWN_DISTANCE := 99999.0

## Fraction of the stars (by distance from Sol) that the domain radius must contain.
const DOMAIN_FRACTION := 0.99

var positions := PackedVector3Array()
var colors := PackedColorArray()
var absolute_magnitudes := PackedFloat32Array()
var temperatures := PackedFloat32Array()  ## Kelvin; used to Doppler-shift colors.
## Star index for each Hipparcos (HIP) number, for stars that have one.
var index_by_hip := {}
## Indices of stars with a name to show (Sol excluded), and the matching names. A name is
## the common name or, for unnamed stars on constellation lines, a designation.
var named_indices := PackedInt32Array()
var names := PackedStringArray()
## Radius in parsecs around Sol that contains nearly all of the stars.
var domain_radius := 0.0
var load_error := ""


var count: int:
	get: return positions.size()


## Loads and parses the catalog. On failure the result is empty and `load_error` is set.
static func load_from(path: String = DEFAULT_PATH) -> StarCatalog:
	var catalog := StarCatalog.new()
	catalog._parse(path)
	return catalog


func _parse(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		load_error = "Could not open %s (error %d).\nRun tools/fetch_data.sh to rebuild the star catalog." % [
			path, FileAccess.get_open_error()]
		return

	var header := file.get_csv_line()
	var columns := {}
	for index in header.size():
		columns[header[index]] = index
	for required in ["dist", "absmag", "ci", "x", "y", "z"]:
		if not columns.has(required):
			load_error = "Catalog %s has no '%s' column." % [path, required]
			return

	var dist_col: int = columns["dist"]
	var absmag_col: int = columns["absmag"]
	var ci_col: int = columns["ci"]
	var x_col: int = columns["x"]
	var y_col: int = columns["y"]
	var z_col: int = columns["z"]
	var hip_col: int = columns.get("hip", -1)
	var name_col: int = columns.get("proper", -1)
	var designation_col: int = columns.get("designation", -1)
	var needed := maxi(maxi(dist_col, absmag_col), maxi(maxi(ci_col, x_col), maxi(y_col, z_col)))
	needed = maxi(needed, maxi(hip_col, name_col))
	needed = maxi(needed, designation_col)

	# Colors depend only on the index, so cache by quantized value (about 0.01 steps).
	var color_cache := {}

	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() <= needed:
			continue
		if row[dist_col].to_float() >= UNKNOWN_DISTANCE:
			continue

		# Catalog (x, y, z) -> Godot (x, z, -y): keeps handedness, makes the pole point up.
		var x := row[x_col].to_float()
		var y := row[y_col].to_float()
		var z := row[z_col].to_float()
		positions.append(Vector3(x, z, -y))

		var star_index := positions.size() - 1
		if hip_col >= 0 and not row[hip_col].is_empty():
			index_by_hip[row[hip_col].to_int()] = star_index
		var star_name := ""
		if name_col >= 0 and row[name_col] != "Sol":
			star_name = row[name_col]
		# Unnamed stars at the ends or joints of constellation lines carry a technical
		# designation (Bayer, Flamsteed, HD or HIP) so the lines can be read by name.
		if star_name.is_empty() and designation_col >= 0:
			star_name = row[designation_col]
		if not star_name.is_empty():
			named_indices.append(star_index)
			names.append(star_name)

		var color_index: float = StarColor.DEFAULT_COLOR_INDEX
		if not row[ci_col].is_empty():
			color_index = row[ci_col].to_float()
		var key := roundi(color_index * 100.0)
		if not color_cache.has(key):
			color_cache[key] = StarColor.from_color_index(key / 100.0).srgb_to_linear()
		colors.append(color_cache[key])
		temperatures.append(StarColor.temperature_from_color_index(key / 100.0))

		absolute_magnitudes.append(row[absmag_col].to_float())

	if positions.is_empty():
		load_error = "Catalog %s contained no usable stars." % path
		return
	domain_radius = _radius_containing(DOMAIN_FRACTION)


## Distance from Sol within which `fraction` of the stars lie.
func _radius_containing(fraction: float) -> float:
	var distances := PackedFloat32Array()
	distances.resize(positions.size())
	for index in positions.size():
		distances[index] = positions[index].length()
	distances.sort()
	return distances[mini(int(distances.size() * fraction), distances.size() - 1)]
