extends Node3D
## Builds the scene: star field, Sol marker, orbit camera and HUD.
##
## Test options after the project arguments: `-- --screenshot=/path/out.png` saves one frame and
## quits, `--distance=<pc>` sets the zoom, `--fly=sf|realistic` starts a flight, and
## `--lookback` turns a flight around to face backward, and `--wait=<seconds>` delays the screenshot.

var _rig := CameraRig.new()
var _stars := StarField.new()
var _hud := Hud.new()
var _flight := FlightController.new()
var _labels := StarLabels.new()
var _constellations := ConstellationLines.new()
var _settings := ViewSettings.load_saved()
var _names_mode := _settings.names_mode
var _constellations_on := _settings.constellations_on
var _sol_shape_on := _settings.sol_shape_on
var _sol_shape: MeshInstance3D
var _brightness := _settings.brightness
var _star_count := 0


func _ready() -> void:
	add_child(_stars)
	add_child(_constellations)
	add_child(_labels)
	add_child(_rig)
	add_child(_hud)
	_hud.apply_settings(_names_mode, _constellations_on, _sol_shape_on, _brightness)
	_stars.set_brightness(_brightness)
	add_child(_make_sol_marker())

	_flight.rig = _rig
	_flight.stars = _stars
	add_child(_flight)
	_hud.fly_toggled.connect(_on_fly_toggled)
	_hud.look_back_toggled.connect(_flight.set_looking_back)
	_hud.names_mode_changed.connect(func(mode: int) -> void:
		_names_mode = mode as StarLabels.Mode
		_save_settings()
		_on_view_changed())
	_hud.constellations_toggled.connect(func(on: bool) -> void:
		_constellations_on = on
		_save_settings()
		_on_view_changed())
	_hud.sol_shape_toggled.connect(func(on: bool) -> void:
		_sol_shape_on = on
		_sol_shape.visible = on
		_save_settings())
	_hud.brightness_changed.connect(func(value: float) -> void:
		_brightness = value
		_save_settings()
		_stars.set_brightness(value)
		_on_view_changed())
	_flight.finished.connect(_hud.show_flight_finished)

	var catalog := StarCatalog.load_from()
	if catalog.load_error.is_empty():
		_stars.build(catalog)
		_star_count = catalog.count
		_constellations.build(catalog)
		_labels.build(catalog)
		_labels.pin(_constellations.star_indices)
		_flight.domain_radius = catalog.domain_radius
	else:
		push_error(catalog.load_error)
		_hud.show_status(catalog.load_error)

	_rig.view_changed.connect(_on_view_changed)
	_on_view_changed()

	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--distance="):
			_rig.zoom(argument.trim_prefix("--distance=").to_float() / _rig.distance)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--fly="):
			_flight.start(FlightController.Mode.REALISTIC if argument.ends_with("realistic") else FlightController.Mode.SF)
	if OS.get_cmdline_user_args().has("--lookback"):
		_flight.set_looking_back(true)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--screenshot="):
			_save_screenshot_and_quit(argument.trim_prefix("--screenshot="))


func _save_settings() -> void:
	_settings.names_mode = _names_mode
	_settings.constellations_on = _constellations_on
	_settings.sol_shape_on = _sol_shape_on
	_settings.brightness = _brightness
	_settings.save()


func _on_view_changed() -> void:
	# Let fainter stars in as the camera pulls back, but only slowly, so the cloud
	# thins out with distance instead of piling up into a white blob.
	var limit := 8.0 + 2.5 * log(maxf(_rig.distance / 30.0, 1.0)) / log(10.0)
	_stars.set_view(limit, _rig.distance)

	# Labels and lines are not relativistically distorted, so hide them in Realistic flight.
	var relativistic := _flight.is_active and _flight.mode == FlightController.Mode.REALISTIC
	_labels.visible = _names_mode != StarLabels.Mode.NONE and not relativistic
	_labels.mode = _names_mode
	_constellations.visible = _constellations_on and not relativistic
	if _labels.visible:
		_labels.refresh(_rig.camera.global_position, limit + (_brightness - 1.0) * 3.0)
	if _star_count > 0 and _flight.is_active:
		_hud.show_status("%d stars   %s   %.1f pc from Sol" % [
			_star_count, _flight.status_text(), _rig.position.length()])
	elif _star_count > 0:
		_hud.show_status("%d stars   camera %.2f pc from view center   view center %.2f pc from Sol" % [
			_star_count, _rig.distance, _rig.position.length()])


func _on_fly_toggled(enabled: bool, mode: int) -> void:
	if enabled:
		_flight.start(mode as FlightController.Mode)
	else:
		_flight.stop()


func _make_sol_marker() -> Node3D:
	var marker := Node3D.new()
	_sol_shape = _make_sol_glow()
	_sol_shape.visible = _sol_shape_on
	marker.add_child(_sol_shape)
	marker.add_child(_make_sol_label())
	return marker


## A glowing geodesic sphere with a fixed on-screen size, so Sol stays visible at any zoom level.
func _make_sol_glow() -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/sol_sphere.gdshader")
	var sphere := MeshInstance3D.new()
	sphere.mesh = GeodesicSphere.build_mesh(2)
	sphere.material_override = material
	sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sphere


func _make_sol_label() -> Label3D:
	var marker := Label3D.new()
	marker.text = "Sol"
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.fixed_size = true
	marker.no_depth_test = true
	marker.pixel_size = 0.0008
	marker.modulate = Color(1.0, 0.9, 0.6)
	marker.outline_size = 0
	marker.offset = Vector2(52.0, -34.0)  # Pixels, so the text sits beside the star.
	marker.position = Vector3.ZERO
	return marker


func _save_screenshot_and_quit(path: String) -> void:
	var wait_seconds := 0.0
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--wait="):
			wait_seconds = argument.trim_prefix("--wait=").to_float()
	for frame in 5:
		await get_tree().process_frame
	if wait_seconds > 0.0:
		await get_tree().create_timer(wait_seconds).timeout
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
