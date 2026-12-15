class_name StarPickup
extends Node2D

const PICKUP_RADIUS := 18.0
const PULSE_SPEED := 4.0

var _elapsed: float = 0.0


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func _draw() -> void:
	var pulse: float = 1.0 + 0.14 * sin(_elapsed * PULSE_SPEED)
	var spin: float = _elapsed * 1.35

	draw_circle(Vector2.ZERO, PICKUP_RADIUS * 1.45 * pulse, Color(0.98, 0.75, 0.14, 0.20))

	var pts := PackedVector2Array()
	var outer_r: float = PICKUP_RADIUS * pulse
	var inner_r: float = PICKUP_RADIUS * 0.45 * pulse
	for i in range(8):
		var angle: float = spin + float(i) * (PI / 4.0)
		var r: float = outer_r if i % 2 == 0 else inner_r
		pts.append(Vector2.from_angle(angle) * r)

	draw_colored_polygon(pts, Color(0.99, 0.80, 0.22, 1.0))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1.0, 0.96, 0.78, 1.0), 1.8, true)
