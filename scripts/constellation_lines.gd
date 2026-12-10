class_name ConstellationLines
extends MeshInstance3D
## Constellation stick figures drawn between the real 3D positions of their stars.
##
## The patterns are the ones seen from Sol, so from anywhere else they look distorted.

const DEFAULT_PATH := "res://data/constellations.dat"
const LINE_COLOR := Color(0.5, 0.7, 1.0, 0.65)

## Indices of every star the lines pass through, set by `build`. From most viewpoints a
## bend or a foreshortened segment makes any of them look like an end, so all get names.
var star_indices := PackedInt32Array()


## Builds the lines from a file of `name<TAB>hip hip hip...` polylines, skipping any line
## whose star is not in the catalog. Returns the number of line segments created.
func build(catalog: StarCatalog, path: String = DEFAULT_PATH) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Could not open %s (error %d)." % [path, FileAccess.get_open_error()])
		return 0

	var points := PackedVector3Array()
	var neighbors := {}  # Star index -> {neighbor star index: true}
	while not file.eof_reached():
		var parts := file.get_line().split("\t")
		if parts.size() < 2:
			continue
		var previous := -1
		for hip_text in parts[1].split(" ", false):
			var star_index: int = catalog.index_by_hip.get(hip_text.to_int(), -1)
			if previous >= 0 and star_index >= 0 and previous != star_index:
				points.append(catalog.positions[previous])
				points.append(catalog.positions[star_index])
				_link(neighbors, previous, star_index)
				_link(neighbors, star_index, previous)
			previous = star_index

	star_indices = PackedInt32Array(neighbors.keys())

	if points.is_empty():
		return 0

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var line_mesh := ArrayMesh.new()
	line_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	line_mesh.custom_aabb = AABB(Vector3.ONE * -1.0e5, Vector3.ONE * 2.0e5)
	mesh = line_mesh

	var line_material := StandardMaterial3D.new()
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line_material.no_depth_test = true
	line_material.albedo_color = LINE_COLOR
	material_override = line_material
	return points.size() / 2


func _link(neighbors: Dictionary, star_index: int, other_index: int) -> void:
	if not neighbors.has(star_index):
		neighbors[star_index] = {}
	neighbors[star_index][other_index] = true
