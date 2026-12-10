class_name FlightController
extends Node
## Flies the camera along a random route through the stars.
##
## SF mode is a fast perspective fly-through with a widening field of view.
## Realistic mode travels at a large fraction of the speed of light, and the star shader
## applies special relativity to every star: aberration (stars bunch up ahead), Doppler
## shift (blue ahead, red and dim behind) and the searchlight effect (brighter ahead).
## The camera always faces the direction of travel.
##
## Starting eases the speed up over START_SECONDS. Stopping eases it back to zero over
## STOP_SECONDS, so the camera coasts to a halt.

enum Mode { REALISTIC, SF }

## Emitted once the camera has come to rest after a stop.
signal finished

const START_SECONDS := 3.0
const STOP_SECONDS := 5.0
const SF_SPEED := 12.0  ## Parsecs per second of screen time.
const REALISTIC_SPEED := 10.0  ## Parsecs per second of screen time (a time-lapse of 0.995 c).
const MAX_BETA := 0.995  ## Realistic speed as a fraction of the speed of light.
const SF_FIELD_OF_VIEW := 85.0
## When the flight ends, the orbit center is placed ahead of the camera: at least
## LOOK_AHEAD parsecs, and farther out when the camera is far from Sol. Dragging moves the
## stars at the orbit distance, so a pivot only 10 pc away would barely move the distant
## stars that fill the view out there.
const LOOK_AHEAD := 10.0
## Fraction of the camera's distance from Sol used as the orbit distance after a flight.
const LOOK_AHEAD_FRACTION := 0.5
## Seconds the camera takes to turn around to look behind, or back to the front.
const TURN_AROUND_SECONDS := 2.0

enum State { IDLE, FLYING, STOPPING }

var rig: CameraRig
var stars: StarField
## Radius in parsecs around Sol that holds the stars; routes stay inside it.
var domain_radius := 220.0
var mode := Mode.SF

var _state := State.IDLE
var _ramp := 0.0  ## 0 at rest, 1 at full speed (before easing).
var _path: FlightPath
var _tracking_basis := Basis.IDENTITY  ## Camera orientation facing the direction of travel.
var _looking_back := false
var _turn_around := 0.0  ## 0 facing forward, 1 facing backward (before easing).
var _normal_field_of_view := 60.0


## True from takeoff until the camera has come to rest.
var is_active: bool:
	get: return _state != State.IDLE


## The current speed as a fraction of the speed of light (zero outside Realistic mode).
var beta: float:
	get: return MAX_BETA * _eased_speed() if mode == Mode.REALISTIC else 0.0


## Starts flying, or resumes if the flight is slowing down.
func start(new_mode: Mode) -> void:
	if _state == State.STOPPING:
		_state = State.FLYING
		return
	if _state == State.FLYING:
		return
	mode = new_mode
	rig.enter_free_flight()
	_normal_field_of_view = rig.camera.fov
	_tracking_basis = rig.basis
	_looking_back = false
	_turn_around = 0.0
	_path = FlightPath.new(rig.position, -rig.basis.z, domain_radius)
	_ramp = 0.0
	_state = State.FLYING


## Begins slowing to a stop; the camera comes to rest after STOP_SECONDS.
func stop() -> void:
	if _state == State.FLYING:
		_state = State.STOPPING


## Turns the camera to face directly opposite its direction of travel (or back to the front)
## over TURN_AROUND_SECONDS. The flight carries on along the same route.
func set_looking_back(enabled: bool) -> void:
	# Realistic flight only; SF flight always faces the direction of travel.
	_looking_back = enabled and mode == Mode.REALISTIC


## A short description of the current speed for the status line.
func status_text() -> String:
	if mode == Mode.REALISTIC:
		return "Realistic flight   %.3f c" % beta
	return "SF flight   %.1f pc/s" % (SF_SPEED * _eased_speed())


func _process(delta: float) -> void:
	if _state == State.IDLE:
		return

	if _state == State.FLYING:
		_ramp = move_toward(_ramp, 1.0, delta / START_SECONDS)
	else:
		_ramp = move_toward(_ramp, 0.0, delta / STOP_SECONDS)
		if _ramp <= 0.0:
			_finish()
			return

	var speed := _eased_speed()
	var parsecs_per_second := SF_SPEED if mode == Mode.SF else REALISTIC_SPEED
	_path.advance(speed * parsecs_per_second * delta)
	rig.position = _path.position
	_turn_toward(_path.forward)
	_turn_around = move_toward(_turn_around, 1.0 if _looking_back else 0.0, delta / TURN_AROUND_SECONDS)
	# Yaw about the camera's own up axis, which keeps the horizon level while turning around.
	rig.basis = _tracking_basis * Basis(Vector3.UP, PI * smoothstep(0.0, 1.0, _turn_around))

	if mode == Mode.SF:
		rig.camera.fov = lerpf(_normal_field_of_view, SF_FIELD_OF_VIEW, speed)
	# The velocity direction as the camera sees it, so aberration follows the turn.
	stars.set_beta(beta, rig.basis.inverse() * _path.forward)
	rig.refresh()


func _eased_speed() -> float:
	return smoothstep(0.0, 1.0, _ramp)


## Rotates the camera by the smallest turn that points it along `direction`, which keeps
## the horizon steady instead of rolling the view.
func _turn_toward(direction: Vector3) -> void:
	# Turn from where the camera actually points, not a remembered heading, so small
	# rounding errors can never build up and leave the camera facing off to one side.
	var facing := (-_tracking_basis.z).normalized()
	_tracking_basis = (Basis(Quaternion(facing, direction)) * _tracking_basis).orthonormalized()


func _finish() -> void:
	_state = State.IDLE
	_ramp = 0.0
	_looking_back = false
	_turn_around = 0.0
	stars.set_beta(0.0)
	rig.camera.fov = _normal_field_of_view
	rig.leave_free_flight(maxf(LOOK_AHEAD, rig.position.length() * LOOK_AHEAD_FRACTION))
	finished.emit()
