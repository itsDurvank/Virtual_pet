extends Node
# Full 2D+3D desktop basketball with Angry Birds slingshot trajectory & power gauge:
# - Eli (left, -1) with left hoop vs Player 3D avatar (right, +1) with right hoop
# - Both hoops move randomly along the side edges every turn with ball clearance
# - First to 3 baskets wins! Controls: Drag back L-Click = Aim & Shoot | R-Click = Cancel Pull | A/D = Move

const HOOP_SCENE := "res://assets/models/basketballhoop.blend"
const BALL_SCENE := "res://assets/models/ball.blend"
const VolleyballScript := preload("res://scripts/volleyball.gd")

const BALL_RADIUS_M := 0.2142
const WIN_SCORE := 3
const DIFF_NAMES := ["AUTO", "LOW", "MID", "PRO"]
const SKILL_TAGS := ["L", "M", "P"]
const GRAVITY := 1280.0
const MAX_FLIGHT_T := 4.8

var pet: Node3D
var win: Window
var cam: Camera3D
var court_root: Node3D
var court_lines: Array = []
var hoop_left_root: Node3D
var hoop_right_root: Node3D
var ball_pivot: Node3D

# Player 3D avatar
var player_root: Node3D
var rod_core_mat: StandardMaterial3D
var rod_ring_mat: StandardMaterial3D
var glove_pivot: Node3D
var glove_cuff_mats: Array = []
var hud: Control

# SFX
var sfx_player: AudioStreamPlayer
var sfx_throw: AudioStreamWAV
var sfx_rim: AudioStreamWAV
var sfx_board: AudioStreamWAV
var sfx_swish: AudioStreamWAV
var sfx_bounce: AudioStreamWAV
var sfx_whistle: AudioStreamWAV

# Layout & scale
var active := false
var area := Rect2i(0, 0, 1280, 720)
var ps := 0.75
var ppm := 93.75
var cam_z := 24.0
var ball_scale := 1.0
var hoop_scale := 1.52
var ball_r_px := 22.0

var floor_y := 670.0
var center_x := 640.0
var court_left := 40.0
var court_right := 1240.0
var court_half_w := 600.0
var court_half_z := 1.65
var court_z_center := 0.0
var court_slab: MeshInstance3D
var court_circle: MeshInstance3D

# Hoop state (rim center Y moves randomly in [min_rim_y, max_rim_y] each turn)
var hoop_mount_left_x := 60.0
var hoop_mount_right_x := 1220.0
var min_rim_y := 160.0
var max_rim_y := 540.0
var rim_y: Array[float] = [-1.0, -1.0] # [0]=left hoop (Eli's side), [1]=right hoop (Player's side)
var rim_start_y: Array[float] = [320.0, 320.0]
var rim_target_y: Array[float] = [320.0, 320.0]
var hoop_move_t := 0.0
var hoop_wobble: Array[float] = [0.0, 0.0]
var hoop_pop: Array[float] = [0.0, 0.0]

# Players
var pet_side := -1
var player_side := 1
var pet_vx := 0.0
var pet_y_off := 0.0
var pet_vy := 0.0
var pet_target_cx := 300.0
var move_phase := 0.0

var pl_x := 960.0
var pl_vx := 0.0
var pl_tilt := 0.0
var glove_hit_t := 0.0

# Ball & physics
var ball_pos := Vector2.ZERO
var ball_vel := Vector2.ZERO
var ball_rot := Vector3.ZERO
var ball_spin := Vector2.ZERO
var ball_pop := 0.0
var ball_trail: Array = [] # [Vector2, Color]
var hit_rings: Array = []  # [pos, age, max_age, color]
var touched_hw := false
var floor_bounces := 0
var bounce_settle_t := 0.0
var flight_t := 0.0
var scored_hoop_idx := -1

# Slingshot & AI turn state
var diff_idx := 0 # 0=AUTO, 1=LOW, 2=MID, 3=PRO
var ai_skill := 1
var turn := 1     # 1=player, -1=pet
var shot_phase := "aim" # "aim", "flight", "scored", "miss_pause", "match_over"
var phase_t := 0.0
var match_elapsed := 0.0
var score_player := 0
var score_pet := 0
var wins_player := 0
var wins_pet := 0
var match_num := 1

var is_pulling := false
var pull_anchor := Vector2.ZERO
var pull_cur := Vector2.ZERO
var pull_vel := Vector2.ZERO
var pull_power := 0.0

var ai_aim_t := 0.0
var ai_aim_dur := 1.25
var ai_start_vel := Vector2.ZERO
var ai_final_vel := Vector2.ZERO
var ai_preview_vel := Vector2.ZERO
var ai_preview_power := 0.0
var ai_aim_started := false
var say_t := 0.0

var banner_text := ""
var banner_col := Color(1.0, 0.78, 0.25)
var banner_t := 0.0
var hint_t := 10.0
var exit_btn_rect := Rect2()
var diff_btn_rect := Rect2()


class BasketHUD extends Control:
	var owner_bb: Node
	var _sb := StyleBoxFlat.new()

	static func _power_color(p: float) -> Color:
		if p < 0.5:
			return Color(0.22, 0.94, 0.64).lerp(Color(1.0, 0.84, 0.16), p * 2.0)
		return Color(1.0, 0.84, 0.16).lerp(Color(1.0, 0.28, 0.14), (p - 0.5) * 2.0)

	func _draw_trajectory(origin: Vector2, vel: Vector2, pwr: float, is_pet: bool) -> void:
		var bb: Variant = owner_bb
		var off := Vector2(bb.area.position)
		var o := origin - off
		var p_col := _power_color(pwr)
		var ps_v: float = bb.ps
		var g: float = GRAVITY * ps_v
		var dir := vel.normalized() if vel.length() > 1.0 else Vector2(-float(bb.turn), -0.7).normalized()
		var pull_dist: float = lerpf(24.0, 100.0, pwr) * ps_v
		var tail: Vector2 = o - dir * pull_dist

		# Slingshot elastic band + anchor ring with power fill arc inside
		var r_ring: float = float(bb.ball_r_px) * 1.32
		draw_arc(o, r_ring, 0.0, TAU, 28, Color(0.12, 0.16, 0.24, 0.72), 3.0, true)
		if pwr > 0.01:
			draw_arc(o, r_ring, -PI * 0.5, -PI * 0.5 + TAU * pwr, 28, p_col, 3.6, true)
		draw_line(o, tail, Color(0.08, 0.10, 0.14, 0.55), 7.0 * ps_v, true)
		draw_line(o, tail, p_col, 3.2 * ps_v, true)
		draw_circle(tail, 6.5 * ps_v, Color(0.08, 0.10, 0.14, 0.85))
		draw_circle(tail, 4.4 * ps_v, p_col)

		# Small Angry Birds dotted trajectory arc (color & lit dots reflect power level)
		var dot_count := 13
		var step_dt := 0.042
		var lit_dots := roundi(pwr * float(dot_count))
		var local_floor_y: float = float(bb.floor_y) - float(bb.area.position.y)
		for i in range(1, dot_count + 1):
			var t := float(i) * step_dt
			var pt := o + vel * t + Vector2(0.0, 0.5 * g * t * t)
			if pt.y > local_floor_y:
				break
			var k := 1.0 - float(i - 1) / float(dot_count)
			var r: float = lerpf(2.2, 5.4, k) * ps_v
			var active_dot := i <= maxi(lit_dots, 2)
			var col := p_col if active_dot else Color(0.70, 0.76, 0.85)
			col.a = lerpf(0.20, 0.94, k) * (1.0 if active_dot else 0.42)
			draw_circle(pt, r + 1.5 * ps_v, Color(0.04, 0.05, 0.08, col.a * 0.65))
			draw_circle(pt, r, col)

		# Power level capsule directly inside the pull-back / trajectory root
		var font := ThemeDB.fallback_font
		var gauge_center: Vector2 = o - dir * clampf(pull_dist * 0.56, 30.0 * ps_v, 58.0 * ps_v)
		gauge_center.y += 22.0 * ps_v if absf(dir.y) < 0.35 else 0.0
		var gw := 66.0
		var gh := 18.0
		var gr := Rect2(gauge_center - Vector2(gw * 0.5, gh * 0.5), Vector2(gw, gh))
		VolleyballScript.VolleyHUD.draw_rounded_box(self, _sb, gr, 6.0, Color(0.05, 0.07, 0.11, 0.88), p_col, 1.4)
		var fill_w := (gw - 4.0) * pwr
		if fill_w > 2.0:
			var fr := Rect2(gr.position + Vector2(2.0, 2.0), Vector2(fill_w, gh - 4.0))
			var fill_col := p_col
			fill_col.a = 0.38
			VolleyballScript.VolleyHUD.draw_rounded_box(self, _sb, fr, 4.0, fill_col)
		var p_txt := ("%s %d%%" % ["ELI" if is_pet else "PWR", int(roundf(pwr * 100.0))])
		draw_string(font, Vector2(gr.position.x, gr.position.y + 13.0), p_txt, HORIZONTAL_ALIGNMENT_CENTER, gw, 10, Color.WHITE)

	func _draw() -> void:
		if owner_bb == null or not owner_bb.active:
			return
		var bb: Variant = owner_bb
		var a: Rect2i = bb.area
		var off := Vector2(a.position)
		var local_floor: float = float(bb.floor_y) - float(a.position.y)

		# Active target hoop chevron marker (no side rail line)
		var target_idx := 0 if int(bb.turn) == int(bb.player_side) else 1
		if bb.shot_phase in ["aim", "pet_throw", "flight"]:
			var rc: Vector2 = bb._hoop_rim_center(target_idx) - off
			var ry: float = float(bb.rim_y[target_idx]) - float(a.position.y)
			var pulse := 1.0 + 0.12 * sin(float(bb.match_elapsed) * 9.0)
			var arrow_y: float = ry - float(bb.hoop_scale) * float(bb.ppm) * 1.18 - 10.0 * pulse
			draw_colored_polygon(PackedVector2Array([
				Vector2(rc.x, arrow_y + 9.0),
				Vector2(rc.x - 7.0, arrow_y),
				Vector2(rc.x + 7.0, arrow_y),
			]), Color(1.0, 0.82, 0.22, 0.90))

		# Ball ground shadow
		var bx: float = bb.ball_pos.x - float(a.position.x)
		var height_frac: float = clampf((local_floor - (bb.ball_pos.y - float(a.position.y))) / maxf(float(a.size.y) * 0.45, 100.0), 0.0, 1.0)
		var sh_r: float = bb.ball_r_px * lerpf(1.08, 0.42, height_frac)
		draw_set_transform(Vector2(bx, local_floor), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, sh_r, Color(0.0, 0.0, 0.0, lerpf(0.45, 0.14, height_frac)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Eli & Player avatar ground shadows on court
		var eli_x: float = float(bb.pet.pos.x) + 200.0 * float(bb.ps) - float(a.position.x)
		var eli_h_frac: float = clampf(-float(bb.pet_y_off) / 140.0, 0.0, 1.0)
		draw_set_transform(Vector2(eli_x, local_floor), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, 34.0 * float(bb.ps) * lerpf(1.0, 0.55, eli_h_frac), Color(0.0, 0.0, 0.0, lerpf(0.45, 0.16, eli_h_frac)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		var px: float = bb.pl_x - float(a.position.x)
		draw_set_transform(Vector2(px, local_floor), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, 28.0 * float(bb.ps), Color(0.10, 0.72, 1.0, 0.34))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Hit / swish rings
		for r in bb.hit_rings:
			var p: Vector2 = r[0] - off
			var k: float = float(r[1]) / float(r[2])
			var col: Color = r[3]
			col.a = (1.0 - k) * 0.92
			draw_arc(p, lerpf(bb.ball_r_px * 0.75, bb.ball_r_px * 2.8, k), 0.0, TAU, 28, col, 3.4 * (1.0 - k) + 1.0, true)

		# Angry Birds trajectory + power gauge (shown for You when pulling, and for Eli when aiming!)
		if bb.shot_phase == "aim":
			if bb.turn == bb.player_side and bb.is_pulling and bb.pull_power > 0.01:
				_draw_trajectory(bb._player_launch_pos(), bb.pull_vel, bb.pull_power, false)
			elif bb.turn == bb.pet_side and bb.hoop_move_t <= 0.0 and bb.ai_preview_power > 0.01:
				_draw_trajectory(bb._pet_launch_pos(), bb.ai_preview_vel, bb.ai_preview_power, true)

		# ---- Retro LED Scoreboard (same style as volleyball)
		var font := ThemeDB.fallback_font
		var sb_w := 404.0
		var sb_h := 148.0
		var sb_x := (float(a.size.x) - sb_w) * 0.5
		var sb_y := 10.0
		VolleyballScript.VolleyHUD.draw_rounded_box(self, _sb, Rect2(sb_x, sb_y, sb_w, sb_h), 10.0, Color(0.05, 0.06, 0.08, 0.93), Color(0.24, 0.27, 0.33, 0.95), 2.0)

		var df_r := Rect2(sb_x + 8.0, sb_y + 4.0, 54.0, 16.0)
		bb.diff_btn_rect = df_r
		var df_cols: Array[Color] = [Color(0.18, 0.56, 0.36), Color(0.14, 0.42, 0.74), Color(0.72, 0.20, 0.24)]
		var df_col: Color = df_cols[clampi(bb.ai_skill, 0, 2)]
		var df_label: String = ("AUTO·%s" % SKILL_TAGS[clampi(bb.ai_skill, 0, 2)]) if bb.diff_idx == 0 else DIFF_NAMES[bb.diff_idx]
		VolleyballScript.VolleyHUD.draw_rounded_box(self, _sb, df_r, 4.0, df_col, Color(0.6, 0.85, 1.0, 0.45), 1.0)
		draw_string(font, Vector2(df_r.position.x, df_r.position.y + 12.0), df_label, HORIZONTAL_ALIGNMENT_CENTER, df_r.size.x, 9, Color.WHITE)

		draw_string(font, Vector2(sb_x, sb_y + 15.0), "B A S K E T B A L L", HORIZONTAL_ALIGNMENT_CENTER, sb_w, 10, Color(0.98, 0.78, 0.46, 0.95))
		var ex_r := Rect2(sb_x + sb_w - 28.0, sb_y + 4.0, 22.0, 16.0)
		bb.exit_btn_rect = ex_r
		VolleyballScript.VolleyHUD.draw_rounded_box(self, _sb, ex_r, 4.0, Color(0.22, 0.10, 0.12, 0.9), Color(0.75, 0.24, 0.24, 0.7), 1.0)
		draw_string(font, Vector2(ex_r.position.x, ex_r.position.y + 13.0), "×", HORIZONTAL_ALIGNMENT_CENTER, ex_r.size.x, 12, Color(1.0, 0.75, 0.75))

		var pill_l := Rect2(sb_x + 18.0, sb_y + 22.0, 110.0, 24.0)
		var pill_r := Rect2(sb_x + sb_w - 128.0, sb_y + 22.0, 110.0, 24.0)
		VolleyballScript.VolleyHUD.draw_rounded_box(self, _sb, pill_l, 4.0, Color(0.75, 0.16, 0.14))
		VolleyballScript.VolleyHUD.draw_rounded_box(self, _sb, pill_r, 4.0, Color(0.11, 0.33, 0.78))
		draw_string(font, Vector2(pill_l.position.x, pill_l.position.y + 18.0), "ELI", HORIZONTAL_ALIGNMENT_CENTER, pill_l.size.x, 14, Color.WHITE)
		draw_string(font, Vector2(pill_r.position.x, pill_r.position.y + 18.0), "YOU", HORIZONTAL_ALIGNMENT_CENTER, pill_r.size.x, 14, Color.WHITE)

		var total_s := int(bb.match_elapsed)
		var mins := mini(total_s / 60, 99)
		var secs := total_s % 60
		var red_lit := Color(1.0, 0.22, 0.18)
		var red_dim := Color(0.18, 0.05, 0.05)
		var clk_y := sb_y + 22.0
		var clk_x := sb_x + sb_w * 0.5 - 40.0
		VolleyballScript.VolleyHUD.draw_2digit(self, Vector2(clk_x, clk_y), 24.0, mins, red_lit, red_dim, false)
		var colon_on := fmod(bb.match_elapsed, 1.0) < 0.65
		draw_circle(Vector2(clk_x + 39.0, clk_y + 8.0), 2.0, red_lit if colon_on else red_dim)
		draw_circle(Vector2(clk_x + 39.0, clk_y + 16.5), 2.0, red_lit if colon_on else red_dim)
		VolleyballScript.VolleyHUD.draw_2digit(self, Vector2(clk_x + 45.0, clk_y), 24.0, secs, red_lit, red_dim, true)

		var amb_lit := Color(1.0, 0.72, 0.12)
		var amb_dim := Color(0.17, 0.12, 0.05)
		var sc_y := sb_y + 54.0
		VolleyballScript.VolleyHUD.draw_2digit(self, Vector2(sb_x + 38.0, sc_y), 46.0, bb.score_pet, amb_lit, amb_dim, false)
		VolleyballScript.VolleyHUD.draw_2digit(self, Vector2(sb_x + sb_w - 104.0, sc_y), 46.0, bb.score_player, amb_lit, amb_dim, false)

		var eli_turn: bool = (int(bb.turn) == -1)
		if eli_turn:
			draw_string(font, Vector2(sb_x + 18.0, sc_y + 58.0), "SHOOT", HORIZONTAL_ALIGNMENT_CENTER, 110.0, 10, Color(1.0, 0.30, 0.22))
		else:
			draw_string(font, Vector2(sb_x + sb_w - 128.0, sc_y + 58.0), "SHOOT", HORIZONTAL_ALIGNMENT_CENTER, 110.0, 10, Color(1.0, 0.30, 0.22))

		var cx := sb_x + sb_w * 0.5
		draw_string(font, Vector2(cx - 32.0, sc_y + 8.0), "ROUND", HORIZONTAL_ALIGNMENT_CENTER, 64.0, 9, Color(0.75, 0.80, 0.86))
		VolleyballScript.VolleyHUD.draw_7seg(self, Vector2(cx - 7.5, sc_y + 14.0), 26.0, bb.match_num % 10, Color(0.14, 0.94, 0.55), Color(0.05, 0.16, 0.10))
		var arrow_y := sc_y + 51.0
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 22.0, arrow_y), Vector2(cx - 10.0, arrow_y - 5.5), Vector2(cx - 10.0, arrow_y + 5.5)]), red_lit if eli_turn else red_dim)
		draw_colored_polygon(PackedVector2Array([Vector2(cx + 22.0, arrow_y), Vector2(cx + 10.0, arrow_y - 5.5), Vector2(cx + 10.0, arrow_y + 5.5)]), red_lit if not eli_turn else red_dim)

		var div_y := sb_y + 116.0
		draw_line(Vector2(sb_x + 14.0, div_y), Vector2(sb_x + sb_w - 14.0, div_y), Color(0.18, 0.21, 0.27), 1.0)
		var bot_y := div_y + 7.0
		draw_string(font, Vector2(sb_x + 18.0, bot_y + 14.0), "WINS", HORIZONTAL_ALIGNMENT_LEFT, 42.0, 10, Color(0.68, 0.74, 0.82))
		VolleyballScript.VolleyHUD.draw_7seg(self, Vector2(sb_x + 56.0, bot_y + 1.0), 17.0, bb.wins_pet % 10, amb_lit, amb_dim)
		draw_string(font, Vector2(sb_x + sb_w - 80.0, bot_y + 14.0), "WINS", HORIZONTAL_ALIGNMENT_RIGHT, 42.0, 10, Color(0.68, 0.74, 0.82))
		VolleyballScript.VolleyHUD.draw_7seg(self, Vector2(sb_x + sb_w - 30.0, bot_y + 1.0), 17.0, bb.wins_player % 10, amb_lit, amb_dim)

		var status_str := "FIRST TO 3 WINS"
		if bb.shot_phase == "aim":
			if bb.turn == bb.player_side:
				status_str = "PULL & RELEASE!" if not bb.is_pulling else ("POWER: %d%%" % int(roundf(bb.pull_power * 100.0)))
			else:
				status_str = "ELI AIMING..."
		elif bb.shot_phase == "flight":
			status_str = "IN THE AIR!"
		elif bb.shot_phase == "scored":
			status_str = "BUCKET!"
		draw_string(font, Vector2(cx - 88.0, bot_y + 14.0), status_str, HORIZONTAL_ALIGNMENT_CENTER, 176.0, 10, Color(1.0, 0.78, 0.30))

		if bb.hint_t > 0.0:
			var ha := clampf(bb.hint_t / 1.5, 0.0, 1.0)
			draw_string(font, Vector2(0.0, sb_y + sb_h + 18.0), "Click & Drag Back: Aim + Power   •   Release: Shoot   •   R-Click: Cancel Pull   •   A / D: Move   •   First to 3 Wins", HORIZONTAL_ALIGNMENT_CENTER, float(a.size.x), 12, Color(0.95, 0.90, 0.82, ha * 0.92))

		if bb.banner_t > 0.0 and bb.banner_text != "":
			var ba := clampf(bb.banner_t / 0.35, 0.0, 1.0)
			var bc: Color = bb.banner_col
			bc.a = ba
			draw_string(font, Vector2(0.0, sb_y + sb_h + 44.0), bb.banner_text, HORIZONTAL_ALIGNMENT_CENTER, float(a.size.x), 26, bc)


func setup(owner_pet: Node3D) -> void:
	pet = owner_pet
	_setup_overlay()
	_setup_sfx()
	_build_court()
	_build_hoops()
	_build_ball()
	_build_player_avatar()


func _setup_sfx() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -7.0
	add_child(sfx_player)
	sfx_throw = VolleyballScript.make_wav(0.13, func(t_s: float, dur: float) -> float:
		var env := exp(-t_s * 22.0) * (1.0 - t_s / dur)
		return sin(TAU * lerpf(190.0, 95.0, t_s / dur) * t_s) * env * 0.65
	)
	sfx_bounce = VolleyballScript.make_wav(0.11, func(t_s: float, dur: float) -> float:
		var env := exp(-t_s * 28.0) * (1.0 - t_s / dur)
		return sin(TAU * lerpf(145.0, 58.0, t_s / dur) * t_s) * env * 0.80
	)
	sfx_board = VolleyballScript.make_wav(0.10, func(t_s: float, dur: float) -> float:
		var env := exp(-t_s * 34.0) * (1.0 - t_s / dur)
		return (sin(TAU * 130.0 * t_s) * 0.7 + sin(TAU * 285.0 * t_s) * 0.3) * env * 0.75
	)
	sfx_rim = VolleyballScript.make_wav(0.16, func(t_s: float, _dur: float) -> float:
		return (sin(TAU * 520.0 * t_s) * 0.5 + sin(TAU * 845.0 * t_s) * 0.35) * exp(-t_s * 22.0) * 0.55
	)
	sfx_swish = VolleyballScript.make_wav(0.19, func(t_s: float, dur: float) -> float:
		var env := sin(PI * clampf(t_s / dur, 0.0, 1.0)) * exp(-t_s * 7.0)
		var hiss := sin(t_s * 3100.0) * 0.3 + sin(t_s * 4700.0) * 0.25 + sin(t_s * 6200.0) * 0.2
		return (hiss + sin(TAU * 240.0 * t_s) * 0.2) * env * 0.55
	)
	sfx_whistle = VolleyballScript.make_wav(0.24, func(t_s: float, dur: float) -> float:
		var env := minf(t_s / 0.02, 1.0) * clampf((dur - t_s) / 0.05, 0.0, 1.0)
		var trill := 2750.0 + sin(TAU * 38.0 * t_s) * 140.0
		return sin(TAU * trill * t_s) * env * 0.28
	)


func _play_sfx(stream: AudioStreamWAV) -> void:
	if DisplayServer.get_name() == "headless" or sfx_player == null or stream == null:
		return
	sfx_player.stream = stream
	sfx_player.play()


func _setup_overlay() -> void:
	win = Window.new()
	win.name = "BasketballOverlayWin"
	win.visible = false
	win.own_world_3d = true
	win.borderless = true
	win.transparent = true
	win.transparent_bg = true
	win.always_on_top = true
	win.unfocusable = true
	win.set_flag(Window.FLAG_NO_FOCUS, true)
	win.mouse_passthrough = false
	win.window_input.connect(_on_win_input)
	add_child(win)

	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 26.0
	cam.position = Vector3(0.0, 0.0, 24.0)
	cam.current = true
	win.add_child(cam)

	var lt := DirectionalLight3D.new()
	lt.rotation_degrees = Vector3(-35.0, -24.0, 0.0)
	lt.light_energy = 1.20
	win.add_child(lt)

	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.88, 0.88, 0.92)
	env.environment.ambient_light_energy = 0.68
	win.add_child(env)

	hud = BasketHUD.new()
	hud.owner_bb = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(hud)


func _make_dark_wood_texture() -> ImageTexture:
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var plank_h := 16
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.09
	for y in h:
		var row := y / plank_h
		var row_y := y % plank_h
		var seam_x := (row * 73) % w
		for x in w:
			var plank_id := ((x + row * 73) / 64) + row * 7
			var tint := fmod(float((plank_id * 37) % 19) / 19.0, 1.0)
			var grain := noise.get_noise_2d(float(x) * 0.14 + float(row) * 29.0, float(y) * 1.6)
			var base := Color(0.11, 0.058, 0.028).lerp(Color(0.19, 0.105, 0.050), tint * 0.65 + (grain * 0.5 + 0.5) * 0.35)
			if row_y == 0 or (x - seam_x) % 64 == 0:
				base = base.darkened(0.45)
			base.a = 0.94
			img.set_pixel(x, y, base)
	return ImageTexture.create_from_image(img)


func _build_court() -> void:
	court_root = Node3D.new()
	court_root.name = "BasketballCourtRoot"
	court_root.visible = false
	win.add_child(court_root)

	var court_mat := StandardMaterial3D.new()
	court_mat.albedo_texture = _make_dark_wood_texture()
	court_mat.albedo_color = Color(0.95, 0.90, 0.85, 0.96)
	court_mat.uv1_scale = Vector3(5.5, 2.4, 1.0)
	court_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	court_mat.roughness = 0.36
	court_mat.metallic = 0.05
	court_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.07, 0.036, 0.018, 0.98)
	trim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trim_mat.roughness = 0.48
	trim_mat.metallic = 0.08

	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.95, 0.84, 0.62, 0.92)
	line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	# 3D extruded wooden deck slab underneath the court surface
	court_slab = MeshInstance3D.new()
	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(1.0, 0.16, 1.0)
	court_slab.mesh = slab_mesh
	court_slab.material_override = trim_mat
	court_root.add_child(court_slab)

	for i in 8:
		var mi := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(1.0, 1.0)
		mi.mesh = plane
		mi.material_override = court_mat if i == 0 else line_mat
		court_root.add_child(mi)
		court_lines.append(mi)

	# 3D center-court circle ring
	court_circle = MeshInstance3D.new()
	var cm := TorusMesh.new()
	cm.inner_radius = 0.82
	cm.outer_radius = 0.88
	court_circle.mesh = cm
	court_circle.scale = Vector3(1.0, 0.15, 1.0)
	court_circle.position = Vector3(0.0, 0.005, 0.0)
	court_circle.material_override = line_mat
	court_root.add_child(court_circle)


func _update_court_geometry() -> void:
	if court_lines.size() < 8:
		return
	var cw := (court_right - court_left) * 0.96 / ppm
	var cd := court_half_z * 2.0
	var lw := 0.065
	var y_floor := _screen_to_world(Vector2(center_x, floor_y), 0.0).y
	court_root.position = Vector3(0.0, y_floor, court_z_center)
	if court_slab:
		(court_slab.mesh as BoxMesh).size = Vector3(cw, 0.16, cd)
		court_slab.position = Vector3(0.0, -0.084, 0.0)

	var specs := [
		[Vector3(0.0, 0.0, 0.0), Vector2(cw, cd)],
		[Vector3(0.0, 0.004, court_half_z), Vector2(cw, lw)],
		[Vector3(0.0, 0.004, -court_half_z), Vector2(cw, lw)],
		[Vector3(-cw * 0.5, 0.004, 0.0), Vector2(lw, cd)],
		[Vector3(cw * 0.5, 0.004, 0.0), Vector2(lw, cd)],
		[Vector3(0.0, 0.005, 0.0), Vector2(lw * 1.15, cd)],
		[Vector3(-cw * 0.25, 0.004, 0.0), Vector2(lw * 0.75, cd)],
		[Vector3(cw * 0.25, 0.004, 0.0), Vector2(lw * 0.75, cd)],
	]
	for i in 8:
		var mi: MeshInstance3D = court_lines[i]
		mi.position = specs[i][0]
		(mi.mesh as PlaneMesh).size = specs[i][1]


func _instantiate_hoop(facing_y: float) -> Node3D:
	var root := Node3D.new()
	root.visible = false
	root.rotation = Vector3(0.0, facing_y, 0.0)
	win.add_child(root)

	if ResourceLoader.exists(HOOP_SCENE):
		var scene := (load(HOOP_SCENE) as PackedScene).instantiate()
		for drop_name in ["Camera", "Area", "Area_001"]:
			var n := scene.find_child(drop_name, true, false)
			if n:
				n.get_parent().remove_child(n)
				n.queue_free()
		root.add_child(scene)
	else:
		var fallback := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.6, 1.1, 0.1)
		fallback.mesh = box
		root.add_child(fallback)
	return root


func _build_hoops() -> void:
	hoop_left_root = _instantiate_hoop(PI * 0.5)
	hoop_left_root.name = "LeftHoopRoot"
	hoop_right_root = _instantiate_hoop(-PI * 0.5)
	hoop_right_root.name = "RightHoopRoot"


func _build_ball() -> void:
	ball_pivot = Node3D.new()
	ball_pivot.name = "BasketballPivot"
	ball_pivot.visible = false
	win.add_child(ball_pivot)

	# Theme res://ball.blend as a pebbled orange leather basketball with dark seams
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.frequency = 0.28
	var pebble_tex := NoiseTexture2D.new()
	pebble_tex.width = 128
	pebble_tex.height = 128
	pebble_tex.seamless = true
	pebble_tex.as_normal_map = true
	pebble_tex.bump_strength = 3.5
	pebble_tex.noise = noise

	var leather_mat := StandardMaterial3D.new()
	leather_mat.albedo_color = Color(0.86, 0.34, 0.06)
	leather_mat.roughness = 0.58
	leather_mat.metallic = 0.0
	leather_mat.uv1_triplanar = true
	leather_mat.uv1_scale = Vector3(6.0, 6.0, 6.0)
	leather_mat.normal_enabled = true
	leather_mat.normal_texture = pebble_tex
	leather_mat.normal_scale = 0.45

	var leather_alt := leather_mat.duplicate() as StandardMaterial3D
	leather_alt.albedo_color = Color(0.82, 0.31, 0.05)

	var seam_mat := StandardMaterial3D.new()
	seam_mat.albedo_color = Color(0.06, 0.05, 0.05)
	seam_mat.roughness = 0.85

	if ResourceLoader.exists(BALL_SCENE):
		var scene := (load(BALL_SCENE) as PackedScene).instantiate()
		for drop_name in ["Camera", "Light"]:
			var n := scene.find_child(drop_name, true, false)
			if n:
				n.get_parent().remove_child(n)
				n.queue_free()
		var mesh := scene.find_child("Ball", true, false) as MeshInstance3D
		if mesh:
			mesh.position = Vector3.ZERO
			var mats := [leather_mat, leather_alt, leather_mat, seam_mat]
			for si in mini(mesh.get_surface_override_material_count(), mats.size()):
				mesh.set_surface_override_material(si, mats[si])
		ball_pivot.add_child(scene)
	else:
		var fallback := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = BALL_RADIUS_M
		fallback.mesh = sph
		fallback.material_override = leather_mat
		ball_pivot.add_child(fallback)


func _build_player_avatar() -> void:
	var av := VolleyballScript.build_player_avatar_nodes()
	player_root = av["root"]
	rod_core_mat = av["core_mat"]
	rod_ring_mat = av["ring_mat"]
	glove_pivot = av["glove_pivot"]
	glove_cuff_mats = av["cuff_mats"]
	win.add_child(player_root)


func make_anims(anim: AnimationPlayer, idle_clip: String) -> void:
	var lib := anim.get_animation_library("")
	var base_idle: Animation = anim.get_animation(idle_clip)
	var rest_hl := Vector3(0.91, 0.57, 0.08)
	var rest_hr := Vector3(-0.91, 0.57, 0.08)
	var aim_hl := Vector3(0.95, 1.50, 0.44)
	var aim_hr := Vector3(0.45, 1.50, 0.62)

	if not lib.has_animation("basketball_aim"):
		var aim_anim: Animation = base_idle.duplicate(true)
		var alen: float = base_idle.length
		aim_anim.loop_mode = Animation.LOOP_LINEAR
		aim_anim.length = alen
		pet._set_bone_keys(aim_anim, "root", Animation.TYPE_POSITION_3D, [[0.0, Vector3.ZERO], [alen, Vector3.ZERO]])
		pet._set_bone_keys(aim_anim, "body", Animation.TYPE_SCALE_3D, [[0.0, Vector3.ONE], [alen, Vector3.ONE]])
		pet._set_bone_keys(aim_anim, "body", Animation.TYPE_ROTATION_3D, [
			[0.0, pet._lean(-0.08)], [alen * 0.5, pet._lean(-0.12)], [alen, pet._lean(-0.08)],
		])
		pet._set_bone_keys(aim_anim, "hand_L", Animation.TYPE_POSITION_3D, [
			[0.0, aim_hl], [alen * 0.5, aim_hl + Vector3(0.0, 0.04, 0.0)], [alen, aim_hl],
		])
		pet._set_bone_keys(aim_anim, "hand_R", Animation.TYPE_POSITION_3D, [
			[0.0, aim_hr], [alen * 0.5, aim_hr + Vector3(0.0, 0.04, 0.0)], [alen, aim_hr],
		])
		for i in aim_anim.get_track_count():
			if aim_anim.track_get_type(i) == Animation.TYPE_POSITION_3D:
				aim_anim.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
		lib.add_animation("basketball_aim", aim_anim)

	if not lib.has_animation("basketball_shoot"):
		var shoot: Animation = base_idle.duplicate(true)
		shoot.loop_mode = Animation.LOOP_NONE
		shoot.length = 0.42
		pet._set_bone_keys(shoot, "root", Animation.TYPE_POSITION_3D, [
			[0.0, Vector3.ZERO], [0.10, Vector3(0.0, 0.05, 0.0)], [0.16, Vector3(0.0, 0.16, 0.0)], [0.42, Vector3.ZERO],
		])
		pet._set_bone_keys(shoot, "body", Animation.TYPE_SCALE_3D, [[0.0, Vector3.ONE], [0.42, Vector3.ONE]])
		pet._set_bone_keys(shoot, "body", Animation.TYPE_ROTATION_3D, [
			[0.0, pet._lean(-0.12)], [0.16, pet._lean(0.24)], [0.42, pet._lean(0.0)],
		])
		pet._set_bone_keys(shoot, "hand_L", Animation.TYPE_POSITION_3D, [
			[0.0, aim_hl], [0.16, Vector3(1.02, 1.88, 0.56)], [0.30, Vector3(0.92, 1.20, 0.60)], [0.42, rest_hl],
		])
		pet._set_bone_keys(shoot, "hand_R", Animation.TYPE_POSITION_3D, [
			[0.0, aim_hr], [0.16, Vector3(0.52, 1.88, 0.72)], [0.30, Vector3(-0.20, 1.05, 0.50)], [0.42, rest_hr],
		])
		for i in shoot.get_track_count():
			if shoot.track_get_type(i) == Animation.TYPE_POSITION_3D:
				shoot.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
		lib.add_animation("basketball_shoot", shoot)


func _sync_window() -> void:
	area = pet.screen_area()
	if area.size.x < 100 or area.size.y < 100:
		area = Rect2i(0, 0, 1280, 720)
	ps = float(pet.pet_size)
	if DisplayServer.get_name() != "headless":
		win.position = area.position
		win.size = area.size
	ppm = 125.0 * ps
	var world_h := float(area.size.y) / ppm
	cam_z = world_h / (2.0 * tan(deg_to_rad(cam.fov * 0.5)))
	cam.position = Vector3(0.0, 0.0, cam_z)

	floor_y = float(area.end.y) - clampf(float(area.size.y) * 0.068, 48.0, 74.0)
	center_x = float(area.position.x) + float(area.size.x) * 0.5
	court_left = float(area.position.x) + float(area.size.x) * 0.025
	court_right = float(area.end.x) - float(area.size.x) * 0.025
	court_half_w = (court_right - court_left) * 0.5

	var desired_ball_px := clampf(float(area.size.y) * 0.048, 34.0, 50.0)
	ball_scale = desired_ball_px / (0.4284 * ppm)
	ball_r_px = BALL_RADIUS_M * ball_scale * ppm
	hoop_scale = ball_scale * 1.52

	hoop_mount_left_x = court_left + 22.0 * ps
	hoop_mount_right_x = court_right - 22.0 * ps

	# Maximum safe vertical travel: top keeps backboard inside screen with arc clearance; bottom keeps net above floor
	min_rim_y = float(area.position.y) + maxf(1.05 * hoop_scale * ppm + 4.0 * ps, ball_r_px * 3.0)
	max_rim_y = floor_y - 0.6318 * hoop_scale * ppm - 2.0 * ps
	if max_rim_y < min_rim_y + 40.0:
		max_rim_y = min_rim_y + 40.0

	if rim_y[0] < 0.0:
		var mid := (min_rim_y + max_rim_y) * 0.5
		rim_y = [mid, mid]
		rim_start_y = [mid, mid]
		rim_target_y = [mid, mid]
	else:
		for i in 2:
			rim_y[i] = clampf(rim_y[i], min_rim_y, max_rim_y)
			rim_target_y[i] = clampf(rim_target_y[i], min_rim_y, max_rim_y)
	_update_court_geometry()


func _screen_to_world(pt: Vector2, z := 0.0) -> Vector3:
	var local := pt - Vector2(area.position) - Vector2(area.size) * 0.5
	return Vector3(local.x / ppm, -local.y / ppm, z)


func _hoop_inward(idx: int) -> float:
	return 1.0 if idx == 0 else -1.0


func _hoop_mount_x(idx: int) -> float:
	return hoop_mount_left_x if idx == 0 else hoop_mount_right_x


func _hoop_rim_center(idx: int) -> Vector2:
	var unit_px := hoop_scale * ppm
	return Vector2(_hoop_mount_x(idx) + _hoop_inward(idx) * 0.37 * unit_px, rim_y[idx])


func _max_launch_speed() -> float:
	var g := GRAVITY * ps
	var span := court_right - court_left
	return sqrt(span * 1.48 * g)


func _player_launch_pos() -> Vector2:
	return Vector2(pl_x - 28.0 * ps, floor_y - 102.0 * ps)


func _pet_hand_ball_pos() -> Vector2:
	if pet != null and pet.skeleton != null and pet.cam != null:
		var skel: Skeleton3D = pet.skeleton
		var hl_idx: int = skel.find_bone("hand_L")
		if hl_idx >= 0:
			var hl_world: Vector3 = skel.global_transform * skel.get_bone_global_pose(hl_idx).origin
			var pcam: Camera3D = pet.cam
			return Vector2(pet.get_window().position) + pcam.unproject_position(hl_world) + Vector2(6.0 * ps, -ball_r_px * 0.55)
	var pet_cx := float(pet.pos.x) + 200.0 * ps
	return Vector2(pet_cx + 98.0 * ps, floor_y - 135.0 * ps)


func _pet_launch_pos() -> Vector2:
	return _pet_hand_ball_pos()


func _pet_release_pos() -> Vector2:
	var pet_cx := float(pet.pos.x) + 200.0 * ps
	return Vector2(pet_cx + 110.0 * ps, floor_y - 196.0 * ps)


func _randomize_hoop(idx: int) -> void:
	rim_start_y[idx] = rim_y[idx]
	var span := maxf(max_rim_y - min_rim_y, 1.0)
	var pick := randf_range(min_rim_y, max_rim_y)
	for _try in 6:
		if absf(pick - rim_y[idx]) >= span * 0.20:
			break
		pick = randf_range(min_rim_y, max_rim_y)
	rim_target_y[idx] = pick
	hoop_move_t = 0.55


func _roll_ai_skill() -> void:
	if diff_idx == 0:
		ai_skill = randi() % 3
	else:
		ai_skill = clampi(diff_idx - 1, 0, 2)


func _pet_say(text: String, mood := "", duration := 1.8) -> void:
	if mood != "":
		pet.face.set_mood(mood)
	pet.say(text)
	say_t = duration if text != "" else 0.0


func _show_banner(text: String, col: Color, duration := 1.3) -> void:
	banner_text = text
	banner_col = col
	banner_t = duration


func start() -> void:
	if win == null:
		return
	pet.set_state("basketball")
	pet.settle()

	var ppos: Vector2 = pet.pos
	var pet_cx := ppos.x + 200.0 * ps
	rim_y = [-1.0, -1.0]
	_sync_window()

	active = true
	match_elapsed = 0.0
	score_player = 0
	score_pet = 0
	wins_player = 0
	wins_pet = 0
	match_num = 1
	turn = player_side
	is_pulling = false
	pull_power = 0.0
	pull_vel = Vector2.ZERO
	pl_x = center_x + court_half_w * 0.44
	pl_vx = 0.0
	pl_tilt = 0.0
	glove_hit_t = 0.0
	pet_vx = 0.0
	pet_y_off = 0.0
	pet_vy = 0.0
	move_phase = 0.0
	ball_pop = 0.18
	ball_trail.clear()
	hit_rings.clear()
	hoop_wobble = [0.0, 0.0]
	hoop_pop = [0.0, 0.0]
	hint_t = 10.0
	_roll_ai_skill()
	pet.quiet = 0.0

	court_root.visible = true
	hoop_left_root.visible = true
	hoop_right_root.visible = true
	ball_pivot.visible = true
	player_root.visible = true
	win.visible = true
	if DisplayServer.get_name() != "headless":
		pet.get_window().grab_focus()
		pet.get_window().move_to_foreground()

	pet_cx = clampf(pet_cx, court_left + 90.0 * ps, center_x - 90.0 * ps)
	pet_target_cx = center_x - court_half_w * 0.44
	ppos.x = pet_cx - 200.0 * ps
	ppos.y = floor_y - 381.25 * ps
	pet.pos = ppos
	pet.get_window().position = Vector2i(ppos)

	pet.fx("basketball")
	pet.sleep_after = false
	pet.tired_nap = false
	pet.wake_lock = 0.0
	pet.play("idle")
	_pet_say("let's shoot hoops!", "star", 2.0)
	_begin_turn(player_side)


func stop() -> void:
	active = false
	is_pulling = false
	say_t = 0.0
	if pet:
		pet.quiet = 0.0
		pet.sleep_after = false
		pet.tired_nap = false
		pet.forced_sleep = false
		pet.auto_wake_at_90 = false
		pet.cues.clear()
		pet.say("")
	ball_trail.clear()
	hit_rings.clear()
	if court_root:
		court_root.visible = false
	if hoop_left_root:
		hoop_left_root.visible = false
	if hoop_right_root:
		hoop_right_root.visible = false
	if ball_pivot:
		ball_pivot.visible = false
	if player_root:
		player_root.visible = false
	if win:
		win.visible = false


func _begin_turn(next_turn: int) -> void:
	turn = next_turn
	shot_phase = "aim"
	phase_t = 0.0
	is_pulling = false
	pull_power = 0.0
	pull_vel = Vector2.ZERO
	touched_hw = false
	floor_bounces = 0
	bounce_settle_t = 0.0
	flight_t = 0.0
	scored_hoop_idx = -1
	ball_vel = Vector2.ZERO
	ball_spin = Vector2.ZERO
	ball_trail.clear()
	# Only the target hoop moves on each turn: yours->Eli's hoop (0), Eli's->your hoop (1)
	var target_idx := 0 if turn == player_side else 1
	rim_start_y[1 - target_idx] = rim_y[1 - target_idx]
	rim_target_y[1 - target_idx] = rim_y[1 - target_idx]
	_randomize_hoop(target_idx)

	if turn == player_side:
		ball_pos = _player_launch_pos()
		_show_banner("YOUR SHOT!", Color(0.45, 0.96, 1.0), 1.2)
		if pet.anim.current_animation == "basketball_aim":
			pet.play(pet.clip("idle"))
		if say_t <= 0.0 or pet.face.mood == "sad":
			_pet_say("", "happy", 0.0)
	else:
		pet_target_cx = clampf(center_x - randf_range(0.32, 0.58) * court_half_w, court_left + 100.0 * ps, center_x - 90.0 * ps)
		ai_aim_t = 0.0
		ai_aim_dur = [1.35, 1.20, 1.05][ai_skill]
		ai_preview_power = 0.0
		ai_preview_vel = Vector2.ZERO
		ai_aim_started = false
		ball_pos = _pet_launch_pos()
		_show_banner("ELI'S TURN", Color(1.0, 0.84, 0.36), 1.1)
		_pet_say("my turn!", "thinking", 1.2)


func _plan_ai_shot() -> void:
	var p0 := _pet_release_pos()
	var tgt := _hoop_rim_center(1)
	if ai_skill == 2 and randf() < 0.30:
		# Bank shot target slightly above rim near backboard
		tgt += Vector2(-8.0 * ps, -18.0 * ps)
	var g := GRAVITY * ps
	var dx := tgt.x - p0.x
	var h_arc := clampf(absf(dx) * 0.28, 125.0 * ps, 260.0 * ps)
	var peak_y := maxf(minf(p0.y, tgt.y) - h_arc, float(area.position.y) + ball_r_px * 1.4)
	var t_up := sqrt(2.0 * maxf(p0.y - peak_y, 20.0 * ps) / g)
	var t_dn := sqrt(2.0 * maxf(tgt.y - peak_y, 20.0 * ps) / g)
	var t_f := maxf(t_up + t_dn, 0.25)
	var ideal := Vector2(dx / t_f, -g * t_up)

	var ang_err: float = [0.095, 0.052, 0.022][ai_skill]
	var spd_err: float = [0.10, 0.055, 0.025][ai_skill]
	var rot_off := randf_range(-ang_err, ang_err)
	var spd_mul := 1.0 + randf_range(-spd_err, spd_err)
	ai_final_vel = (ideal.rotated(rot_off) * spd_mul).limit_length(_max_launch_speed())
	ai_start_vel = (ideal.rotated(randf_range(-0.28, 0.28)) * randf_range(0.62, 0.88)).limit_length(_max_launch_speed())


func _update_pull_aim(cur_pos: Vector2) -> void:
	pull_cur = cur_pos
	var raw := pull_anchor - pull_cur
	var deadzone := 14.0 * ps
	var max_pull := clampf(float(area.size.y) * 0.24, 130.0, 210.0)
	var raw_len := raw.length()
	if raw_len <= deadzone:
		pull_power = 0.0
		pull_vel = Vector2.ZERO
		return
	pull_power = clampf((raw_len - deadzone) / (max_pull - deadzone), 0.0, 1.0)
	var dir := raw / raw_len
	# Clamp launch direction to forward-upward hemisphere toward Eli's hoop
	if dir.x > -0.18:
		dir.x = -0.18
	if dir.y > 0.12:
		dir.y = 0.12
	dir = dir.normalized()
	var max_spd := _max_launch_speed()
	var spd := lerpf(max_spd * 0.24, max_spd, pull_power)
	pull_vel = dir * spd


func _launch_ball(vel: Vector2, shooter_side: int) -> void:
	shot_phase = "flight"
	phase_t = 0.0
	flight_t = 0.0
	touched_hw = false
	floor_bounces = 0
	bounce_settle_t = 0.0
	scored_hoop_idx = -1
	ball_vel = vel
	ball_spin = Vector2(randf_range(-2.0, 2.0), signf(vel.x) * 7.5)
	ball_pop = 0.20
	_play_sfx(sfx_throw)
	hit_rings.append([ball_pos, 0.0, 0.30, Color(0.45, 0.95, 1.0) if shooter_side == player_side else Color(1.0, 0.82, 0.35)])
	if shooter_side == player_side:
		glove_hit_t = 0.20
		_pet_say("", "surprised", 0.0)
	else:
		pet.face.set_mood("star")


func _on_win_input(event: InputEvent) -> void:
	_handle_input_event(event, true)


func _handle_pet_input(event: InputEvent) -> void:
	# pet.gd events arrive in pet-window coordinates; convert to screen coordinates
	var ev := event.duplicate()
	if ev is InputEventMouse:
		(ev as InputEventMouse).position += Vector2(pet.get_window().position) - Vector2(area.position)
	_handle_input_event(ev, false)


func _handle_input_event(event: InputEvent, allow_ui_btns: bool) -> void:
	if not active:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		pet.sleep_after = false
		pet.tired_nap = false
		pet.follow = ""
		pet.go_free()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var pos_screen := mb.position + Vector2(area.position)
		if allow_ui_btns and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if DisplayServer.get_name() != "headless" and not pet.get_window().has_focus():
				pet.get_window().grab_focus()
			if exit_btn_rect.has_point(mb.position):
				pet.go_free()
				return
			if diff_btn_rect.has_point(mb.position):
				diff_idx = (diff_idx + 1) % DIFF_NAMES.size()
				_roll_ai_skill()
				_show_banner("MODE: %s" % DIFF_NAMES[diff_idx], Color(0.45, 0.95, 1.0), 1.0)
				return
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if is_pulling:
				is_pulling = false
				pull_power = 0.0
				pull_vel = Vector2.ZERO
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if turn == player_side and shot_phase == "aim":
					is_pulling = true
					pull_anchor = pos_screen
					_update_pull_aim(pos_screen)
			else:
				if is_pulling:
					_update_pull_aim(pos_screen)
					is_pulling = false
					if turn == player_side and shot_phase == "aim" and pull_power >= 0.05:
						_launch_ball(pull_vel, player_side)
					pull_power = 0.0
					pull_vel = Vector2.ZERO
	elif event is InputEventMouseMotion and is_pulling:
		var mm := event as InputEventMouseMotion
		_update_pull_aim(mm.position + Vector2(area.position))


func _score_basket(hoop_idx: int) -> void:
	if shot_phase != "flight":
		return
	shot_phase = "scored"
	phase_t = 0.0
	scored_hoop_idx = hoop_idx
	hoop_pop[hoop_idx] = 1.0
	hoop_wobble[hoop_idx] = 1.0
	_play_sfx(sfx_swish)

	var rim := _hoop_rim_center(hoop_idx)
	ball_pos.x = lerpf(ball_pos.x, rim.x, 0.45)
	ball_vel.x *= 0.30
	ball_vel.y = maxf(ball_vel.y * 0.65, 175.0 * ps)

	var scorer_side := player_side if hoop_idx == 0 else pet_side
	var swish := not touched_hw
	if scorer_side == player_side:
		score_player += 1
		hit_rings.append([rim, 0.0, 0.50, Color(0.35, 1.0, 0.72)])
		_show_banner("SWISH!" if swish else "BUCKET!", Color(0.35, 1.0, 0.72), 1.4)
		var lose_lines := ["whoa, swish!", "clean shot!", "nothing but net!"] if swish else ["nice bucket!", "good shot!", "whoa!"]
		_pet_say(lose_lines[randi() % lose_lines.size()], "surprised", 1.6)
	else:
		score_pet += 1
		hit_rings.append([rim, 0.0, 0.50, Color(1.0, 0.78, 0.22)])
		_show_banner("ELI SWISH!" if swish else "ELI SCORES!", Color(1.0, 0.72, 0.24), 1.4)
		pet.bump(0.0, 2.0, -0.04)
		var win_lines := ["nothing but net!", "swish!", "boom!"] if swish else ["yes! got it!", "hehe! bucket!", "in!"]
		_pet_say(win_lines[randi() % win_lines.size()], "star", 1.6)
		if pet_y_off >= -4.0 * ps:
			pet_vy = -sqrt(2.0 * GRAVITY * ps * 85.0 * ps)

	if maxi(score_player, score_pet) >= WIN_SCORE:
		shot_phase = "match_over"
		phase_t = 0.0
		_play_sfx(sfx_whistle)
		if score_player >= WIN_SCORE:
			wins_player += 1
			_show_banner("YOU WIN! (%d - %d)" % [score_player, score_pet], Color(0.35, 1.0, 0.72), 3.0)
			_pet_say("gg! rematch!", "happy", 3.0)
		else:
			wins_pet += 1
			_show_banner("ELI WINS! (%d - %d)" % [score_pet, score_player], Color(1.0, 0.84, 0.35), 3.0)
			_pet_say("i win! play again!", "star", 3.0)


func _collide_circle(c: Vector2, r: float, restitution: float, sfx: AudioStreamWAV, hoop_idx: int) -> bool:
	var d := ball_pos - c
	var dist := d.length()
	var min_d := ball_r_px + r
	if dist >= min_d or dist < 0.0001:
		return false
	var n := d / dist
	ball_pos = c + n * min_d
	var vn := ball_vel.dot(n)
	if vn < 0.0:
		ball_vel -= (1.0 + restitution) * vn * n
		ball_spin.y = signf(ball_vel.x) * 8.0
		touched_hw = true
		hoop_wobble[hoop_idx] = maxf(hoop_wobble[hoop_idx], 0.65)
		_play_sfx(sfx)
		return true
	return false


func _collide_backboard(hoop_idx: int) -> void:
	var unit_px := hoop_scale * ppm
	var mx := _hoop_mount_x(hoop_idx)
	var inw := _hoop_inward(hoop_idx)
	var x_front := mx + inw * 0.03 * unit_px
	var x_back := mx - inw * 0.12 * unit_px
	var ry := rim_y[hoop_idx]
	var rmin := Vector2(minf(x_front, x_back), ry - 1.05 * unit_px)
	var rmax := Vector2(maxf(x_front, x_back), ry + 0.25 * unit_px)

	var closest := Vector2(clampf(ball_pos.x, rmin.x, rmax.x), clampf(ball_pos.y, rmin.y, rmax.y))
	var d := ball_pos - closest
	var dist_sq := d.length_squared()
	if dist_sq >= ball_r_px * ball_r_px:
		return

	var n: Vector2
	var pen: float
	if dist_sq > 0.0001:
		var dist := sqrt(dist_sq)
		n = d / dist
		pen = ball_r_px - dist
	else:
		n = Vector2(inw, 0.0)
		pen = ball_r_px
	ball_pos += n * pen
	var vn := ball_vel.dot(n)
	if vn < 0.0:
		ball_vel -= (1.0 + 0.72) * vn * n
		ball_vel.y *= 0.94
		touched_hw = true
		hoop_wobble[hoop_idx] = maxf(hoop_wobble[hoop_idx], 0.55)
		_play_sfx(sfx_board)


func _step_ball_physics(delta: float) -> void:
	var sub_steps := 4
	var sub_dt := delta / float(sub_steps)
	var g := GRAVITY * ps
	var unit_px := hoop_scale * ppm
	var rim_cl_r := 0.34 * unit_px
	var rim_inner_r := 0.31 * unit_px
	var lip_r := maxf(0.032 * unit_px, 3.5)

	for _s in sub_steps:
		var prev_pos := ball_pos
		ball_vel.y += g * sub_dt
		ball_pos += ball_vel * sub_dt
		ball_rot += Vector3(ball_spin.x, ball_spin.y, -ball_vel.x / maxf(ball_r_px, 1.0)) * sub_dt

		var left_lim := float(area.position.x) + ball_r_px
		var right_lim := float(area.end.x) - ball_r_px
		if ball_pos.x < left_lim:
			ball_pos.x = left_lim
			ball_vel.x = absf(ball_vel.x) * 0.70
		elif ball_pos.x > right_lim:
			ball_pos.x = right_lim
			ball_vel.x = -absf(ball_vel.x) * 0.70

		var top_lim := float(area.position.y) + ball_r_px
		if ball_pos.y < top_lim:
			ball_pos.y = top_lim
			ball_vel.y = absf(ball_vel.y) * 0.48

		for hi in 2:
			_collide_backboard(hi)
			var rim := _hoop_rim_center(hi)
			var inw := _hoop_inward(hi)
			_collide_circle(rim + Vector2(inw * rim_cl_r, 0.0), lip_r, 0.58, sfx_rim, hi)
			_collide_circle(rim - Vector2(inw * rim_cl_r, 0.0), lip_r, 0.58, sfx_rim, hi)
			if shot_phase == "flight" and prev_pos.y <= rim.y and ball_pos.y > rim.y and ball_vel.y > 0.0:
				if absf(ball_pos.x - rim.x) <= (rim_inner_r - ball_r_px * 0.35):
					_score_basket(hi)

		var rest_y := floor_y - ball_r_px
		if ball_pos.y >= rest_y:
			ball_pos.y = rest_y
			if absf(ball_vel.y) > 120.0 * ps:
				_play_sfx(sfx_bounce)
			ball_vel.y *= -0.66
			ball_vel.x *= 0.84
			if absf(ball_vel.y) < 85.0 * ps:
				ball_vel.y = 0.0
			floor_bounces += 1


func tick(delta: float, low: Vector2, _high: Vector2) -> void:
	if not active:
		return
	pet.quiet = 0.0
	_sync_window()
	match_elapsed += delta
	phase_t += delta

	# Smooth hoop vertical movement each turn
	if hoop_move_t > 0.0:
		hoop_move_t = maxf(hoop_move_t - delta, 0.0)
		var k := 1.0 - hoop_move_t / 0.55
		var ease := 1.0 - pow(1.0 - k, 3.0)
		for hi in 2:
			rim_y[hi] = lerpf(rim_start_y[hi], rim_target_y[hi], ease)

	var unit_px := hoop_scale * ppm
	for hi in 2:
		hoop_wobble[hi] = maxf(hoop_wobble[hi] - delta * 2.6, 0.0)
		hoop_pop[hi] = maxf(hoop_pop[hi] - delta * 3.2, 0.0)
		var root := hoop_left_root if hi == 0 else hoop_right_root
		var mount_y: float = rim_y[hi] - 0.40 * unit_px
		root.position = _screen_to_world(Vector2(_hoop_mount_x(hi), mount_y), 0.0)
		var pop_s := 1.0 + sin(hoop_pop[hi] * PI) * 0.12
		root.scale = Vector3.ONE * (hoop_scale * pop_s)
		var wob: float = sin(match_elapsed * 42.0) * hoop_wobble[hi] * 0.06
		root.rotation = Vector3(wob, (PI * 0.5) if hi == 0 else (-PI * 0.5), 0.0)

	ball_pop = maxf(ball_pop - delta, 0.0)
	glove_hit_t = maxf(glove_hit_t - delta, 0.0)
	banner_t = maxf(banner_t - delta, 0.0)
	hint_t = maxf(hint_t - delta, 0.0)
	if say_t > 0.0:
		say_t = maxf(say_t - delta, 0.0)
		if say_t <= 0.0:
			pet.say("")
			if shot_phase in ["aim", "flight"]:
				pet.face.set_mood("happy" if turn == player_side else "thinking")

	var keep_rings: Array = []
	for r in hit_rings:
		r[1] = float(r[1]) + delta
		if float(r[1]) < float(r[2]):
			keep_rings.append(r)
	hit_rings = keep_rings

	# Player horizontal movement within right-side area (allowed while aiming!)
	var pl_min_x := center_x + 75.0 * ps
	var pl_max_x := court_right - 95.0 * ps
	var key_dir := 0.0
	if DisplayServer.get_name() != "headless":
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			key_dir -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			key_dir += 1.0
	var prev_pl_x := pl_x
	if key_dir != 0.0:
		pl_x = clampf(pl_x + key_dir * 520.0 * ps * delta, pl_min_x, pl_max_x)
	var raw_vx := (pl_x - prev_pl_x) / maxf(delta, 0.001)
	pl_vx = lerpf(pl_vx, raw_vx, 1.0 - exp(-18.0 * delta))

	# Safety check for live mouse pull release outside window
	if is_pulling and DisplayServer.get_name() != "headless":
		_update_pull_aim(Vector2(DisplayServer.mouse_get_position()))
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			is_pulling = false
			if turn == player_side and shot_phase == "aim" and pull_power >= 0.05:
				_launch_ball(pull_vel, player_side)
			pull_power = 0.0
			pull_vel = Vector2.ZERO

	# Eli positioning on left side
	var ppos: Vector2 = pet.pos
	var pet_cx := ppos.x + 200.0 * ps
	var pet_min_cx := court_left + 95.0 * ps
	var pet_max_cx := center_x - 75.0 * ps
	pet_target_cx = clampf(pet_target_cx, pet_min_cx, pet_max_cx)
	var dx_pet := pet_target_cx - pet_cx
	var des_vx := 0.0 if absf(dx_pet) < 4.0 * ps else clampf(dx_pet / maxf(delta, 0.016), -360.0 * ps, 360.0 * ps)
	pet_vx = move_toward(pet_vx, des_vx, 1500.0 * ps * delta)
	pet_cx = clampf(pet_cx + pet_vx * delta, pet_min_cx, pet_max_cx)
	move_phase = (move_phase + delta * 11.0) if absf(pet_vx) > 25.0 * ps else 0.0

	pet_vy += GRAVITY * ps * delta
	pet_y_off += pet_vy * delta
	if pet_y_off >= 0.0:
		pet_y_off = 0.0
		pet_vy = 0.0

	ppos.x = clampf(pet_cx - 200.0 * ps, low.x, float(area.end.x) - 400.0 * ps)
	ppos.y = (floor_y - 381.25 * ps) + pet_y_off
	pet.pos = ppos
	pet.get_window().position = Vector2i(ppos)

	# Player 3D avatar sync
	var pull_lean := pull_power * 0.22 if is_pulling else 0.0
	var target_tilt := pull_lean if is_pulling else clampf(-pl_vx / 1800.0, -0.14, 0.14)
	pl_tilt = lerpf(pl_tilt, target_tilt, 1.0 - exp(-14.0 * delta))
	player_root.position = _screen_to_world(Vector2(pl_x, floor_y), 0.0)
	player_root.rotation = Vector3(0.0, 0.0, pl_tilt)
	var punch := sin((glove_hit_t / 0.20) * PI) if glove_hit_t > 0.0 else 0.0
	glove_pivot.position = Vector3(-0.34 - punch * 0.30 + pull_power * 0.22, 0.86 + punch * 0.36 + sin(match_elapsed * 4.0) * 0.02, 0.18)
	glove_pivot.scale = Vector3.ONE * (1.20 if (glove_hit_t > 0.0 or is_pulling) else 1.0)

	var cuff_col := Color(1.0, 0.72, 0.15) if (is_pulling or glove_hit_t > 0.0) else Color(0.14, 0.62, 0.98)
	var cuff_emit := 1.7 if (is_pulling or glove_hit_t > 0.0) else 0.65
	for cm in glove_cuff_mats:
		var m := cm as StandardMaterial3D
		m.albedo_color = cuff_col
		m.emission = cuff_col
		m.emission_energy_multiplier = cuff_emit
	rod_core_mat.emission = cuff_col
	rod_core_mat.emission_energy_multiplier = 2.2 if is_pulling else 1.8

	# ---- Turn & shot state machine
	if shot_phase == "aim":
		if turn == player_side:
			ball_pos = _player_launch_pos()
			ball_rot.y += delta * 0.8
		else:
			ball_pos = _pet_launch_pos()
			ball_rot.y += delta * 0.8
			if hoop_move_t <= 0.0 and absf(dx_pet) < 18.0 * ps:
				if not ai_aim_started:
					ai_aim_started = true
					_plan_ai_shot()
					pet.play("basketball_aim")
				ai_aim_t += delta
				var k := clampf(ai_aim_t / ai_aim_dur, 0.0, 1.0)
				var ease := 1.0 - pow(1.0 - minf(k * 1.45, 1.0), 2.5)
				ai_preview_vel = ai_start_vel.lerp(ai_final_vel, ease)
				var max_spd := _max_launch_speed()
				ai_preview_power = clampf((ai_preview_vel.length() - max_spd * 0.24) / (max_spd * 0.76), 0.05, 1.0)
				if ai_aim_t >= ai_aim_dur:
					shot_phase = "pet_throw"
					phase_t = 0.0
					pet.play("basketball_shoot")
					pet.anim.queue(pet.clip("idle"))
					_pet_say("here goes!", "star", 0.9)
	elif shot_phase == "pet_throw":
		var throw_dur := 0.16
		ball_pos = _pet_hand_ball_pos()
		ball_rot.y += delta * 2.5
		if phase_t >= throw_dur:
			_launch_ball(ai_final_vel, pet_side)
	elif shot_phase == "flight":
		flight_t += delta
		_step_ball_physics(delta)
		if shot_phase == "flight":
			if floor_bounces >= 1:
				bounce_settle_t += delta
			if floor_bounces >= 2 or bounce_settle_t >= 0.60 or flight_t >= MAX_FLIGHT_T:
				shot_phase = "miss_pause"
				phase_t = 0.0
				_show_banner("MISS!", Color(0.82, 0.86, 0.94), 0.8)
				if turn == pet_side:
					var my_miss := ["aww, missed!", "so close!", "oops!"]
					_pet_say(my_miss[randi() % my_miss.size()], "sad", 1.1)
				else:
					var your_miss := ["off the rim!", "close one!"] if touched_hw else ["almost!", "nice try!", "next one!"]
					_pet_say(your_miss[randi() % your_miss.size()], "surprised", 1.1)
	elif shot_phase == "scored":
		_step_ball_physics(delta)
		if phase_t >= 1.15:
			_begin_turn(-turn)
	elif shot_phase == "miss_pause":
		_step_ball_physics(delta)
		if phase_t >= 0.65:
			_begin_turn(-turn)
	elif shot_phase == "match_over":
		_step_ball_physics(delta)
		if phase_t >= 3.2:
			score_player = 0
			score_pet = 0
			match_num += 1
			_roll_ai_skill()
			_begin_turn(player_side)

	# Sync 3D ball (no trail)
	ball_trail.clear()

	var squash := 1.0 + sin((ball_pop / 0.20) * PI) * 0.18 if ball_pop > 0.0 else 1.0
	ball_pivot.position = _screen_to_world(ball_pos, 0.0)
	ball_pivot.rotation = ball_rot
	ball_pivot.scale = Vector3(squash, 2.0 - squash, squash) * ball_scale
	hud.queue_redraw()


func face_look() -> Vector2:
	var ppos: Vector2 = pet.pos
	var eye_centre := Vector2(ppos.x + 200.0 * ps, ppos.y + 230.0 * ps)
	return ((ball_pos - eye_centre) / (150.0 * ps)).limit_length(1.0)


func body_fx_params() -> Array:
	var rot := clampf(-pet_vx / (900.0 * maxf(ps, 0.3)), -0.10, 0.10)
	var pitch := -0.06 if (turn == pet_side and shot_phase == "aim") else 0.0
	var yaw := -float(pet_side) * 0.35
	var lift := absf(sin(move_phase)) * 0.045 if move_phase > 0.0 else 0.0
	return [rot, pitch, yaw, lift]
