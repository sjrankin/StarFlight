class_name FlightPath
extends RefCounted
## A random, smooth route that wanders around the star field near Sol.
##
## The route is a uniform Catmull-Rom spline through waypoints that are generated as needed,
## so it never ends. It starts at the given position heading the given way, and each new
## waypoint turns by a limited angle, with a pull back toward Sol so the route loops around
## the stars instead of leaving the domain they occupy. Call `advance()` to move along it.

const START_LEAD_IN := 30.0  ## Parsecs of straight lead-in behind the start point.
const START_STRAIGHT := 60.0  ## Parsecs of straight route ahead before the first turn.
const WAYPOINT_MIN_DISTANCE := 40.0
const WAYPOINT_MAX_DISTANCE := 110.0
const MAX_TURN := deg_to_rad(80.0)
const PULL_START := 0.5  ## Fraction of the domain radius where the pull toward Sol begins.
const WAYPOINT_LIMIT := 0.85  ## Waypoints are kept inside this fraction of the domain radius.
const KEPT_POINTS := 8  ## Spent control points are discarded in blocks of this size.

## Current position on the route.
var position := Vector3.ZERO
## Unit vector along the direction of travel.
var forward := Vector3.FORWARD

var _domain_radius := 220.0
var _points: Array[Vector3] = []
var _segment := 0
var _t := 0.0
var _random := RandomNumberGenerator.new()


## `domain_radius` is the radius around Sol (in parsecs) that holds the stars; the route
## stays inside it once underway.
func _init(start: Vector3, heading: Vector3, domain_radius: float) -> void:
	_random.randomize()
	_domain_radius = domain_radius
	var direction := heading.normalized()
	_points = [start - direction * START_LEAD_IN, start, start + direction * START_STRAIGHT]
	_extend_to(4)
	_refresh()


## Moves `distance` parsecs along the route.
func advance(distance: float) -> void:
	var speed := _derivative(_segment, _t).length()
	_t += distance / maxf(speed, 0.0001)
	while _t >= 1.0:
		_t -= 1.0
		_segment += 1
		_extend_to(_segment + 4)
		if _segment >= KEPT_POINTS * 2:
			_points = _points.slice(KEPT_POINTS)
			_segment -= KEPT_POINTS
	_refresh()


func _refresh() -> void:
	position = _evaluate(_segment, _t)
	var direction := _derivative(_segment, _t)
	if direction.length_squared() > 0.000001:
		forward = direction.normalized()


## Adds random waypoints until the route has at least `count` control points.
func _extend_to(count: int) -> void:
	while _points.size() < count:
		var last := _points[_points.size() - 1]
		var heading := (last - _points[_points.size() - 2]).normalized()
		var direction := _random_direction_near(heading)

		# Pull gently back toward Sol once the route has wandered far from it.
		var pull_start := _domain_radius * PULL_START
		var pull := clampf((last.length() - pull_start) / (_domain_radius - pull_start), 0.0, 1.0)
		if pull > 0.0 and last.length() > 0.001:
			direction = (direction - last.normalized() * pull * 2.0).normalized()

		var step := _random.randf_range(WAYPOINT_MIN_DISTANCE, WAYPOINT_MAX_DISTANCE)
		var next := last + direction * step
		var limit := _domain_radius * WAYPOINT_LIMIT
		if next.length() > limit:
			next = next.normalized() * limit
		_points.append(next)


## A random unit vector within MAX_TURN of `heading`.
func _random_direction_near(heading: Vector3) -> Vector3:
	var helper := Vector3.UP if absf(heading.y) < 0.9 else Vector3.RIGHT
	var side := heading.cross(helper).normalized()
	var up := heading.cross(side).normalized()
	var around := _random.randf_range(0.0, TAU)
	var turn := _random.randf_range(0.0, MAX_TURN)
	return (heading * cos(turn) + (side * cos(around) + up * sin(around)) * sin(turn)).normalized()


## Position on the segment between control points `segment + 1` and `segment + 2`.
func _evaluate(segment: int, t: float) -> Vector3:
	var p0 := _points[segment]
	var p1 := _points[segment + 1]
	var p2 := _points[segment + 2]
	var p3 := _points[segment + 3]
	return 0.5 * (2.0 * p1
		+ (p2 - p0) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
		+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t)


## Derivative of the position with respect to `t`.
func _derivative(segment: int, t: float) -> Vector3:
	var p0 := _points[segment]
	var p1 := _points[segment + 1]
	var p2 := _points[segment + 2]
	var p3 := _points[segment + 3]
	return 0.5 * ((p2 - p0)
		+ 2.0 * (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t
		+ 3.0 * (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t)
