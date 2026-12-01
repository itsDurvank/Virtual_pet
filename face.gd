extends Node2D

const COLOR := Color(0.27, 0.71, 1.0)
const MOODS := {
	"neutral": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"happy": {"open": 1.0, "tilt": 0.0, "smile": 1.0, "size": 1.0},
	"angry": {"open": 0.5, "tilt": 0.45, "smile": 0.0, "size": 1.0},
	"sleepy": {"open": 0.12, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"plead": {"open": 1.0, "tilt": -0.15, "smile": 0.0, "size": 1.3},
}

var look := Vector2.ZERO  # -1..1 on each axis
var mood := "neutral"
var open := 1.0
var tilt := 0.0
var smile := 0.0
var size := 1.0
var tween: Tween

func set_mood(new_mood: String) -> void:
	mood = new_mood
	if tween:
		tween.kill()
	tween = create_tween().set_parallel()
	for key in MOODS[mood]:
		tween.tween_property(self, key, MOODS[mood][key], 0.2)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	draw_rect(get_viewport_rect(), Color(0.03, 0.03, 0.05))
	var middle := get_viewport_rect().size / 2
	for side in [-1, 1]:
		var centre := middle + Vector2(side * 110, 0) + look * Vector2(50, 35)
		if smile > 0.5:
			draw_set_transform(centre)
			draw_arc(Vector2.ZERO, 50, PI, TAU, 32, COLOR, 24, true)
		else:
			draw_set_transform(centre, -side * tilt, Vector2(1, maxf(open, 0.08)))
			draw_circle(Vector2.ZERO, 55 * size, COLOR)
			if size > 1.1:  # shiny puppy eyes
				draw_circle(Vector2(-22, -24), 17, Color.WHITE)
				draw_circle(Vector2(20, 18), 8, Color.WHITE)
