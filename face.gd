extends Node2D

const COLOR := Color(0.27, 0.71, 1.0)
const DARK := Color(0.03, 0.03, 0.05)
const PINK := Color(1.0, 0.38, 0.58)
const GOLD := Color(1.0, 0.88, 0.35)
const MOODS := {
	"neutral": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"happy": {"open": 1.0, "tilt": 0.0, "smile": 1.0, "size": 1.0},
	"angry": {"open": 0.5, "tilt": 0.45, "smile": 0.0, "size": 1.0},
	"sleepy": {"open": 0.12, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	# low energy: half-closed, drooping eyes (tired = low, exhausted = very low)
	"tired": {"open": 0.55, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"exhausted": {"open": 0.28, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"plead": {"open": 1.0, "tilt": -0.15, "smile": 0.0, "size": 1.3},
	# new moods. dizzy, love, wink and squeeze are drawn in draw_eye()
	"dizzy": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"scared": {"open": 1.0, "tilt": -0.25, "smile": 0.0, "size": 0.8},
	"love": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"star": {"open": 1.0, "tilt": 0.0, "smile": 1.0, "size": 1.0},
	"wink": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"sad": {"open": 0.8, "tilt": -0.4, "smile": 0.0, "size": 1.0},
	"squeeze": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	# more moods: yawn, bored, suspicious, laugh, thinking, glitch, dollar, faint, shy are drawn in draw_eye()
	"yawn": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"bored": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"suspicious": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"laugh": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"thinking": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"glitch": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"dollar": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"faint": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"shy": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"cold": {"open": 0.6, "tilt": -0.2, "smile": 0.0, "size": 0.9},
	"surprised": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.2},
}

var look := Vector2.ZERO  # -1..1 on each axis
var mood := "neutral"
var open := 1.0
var tilt := 0.0
var smile := 0.0
var size := 1.0
var shake := 0.0   # 0..1, how much the eyes tremble
var clock := 0.0
var tween: Tween

func set_mood(new_mood: String) -> void:
	mood = new_mood
	if tween:
		tween.kill()
	tween = create_tween().set_parallel()
	for key in MOODS[mood]:
		tween.tween_property(self, key, MOODS[mood][key], 0.2)

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	draw_rect(get_viewport_rect(), Color(0.03, 0.03, 0.05))
	var middle := get_viewport_rect().size / 2
	for side in [-1, 1]:
		# each eye trembles a little differently when shake is above 0
		var tremble := Vector2(sin(clock * 57.0 + side * 1.7), cos(clock * 71.0 + side * 0.9)) * shake * 9.0
		var centre := middle + Vector2(side * 110, 0) + look * Vector2(50, 35) + tremble
		draw_eye(side, centre)

func draw_smile_eye(centre: Vector2) -> void:
	draw_set_transform(centre)
	draw_arc(Vector2.ZERO, 50, PI, TAU, 32, COLOR, 24, true)

func draw_eye(side: int, centre: Vector2) -> void:
	if mood == "dizzy":  # spinning spirals
		draw_set_transform(centre, clock * 8.0 * side)
		var spiral := PackedVector2Array()
		for i in 64:
			spiral.append(Vector2(cos(i * 0.2), sin(i * 0.2)) * (3.0 + i * 0.8))
		draw_polyline(spiral, COLOR, 7.0, true)
		return
	if mood == "love":  # EMO-inspired blissful eyes: bold curved crescents, rosy cheeks, twinkling star & floating heart
		var bob := sin(clock * 7.5) * 4.0
		var c := centre + Vector2(0.0, bob)
		# bold upturned happy crescent with rounded caps (tilted slightly inward like EMO)
		draw_set_transform(c, side * 0.1)
		draw_arc(Vector2(0.0, 10.0), 48.0, PI + 0.12, TAU - 0.12, 36, COLOR, 26.0, true)
		draw_circle(Vector2(cos(PI + 0.12), sin(PI + 0.12)) * 48.0 + Vector2(0.0, 10.0), 13.0, COLOR)
		draw_circle(Vector2(cos(TAU - 0.12), sin(TAU - 0.12)) * 48.0 + Vector2(0.0, 10.0), 13.0, COLOR)
		# clear rosy EMO blush pill under outer eye
		var blush_a := 0.72 + 0.18 * sin(clock * 6.0)
		var blush_col := Color(PINK.r, PINK.g, PINK.b, blush_a)
		draw_set_transform(c + Vector2(side * 24.0, 38.0))
		draw_line(Vector2(-16.0, 0.0), Vector2(16.0, 0.0), blush_col, 20.0, true)
		draw_circle(Vector2(-16.0, 0.0), 10.0, blush_col)
		draw_circle(Vector2(16.0, 0.0), 10.0, blush_col)
		# twinkling white 4-point sparkle at inner upper eye
		var sp := 0.65 + 0.35 * sin(clock * 10.0 + side)
		var sc := Color(1.0, 1.0, 1.0, 0.95 * sp)
		draw_set_transform(c + Vector2(-side * 38.0, -44.0), clock * 1.8 * side, Vector2.ONE * sp)
		draw_line(Vector2(-14.0, 0.0), Vector2(14.0, 0.0), sc, 5.0, true)
		draw_line(Vector2(0.0, -14.0), Vector2(0.0, 14.0), sc, 5.0, true)
		draw_circle(Vector2.ZERO, 4.5, sc)
		# clearly visible floating pink mini-heart rising beside outer corner
		var phase := fmod(clock * 0.75 + (0.45 if side == 1 else 0.0), 1.0)
		var alpha := sin(phase * PI)
		var hc := Color(PINK.r, PINK.g, PINK.b, 0.95 * alpha)
		var hp := Vector2(side * 46.0 + sin(phase * TAU) * 7.0, -34.0 - phase * 48.0)
		var r := 12.0
		draw_set_transform(c + hp, 0.0, Vector2.ONE * (0.85 + 0.2 * alpha))
		draw_circle(Vector2(-r * 0.56, 0.0), r, hc)
		draw_circle(Vector2(r * 0.56, 0.0), r, hc)
		draw_colored_polygon(PackedVector2Array([Vector2(-r * 1.48, r * 0.32), Vector2(r * 1.48, r * 0.32), Vector2(0.0, r * 1.75)]), hc)
		draw_set_transform(Vector2.ZERO)
		return
	if mood == "squeeze":  # > <  (sneezing)
		draw_set_transform(centre)
		var arm := side * 28.0
		var tip := -side * 24.0
		draw_polyline(PackedVector2Array([Vector2(arm, -26), Vector2(tip, 0), Vector2(arm, 26)]), COLOR, 14.0, true)
		for p in [Vector2(arm, -26), Vector2(tip, 0), Vector2(arm, 26)]:
			draw_circle(p, 7.0, COLOR)
		return
	if mood == "yawn":  # eyes squeezed shut, swaying like a big yawn
		draw_set_transform(centre + Vector2(0, -10 + sin(clock * 3.0) * 4.0))
		draw_arc(Vector2.ZERO, 46, 0.2, PI - 0.2, 24, COLOR, 20, true)
		return
	if mood == "bored":  # flat lid over the top half
		draw_set_transform(centre)
		draw_circle(Vector2.ZERO, 55, COLOR)
		draw_rect(Rect2(-60, -60, 120, 64), DARK)
		return
	if mood == "suspicious":  # narrowed eyes, one more than the other
		draw_set_transform(centre)
		draw_circle(Vector2.ZERO, 55, COLOR)
		var lid := 70.0 if side == 1 else 28.0
		draw_set_transform(centre, -side * 0.28)
		draw_rect(Rect2(-70, -70, 140, lid), DARK)
		return
	if mood == "laugh":  # ^ ^ with tears of joy
		draw_set_transform(centre + Vector2(0, sin(clock * 30.0) * 5.0))
		draw_arc(Vector2.ZERO, 50, PI, TAU, 32, COLOR, 24, true)
		var joy := fmod(clock * 1.5, 1.0)
		draw_circle(Vector2(side * 52, 14 + joy * 50), 8.0 * (1.0 - joy * 0.4), Color(0.6, 0.88, 1.0, 1.0 - joy))
		return
	if mood == "thinking":  # loading spinner
		draw_set_transform(centre)
		for i in 8:
			var a := clock * 6.0 + i * TAU / 8.0
			var fade := float(i) / 8.0
			draw_circle(Vector2(cos(a), sin(a)) * 40.0, 4.0 + 8.0 * fade, Color(COLOR.r, COLOR.g, COLOR.b, 0.25 + 0.75 * fade))
		return
	if mood == "glitch":  # eye cut into slices that slide sideways
		draw_set_transform(centre)
		var burst := sin(clock * 9.0) > -0.3
		for j in 11:
			var y := -55.0 + j * 10.0
			var w := sqrt(maxf(3025.0 - (y + 5.0) * (y + 5.0), 0.0))
			var shift := 0.0
			if burst:
				shift = sin(clock * 43.0 + j * 5.7 + side) * (22.0 if j % 3 == 0 else 6.0)
			var col := PINK if (burst and j % 4 == 1) else COLOR
			draw_rect(Rect2(-w + shift, y, 2.0 * w, 10.0), col)
		return
	if mood == "dollar":  # $ $
		draw_set_transform(centre, 0.0, Vector2.ONE * (1.0 + 0.08 * sin(clock * 10.0)))
		draw_circle(Vector2.ZERO, 55, GOLD)
		draw_string(ThemeDB.fallback_font, Vector2(-26, 32), "$", HORIZONTAL_ALIGNMENT_CENTER, 52, 96, DARK)
		return
	if mood == "faint":  # x x
		draw_set_transform(centre)
		draw_line(Vector2(-34, -34), Vector2(34, 34), COLOR, 14.0, true)
		draw_line(Vector2(34, -34), Vector2(-34, 34), COLOR, 14.0, true)
		return
	if mood == "shy":  # small shiny eyes and a blush
		draw_set_transform(centre)
		draw_circle(Vector2.ZERO, 41, COLOR)
		draw_circle(Vector2(-14, -14), 11, Color.WHITE)
		for n in 3:
			draw_line(Vector2(-44 + n * 22, 72), Vector2(-32 + n * 22, 54), PINK, 7.0, true)
		return
	if mood == "wink" and side == -1:
		draw_smile_eye(centre)
		return
	if smile > 0.5:
		draw_smile_eye(centre)
		return

	draw_set_transform(centre, -side * tilt, Vector2(1, maxf(open, 0.08)))
	draw_circle(Vector2.ZERO, 55 * size, COLOR)
	if size > 1.1 and mood == "plead":  # shiny puppy eyes
		draw_circle(Vector2(-22, -24), 17, Color.WHITE)
		draw_circle(Vector2(20, 18), 8, Color.WHITE)
	if mood == "scared":  # tiny frightened pupils
		draw_circle(Vector2.ZERO, 13, DARK)
	if mood == "surprised":  # wide eyes with small pupils
		draw_circle(Vector2.ZERO, 18, DARK)
	if mood == "sad" and side == 1:  # a tear rolls down
		draw_set_transform(Vector2.ZERO)
		var drop := fmod(clock * 0.7, 1.0)
		draw_circle(centre + Vector2(28, 52 + drop * 70), 9.0 * (1.0 - drop * 0.5), Color(0.6, 0.88, 1.0, 1.0 - drop))
