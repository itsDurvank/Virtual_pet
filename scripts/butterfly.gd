extends Node2D

var t := 0.0

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var flap := 0.25 + 0.75 * absf(sin(t * 14.0))
	var dark := Color(0.2, 0.12, 0.2)
	for side in [-1, 1]:
		draw_set_transform(Vector2(side * 12 * flap, -6), side * 0.4, Vector2(flap, 0.8))
		draw_circle(Vector2.ZERO, 14, Color(1.0, 0.42, 0.72))
		draw_circle(Vector2.ZERO, 6, Color(1.0, 0.9, 0.45))
		draw_set_transform(Vector2(side * 8 * flap, 8), -side * 0.5, Vector2(flap, 0.8))
		draw_circle(Vector2.ZERO, 10, Color(1.0, 0.65, 0.25))
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(0, -9), Vector2(0, 12), dark, 4.0, true)
	for side in [-1, 1]:
		draw_line(Vector2(0, -9), Vector2(side * 7, -18), dark, 1.5, true)
