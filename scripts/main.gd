extends Node3D
## Builds the scene: star field, Sol marker, orbit camera and HUD.
##
## Pass `-- --screenshot=/path/out.png` after the project arguments to save one frame and quit.

var _rig := CameraRig.new()
var _stars := StarField.new()
var _hud := Hud.new()
var _star_count := 0


func _ready() -> void:
	add_child(_stars)
	add_child(_rig)
	add_child(_hud)
	add_child(_make_sol_marker())

	var catalog := StarCatalog.load_from()
	if catalog.load_error.is_empty():
		_stars.build(catalog)
		_star_count = catalog.count
	else:
		push_error(catalog.load_error)
		_hud.show_status(catalog.load_error)

	_rig.view_changed.connect(_on_view_changed)
	_on_view_changed()

	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--distance="):
			_rig.zoom(argument.trim_prefix("--distance=").to_float() / _rig.distance)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--screenshot="):
			_save_screenshot_and_quit(argument.trim_prefix("--screenshot="))


func _on_view_changed() -> void:
	# Let fainter stars in as the camera pulls back, but only slowly, so the cloud
	# thins out with distance instead of piling up into a white blob.
	var limit := 8.0 + 2.5 * log(maxf(_rig.distance / 30.0, 1.0)) / log(10.0)
	_stars.set_view(limit, _rig.distance)
	if _star_count > 0:
		_hud.show_status("%d stars   camera %.2f pc from view centre   view centre %.2f pc from Sol" % [
			_star_count, _rig.distance, _rig.position.length()])


func _make_sol_marker() -> Node3D:
	var marker := Node3D.new()
	marker.add_child(_make_sol_glow())
	marker.add_child(_make_sol_label())
	return marker


## A bright, fixed-screen-size glow so Sol stays visible at any zoom level.
func _make_sol_glow() -> Sprite3D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1.0, 0.95, 0.75, 1.0), Color(1.0, 0.85, 0.4, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64

	var glow := Sprite3D.new()
	glow.texture = texture
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.fixed_size = true
	glow.no_depth_test = true
	glow.shaded = false
	glow.transparent = true
	glow.pixel_size = 0.0012
	return glow


func _make_sol_label() -> Label3D:
	var marker := Label3D.new()
	marker.text = "Sol"
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.fixed_size = true
	marker.no_depth_test = true
	marker.pixel_size = 0.0008
	marker.modulate = Color(1.0, 0.9, 0.6)
	marker.outline_size = 0
	marker.offset = Vector2(40.0, -30.0)  # Pixels, so the text sits beside the star.
	marker.position = Vector3.ZERO
	return marker


func _save_screenshot_and_quit(path: String) -> void:
	for frame in 5:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
