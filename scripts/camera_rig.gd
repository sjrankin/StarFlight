class_name CameraRig
extends Node3D
## Orbit camera that looks at a focus point (Sol by default) and can be turned freely.
##
## The rig node sits at the focus point and its basis is the view orientation; the camera
## is a child pushed back along local +Z. Rotation is applied incrementally about the
## camera's own axes, so there is no gimbal lock and no "up" limit.
##
## Mouse:   left-drag rotates; Ctrl/Cmd/Shift + drag (or middle-drag) drags the stars;
##          right-drag rolls; wheel zooms.
## Trackpad: two-finger scroll rotates (with Ctrl/Cmd/Shift drags); pinch zooms.
## Keys:    arrows rotate, Q/E roll, +/- zoom, Home or H flies back to Sol.
## Double-click also flies back to Sol.

signal view_changed

@export var home_distance := 30.0
@export var min_distance := 0.02
@export var max_distance := 20000.0
@export var rotate_speed := 0.005  ## Radians per pixel of drag.
@export var key_rotate_speed := 1.5  ## Radians per second.
@export var wheel_zoom_factor := 1.12
@export var flight_seconds := 1.5

var distance := 30.0
## Distance the pivot has been pushed forward by zooming past the minimum distance.
var _dolly_travel := 0.0
var camera := Camera3D.new()
## When false (during a flight) mouse and keyboard input is ignored.
var controls_enabled := true

var _flight: Tween


func _ready() -> void:
	camera.near = 0.01
	camera.far = 1.0e5
	camera.fov = 60.0
	add_child(camera)
	go_home()


## Centers on Sol with the default orientation and distance, instantly.
func go_home() -> void:
	_cancel_flight()
	position = Vector3.ZERO
	_dolly_travel = 0.0
	basis = _home_basis()
	distance = home_distance
	_apply_view()


## Smoothly flies back to the home view over `flight_seconds`. Any input interrupts it.
func fly_home() -> void:
	_cancel_flight()
	var start_position := position
	_dolly_travel = 0.0
	var start_rotation := basis.get_rotation_quaternion()
	var start_distance := distance
	var end_rotation := _home_basis().get_rotation_quaternion()
	_flight = create_tween()
	_flight.tween_method(
		func(progress: float) -> void:
			position = start_position.lerp(Vector3.ZERO, progress)
			basis = Basis(start_rotation.slerp(end_rotation, progress))
			# Interpolate distance in log space so zooming feels even at every scale.
			distance = exp(lerpf(log(start_distance), log(home_distance), progress))
			_apply_view(),
		0.0, 1.0, flight_seconds
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Makes the camera itself the pivot, without moving it, so a flight can steer it freely.
func enter_free_flight() -> void:
	_cancel_flight()
	position = camera.global_position
	_dolly_travel = 0.0
	distance = 0.0
	controls_enabled = false
	_apply_view()


## Returns to orbit control, pivoting around a point `look_ahead` parsecs in front of the camera.
func leave_free_flight(look_ahead: float) -> void:
	position += -basis.z * look_ahead
	_dolly_travel = 0.0
	distance = look_ahead
	controls_enabled = true
	_apply_view()


## Tells listeners the view changed. Call after moving the rig directly.
func refresh() -> void:
	_apply_view()


func _home_basis() -> Basis:
	return Basis(Vector3.RIGHT, deg_to_rad(-30.0))


func _cancel_flight() -> void:
	if _flight != null and _flight.is_valid():
		_flight.kill()


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventMouseMotion:
		_handle_drag(event)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
			fly_home()
			return
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				zoom(1.0 / wheel_zoom_factor)
			MOUSE_BUTTON_WHEEL_DOWN:
				zoom(wheel_zoom_factor)
	elif event is InputEventMagnifyGesture:
		zoom(1.0 / maxf(event.factor, 0.01))
	elif event is InputEventPanGesture:
		var delta: Vector2 = event.delta * 8.0
		if _drag_modifier_held():
			pan(-delta)
		else:
			orbit(-delta)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_HOME or event.keycode == KEY_H:
			fly_home()


func _process(delta: float) -> void:
	if not controls_enabled:
		return
	var turn := key_rotate_speed * delta
	var changed := false
	if Input.is_key_pressed(KEY_LEFT):
		rotate_object_local(Vector3.UP, turn)
		changed = true
	if Input.is_key_pressed(KEY_RIGHT):
		rotate_object_local(Vector3.UP, -turn)
		changed = true
	if Input.is_key_pressed(KEY_UP):
		rotate_object_local(Vector3.RIGHT, turn)
		changed = true
	if Input.is_key_pressed(KEY_DOWN):
		rotate_object_local(Vector3.RIGHT, -turn)
		changed = true
	if Input.is_key_pressed(KEY_Q):
		rotate_object_local(Vector3.BACK, turn)
		changed = true
	if Input.is_key_pressed(KEY_E):
		rotate_object_local(Vector3.BACK, -turn)
		changed = true
	if Input.is_key_pressed(KEY_EQUAL) or Input.is_key_pressed(KEY_KP_ADD):
		_zoom_distance(pow(0.5, delta * 2.0))
		changed = true
	if Input.is_key_pressed(KEY_MINUS) or Input.is_key_pressed(KEY_KP_SUBTRACT):
		_zoom_distance(pow(2.0, delta * 2.0))
		changed = true
	if changed:
		_cancel_flight()
		basis = basis.orthonormalized()
		_apply_view()


## Multiplies the camera distance by `factor` (below 1 zooms in).
func zoom(factor: float) -> void:
	_cancel_flight()
	_zoom_distance(factor)
	_apply_view()


## Scales the orbit distance. Once it reaches the minimum, zooming in moves the whole pivot
## forward instead, so the camera can travel through (and past) Sol; zooming out first
## retraces that travel before the distance grows again.
func _zoom_distance(factor: float) -> void:
	var step := absf(1.0 - factor) * clampf(position.length(), 1.0, 50.0)
	if factor < 1.0:
		if distance * factor >= min_distance:
			distance *= factor
		else:
			distance = min_distance
			position += -basis.z * step
			_dolly_travel += step
	elif _dolly_travel > 0.0:
		var back := minf(step, _dolly_travel)
		position += basis.z * back
		_dolly_travel -= back
	else:
		distance = minf(distance * factor, max_distance)


## Turns the whole scene about the camera's own up and right axes. `amount` is in pixels.
func orbit(amount: Vector2) -> void:
	_cancel_flight()
	rotate_object_local(Vector3.UP, -amount.x * rotate_speed)
	rotate_object_local(Vector3.RIGHT, -amount.y * rotate_speed)
	basis = basis.orthonormalized()
	_apply_view()


## Rolls the scene about the viewing axis. `pixels` is horizontal mouse travel.
func roll(pixels: float) -> void:
	_cancel_flight()
	rotate_object_local(Vector3.BACK, pixels * rotate_speed)
	basis = basis.orthonormalized()
	_apply_view()


## Drags the stars with the pointer: the focus moves opposite to the mouse. `amount` is in pixels.
func pan(amount: Vector2) -> void:
	_cancel_flight()
	var viewport_height := maxf(get_viewport().get_visible_rect().size.y, 1.0)
	var world_per_pixel := 2.0 * distance * tan(deg_to_rad(camera.fov) * 0.5) / viewport_height
	position += (-basis.x * amount.x + basis.y * amount.y) * world_per_pixel
	_apply_view()


func _handle_drag(event: InputEventMouseMotion) -> void:
	var buttons := event.button_mask
	if buttons == 0:
		return
	if _drag_modifier_held() or (buttons & MOUSE_BUTTON_MASK_MIDDLE) != 0:
		pan(event.relative)
	elif (buttons & MOUSE_BUTTON_MASK_LEFT) != 0:
		orbit(event.relative)
	elif (buttons & MOUSE_BUTTON_MASK_RIGHT) != 0:
		roll(event.relative.x)


## True while a "drag the stars" modifier is down. Ctrl-click is a right click on macOS,
## so Cmd and Shift are accepted as well.
func _drag_modifier_held() -> bool:
	return Input.is_key_pressed(KEY_CTRL) \
		or Input.is_key_pressed(KEY_META) \
		or Input.is_key_pressed(KEY_SHIFT)


func _apply_view() -> void:
	camera.position = Vector3(0.0, 0.0, distance)
	view_changed.emit()
