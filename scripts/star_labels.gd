class_name StarLabels
extends Node3D
## Name labels for stars that have a common name (Sol excluded; it has its own marker).
##
## A label shows only while its star is bright enough to be seen from the camera, so
## the screen is not buried in names when zoomed out.

const LABEL_COLOR := Color(0.75, 0.85, 1.0, 0.9)
## Labels need the star to be this many magnitudes brighter than the faintest visible star.
const MAGNITUDE_MARGIN := 4.0

var _labels: Array[Label3D] = []
var _positions := PackedVector3Array()
var _absolute_magnitudes := PackedFloat32Array()


## Creates one label per named star in the catalog.
func build(catalog: StarCatalog) -> void:
	for slot in catalog.named_indices.size():
		var star_index := catalog.named_indices[slot]
		var label := Label3D.new()
		label.text = catalog.names[slot]
		label.position = catalog.positions[star_index]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.fixed_size = true
		label.no_depth_test = true
		label.pixel_size = 0.0008
		label.font_size = 24
		label.modulate = LABEL_COLOR
		label.outline_size = 6
		label.offset = Vector2(14.0, -12.0)  # Pixels, so the text sits beside the star.
		label.visible = false
		add_child(label)
		_labels.append(label)
		_positions.append(label.position)
		_absolute_magnitudes.append(catalog.absolute_magnitudes[star_index])


## Shows the labels of the stars that are bright enough from `camera_position`.
func refresh(camera_position: Vector3, limiting_magnitude: float) -> void:
	for slot in _labels.size():
		var parsecs := maxf(_positions[slot].distance_to(camera_position), 0.0005)
		var magnitude := _absolute_magnitudes[slot] + 5.0 * log(parsecs / 10.0) / log(10.0)
		_labels[slot].visible = magnitude < limiting_magnitude - MAGNITUDE_MARGIN
