class_name StarField
extends MeshInstance3D
## Renders a whole StarCatalog as one point mesh drawn by shaders/stars.gdshader.

const SHADER_PATH := "res://shaders/stars.gdshader"

var _material := ShaderMaterial.new()


func _init() -> void:
	_material.shader = load(SHADER_PATH)
	material_override = _material


## Builds the point mesh from the catalogue. Absolute magnitude travels in UV.x.
func build(catalog: StarCatalog) -> void:
	var magnitudes := PackedVector2Array()
	magnitudes.resize(catalog.count)
	for index in catalog.count:
		magnitudes[index] = Vector2(catalog.absolute_magnitudes[index], 0.0)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = catalog.positions
	arrays[Mesh.ARRAY_COLOR] = catalog.colors
	arrays[Mesh.ARRAY_TEX_UV] = magnitudes

	var star_mesh := ArrayMesh.new()
	star_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arrays)
	# Points are far apart and the camera sits inside the cloud, so never frustum-cull.
	star_mesh.custom_aabb = AABB(Vector3.ONE * -1.0e5, Vector3.ONE * 2.0e5)
	mesh = star_mesh


## Sets the faintest apparent magnitude that is still drawn, and the camera's orbit
## distance in parsecs (stars much farther from the camera than this fade out).
func set_view(limiting_magnitude: float, focus_distance: float) -> void:
	_material.set_shader_parameter("limiting_magnitude", limiting_magnitude)
	_material.set_shader_parameter("focus_distance", focus_distance)
