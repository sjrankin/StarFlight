class_name GeodesicSphere
extends RefCounted
## Builds a geodesic sphere (a subdivided icosahedron) as a non-indexed mesh.
##
## Each triangle gets its own vertices. COLOR carries barycentric coordinates
## so a shader can draw the facet edges.

const _PHI := 1.61803398875


## Returns a unit-radius geodesic sphere. `frequency` 1 is a plain icosahedron
## (20 faces); 2 gives 80 faces; 3 gives 180.
static func build_mesh(frequency: int = 2) -> ArrayMesh:
	var corners: Array[Vector3] = [
		Vector3(-1, _PHI, 0), Vector3(1, _PHI, 0), Vector3(-1, -_PHI, 0), Vector3(1, -_PHI, 0),
		Vector3(0, -1, _PHI), Vector3(0, 1, _PHI), Vector3(0, -1, -_PHI), Vector3(0, 1, -_PHI),
		Vector3(_PHI, 0, -1), Vector3(_PHI, 0, 1), Vector3(-_PHI, 0, -1), Vector3(-_PHI, 0, 1),
	]
	var faces: Array[PackedInt32Array] = [
		PackedInt32Array([0, 11, 5]), PackedInt32Array([0, 5, 1]), PackedInt32Array([0, 1, 7]),
		PackedInt32Array([0, 7, 10]), PackedInt32Array([0, 10, 11]), PackedInt32Array([1, 5, 9]),
		PackedInt32Array([5, 11, 4]), PackedInt32Array([11, 10, 2]), PackedInt32Array([10, 7, 6]),
		PackedInt32Array([7, 1, 8]), PackedInt32Array([3, 9, 4]), PackedInt32Array([3, 4, 2]),
		PackedInt32Array([3, 2, 6]), PackedInt32Array([3, 6, 8]), PackedInt32Array([3, 8, 9]),
		PackedInt32Array([4, 9, 5]), PackedInt32Array([2, 4, 11]), PackedInt32Array([6, 2, 10]),
		PackedInt32Array([8, 6, 7]), PackedInt32Array([9, 8, 1]),
	]

	var vertices := PackedVector3Array()
	var barycentrics := PackedColorArray()
	var steps := maxi(frequency, 1)
	for face in faces:
		var a := corners[face[0]]
		var b := corners[face[1]]
		var c := corners[face[2]]
		# Split each icosahedron face into steps^2 triangles on a regular grid.
		for row in steps:
			for col in steps - row:
				var p00 := _grid_point(a, b, c, row, col, steps)
				var p10 := _grid_point(a, b, c, row + 1, col, steps)
				var p01 := _grid_point(a, b, c, row, col + 1, steps)
				_add_triangle(vertices, barycentrics, p00, p10, p01)
				if col < steps - row - 1:
					var p11 := _grid_point(a, b, c, row + 1, col + 1, steps)
					_add_triangle(vertices, barycentrics, p10, p11, p01)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = barycentrics
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = AABB(Vector3.ONE * -1e4, Vector3.ONE * 2e4)
	return mesh


static func _grid_point(a: Vector3, b: Vector3, c: Vector3, row: int, col: int, steps: int) -> Vector3:
	var u := float(row) / steps
	var v := float(col) / steps
	return (a + (b - a) * u + (c - a) * v).normalized()


static func _add_triangle(
	vertices: PackedVector3Array, barycentrics: PackedColorArray, p0: Vector3, p1: Vector3, p2: Vector3
) -> void:
	vertices.append_array(PackedVector3Array([p0, p1, p2]))
	barycentrics.append_array(PackedColorArray([Color(1, 0, 0), Color(0, 1, 0), Color(0, 0, 1)]))
