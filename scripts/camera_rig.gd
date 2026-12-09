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
## Keys:    arrows rotate, Q/E roll, +/- zoom, Home or H returns to Sol.

signal view_changed

@export var home_distance := 30.0
@export var min_distance := 0.02
@export var max_distance := 20000.0
@export var rotate_speed := 0.005  ## Radians per pixel of drag.
@export var key_rotate_speed := 1.5  ## Radians per second.
@export var wheel_zoom_factor := 1.12

var distance := 30.0
var camera := Camera3D.new()


func _ready() -> void:
	camera.near = 0.01
	camera.far = 1.0e5
	camera.fov = 60.0
	add_child(camera)
	go_home()


## Centres on Sol with the default orientation and distance.
func go_home() -> void:
	position = Vector3.ZERO
	basis = Basis.IDENTITY
	rotate_object_local(Vector3.RIGHT, deg_to_rad(-30.0))
	distance = home_distance
	_apply_view()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_handle_drag(event)
	elif event is InputEventMouseButton and event.pressed:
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
			go_home()


func _process(delta: float) -> void:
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
		distance = clampf(distance * pow(0.5, delta * 2.0), min_distance, max_distance)
		changed = true
	if Input.is_key_pressed(KEY_MINUS) or Input.is_key_pressed(KEY_KP_SUBTRACT):
		distance = clampf(distance * pow(2.0, delta * 2.0), min_distance, max_distance)
		changed = true
	if changed:
		basis = basis.orthonormalized()
		_apply_view()


## Multiplies the camera distance by `factor` (below 1 zooms in).
func zoom(factor: float) -> void:
	distance = clampf(distance * factor, min_distance, max_distance)
	_apply_view()


## Turns the whole scene about the camera's own up and right axes. `amount` is in pixels.
func orbit(amount: Vector2) -> void:
	rotate_object_local(Vector3.UP, -amount.x * rotate_speed)
	rotate_object_local(Vector3.RIGHT, -amount.y * rotate_speed)
	basis = basis.orthonormalized()
	_apply_view()


## Rolls the scene about the viewing axis. `pixels` is horizontal mouse travel.
func roll(pixels: float) -> void:
	rotate_object_local(Vector3.BACK, pixels * rotate_speed)
	basis = basis.orthonormalized()
	_apply_view()


## Drags the stars with the pointer: the focus moves opposite to the mouse. `amount` is in pixels.
func pan(amount: Vector2) -> void:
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
