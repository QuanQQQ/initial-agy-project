class_name Player
extends Node2D

signal dashed(origin: Vector2)

const MOVE_SPEED := 360.0
const DASH_SPEED := 860.0
const DASH_DURATION := 0.16
const DASH_COOLDOWN := 0.55
const ACCELERATION := 2200.0
const FRICTION := 1600.0
const RADIUS := 20.0
const MAX_TRAIL_POINTS := 12

var velocity: Vector2 = Vector2.ZERO
var facing_angle: float = -PI * 0.5
var dash_time_left: float = 0.0
var dash_cooldown_left: float = 0.0
var pointer_target: Vector2 = Vector2.ZERO
var has_pointer_target: bool = false
var _trail: Array[Vector2] = []


func _process(delta: float) -> void:
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)
	dash_time_left = maxf(dash_time_left - delta, 0.0)

	var input_dir: Vector2 = _read_move_direction()
	if Input.is_action_just_pressed("dash"):
		trigger_dash(input_dir)

	var target_speed: float = DASH_SPEED if dash_time_left > 0.0 else MOVE_SPEED
	if input_dir.length_squared() > 0.0:
		var desired_vel: Vector2 = input_dir.normalized() * target_speed
		velocity = velocity.move_toward(desired_vel, ACCELERATION * delta)
		facing_angle = lerp_angle(facing_angle, input_dir.angle(), minf(16.0 * delta, 1.0))
	else:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)

	position += velocity * delta
	_update_trail()
	queue_redraw()


func trigger_dash(direction: Vector2 = Vector2.ZERO) -> bool:
	if dash_cooldown_left > 0.0:
		return false
	var dash_dir: Vector2 = (
		direction.normalized()
		if direction.length_squared() > 0.0
		else Vector2.from_angle(facing_angle)
	)
	velocity = dash_dir * DASH_SPEED
	dash_time_left = DASH_DURATION
	dash_cooldown_left = DASH_COOLDOWN
	dashed.emit(position)
	return true


func set_pointer_target(world_pos: Vector2, active: bool) -> void:
	pointer_target = world_pos
	has_pointer_target = active


func reset_state(start_pos: Vector2) -> void:
	position = start_pos
	velocity = Vector2.ZERO
	facing_angle = -PI * 0.5
	dash_time_left = 0.0
	dash_cooldown_left = 0.0
	has_pointer_target = false
	_trail.clear()
	queue_redraw()


func _read_move_direction() -> Vector2:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir.length_squared() > 0.0:
		has_pointer_target = false
		return dir
	if has_pointer_target:
		var to_target: Vector2 = pointer_target - position
		if to_target.length() > 14.0:
			return to_target.normalized()
	return Vector2.ZERO


func _update_trail() -> void:
	_trail.push_front(position)
	if _trail.size() > MAX_TRAIL_POINTS:
		_trail.resize(MAX_TRAIL_POINTS)


func _draw() -> void:
	for i in range(_trail.size()):
		var ratio: float = 1.0 - float(i) / float(MAX_TRAIL_POINTS)
		var local_pt: Vector2 = _trail[i] - position
		var trail_color := Color(0.22, 0.74, 0.97, 0.28 * ratio)
		draw_circle(local_pt, RADIUS * 0.65 * ratio, trail_color)

	var glow_color := (
		Color(0.56, 0.89, 1.0, 0.35) if dash_time_left > 0.0 else Color(0.22, 0.74, 0.97, 0.20)
	)
	draw_circle(Vector2.ZERO, RADIUS * 1.45, glow_color)

	var ship_points := PackedVector2Array(
		[
			Vector2(RADIUS * 1.25, 0.0).rotated(facing_angle),
			Vector2(-RADIUS * 0.95, -RADIUS * 0.85).rotated(facing_angle),
			Vector2(-RADIUS * 0.45, 0.0).rotated(facing_angle),
			Vector2(-RADIUS * 0.95, RADIUS * 0.85).rotated(facing_angle),
		]
	)
	draw_colored_polygon(ship_points, Color(0.22, 0.74, 0.97, 1.0))
	draw_polyline(ship_points + PackedVector2Array([ship_points[0]]), Color.WHITE, 2.0, true)
	draw_circle(Vector2.ZERO, 5.0, Color(0.95, 0.98, 1.0, 1.0))
