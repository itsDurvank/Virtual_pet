extends Node
# Full 2D+3D desktop volleyball with proportional scale and clean separated controls:
# - Eli (left, -1) vs Player 3D glowing avatar + hovering gloves (right, +1)
# - Proportional net (~1.55x player height) & natural ~100px jumps (no sky-launching)
# - Controls: A-D / Arrows = Run | Space / W / M-Click = Jump | Mouse = Aim Arrow | L-Click = Hard Hit/Spike | R-Click = Soft Set/Dive

const NET_SCENE := "res://assets/models/volleyball.blend"
const BALL_SCENE := "res://assets/models/ball.blend"
const BALL_RADIUS_M := 0.2142
const WIN_SCORE := 11
const DIFF_NAMES := ["AUTO", "LOW", "MID", "PRO"]
const SKILL_TAGS := ["L", "M", "P"]
const GRAVITY := 1280.0

var pet: Node3D
var win: Window
var cam: Camera3D
var net_root: Node3D
var net_holder: Node3D
var court_root: Node3D
var court_mat: StandardMaterial3D
var court_line_mat: StandardMaterial3D
var court_lines: Array = []
var ball_pivot: Node3D

# Player 3D avatar (glowing energy rod + base ring + hovering gloves)
var player_root: Node3D
var rod_core_mat: StandardMaterial3D
var rod_ring_mat: StandardMaterial3D
var glove_pivot: Node3D
var glove_cuff_mats: Array = []
var hud: Control

var sfx_player: AudioStreamPlayer
var sfx_bump: AudioStreamWAV
var sfx_spike: AudioStreamWAV
var sfx_net: AudioStreamWAV
var sfx_whistle: AudioStreamWAV

var active := false
var area := Rect2i(0, 0, 1280, 720)
var ps := 0.75
var ppm := 93.75
var cam_z := 24.0
var net_scale := 0.90
var ball_scale := 1.15

var floor_y := 700.0
var net_x := 640.0
var net_top_y := 500.0
var court_left := 100.0
var court_right := 1180.0
var court_half_w := 540.0
var court_half_z := 1.25

# Eli (always left: -1)
var pet_side := -1
var pet_vx := 0.0
var pet_y_off := 0.0
var pet_vy := 0.0
var move_phase := 0.0

# Player avatar (always right: +1)
var player_side := 1
var pl_x := 900.0
var pl_vx := 0.0
var pl_tilt := 0.0
var pl_y_off := 0.0
var pl_vy := 0.0
var pl_dive_t := 0.0
var pl_dive_recover := 0.0
var pl_dive_dir := 1.0
var glove_pos := Vector2.ZERO
var glove_hit_t := 0.0
var glove_swing_kind := "" # "", "hard", "soft", "bump", "perfect"
var pending_swing := ""    # "", "hard", "soft"
var swing_buf_t := 0.0
var swing_cd := 0.0

# AI difficulty, reaction, and dive state
var diff_idx := 0          # 0=AUTO (random LOW/MID/PRO), 1=LOW, 2=MID, 3=PRO
var ai_skill := 1          # active tier: 0=LOW, 1=MID, 2=PRO
var ai_react_t := 0.0
var ai_was_for_pet := false
var ai_target_x := 0.0
var aim_x := 0.0
var ball_land_x := 0.0
var dive_t := 0.0
var dive_recover_t := 0.0
var dive_dir := 1.0
var dust_puffs: Array = [] # [pos, age, max_age, dir]

var ball_pos := Vector2.ZERO
var ball_vel := Vector2.ZERO
var ball_rot := Vector3.ZERO
var ball_spin := Vector2.ZERO
var ball_r_px := 24.0
var ball_pop := 0.0
var is_spike := false
var is_perfect := false
var ball_trail: Array = [] # Array of [Vector2, Color]
var hit_rings: Array = []  # [pos, age, max_age, color]

# Rules, serve, rally & juice
var rally_phase := "serve" # "serve", "play", "point_pause", "match_over"
var phase_t := 0.0
var serve_tossed := false
var match_elapsed := 0.0
var score_player := 0
var score_pet := 0
var sets_player := 0
var sets_pet := 0
var set_num := 1
var server := -1           # pet_side or player_side
var rally_side := 0        # side currently using touches (1 or -1)
var rally_touches := 0     # 0..3
var rally_crosses := 0
var last_touch_side := 0
var banner_text := ""
var banner_col := Color(0.45, 0.95, 1.0)
var banner_t := 0.0
var hint_t := 10.0
var net_wobble := 0.0
var hit_stop_t := 0.0

var net_pop_t := 0.0
var player_hit_cd := 0.0
var pet_hit_cd := 0.0
var say_cd := 0.0
var exit_btn_rect := Rect2()
var diff_btn_rect := Rect2()


class VolleyHUD extends Control:
	var owner_vb: Node
	var _sb := StyleBoxFlat.new()

	const SEG_DIGITS := [
		[1, 1, 1, 1, 1, 1, 0], # 0
		[0, 1, 1, 0, 0, 0, 0], # 1
		[1, 1, 0, 1, 1, 0, 1], # 2
		[1, 1, 1, 1, 0, 0, 1], # 3
		[0, 1, 1, 0, 0, 1, 1], # 4
		[1, 0, 1, 1, 0, 1, 1], # 5
		[1, 0, 1, 1, 1, 1, 1], # 6
		[1, 1, 1, 0, 0, 0, 0], # 7
		[1, 1, 1, 1, 1, 1, 1], # 8
		[1, 1, 1, 1, 0, 1, 1], # 9
	]

	static func draw_seg_bar(c: CanvasItem, p0: Vector2, p1: Vector2, half_t: float, col: Color) -> void:
		var dir := (p1 - p0)
		var len_v := dir.length()
		if len_v < 1.0:
			return
		var u := dir / len_v
		var n := Vector2(-u.y, u.x)
		var tip := minf(half_t * 1.15, len_v * 0.22)
		var pts := PackedVector2Array([
			p0, p0 + u * tip + n * half_t, p1 - u * tip + n * half_t,
			p1, p1 - u * tip - n * half_t, p0 + u * tip - n * half_t,
		])
		c.draw_colored_polygon(pts, col)

	static func draw_7seg(c: CanvasItem, pos: Vector2, h: float, digit: int, lit: Color, dim: Color) -> void:
		var w := h * 0.54
		var sk := h * 0.05
		var gap := maxf(h * 0.055, 1.5)
		var ht := maxf(h * 0.072, 1.6)
		var tl := pos + Vector2(sk, 0.0)
		var tr := pos + Vector2(w + sk, 0.0)
		var ml := pos + Vector2(sk * 0.5, h * 0.5)
		var mr := pos + Vector2(w + sk * 0.5, h * 0.5)
		var bl := pos + Vector2(0.0, h)
		var br := pos + Vector2(w, h)
		var bars := [
			[tl + Vector2(gap, 0), tr - Vector2(gap, 0)],
			[tr + Vector2(0, gap), mr - Vector2(0, gap)],
			[mr + Vector2(0, gap), br - Vector2(0, gap)],
			[bl + Vector2(gap, 0), br - Vector2(gap, 0)],
			[ml + Vector2(0, gap), bl - Vector2(0, gap)],
			[tl + Vector2(0, gap), ml - Vector2(0, gap)],
			[ml + Vector2(gap, 0), mr - Vector2(gap, 0)],
		]
		var mask: Array = SEG_DIGITS[clampi(digit, 0, 9)] if digit >= 0 else [0, 0, 0, 0, 0, 0, 0]
		for si in 7:
			var a: Vector2 = bars[si][0]
			var b: Vector2 = bars[si][1]
			if mask[si] == 1:
				var glow := lit
				glow.a = 0.22
				draw_seg_bar(c, a, b, ht * 1.65, glow)
				draw_seg_bar(c, a, b, ht, lit)
			else:
				draw_seg_bar(c, a, b, ht, dim)

	static func draw_2digit(c: CanvasItem, pos: Vector2, h: float, val: int, lit: Color, dim: Color, zero_pad := false) -> void:
		var tens := (val / 10) % 10
		var ones := val % 10
		var step := h * 0.70
		draw_7seg(c, pos, h, tens if (zero_pad or tens > 0) else -1, lit, dim)
		draw_7seg(c, pos + Vector2(step, 0.0), h, ones, lit, dim)

	static func draw_rounded_box(c: CanvasItem, sb: StyleBoxFlat, r: Rect2, rad: float, fill: Color, border := Color.TRANSPARENT, bw := 0.0) -> void:
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			return
		sb.bg_color = fill
		sb.set_corner_radius_all(int(rad))
		sb.border_color = border
		sb.set_border_width_all(int(bw))
		c.draw_style_box(sb, r)

	func _draw_7seg(pos: Vector2, h: float, digit: int, lit: Color, dim: Color) -> void:
		draw_7seg(self, pos, h, digit, lit, dim)

	func _draw_2digit(pos: Vector2, h: float, val: int, lit: Color, dim: Color, zero_pad := false) -> void:
		draw_2digit(self, pos, h, val, lit, dim, zero_pad)

	func _draw_rounded_box(r: Rect2, rad: float, fill: Color, border := Color.TRANSPARENT, bw := 0.0) -> void:
		draw_rounded_box(self, _sb, r, rad, fill, border, bw)

	func _draw() -> void:
		if owner_vb == null or not owner_vb.active:
			return
		var vb := owner_vb
		var a: Rect2i = vb.area
		var local_floor: float = vb.floor_y - float(a.position.y)

		# Ball ground shadow + projected landing ring
		var bx: float = vb.ball_pos.x - float(a.position.x)
		var height_frac: float = clampf((local_floor - (vb.ball_pos.y - float(a.position.y))) / maxf(float(a.size.y) * 0.45, 100.0), 0.0, 1.0)
		var sh_r: float = vb.ball_r_px * lerpf(1.08, 0.42, height_frac)
		draw_set_transform(Vector2(bx, local_floor), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, sh_r, Color(0.0, 0.0, 0.0, lerpf(0.45, 0.14, height_frac)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		if vb.rally_phase == "play" and vb.ball_pos.y < vb.floor_y - vb.ball_r_px * 1.4:
			var lx: float = vb.ball_land_x - float(a.position.x)
			var lcol := Color(1.0, 0.68, 0.22, 0.68) if vb.is_spike else Color(0.38, 0.92, 1.0, 0.56)
			var pulse_r: float = vb.ball_r_px * (0.72 + 0.12 * sin(vb.match_elapsed * 12.0))
			draw_set_transform(Vector2(lx, local_floor), 0.0, Vector2(1.0, 0.30))
			draw_arc(Vector2.ZERO, pulse_r, 0.0, TAU, 24, lcol, 2.2, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Downward landing aim arrow on Eli's court (follows cursor X)
		if vb.rally_phase in ["serve", "play"]:
			var ax: float = vb.aim_x - float(a.position.x)
			var bob := sin(vb.match_elapsed * 6.5) * 4.0
			var tip_y := local_floor - 7.0 + bob * 0.45
			var head_h := 15.0
			var head_w := 10.5
			var shaft_top := tip_y - head_h - 17.0
			var arrow_col := Color(1.0, 0.86, 0.24, 0.94)
			var arrow_glow := Color(1.0, 0.72, 0.12, 0.28)
			draw_set_transform(Vector2(ax, local_floor), 0.0, Vector2(1.0, 0.28))
			draw_arc(Vector2.ZERO, 9.5, 0.0, TAU, 16, Color(1.0, 0.86, 0.24, 0.45), 1.8, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_line(Vector2(ax, shaft_top), Vector2(ax, tip_y - head_h + 2.0), arrow_glow, 7.0, true)
			draw_line(Vector2(ax, shaft_top), Vector2(ax, tip_y - head_h + 2.0), arrow_col, 3.2, true)
			draw_colored_polygon(PackedVector2Array([
				Vector2(ax, tip_y + 2.0),
				Vector2(ax - head_w - 2.5, tip_y - head_h - 1.5),
				Vector2(ax + head_w + 2.5, tip_y - head_h - 1.5),
			]), arrow_glow)
			draw_colored_polygon(PackedVector2Array([
				Vector2(ax, tip_y),
				Vector2(ax - head_w, tip_y - head_h),
				Vector2(ax + head_w, tip_y - head_h),
			]), arrow_col)

		# Player avatar ground shadow
		var px: float = vb.pl_x - float(a.position.x)
		var p_h_frac: float = clampf(-vb.pl_y_off / 140.0, 0.0, 1.0)
		draw_set_transform(Vector2(px, local_floor), 0.0, Vector2(1.0, 0.26))
		draw_circle(Vector2.ZERO, 28.0 * lerpf(1.0, 0.55, p_h_frac), Color(0.10, 0.72, 1.0, lerpf(0.32, 0.12, p_h_frac)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Sweet-spot spike ring
		if vb.is_sweet_spot():
			var bp: Vector2 = vb.ball_pos - Vector2(a.position)
			var pulse := 1.0 + sin(vb.match_elapsed * 20.0) * 0.08
			draw_arc(bp, vb.ball_r_px * 1.48 * pulse, 0.0, TAU, 32, Color(1.0, 0.86, 0.20, 0.92), 3.0, true)

		# Dive dust puffs
		for d in vb.dust_puffs:
			var dp: Vector2 = d[0] - Vector2(a.position)
			var k: float = float(d[1]) / float(d[2])
			var ddir: float = float(d[3])
			for pi in 3:
				var off := Vector2(-ddir * (10.0 + float(pi) * 14.0) * k, -10.0 * sin(k * PI) - float(pi) * 4.0)
				draw_circle(dp + off, lerpf(10.0, 3.0, k), Color(0.92, 0.96, 1.0, (1.0 - k) * 0.55))

		# Ball trail
		for i in vb.ball_trail.size():
			var item: Array = vb.ball_trail[i]
			var tp: Vector2 = item[0] - Vector2(a.position)
			var tcol: Color = item[1]
			var k := float(i + 1) / float(vb.ball_trail.size() + 1)
			tcol.a = k * 0.30
			draw_circle(tp, vb.ball_r_px * k * 0.76, tcol)

		# Hit impact rings
		for r in vb.hit_rings:
			var p: Vector2 = r[0] - Vector2(a.position)
			var k: float = float(r[1]) / float(r[2])
			var col: Color = r[3]
			col.a = (1.0 - k) * 0.92
			draw_arc(p, lerpf(vb.ball_r_px * 0.75, vb.ball_r_px * 2.7, k), 0.0, TAU, 28, col, 3.4 * (1.0 - k) + 1.0, true)

		# ---- Retro LED Scoreboard
		var font := ThemeDB.fallback_font
		var sb_w := 404.0
		var sb_h := 148.0
		var sb_x := (float(a.size.x) - sb_w) * 0.5
		var sb_y := 10.0
		_draw_rounded_box(Rect2(sb_x, sb_y, sb_w, sb_h), 10.0, Color(0.05, 0.06, 0.08, 0.93), Color(0.24, 0.27, 0.33, 0.95), 2.0)

		var df_r := Rect2(sb_x + 8.0, sb_y + 4.0, 54.0, 16.0)
		vb.diff_btn_rect = df_r
		var df_cols: Array[Color] = [Color(0.18, 0.56, 0.36), Color(0.14, 0.42, 0.74), Color(0.72, 0.20, 0.24)]
		var df_col: Color = df_cols[clampi(vb.ai_skill, 0, 2)]
		var df_label: String = ("AUTO·%s" % SKILL_TAGS[clampi(vb.ai_skill, 0, 2)]) if vb.diff_idx == 0 else DIFF_NAMES[vb.diff_idx]
		_draw_rounded_box(df_r, 4.0, df_col, Color(0.6, 0.85, 1.0, 0.45), 1.0)
		draw_string(font, Vector2(df_r.position.x, df_r.position.y + 12.0), df_label, HORIZONTAL_ALIGNMENT_CENTER, df_r.size.x, 9, Color.WHITE)

		draw_string(font, Vector2(sb_x, sb_y + 15.0), "V O L L E Y B A L L", HORIZONTAL_ALIGNMENT_CENTER, sb_w, 10, Color(0.86, 0.90, 0.96, 0.9))
		var ex_r := Rect2(sb_x + sb_w - 28.0, sb_y + 4.0, 22.0, 16.0)
		vb.exit_btn_rect = ex_r
		_draw_rounded_box(ex_r, 4.0, Color(0.22, 0.10, 0.12, 0.9), Color(0.75, 0.24, 0.24, 0.7), 1.0)
		draw_string(font, Vector2(ex_r.position.x, ex_r.position.y + 13.0), "×", HORIZONTAL_ALIGNMENT_CENTER, ex_r.size.x, 12, Color(1.0, 0.75, 0.75))

		var pill_l := Rect2(sb_x + 18.0, sb_y + 22.0, 110.0, 24.0)
		var pill_r := Rect2(sb_x + sb_w - 128.0, sb_y + 22.0, 110.0, 24.0)
		_draw_rounded_box(pill_l, 4.0, Color(0.75, 0.16, 0.14))
		_draw_rounded_box(pill_r, 4.0, Color(0.11, 0.33, 0.78))
		draw_string(font, Vector2(pill_l.position.x, pill_l.position.y + 18.0), "ELI", HORIZONTAL_ALIGNMENT_CENTER, pill_l.size.x, 14, Color.WHITE)
		draw_string(font, Vector2(pill_r.position.x, pill_r.position.y + 18.0), "YOU", HORIZONTAL_ALIGNMENT_CENTER, pill_r.size.x, 14, Color.WHITE)

		var total_s := int(vb.match_elapsed)
		var mins := mini(total_s / 60, 99)
		var secs := total_s % 60
		var red_lit := Color(1.0, 0.22, 0.18)
		var red_dim := Color(0.18, 0.05, 0.05)
		var clk_y := sb_y + 22.0
		var clk_x := sb_x + sb_w * 0.5 - 40.0
		_draw_2digit(Vector2(clk_x, clk_y), 24.0, mins, red_lit, red_dim, false)
		var colon_on := fmod(vb.match_elapsed, 1.0) < 0.65
		draw_circle(Vector2(clk_x + 39.0, clk_y + 8.0), 2.0, red_lit if colon_on else red_dim)
		draw_circle(Vector2(clk_x + 39.0, clk_y + 16.5), 2.0, red_lit if colon_on else red_dim)
		_draw_2digit(Vector2(clk_x + 45.0, clk_y), 24.0, secs, red_lit, red_dim, true)

		var amb_lit := Color(1.0, 0.72, 0.12)
		var amb_dim := Color(0.17, 0.12, 0.05)
		var sc_y := sb_y + 54.0
		_draw_2digit(Vector2(sb_x + 38.0, sc_y), 46.0, vb.score_pet, amb_lit, amb_dim, false)
		_draw_2digit(Vector2(sb_x + sb_w - 104.0, sc_y), 46.0, vb.score_player, amb_lit, amb_dim, false)

		var eli_serving: bool = (int(vb.server) == -1)
		if eli_serving:
			draw_string(font, Vector2(sb_x + 18.0, sc_y + 58.0), "SERVE", HORIZONTAL_ALIGNMENT_CENTER, 110.0, 10, Color(1.0, 0.30, 0.22))
		else:
			draw_string(font, Vector2(sb_x + sb_w - 128.0, sc_y + 58.0), "SERVE", HORIZONTAL_ALIGNMENT_CENTER, 110.0, 10, Color(1.0, 0.30, 0.22))

		var cx := sb_x + sb_w * 0.5
		draw_string(font, Vector2(cx - 32.0, sc_y + 8.0), "SET", HORIZONTAL_ALIGNMENT_CENTER, 64.0, 9, Color(0.75, 0.80, 0.86))
		_draw_7seg(Vector2(cx - 7.5, sc_y + 14.0), 26.0, vb.set_num % 10, Color(0.14, 0.94, 0.55), Color(0.05, 0.16, 0.10))
		var arrow_y := sc_y + 51.0
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 22.0, arrow_y), Vector2(cx - 10.0, arrow_y - 5.5), Vector2(cx - 10.0, arrow_y + 5.5)]), red_lit if eli_serving else red_dim)
		draw_colored_polygon(PackedVector2Array([Vector2(cx + 22.0, arrow_y), Vector2(cx + 10.0, arrow_y - 5.5), Vector2(cx + 10.0, arrow_y + 5.5)]), red_lit if not eli_serving else red_dim)

		var div_y := sb_y + 116.0
		draw_line(Vector2(sb_x + 14.0, div_y), Vector2(sb_x + sb_w - 14.0, div_y), Color(0.18, 0.21, 0.27), 1.0)
		var bot_y := div_y + 7.0
		draw_string(font, Vector2(sb_x + 18.0, bot_y + 14.0), "SETS", HORIZONTAL_ALIGNMENT_LEFT, 42.0, 10, Color(0.68, 0.74, 0.82))
		_draw_7seg(Vector2(sb_x + 56.0, bot_y + 1.0), 17.0, vb.sets_pet % 10, amb_lit, amb_dim)
		draw_string(font, Vector2(sb_x + sb_w - 80.0, bot_y + 14.0), "SETS", HORIZONTAL_ALIGNMENT_RIGHT, 42.0, 10, Color(0.68, 0.74, 0.82))
		_draw_7seg(Vector2(sb_x + sb_w - 30.0, bot_y + 1.0), 17.0, vb.sets_player % 10, amb_lit, amb_dim)

		var touch_str := "READY"
		if vb.rally_phase == "serve" and vb.server == vb.player_side:
			touch_str = "R-TOSS  •  L-SERVE" if not vb.serve_tossed else "L-CLICK TO SMASH!"
		elif vb.rally_touches > 0:
			var who := "YOU" if vb.rally_side == vb.player_side else "ELI"
			var streak := (" • %dx" % vb.rally_crosses) if vb.rally_crosses >= 3 else ""
			var tip := ""
			if vb.rally_side == vb.player_side:
				tip = " (SET/HIT)" if vb.rally_touches == 1 else " (SPIKE!)"
			touch_str = "%s %d/3%s%s" % [who, vb.rally_touches, tip, streak]
		draw_string(font, Vector2(cx - 88.0, bot_y + 14.0), touch_str, HORIZONTAL_ALIGNMENT_CENTER, 176.0, 10, Color(0.50, 0.92, 1.0) if vb.rally_touches < 3 else Color(1.0, 0.82, 0.22))

		if vb.hint_t > 0.0:
			var ha := clampf(vb.hint_t / 1.5, 0.0, 1.0)
			draw_string(font, Vector2(0.0, sb_y + sb_h + 18.0), "A / D: Move   •   Space / W: Jump   •   Mouse: Aim Arrow   •   L-Click: Spike/Drive   •   R-Click: Set/Drop   •   Shift: Dive", HORIZONTAL_ALIGNMENT_CENTER, float(a.size.x), 12, Color(0.85, 0.95, 1.0, ha * 0.90))

		if vb.banner_t > 0.0 and vb.banner_text != "":
			var ba := clampf(vb.banner_t / 0.35, 0.0, 1.0)
			var bc: Color = vb.banner_col
			bc.a = ba
			draw_string(font, Vector2(0.0, sb_y + sb_h + 44.0), vb.banner_text, HORIZONTAL_ALIGNMENT_CENTER, float(a.size.x), 26, bc)


func setup(owner_pet: Node3D) -> void:
	pet = owner_pet
	_setup_overlay()
	_setup_sfx()
	_build_court()
	_build_net()
	_build_ball()
	_build_player_avatar()


static func make_wav(duration: float, sample_fn: Callable) -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * float(rate))
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t_s := float(i) / float(rate)
		var v := clampf(float(sample_fn.call(t_s, duration)), -1.0, 1.0)
		var s := int(roundf(v * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _make_wav(duration: float, sample_fn: Callable) -> AudioStreamWAV:
	return make_wav(duration, sample_fn)


func _setup_sfx() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -7.0
	add_child(sfx_player)
	sfx_bump = _make_wav(0.11, func(t_s: float, dur: float) -> float:
		var env := exp(-t_s * 28.0) * (1.0 - t_s / dur)
		return sin(TAU * lerpf(165.0, 72.0, t_s / dur) * t_s) * env * 0.75
	)
	sfx_spike = _make_wav(0.16, func(t_s: float, dur: float) -> float:
		var env := exp(-t_s * 20.0)
		var thump := sin(TAU * lerpf(240.0, 48.0, minf(t_s / 0.08, 1.0)) * t_s)
		var snap := (sin(t_s * 1850.0) + sin(t_s * 2970.0)) * 0.25 * exp(-t_s * 75.0)
		return (thump * 0.7 + snap) * env * (1.0 - t_s / dur)
	)
	sfx_net = _make_wav(0.14, func(t_s: float, _dur: float) -> float:
		return (sin(TAU * 115.0 * t_s) * 0.5 + sin(TAU * 310.0 * t_s) * 0.25) * exp(-t_s * 24.0)
	)
	sfx_whistle = _make_wav(0.24, func(t_s: float, dur: float) -> float:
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
	win.name = "VolleyballOverlayWin"
	win.visible = false
	win.own_world_3d = true
	win.borderless = true
	win.transparent = true
	win.transparent_bg = true
	win.always_on_top = true
	win.unfocusable = false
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
	lt.rotation_degrees = Vector3(-35.0, -28.0, 0.0)
	lt.light_energy = 1.15
	win.add_child(lt)

	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.84, 0.88, 0.95)
	env.environment.ambient_light_energy = 0.62
	win.add_child(env)

	hud = VolleyHUD.new()
	hud.owner_vb = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(hud)


func _jump_vel() -> float:
	# Athletic jump peaking ~30-45px above net_top_y so both sides can jump-spike and block
	var g := GRAVITY * ps
	var jump_h_px := clampf((floor_y - net_top_y) * 0.74, 145.0 * ps, 225.0)
	return -sqrt(2.0 * g * jump_h_px)


func _on_win_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			pet.go_free()
			return
		if event.keycode in [KEY_SPACE, KEY_W, KEY_UP]:
			_trigger_player_jump()
			return
		if event.keycode == KEY_SHIFT:
			_trigger_player_dive()
			return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and exit_btn_rect.has_point(mb.position):
			pet.go_free()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and diff_btn_rect.has_point(mb.position):
			diff_idx = (diff_idx + 1) % DIFF_NAMES.size()
			_roll_ai_skill()
			_show_banner("MODE: %s" % DIFF_NAMES[diff_idx], Color(0.45, 0.95, 1.0), 1.0)
			return
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			_trigger_player_jump()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_trigger_hit("hard")
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_handle_right_action()


func _trigger_player_jump() -> void:
	if pl_y_off >= -4.0 * ps and pl_dive_t <= 0.0 and pl_dive_recover <= 0.0:
		pl_vy = _jump_vel()
		dust_puffs.append([Vector2(pl_x, floor_y), 0.0, 0.30, 0.0])


func _trigger_player_dive() -> void:
	if pl_y_off >= -6.0 * ps and pl_dive_t <= 0.0 and pl_dive_recover <= 0.0:
		var m_x := float(DisplayServer.mouse_get_position().x)
		pl_dive_dir = signf(m_x - pl_x) if absf(m_x - pl_x) > 12.0 else signf(ball_pos.x - pl_x)
		if pl_dive_dir == 0.0:
			pl_dive_dir = -1.0
		pl_dive_t = 0.26
		pl_dive_recover = 0.28
		dust_puffs.append([Vector2(pl_x, floor_y), 0.0, 0.34, pl_dive_dir])


func _trigger_hit(kind: String) -> void:
	# Pure swing/hit with forgiving buffer; rally_touches + hit_cd prevent spam
	if swing_cd > 0.0:
		return
	swing_cd = 0.14
	pending_swing = kind
	swing_buf_t = 0.28
	glove_hit_t = 0.16
	glove_swing_kind = kind


func _handle_right_action() -> void:
	if rally_phase == "serve" and server == player_side:
		_trigger_hit("soft")
		return
	var pl_center := Vector2(pl_x, floor_y - 68.0 * ps + pl_y_off)
	if pl_center.distance_to(ball_pos) <= ball_r_px + 185.0 * ps or rally_side == player_side or pl_y_off < -10.0 * ps:
		_trigger_hit("soft")
	else:
		_trigger_player_dive()


func _build_court() -> void:
	court_root = Node3D.new()
	court_root.name = "VolleyballCourtRoot"
	court_root.visible = false
	win.add_child(court_root)

	court_mat = StandardMaterial3D.new()
	court_mat.albedo_color = Color(0.05, 0.14, 0.28, 0.18)
	court_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	court_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	court_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	court_line_mat = StandardMaterial3D.new()
	court_line_mat.albedo_color = Color(0.92, 0.97, 1.0, 0.55)
	court_line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	court_line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	court_line_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	for i in 8:
		var mi := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(1.0, 1.0)
		mi.mesh = plane
		mi.material_override = court_mat if i == 0 else court_line_mat
		court_root.add_child(mi)
		court_lines.append(mi)


func _update_court_geometry() -> void:
	if court_lines.size() < 8:
		return
	var cw := (court_right - court_left) * 0.94 / ppm
	var cd := court_half_z * 2.0
	var lw := 0.065
	var y_floor := _screen_to_world(Vector2(net_x, floor_y), 0.0).y
	court_root.position = Vector3(0.0, y_floor, 0.0)

	var specs := [
		[Vector3(0.0, -0.004, 0.0), Vector2(cw, cd)],
		[Vector3(0.0, 0.002, court_half_z), Vector2(cw, lw)],
		[Vector3(0.0, 0.002, -court_half_z), Vector2(cw, lw)],
		[Vector3(-cw * 0.5, 0.002, 0.0), Vector2(lw, cd)],
		[Vector3(cw * 0.5, 0.002, 0.0), Vector2(lw, cd)],
		[Vector3(0.0, 0.003, 0.0), Vector2(lw * 1.1, cd)],
		[Vector3(-cw * 0.165, 0.002, 0.0), Vector2(lw * 0.75, cd)],
		[Vector3(cw * 0.165, 0.002, 0.0), Vector2(lw * 0.75, cd)],
	]
	for i in 8:
		var mi: MeshInstance3D = court_lines[i]
		mi.position = specs[i][0]
		(mi.mesh as PlaneMesh).size = specs[i][1]


func _build_net() -> void:
	net_root = Node3D.new()
	net_root.name = "VolleyballNetRoot"
	net_root.visible = false
	net_root.rotation = Vector3(0.0, 1.47, 0.0)
	win.add_child(net_root)

	net_holder = Node3D.new()
	net_root.add_child(net_holder)

	if ResourceLoader.exists(NET_SCENE):
		var scene := (load(NET_SCENE) as PackedScene).instantiate()
		for drop_name in ["Environment", "Camera", "Line_E", "Line_N", "Line_S", "Line_W"]:
			var n := scene.find_child(drop_name, true, false)
			if n:
				n.get_parent().remove_child(n)
				n.queue_free()
		for post_name in ["Post_Shaft", "Post_Shaft_001"]:
			var p := scene.find_child(post_name, true, false) as Node3D
			if p:
				p.position.y = 1.38
				p.scale = Vector3(1.5, 0.90, 1.0)
		net_holder.add_child(scene)
	else:
		var fallback := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(8.0, 1.0, 0.05)
		fallback.mesh = box
		fallback.position = Vector3(0.0, 1.9, 0.0)
		net_holder.add_child(fallback)


func _build_ball() -> void:
	ball_pivot = Node3D.new()
	ball_pivot.name = "VolleyballPivot"
	ball_pivot.visible = false
	win.add_child(ball_pivot)

	if ResourceLoader.exists(BALL_SCENE):
		var scene := (load(BALL_SCENE) as PackedScene).instantiate()
		for drop_name in ["Camera", "Light"]:
			var n := scene.find_child(drop_name, true, false)
			if n:
				n.get_parent().remove_child(n)
				n.queue_free()
		var mesh := scene.find_child("Ball", true, false) as Node3D
		if mesh:
			mesh.position = Vector3.ZERO
		ball_pivot.add_child(scene)
	else:
		var fallback := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = BALL_RADIUS_M
		fallback.mesh = sph
		ball_pivot.add_child(fallback)


static func build_player_avatar_nodes() -> Dictionary:
	var root := Node3D.new()
	root.name = "PlayerAvatar"
	root.visible = false

	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.28, 0.92, 1.0)
	core_mat.emission_enabled = true
	core_mat.emission = Color(0.18, 0.85, 1.0)
	core_mat.emission_energy_multiplier = 1.8
	core_mat.roughness = 0.2

	var core := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.14
	cm.height = 1.12
	core.mesh = cm
	core.position = Vector3(0.0, 0.72, 0.0)
	core.material_override = core_mat
	root.add_child(core)

	var shell_mat := StandardMaterial3D.new()
	shell_mat.albedo_color = Color(0.45, 0.95, 1.0, 0.28)
	shell_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shell_mat.emission_enabled = true
	shell_mat.emission = Color(0.25, 0.85, 1.0)
	shell_mat.emission_energy_multiplier = 0.7
	shell_mat.roughness = 0.15

	var shell := MeshInstance3D.new()
	var sm := CapsuleMesh.new()
	sm.radius = 0.21
	sm.height = 1.24
	shell.mesh = sm
	shell.position = Vector3(0.0, 0.72, 0.0)
	shell.material_override = shell_mat
	root.add_child(shell)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.35, 0.95, 1.0, 0.85)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.20, 0.88, 1.0)
	ring_mat.emission_energy_multiplier = 1.4

	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.22
	rm.outer_radius = 0.30
	ring.mesh = rm
	ring.position = Vector3(0.0, 0.08, 0.0)
	ring.material_override = ring_mat
	root.add_child(ring)

	var gloves := Node3D.new()
	gloves.name = "PlayerGloves"
	gloves.position = Vector3(-0.34, 0.86, 0.18)
	root.add_child(gloves)

	var glove_white := StandardMaterial3D.new()
	glove_white.albedo_color = Color(0.96, 0.98, 1.0)
	glove_white.roughness = 0.35

	var pad_dark := StandardMaterial3D.new()
	pad_dark.albedo_color = Color(0.16, 0.24, 0.36)
	pad_dark.roughness = 0.45

	var cuffs: Array = []
	for side_sgn in [-1.0, 1.0]:
		var hand := Node3D.new()
		hand.position = Vector3(0.0, side_sgn * 0.03, side_sgn * 0.19)
		hand.rotation = Vector3(-0.25, -0.45, 0.25)
		gloves.add_child(hand)

		var palm := MeshInstance3D.new()
		var palm_m := SphereMesh.new()
		palm_m.radius = 0.13
		palm_m.height = 0.22
		palm.mesh = palm_m
		palm.scale = Vector3(1.0, 1.15, 0.65)
		palm.material_override = glove_white
		hand.add_child(palm)

		var grip := MeshInstance3D.new()
		var grip_m := SphereMesh.new()
		grip_m.radius = 0.10
		grip_m.height = 0.16
		grip.mesh = grip_m
		grip.position = Vector3(0.0, 0.02, 0.04)
		grip.scale = Vector3(0.95, 1.05, 0.45)
		grip.material_override = pad_dark
		hand.add_child(grip)

		for fi in 4:
			var f := MeshInstance3D.new()
			var fm := CapsuleMesh.new()
			fm.radius = 0.030
			fm.height = 0.14
			f.mesh = fm
			f.position = Vector3((-0.07 + float(fi) * 0.046), 0.13 + (0.015 if fi in [1, 2] else 0.0), 0.02)
			f.rotation.x = 0.38
			f.material_override = glove_white
			hand.add_child(f)

		var thumb := MeshInstance3D.new()
		var tm := CapsuleMesh.new()
		tm.radius = 0.032
		tm.height = 0.13
		thumb.mesh = tm
		thumb.position = Vector3(-side_sgn * 0.11, 0.03, 0.04)
		thumb.rotation = Vector3(0.25, 0.0, side_sgn * 0.55)
		thumb.material_override = glove_white
		hand.add_child(thumb)

		var cuff_mat := StandardMaterial3D.new()
		cuff_mat.albedo_color = Color(0.14, 0.62, 0.98)
		cuff_mat.emission_enabled = true
		cuff_mat.emission = Color(0.10, 0.55, 0.95)
		cuff_mat.emission_energy_multiplier = 0.65
		cuff_mat.roughness = 0.3
		cuffs.append(cuff_mat)

		var cuff := MeshInstance3D.new()
		var cm2 := CylinderMesh.new()
		cm2.top_radius = 0.095
		cm2.bottom_radius = 0.105
		cm2.height = 0.07
		cuff.mesh = cm2
		cuff.position = Vector3(0.0, -0.13, 0.0)
		cuff.material_override = cuff_mat
		hand.add_child(cuff)

	return {"root": root, "core_mat": core_mat, "ring_mat": ring_mat, "glove_pivot": gloves, "cuff_mats": cuffs}


func _build_player_avatar() -> void:
	var av := build_player_avatar_nodes()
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
	var rest_fl := Vector3(0.32, 0.14, 0.08)
	var rest_fr := Vector3(-0.32, 0.14, 0.08)

	var hit: Animation = base_idle.duplicate(true)
	hit.loop_mode = Animation.LOOP_NONE
	hit.length = 0.36
	pet._set_bone_keys(hit, "root", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3.ZERO], [0.08, Vector3(0.0, -0.05, 0.0)], [0.18, Vector3(0.0, 0.09, 0.0)], [0.36, Vector3.ZERO],
	])
	pet._set_bone_keys(hit, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, pet._lean(0.0)], [0.08, pet._lean(0.18)], [0.18, pet._lean(-0.20)], [0.36, pet._lean(0.0)],
	])
	pet._set_bone_keys(hit, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hl], [0.08, Vector3(0.42, 0.38, 0.52)], [0.18, Vector3(0.34, 1.08, 0.66)], [0.36, rest_hl],
	])
	pet._set_bone_keys(hit, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hr], [0.08, Vector3(-0.42, 0.38, 0.52)], [0.18, Vector3(-0.34, 1.08, 0.66)], [0.36, rest_hr],
	])
	pet._set_bone_keys(hit, "foot_L", Animation.TYPE_POSITION_3D, [
		[0.0, rest_fl], [0.18, Vector3(0.34, 0.12, 0.16)], [0.36, rest_fl],
	])
	pet._set_bone_keys(hit, "foot_R", Animation.TYPE_POSITION_3D, [
		[0.0, rest_fr], [0.18, Vector3(-0.34, 0.12, -0.10)], [0.36, rest_fr],
	])
	for i in hit.get_track_count():
		hit.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
	lib.add_animation("volleyball_hit", hit)

	var spike: Animation = base_idle.duplicate(true)
	spike.loop_mode = Animation.LOOP_NONE
	spike.length = 0.42
	pet._set_bone_keys(spike, "root", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3.ZERO], [0.12, Vector3(0.0, 0.12, 0.0)], [0.24, Vector3(0.0, 0.02, 0.0)], [0.42, Vector3.ZERO],
	])
	pet._set_bone_keys(spike, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, pet._lean(0.0)], [0.12, pet._lean(-0.24)], [0.24, pet._lean(0.34)], [0.42, pet._lean(0.0)],
	])
	pet._set_bone_keys(spike, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hr], [0.12, Vector3(-0.45, 1.24, -0.15)], [0.24, Vector3(-0.38, 0.55, 0.85)], [0.42, rest_hr],
	])
	pet._set_bone_keys(spike, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hl], [0.12, Vector3(0.75, 0.72, 0.20)], [0.24, Vector3(0.85, 0.35, -0.25)], [0.42, rest_hl],
	])
	for i in spike.get_track_count():
		spike.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
	lib.add_animation("volleyball_spike", spike)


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
	net_x = float(area.position.x) + float(area.size.x) * 0.5
	court_left = float(area.position.x) + float(area.size.x) * 0.025
	court_right = float(area.end.x) - float(area.size.x) * 0.025
	court_half_w = (court_right - court_left) * 0.5

	# Big, bold 2D+3D arena net & ball scale
	var desired_net_px := clampf(float(area.size.y) * 0.28, 225.0, 295.0)
	net_scale = desired_net_px / (2.43 * ppm)
	if net_holder:
		var net_x_scale := (court_half_z * 0.96) / 4.1
		net_holder.scale = Vector3(net_x_scale, net_scale, net_scale)

	net_top_y = floor_y - 2.43 * net_scale * ppm

	var desired_ball_px := clampf(float(area.size.y) * 0.054, 38.0, 58.0)
	ball_scale = desired_ball_px / (0.4284 * ppm)
	ball_r_px = BALL_RADIUS_M * ball_scale * ppm
	_update_court_geometry()


func _screen_to_world(pt: Vector2, z := 0.0) -> Vector3:
	var local := pt - Vector2(area.position) - Vector2(area.size) * 0.5
	return Vector3(local.x / ppm, -local.y / ppm, z)


func is_sweet_spot() -> bool:
	return rally_phase == "play" and rally_side == player_side and rally_touches < 3 and ball_pos.y < net_top_y + 28.0 * ps and absf(ball_vel.y) < 240.0 * ps


func start() -> void:
	if win == null:
		return
	pet.set_state("volleyball")
	pet.settle()

	var ppos: Vector2 = pet.pos
	var pet_cx := ppos.x + 200.0 * ps
	_sync_window()
	pet_side = -1
	player_side = 1

	active = true
	match_elapsed = 0.0
	score_player = 0
	score_pet = 0
	sets_player = 0
	sets_pet = 0
	set_num = 1
	server = pet_side
	net_pop_t = 0.0
	net_wobble = 0.0
	hit_stop_t = 0.0
	pet_y_off = 0.0
	pet_vy = 0.0
	pl_y_off = 0.0
	pl_vy = 0.0
	pl_vx = 0.0
	pl_tilt = 0.0
	pl_dive_t = 0.0
	pl_dive_recover = 0.0
	pl_x = net_x + court_half_w * 0.44
	dive_t = 0.0
	dive_recover_t = 0.0
	ai_react_t = 0.0
	ai_was_for_pet = false
	pet_vx = 0.0
	move_phase = 0.0
	player_hit_cd = 0.0
	pet_hit_cd = 0.45
	say_cd = 1.4
	hint_t = 10.0
	pending_swing = ""
	swing_buf_t = 0.0
	swing_cd = 0.0
	glove_swing_kind = ""
	ball_pop = 0.2
	aim_x = court_left + 70.0 * ps
	ball_land_x = net_x
	_roll_ai_skill()
	pet.quiet = 0.0
	is_spike = false
	is_perfect = false
	ball_trail.clear()
	hit_rings.clear()
	dust_puffs.clear()
	glove_pos = Vector2(pl_x - 36.0 * ps, floor_y - 88.0 * ps)

	court_root.visible = true
	net_root.position = _screen_to_world(Vector2(net_x, floor_y), 0.0)
	net_root.scale = Vector3.ONE * 0.01
	net_root.visible = true
	ball_pivot.visible = true
	player_root.visible = true
	win.visible = true
	if DisplayServer.get_name() != "headless":
		win.grab_focus()

	if pet_cx > net_x - 140.0 * ps:
		pet_cx = net_x - court_half_w * 0.44
	pet_cx = clampf(pet_cx, court_left + 80.0 * ps, net_x - 140.0 * ps)
	ppos.x = pet_cx - 200.0 * ps
	ppos.y = floor_y - 392.0 * ps
	pet.pos = ppos
	pet.get_window().position = Vector2i(ppos)

	pet.fx("volleyball")
	pet.face.set_mood("star")
	pet.say("let's play volleyball!")
	_begin_serve()


func stop() -> void:
	active = false
	if pet:
		pet.quiet = 0.0
	ball_trail.clear()
	hit_rings.clear()
	dust_puffs.clear()
	if court_root:
		court_root.visible = false
	if net_root:
		net_root.visible = false
	if ball_pivot:
		ball_pivot.visible = false
	if player_root:
		player_root.visible = false
	if win:
		win.visible = false


func _roll_ai_skill() -> void:
	if diff_idx == 0:
		ai_skill = randi() % 3 # 0=LOW, 1=MID, 2=PRO
	else:
		ai_skill = clampi(diff_idx - 1, 0, 2)


func _begin_serve() -> void:
	rally_phase = "serve"
	phase_t = 0.0
	serve_tossed = false
	rally_side = 0
	rally_touches = 0
	rally_crosses = 0
	last_touch_side = 0
	_roll_ai_skill()
	is_spike = false
	is_perfect = false
	dive_t = 0.0
	dive_recover_t = 0.0
	pl_dive_t = 0.0
	pl_dive_recover = 0.0
	ai_was_for_pet = false
	ball_trail.clear()
	ball_vel = Vector2.ZERO

	if server == player_side:
		ball_pos = Vector2(net_x + court_half_w * 0.52, floor_y - 135.0 * ps)
		_show_banner("YOUR SERVE!", Color(0.45, 0.96, 1.0), 1.6)
	else:
		var ppos: Vector2 = pet.pos
		ball_pos = Vector2(ppos.x + 200.0 * ps, floor_y - 130.0 * ps)
		_show_banner("ELI SERVES", Color(1.0, 0.86, 0.42), 1.1)


func _show_banner(text: String, col: Color, duration := 1.3) -> void:
	banner_text = text
	banner_col = col
	banner_t = duration


func _award_point(winner_side: int, reason: String) -> void:
	if rally_phase != "play":
		return
	rally_phase = "point_pause"
	phase_t = 0.0
	is_spike = false
	is_perfect = false
	server = winner_side
	_play_sfx(sfx_whistle)
	if winner_side == player_side:
		score_player += 1
		_show_banner(reason, Color(0.40, 1.0, 0.68), 1.4)
		pet.face.set_mood("surprised")
		var lose_lines := ["whoa, nice shot!", "ahh missed it!", "too good!"]
		pet.say(lose_lines[randi() % lose_lines.size()])
	else:
		score_pet += 1
		_show_banner(reason, Color(1.0, 0.52, 0.36), 1.4)
		pet.face.set_mood("star")
		pet.bump(0.0, 2.0, -0.04)
		var win_lines := ["yay! my point!", "hehe gotcha!", "boom!"]
		pet.say(win_lines[randi() % win_lines.size()])
		if pet_y_off >= -4.0 * ps:
			pet_vy = _jump_vel() * 0.72

	if maxi(score_player, score_pet) >= WIN_SCORE and absf(float(score_player - score_pet)) >= 2.0:
		rally_phase = "match_over"
		phase_t = 0.0
		if score_player > score_pet:
			sets_player += 1
			_show_banner("YOU WIN SET %d! (%d - %d)" % [set_num, score_player, score_pet], Color(0.35, 1.0, 0.72), 3.0)
			pet.say("gg! next set!")
		else:
			sets_pet += 1
			_show_banner("ELI WINS SET %d! (%d - %d)" % [set_num, score_pet, score_player], Color(1.0, 0.84, 0.35), 3.0)
			pet.say("i won that set! rematch!")


func _launch_over_net(hitter_side: int, target_x: float, net_clearance: float, extra_arc: float, spike_shot := false, perfect := false) -> void:
	var g := GRAVITY * ps
	var net_half_w := ball_r_px + 10.0 * ps
	var min_x_off := net_half_w + 24.0 * ps
	if (ball_pos.x - net_x) * float(hitter_side) < min_x_off:
		ball_pos.x = net_x + float(hitter_side) * min_x_off

	var x0 := ball_pos.x
	var y0 := ball_pos.y
	var y_land := floor_y - ball_r_px
	var x_entry := net_x + float(hitter_side) * net_half_w
	var net_arc_top := net_top_y - net_clearance - extra_arc
	var y_clear := net_arc_top if spike_shot else minf(net_arc_top, minf(y0, y_land) - 20.0 * ps)
	y_clear = maxf(y_clear, float(area.position.y) + ball_r_px + 168.0)

	var span := target_x - x0
	if absf(span) < 60.0:
		span = float(-hitter_side) * 240.0
	var x_exit := net_x - float(hitter_side) * net_half_w
	var rally_spd := 1.0 - minf(float(rally_crosses) * 0.012, 0.12)
	var max_vx := (1400.0 if perfect else (1180.0 if spike_shot else (900.0 if hitter_side == player_side else 720.0))) * ps
	var base_min := (0.18 if perfect else (0.24 if spike_shot else (0.44 if hitter_side == player_side else 0.68))) * rally_spd
	var flight_t := maxf(base_min, absf(span) / maxf(max_vx, 120.0 * ps))
	for check_x in [x_entry, x_exit]:
		var f := clampf((check_x - x0) / span, 0.03, 0.97)
		var mid_y := (1.0 - f) * y0 + f * y_land
		var h_need := mid_y - y_clear
		if h_need > 1.0:
			flight_t = maxf(flight_t, sqrt(2.0 * h_need / (g * f * (1.0 - f))))
	flight_t = minf(flight_t, 3.6)

	var vx := (target_x - x0) / flight_t
	var vy := (y_land - y0 - 0.5 * g * flight_t * flight_t) / flight_t
	ball_vel = Vector2(vx, vy)
	ball_spin = Vector2(randf_range(-3.0, 3.0), signf(vx) * (13.0 if perfect else (9.5 if spike_shot else 4.5)))
	ball_pop = 0.22
	is_spike = spike_shot
	is_perfect = perfect


func _launch_self_set(target_x: float, flight_t := 0.88, peak_above_net := 120.0) -> void:
	var g := GRAVITY * ps
	var y_land := floor_y - 115.0 * ps
	var t_f := maxf(flight_t, 0.4)
	var vy := (y_land - ball_pos.y - 0.5 * g * t_f * t_f) / t_f
	var min_peak_y := maxf(net_top_y - peak_above_net * ps, float(area.position.y) + ball_r_px + 155.0)
	var vy_for_peak := -sqrt(2.0 * g * maxf(ball_pos.y - min_peak_y, 20.0 * ps))
	if vy > vy_for_peak:
		vy = vy_for_peak
		t_f = (-vy + sqrt(maxf(vy * vy + 2.0 * g * (y_land - ball_pos.y), 0.0))) / g
	var vx := (target_x - ball_pos.x) / maxf(t_f, 0.4)
	ball_vel = Vector2(vx, vy)
	ball_spin = Vector2(0.0, signf(vx) * 2.5)
	ball_pop = 0.16
	is_spike = false
	is_perfect = false


func _register_touch(side: int) -> bool:
	last_touch_side = side
	if rally_side != side:
		if rally_side != 0:
			rally_crosses += 1
		rally_side = side
		rally_touches = 1
	else:
		rally_touches += 1
	if rally_touches > 3:
		_award_point(-side, "4 HITS FOUL!")
		return false
	return true


func _pet_hit(from_dive := false) -> void:
	if not _register_touch(pet_side):
		return
	pet_hit_cd = 0.36
	hit_rings.append([ball_pos, 0.0, 0.32, Color(1.0, 0.82, 0.35)])

	if from_dive:
		var rec_x := clampf(net_x + float(pet_side) * court_half_w * 0.38, court_left + 70.0 * ps, net_x - 90.0 * ps)
		_launch_self_set(rec_x, 0.96)
		_play_sfx(sfx_bump)
		pet.play("volleyball_hit")
		pet.anim.queue(pet.clip("idle"))
		pet.face.set_mood("surprised")
		pet.say("phew!")
		return

	var dist_net := absf(ball_pos.x - net_x)
	var pet_cx_now: float = float(pet.pos.x) + 200.0 * ps
	var stretched := absf(ball_pos.x - pet_cx_now) > 46.0 * ps
	if rally_touches == 1 and (is_spike or stretched) and dist_net > 200.0 * ps and randf() < 0.72:
		var set_x := clampf(ball_pos.x + 75.0 * ps, court_left + 70.0 * ps, net_x - 90.0 * ps)
		_launch_self_set(set_x, 0.78, 105.0)
		_play_sfx(sfx_bump)
		pet.play("volleyball_hit")
		pet.anim.queue(pet.clip("idle"))
		pet.face.set_mood("happy")
		return

	var spike_chances: Array[float] = [0.18, 0.48, 0.82]
	var spike_chance: float = spike_chances[ai_skill]
	var want_spike: bool = (not stretched) and (rally_touches >= 2 or (ball_pos.y < net_top_y + 35.0 * ps and randf() < spike_chance))
	var drop_shot: bool = not want_spike and not stretched and randf() < (0.14 if ai_skill == 0 else 0.28)
	var span := randf_range(0.24, 0.40) * court_half_w if drop_shot else randf_range(0.35, 0.88) * court_half_w
	var target_x := net_x + float(player_side) * span
	var base_clear := (56.0 if ai_skill == 0 else (40.0 if ai_skill == 1 else 32.0))
	var clearance := (ball_r_px + 18.0 * ps) if want_spike else (ball_r_px + (68.0 if stretched else base_clear) * ps)
	var extra_arc := 0.0 if want_spike else ((85.0 * ps) if (stretched or ai_skill == 0) else randf_range(25.0, 80.0) * ps)
	_launch_over_net(pet_side, target_x, clearance, extra_arc, want_spike, want_spike and ai_skill == 2 and randf() < 0.45)

	_play_sfx(sfx_spike if want_spike else sfx_bump)
	pet.play("volleyball_spike" if want_spike else "volleyball_hit")
	pet.anim.queue(pet.clip("idle"))
	pet.face.set_mood("star")
	pet.bump(0.0, 1.5, -0.04)
	if say_cd <= 0.0:
		say_cd = randf_range(2.6, 4.5)
		var lines := ["SPIKE!", "hyaa!", "catch this!"] if want_spike else ["bump!", "yours!", "here!"]
		pet.say(lines[randi() % lines.size()])


func _predict_ball_x(hit_y := -1.0) -> float:
	var g := GRAVITY * ps
	if hit_y < 0.0:
		hit_y = floor_y - 90.0 * ps
	if ball_pos.y >= hit_y and ball_vel.y >= 0.0:
		return ball_pos.x
	var disc := ball_vel.y * ball_vel.y + 2.0 * g * maxf(hit_y - ball_pos.y, 0.0)
	var t_hit := (-ball_vel.y + sqrt(maxf(disc, 0.0))) / g
	var pred_x := ball_pos.x + ball_vel.x * clampf(t_hit, 0.0, 2.0)
	var left_lim := float(area.position.x) + ball_r_px
	var right_lim := float(area.end.x) - ball_r_px
	if pred_x < left_lim:
		pred_x = left_lim + (left_lim - pred_x) * 0.72
	elif pred_x > right_lim:
		pred_x = right_lim - (pred_x - right_lim) * 0.72
	return pred_x


func tick(delta: float, low: Vector2, _high: Vector2) -> void:
	if not active:
		return
	pet.quiet = 0.0
	_sync_window()
	match_elapsed += delta

	net_pop_t = minf(net_pop_t + delta / 0.35, 1.0)
	var pop_s := sin(net_pop_t * PI * 0.5) * (1.0 + 0.08 * sin(net_pop_t * PI))
	net_root.position = _screen_to_world(Vector2(net_x, floor_y), 0.0)
	net_root.scale = Vector3.ONE * maxf(pop_s, 0.01)
	net_wobble = maxf(net_wobble - delta * 2.8, 0.0)
	net_root.rotation = Vector3(0.0, 1.47, sin(match_elapsed * 44.0) * net_wobble * 0.06)

	if hit_stop_t > 0.0:
		hit_stop_t = maxf(hit_stop_t - delta, 0.0)
		hud.queue_redraw()
		return

	player_hit_cd = maxf(player_hit_cd - delta, 0.0)
	pet_hit_cd = maxf(pet_hit_cd - delta, 0.0)
	say_cd = maxf(say_cd - delta, 0.0)
	ball_pop = maxf(ball_pop - delta, 0.0)
	glove_hit_t = maxf(glove_hit_t - delta, 0.0)
	swing_buf_t = maxf(swing_buf_t - delta, 0.0)
	swing_cd = maxf(swing_cd - delta, 0.0)
	if swing_buf_t <= 0.0:
		pending_swing = ""
	banner_t = maxf(banner_t - delta, 0.0)
	hint_t = maxf(hint_t - delta, 0.0)

	var keep_rings: Array = []
	for r in hit_rings:
		r[1] = float(r[1]) + delta
		if float(r[1]) < float(r[2]):
			keep_rings.append(r)
	hit_rings = keep_rings

	var keep_dust: Array = []
	for d in dust_puffs:
		d[1] = float(d[1]) + delta
		if float(d[1]) < float(d[2]):
			keep_dust.append(d)
	dust_puffs = keep_dust

	# ---- grounded player avatar movement, jump & dive (symmetric with Eli!)
	var pl_min_x := net_x + 80.0 * ps
	var pl_max_x := court_right - 45.0 * ps
	var key_dir := 0.0
	if DisplayServer.get_name() != "headless":
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			key_dir -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			key_dir += 1.0

	pl_dive_recover = maxf(pl_dive_recover - delta, 0.0)
	var prev_pl_x := pl_x
	if pl_dive_t > 0.0:
		pl_dive_t = maxf(pl_dive_t - delta, 0.0)
		pl_x = clampf(pl_x + pl_dive_dir * 720.0 * ps * delta, pl_min_x, pl_max_x)
	elif pl_dive_recover <= 0.0 and key_dir != 0.0:
		pl_x = clampf(pl_x + key_dir * 650.0 * ps * delta, pl_min_x, pl_max_x)
	var raw_vx := (pl_x - prev_pl_x) / maxf(delta, 0.001)
	pl_vx = lerpf(pl_vx, raw_vx, 1.0 - exp(-18.0 * delta))

	# Mouse cursor directly controls the downward landing aim arrow on Eli's court
	var eli_min_t := court_left + 45.0 * ps
	var eli_max_t := net_x - 50.0 * ps
	if DisplayServer.get_name() != "headless":
		aim_x = clampf(float(DisplayServer.mouse_get_position().x), eli_min_t, eli_max_t)
	else:
		var eli_cx: float = float(pet.pos.x) + 200.0 * ps
		var front_gap := eli_max_t - eli_cx
		var back_gap := eli_cx - eli_min_t
		aim_x = (net_x - court_half_w * 0.34) if front_gap > back_gap + 25.0 * ps else (court_left + 55.0 * ps)

	# Player jump gravity (same GRAVITY * ps as Eli!)
	pl_vy += GRAVITY * ps * delta
	pl_y_off += pl_vy * delta
	if pl_y_off >= 0.0:
		pl_y_off = 0.0
		pl_vy = 0.0

	var pl_feet := Vector2(pl_x, floor_y + pl_y_off)
	var pl_center := Vector2(pl_x, floor_y - 68.0 * ps + pl_y_off)
	glove_pos = Vector2(pl_x - 36.0 * ps, floor_y - 84.0 * ps + pl_y_off)

	var swinging := glove_hit_t > 0.0
	var punch_prog := sin((glove_hit_t / 0.16) * PI) if swinging else 0.0
	glove_pos.x -= punch_prog * 28.0 * ps
	var target_tilt := (-pl_dive_dir * 0.62) if pl_dive_t > 0.0 else clampf(-pl_vx / 1800.0, -0.14, 0.14)
	pl_tilt = lerpf(pl_tilt, target_tilt, 1.0 - exp(-14.0 * delta))
	player_root.position = _screen_to_world(pl_feet, 0.0)
	player_root.rotation = Vector3(0.0, 0.0, pl_tilt)
	glove_pivot.position = Vector3(-0.34 - punch_prog * 0.34, 0.86 + punch_prog * 0.22 + sin(match_elapsed * 4.0) * 0.02, 0.18)
	glove_pivot.scale = Vector3.ONE * (1.26 if (swinging and glove_swing_kind in ["hard", "perfect"]) else (1.12 if swinging else 1.0))

	var cuff_col := Color(0.14, 0.62, 0.98)
	var cuff_emit := 0.65
	if swinging and glove_swing_kind in ["hard", "perfect"]:
		cuff_col = Color(1.0, 0.72, 0.15)
		cuff_emit = 1.9
	elif swinging and glove_swing_kind == "soft":
		cuff_col = Color(0.25, 0.96, 0.72)
		cuff_emit = 1.4
	for cm in glove_cuff_mats:
		var m := cm as StandardMaterial3D
		m.albedo_color = cuff_col
		m.emission = cuff_col
		m.emission_energy_multiplier = cuff_emit
	rod_core_mat.emission = cuff_col if swinging else Color(0.18, 0.85, 1.0)
	rod_core_mat.emission_energy_multiplier = 2.5 if swinging else 1.8

	# ---- match phases
	var pet_floor_win_y := floor_y - 392.0 * ps
	var ppos: Vector2 = pet.pos
	var pet_cx := ppos.x + 200.0 * ps

	phase_t += delta
	if rally_phase == "point_pause":
		_step_ball_physics(delta)
		if phase_t >= 1.35:
			_begin_serve()
	elif rally_phase == "match_over":
		_step_ball_physics(delta)
		if phase_t >= 3.2:
			score_player = 0
			score_pet = 0
			set_num += 1
			server = pet_side
			_begin_serve()
	elif rally_phase == "serve":
		if server == player_side:
			if not serve_tossed:
				ball_pos.x = lerpf(ball_pos.x, clampf(pl_x - 28.0 * ps, net_x + 120.0 * ps, court_right - 90.0 * ps), clampf(12.0 * delta, 0.0, 1.0))
				ball_pos.y = (floor_y - 135.0 * ps) + sin(phase_t * 3.2) * 8.0 * ps
				ball_rot.y += delta * 0.9
				if pending_swing == "soft":
					pending_swing = ""
					swing_buf_t = 0.0
					serve_tossed = true
					ball_vel = Vector2(-18.0 * ps, -820.0 * ps)
					_play_sfx(sfx_bump)
					hit_rings.append([ball_pos, 0.0, 0.28, Color(0.28, 0.96, 0.72)])
				elif pending_swing == "hard":
					rally_phase = "play"
					_player_hit(true)
			else:
				_step_ball_physics(delta)
				if ball_pos.y >= floor_y - ball_r_px - 2.0 * ps and ball_vel.y >= 0.0:
					_begin_serve()
				elif pending_swing != "" and _player_can_reach(pl_center):
					rally_phase = "play"
					_player_hit(true)
		else:
			if phase_t >= 0.75:
				rally_phase = "play"
				pet_hit_cd = 0.50
				ball_pos = Vector2(pet_cx, floor_y - 130.0 * ps)
				_register_touch(pet_side)
				var srv_target := net_x + float(player_side) * randf_range(0.32, 0.84) * court_half_w
				_launch_over_net(pet_side, srv_target, ball_r_px + 38.0 * ps, randf_range(25.0, 65.0) * ps, false)
				_play_sfx(sfx_spike)
				pet.play("volleyball_spike")
				pet.anim.queue(pet.clip("idle"))
				pet.say("serve!")
				hit_rings.append([ball_pos, 0.0, 0.32, Color(1.0, 0.82, 0.35)])
	else:
		_step_ball_physics(delta)
		if not _try_stuff_block():
			if player_hit_cd <= 0.0 and (ball_pos.x - net_x) * float(player_side) >= 0.0 and _player_can_reach(pl_center):
				if pending_swing != "" or rally_side != player_side:
					_player_hit(false)

	# ---- Eli (left side) symmetric movement, jump, dive, and hit
	var pet_min_cx := court_left + 45.0 * ps
	var pet_max_cx := net_x - 80.0 * ps

	var ball_for_pet := rally_phase == "play" and ((ball_pos.x - net_x) * float(pet_side) > -10.0 * ps or ball_vel.x * float(pet_side) > 25.0 * ps)
	if ball_for_pet and not ai_was_for_pet:
		if diff_idx == 0 and randf() < 0.35:
			_roll_ai_skill()
		ai_react_t = [0.42, 0.25, 0.11][ai_skill]
	ai_was_for_pet = ball_for_pet
	ai_react_t = maxf(ai_react_t - delta, 0.0)
	dive_recover_t = maxf(dive_recover_t - delta, 0.0)

	var ready_cx := clampf(net_x - court_half_w * 0.44, pet_min_cx, pet_max_cx)
	if ball_for_pet and ai_react_t <= 0.0:
		ai_target_x = clampf(_predict_ball_x(), pet_min_cx, pet_max_cx)
	elif not ball_for_pet:
		ai_target_x = ready_cx

	var norm_spds: Array[float] = [275.0 * ps, 405.0 * ps, 545.0 * ps]
	var fast_spds: Array[float] = [315.0 * ps, 455.0 * ps, 610.0 * ps]
	var ai_accels: Array[float] = [1150.0 * ps, 1850.0 * ps, 2850.0 * ps]
	var fast_chase: float = fast_spds[ai_skill]
	var norm_chase: float = norm_spds[ai_skill]
	var ai_accel: float = ai_accels[ai_skill]
	var move_spd := (fast_chase if (ball_for_pet and is_spike) else (norm_chase if ball_for_pet else 245.0 * ps))

	if ai_skill >= 1 and dive_t <= 0.0 and dive_recover_t <= 0.0 and ball_for_pet and pet_y_off >= -4.0 * ps and pet_hit_cd <= 0.0:
		var dist_to_goal := absf(ai_target_x - pet_cx)
		if dist_to_goal > 95.0 * ps and dist_to_goal < 185.0 * ps and ball_pos.y > floor_y - 115.0 * ps and ball_vel.y > 140.0 * ps:
			if ai_skill == 2 or randf() < 0.45:
				dive_t = 0.34
				dive_recover_t = 0.58 if ai_skill == 1 else 0.36
				dive_dir = signf(ai_target_x - pet_cx)
				dust_puffs.append([Vector2(pet_cx, floor_y), 0.0, 0.42, dive_dir])

	var prev_cx := pet_cx
	if dive_t > 0.0:
		dive_t = maxf(dive_t - delta, 0.0)
		pet_vx = dive_dir * fast_chase * 1.15
		pet_cx = clampf(pet_cx + pet_vx * delta, pet_min_cx, pet_max_cx)
	elif dive_recover_t <= 0.0:
		var dx_goal := ai_target_x - pet_cx
		var des_vx := 0.0 if absf(dx_goal) < 4.0 * ps else clampf(dx_goal / maxf(delta, 0.016), -move_spd, move_spd)
		pet_vx = move_toward(pet_vx, des_vx, ai_accel * delta)
		pet_cx = clampf(pet_cx + pet_vx * delta, pet_min_cx, pet_max_cx)
		if absf(pet_cx - prev_cx) < 0.01 and absf(dx_goal) < 4.0 * ps:
			pet_vx = 0.0
	else:
		pet_vx = move_toward(pet_vx, 0.0, ai_accel * delta)
	move_phase = (move_phase + delta * 12.0) if (dive_t <= 0.0 and absf(pet_vx) > 25.0 * ps) else 0.0

	# Eli jump gravity (identical GRAVITY * ps and _jump_vel() to player!)
	pet_vy += GRAVITY * ps * delta
	pet_y_off += pet_vy * delta
	if pet_y_off >= 0.0:
		pet_y_off = 0.0
		pet_vy = 0.0

	ppos.x = clampf(pet_cx - 200.0 * ps, low.x, float(area.end.x) - 400.0 * ps)
	ppos.y = pet_floor_win_y + pet_y_off
	pet.pos = ppos
	pet.get_window().position = Vector2i(ppos)

	if rally_phase == "play" and pet_hit_cd <= 0.0 and (ball_pos.x - net_x) * float(pet_side) >= 0.0:
		var dx_pet := absf(ball_pos.x - pet_cx)
		if dive_t <= 0.0 and dx_pet < 65.0 * ps and ball_pos.y < floor_y - 140.0 * ps and ball_pos.y > net_top_y - 50.0 * ps and pet_y_off >= -4.0 * ps and ball_vel.y > -140.0 * ps:
			pet_vy = _jump_vel()
			hit_rings.append([Vector2(pet_cx, ppos.y + 215.0 * ps), 0.0, 0.25, Color(1.0, 0.35, 0.25)])
		if dx_pet <= 64.0 * ps and ball_pos.y >= ppos.y + 135.0 * ps and ball_pos.y <= floor_y - ball_r_px - 14.0 * ps:
			_pet_hit(dive_t > 0.0)

	# ---- sync 3D ball & 2D HUD
	if rally_phase == "play" and (is_spike or is_perfect or ball_vel.length() > 540.0 * ps):
		var tcol := Color(1.0, 0.85, 0.22) if is_perfect else (Color(1.0, 0.56, 0.18) if is_spike else Color(0.35, 0.92, 1.0))
		ball_trail.append([ball_pos, tcol])
		if ball_trail.size() > 8:
			ball_trail.remove_at(0)
	elif not ball_trail.is_empty():
		ball_trail.remove_at(0)

	var squash := 1.0 + sin((ball_pop / 0.22) * PI) * 0.20 if ball_pop > 0.0 else 1.0
	ball_land_x = clampf(_predict_ball_x(floor_y - ball_r_px), court_left, court_right) if rally_phase == "play" else ball_pos.x
	ball_pivot.position = _screen_to_world(ball_pos, 0.0)
	ball_pivot.rotation = ball_rot
	ball_pivot.scale = Vector3(squash, 2.0 - squash, squash) * ball_scale
	hud.queue_redraw()


func _player_can_reach(pl_center: Vector2) -> bool:
	var dx := absf(ball_pos.x - pl_x)
	var dy_ok := ball_pos.y >= pl_center.y - 84.0 * ps and ball_pos.y <= floor_y - ball_r_px - 6.0 * ps
	if pending_swing != "":
		return glove_pos.distance_to(ball_pos) <= ball_r_px + 84.0 * ps or (dx <= 68.0 * ps and dy_ok)
	return dx <= 52.0 * ps and ball_pos.y >= pl_center.y - 72.0 * ps and ball_pos.y <= floor_y - ball_r_px - 8.0 * ps


func _try_stuff_block() -> bool:
	var jumping := pl_y_off < -25.0 * ps
	var at_net := jumping and absf(pl_x - net_x) < 130.0 * ps and glove_pos.y < net_top_y + 95.0 * ps
	if player_hit_cd > 0.0 or not at_net or ball_vel.x <= 0.0 or last_touch_side != pet_side:
		return false
	if (ball_pos.x - net_x) * float(player_side) < 0.0:
		return false
	if glove_pos.distance_to(ball_pos) > ball_r_px + 68.0 * ps:
		return false
	if not _register_touch(player_side):
		return false
	player_hit_cd = 0.28
	glove_hit_t = 0.18
	glove_swing_kind = "perfect"
	ball_pos.x = net_x - (ball_r_px + 14.0 * ps)
	ball_vel = Vector2(-randf_range(260.0, 440.0) * ps, 320.0 * ps)
	ball_spin = Vector2(0.0, -10.0)
	ball_pop = 0.22
	is_spike = true
	is_perfect = true
	_play_sfx(sfx_spike)
	hit_stop_t = 0.032
	hit_rings.append([ball_pos, 0.0, 0.42, Color(1.0, 0.84, 0.22)])
	_show_banner("STUFF BLOCK!", Color(1.0, 0.86, 0.20), 1.0)
	return true


func _player_hit(is_serve: bool) -> void:
	var sweet := (not is_serve) and is_sweet_spot()
	if not _register_touch(player_side):
		return
	var swing := pending_swing
	pending_swing = ""
	swing_buf_t = 0.0
	player_hit_cd = 0.24
	glove_hit_t = 0.16

	var contact_dx := clampf((ball_pos.x - pl_x) / (46.0 * ps), -1.0, 1.0)
	var hard := (swing == "hard")
	var soft := (swing == "soft")

	if soft:
		glove_swing_kind = "soft"
		var far_from_net := absf(ball_pos.x - net_x) > court_half_w * 0.22
		if (not is_serve) and rally_touches < 3 and far_from_net:
			var set_target := clampf(net_x + court_half_w * 0.20 + contact_dx * 35.0 * ps, net_x + 75.0 * ps, court_right - 120.0 * ps)
			_launch_self_set(set_target, 0.88, 125.0)
			_show_banner("SOFT SET", Color(0.35, 0.96, 0.75), 0.7)
		else:
			var drop_target := clampf(net_x - randf_range(0.22, 0.36) * court_half_w, court_left + 70.0 * ps, net_x - 60.0 * ps)
			_launch_over_net(player_side, drop_target, ball_r_px + 26.0 * ps, 35.0 * ps, false, false)
			_show_banner("SOFT DROP!", Color(0.35, 0.96, 0.75), 0.7)
		_play_sfx(sfx_bump)
		hit_rings.append([ball_pos, 0.0, 0.30, Color(0.28, 0.96, 0.72)])
		return

	if hard:
		var perf := sweet or (is_serve and serve_tossed and ball_pos.y < net_top_y + 30.0 * ps)
		glove_swing_kind = "perfect" if perf else "hard"
		var high_spike := ball_pos.y < net_top_y + 28.0 * ps
		var shot_x := clampf(aim_x + contact_dx * 35.0 * ps, court_left + 55.0 * ps, net_x - 55.0 * ps)
		if high_spike:
			_launch_over_net(player_side, shot_x, ball_r_px * (0.45 if perf else 0.70), 0.0, true, perf)
		else:
			_launch_over_net(player_side, shot_x, ball_r_px + 24.0 * ps, 22.0 * ps, false, false)
		_play_sfx(sfx_spike)
		if perf:
			hit_stop_t = 0.032
			hit_rings.append([ball_pos, 0.0, 0.44, Color(1.0, 0.88, 0.20)])
			_show_banner("PERFECT SPIKE!", Color(1.0, 0.88, 0.20), 0.95)
		elif high_spike:
			hit_rings.append([ball_pos, 0.0, 0.38, Color(1.0, 0.64, 0.18)])
			_show_banner("SPIKE!", Color(1.0, 0.72, 0.20), 0.7)
		else:
			hit_rings.append([ball_pos, 0.0, 0.34, Color(1.0, 0.72, 0.22)])
			_show_banner("DRIVE!", Color(1.0, 0.78, 0.28), 0.55)
		return

	# Receive auto-bump: pops a clean high pass toward your attack zone so you can set or spike
	glove_swing_kind = "bump"
	var attack_x := clampf(net_x + court_half_w * 0.28 + contact_dx * 40.0 * ps, net_x + 90.0 * ps, court_right - 120.0 * ps)
	_launch_self_set(attack_x, 1.04 if pl_dive_t > 0.0 else 0.94, 118.0)
	_play_sfx(sfx_bump)
	hit_rings.append([ball_pos, 0.0, 0.30, Color(0.45, 0.95, 1.0)])


func _step_ball_physics(delta: float) -> void:
	var prev_x := ball_pos.x
	var g := GRAVITY * ps
	ball_vel.y += g * delta
	ball_pos += ball_vel * delta
	ball_rot += Vector3(ball_spin.x, ball_spin.y, -ball_vel.x / maxf(ball_r_px, 1.0)) * delta

	var left_lim := float(area.position.x) + ball_r_px
	var right_lim := float(area.end.x) - ball_r_px
	if ball_pos.x < left_lim:
		ball_pos.x = left_lim
		ball_vel.x = absf(ball_vel.x) * 0.72
	elif ball_pos.x > right_lim:
		ball_pos.x = right_lim
		ball_vel.x = -absf(ball_vel.x) * 0.72

	var top_lim := float(area.position.y) + ball_r_px
	if ball_pos.y < top_lim:
		ball_pos.y = top_lim
		ball_vel.y = absf(ball_vel.y) * 0.50

	var net_half_w := ball_r_px + 3.0 * ps
	if absf(ball_pos.x - net_x) < net_half_w and ball_pos.y + ball_r_px > net_top_y and ball_pos.y - ball_r_px < floor_y:
		net_wobble = 1.0
		_play_sfx(sfx_net)
		if ball_pos.y < net_top_y + 4.0 * ps and ball_vel.y > 0.0:
			ball_pos.y = net_top_y - ball_r_px
			ball_vel.y = -maxf(absf(ball_vel.y) * 0.42, 165.0 * ps)
			ball_vel.x *= 0.80
		else:
			var push_dir := -1.0 if prev_x < net_x else (1.0 if prev_x > net_x else float(last_touch_side if last_touch_side != 0 else player_side))
			ball_pos.x = net_x + push_dir * net_half_w
			ball_vel.x = push_dir * maxf(absf(ball_vel.x) * 0.45, 95.0 * ps)
			ball_vel.y = maxf(ball_vel.y * 0.65, 35.0 * ps)
			is_spike = false
			is_perfect = false

	var rest_y := floor_y - ball_r_px
	if ball_pos.y >= rest_y:
		ball_pos.y = rest_y
		if absf(ball_vel.y) > 140.0 * ps:
			_play_sfx(sfx_bump)
		ball_vel.y *= -0.68
		ball_vel.x *= 0.86
		if absf(ball_vel.y) < 85.0 * ps:
			ball_vel.y = 0.0
		if rally_phase == "play":
			var in_bounds := ball_pos.x >= court_left and ball_pos.x <= court_right
			if not in_bounds:
				var hitter := last_touch_side if last_touch_side != 0 else player_side
				_award_point(-hitter, "OUT!")
			else:
				var ball_side := 1 if ball_pos.x >= net_x else -1
				if ball_side == pet_side:
					_award_point(player_side, "PERFECT ACE!" if (rally_touches == 1 and is_perfect) else ("ACE!" if rally_touches == 1 and is_spike else "POINT!"))
				else:
					_award_point(pet_side, "ELI SCORES!")


func face_look() -> Vector2:
	var ppos: Vector2 = pet.pos
	var eye_centre := Vector2(ppos.x + 200.0 * ps, ppos.y + 230.0 * ps)
	return ((ball_pos - eye_centre) / (150.0 * ps)).limit_length(1.0)


func body_fx_params() -> Array:
	if dive_t > 0.0:
		return [-dive_dir * 0.65, 0.15, -float(pet_side) * 0.25, -0.14]
	var rot := clampf(-pet_vx / (900.0 * maxf(ps, 0.3)), -0.10, 0.10)
	var pitch := 0.0
	var yaw := -float(pet_side) * 0.35
	var lift := absf(sin(move_phase)) * 0.045 if move_phase > 0.0 else 0.0
	return [rot, pitch, yaw, lift]
