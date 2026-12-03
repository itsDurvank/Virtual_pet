extends Node2D

const PRESETS := ["EMO / Loona", "Classic"]
const COLOR := Color(0.20, 0.86, 1.0)
const RIM_COLOR := Color(0.04, 0.52, 1.0)
const CORE_COLOR := Color(0.97, 0.995, 1.0)
const CLASSIC_COLOR := Color(0.27, 0.71, 1.0)
const DARK := Color(0.018, 0.022, 0.042)
const CLASSIC_DARK := Color(0.03, 0.03, 0.05)
const PINK := Color(1.0, 0.40, 0.62)
const GOLD := Color(1.0, 0.86, 0.32)
const ICE := Color(0.66, 0.95, 1.0)
const EYE_HALF := Vector2(52.0, 56.0)
const EYE_RADIUS := 30.0

const MOODS := {
	"neutral": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"happy": {"open": 1.0, "tilt": 0.0, "smile": 1.0, "size": 1.0},
	"angry": {"open": 0.82, "tilt": 0.28, "smile": 0.0, "size": 0.96},
	"sleepy": {"open": 0.14, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"tired": {"open": 0.56, "tilt": -0.14, "smile": 0.0, "size": 0.96},
	"exhausted": {"open": 0.22, "tilt": -0.06, "smile": 0.0, "size": 0.94},
	"plead": {"open": 1.0, "tilt": -0.14, "smile": 0.0, "size": 1.15},
	"dizzy": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"scared": {"open": 1.08, "tilt": -0.20, "smile": 0.0, "size": 0.92},
	"love": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"star": {"open": 1.0, "tilt": 0.0, "smile": 1.0, "size": 1.06},
	"wink": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"sad": {"open": 0.82, "tilt": -0.30, "smile": 0.0, "size": 0.96},
	"squeeze": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"yawn": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"bored": {"open": 0.58, "tilt": 0.0, "smile": 0.0, "size": 0.98},
	"suspicious": {"open": 0.55, "tilt": 0.18, "smile": 0.0, "size": 0.96},
	"laugh": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"thinking": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"glitch": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"dollar": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"faint": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"shy": {"open": 0.94, "tilt": -0.10, "smile": 0.0, "size": 0.88},
	"cold": {"open": 0.64, "tilt": -0.20, "smile": 0.0, "size": 0.92},
	"surprised": {"open": 1.12, "tilt": 0.0, "smile": 0.0, "size": 1.12},
}

const CLASSIC_MOODS := {
	"neutral": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"happy": {"open": 1.0, "tilt": 0.0, "smile": 1.0, "size": 1.0},
	"angry": {"open": 0.5, "tilt": 0.45, "smile": 0.0, "size": 1.0},
	"sleepy": {"open": 0.12, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"tired": {"open": 0.55, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"exhausted": {"open": 0.28, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"plead": {"open": 1.0, "tilt": -0.15, "smile": 0.0, "size": 1.3},
	"dizzy": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"scared": {"open": 1.0, "tilt": -0.25, "smile": 0.0, "size": 0.8},
	"love": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"star": {"open": 1.0, "tilt": 0.0, "smile": 1.0, "size": 1.0},
	"wink": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
	"sad": {"open": 0.8, "tilt": -0.4, "smile": 0.0, "size": 1.0},
	"squeeze": {"open": 1.0, "tilt": 0.0, "smile": 0.0, "size": 1.0},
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

const LOONA_SHADER := """
shader_type canvas_item;

uniform vec2 vp_size = vec2(512.0, 384.0);
uniform vec3 bg_col = vec3(0.018, 0.022, 0.042);
uniform vec3 rim_col = vec3(0.04, 0.52, 1.0);
uniform vec3 mid_col = vec3(0.20, 0.86, 1.0);
uniform vec3 core_col = vec3(0.97, 0.995, 1.0);
uniform float glow_str = 1.0;

uniform vec2 c_l = vec2(174.0, 192.0);
uniform vec2 c_r = vec2(338.0, 192.0);
uniform vec2 hs_l = vec2(52.0, 56.0);
uniform vec2 hs_r = vec2(52.0, 56.0);
uniform float tilt_l = 0.0;
uniform float tilt_r = 0.0;
uniform float radius = 30.0;
uniform float cheek_lift = 9.0;
uniform float top_lid = 0.0;
uniform float pupil_r = 0.0;
uniform float spec_on = 1.0;

// mode_l / mode_r: 0=hidden, 1=squircle, 2=arch_up (happy/laugh/love), 3=arch_down (sleepy/yawn), 4=cross (x), 5=chevron (> <)
uniform int mode_l = 1;
uniform int mode_r = 1;
uniform float arc_thick = 10.0;
uniform float brow_on = 0.0;
uniform float brow_tilt = 0.0;

vec2 rot2(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x + s * p.y, -s * p.x + c * p.y);
}

float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

// Exact Inigo Quilez circular arc SDF (zero pinch artifacts at caps)
float sd_arc_eye(vec2 p, float cy, float r, float aperture, bool upward) {
	vec2 q = vec2(abs(p.x), p.y - cy);
	if (upward) {
		q.y = -q.y;
	}
	vec2 sc = vec2(sin(aperture), cos(aperture));
	return (sc.y * q.x > sc.x * q.y) ? length(q - sc * r) : abs(length(q) - r);
}

vec3 eval_neon_stroke(float d, float half_w, float str) {
	float de = max(d - half_w, 0.0);
	float core = smoothstep(half_w + 1.5, half_w - 2.0, d);
	float center_hot = smoothstep(half_w * 0.65, 0.0, d);
	float bloom = (exp(-de * 0.075) * 0.42 + exp(-de * 0.18) * 0.55) * str;
	vec3 g = rim_col * bloom + mid_col * bloom * 0.35;
	vec3 body = mix(mid_col, core_col, center_hot * 0.85) * core * min(str, 1.15);
	return g + body;
}

vec3 eval_squircle(vec2 p, vec2 hs, float tilt) {
	p = rot2(p, tilt);
	float nx = clamp(p.x / max(hs.x, 1.0), -1.0, 1.0);
	// wide smooth Loona smile curve at the bottom of the eye
	float bottom_zone = smoothstep(-hs.y * 0.2, hs.y * 0.9, p.y);
	float curve = cheek_lift * (0.5 + 0.5 * cos(nx * 3.14159)) * bottom_zone;
	vec2 ps = vec2(p.x, p.y + curve);

	float r = min(radius, min(hs.x, hs.y) - 0.5);
	vec2 q = abs(ps) - (hs - r);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;

	// curved feathered upper eyelid mask (tired / bored)
	float lid_mask = 1.0;
	if (top_lid > 0.01) {
		float lid_y = mix(-hs.y, hs.y * 0.65, top_lid) - 6.0 * (nx * nx);
		lid_mask = smoothstep(lid_y - 6.0, lid_y + 7.0, p.y);
	}

	float edge = smoothstep(2.5, -3.5, d) * lid_mask;
	float de = max(d, 0.0);
	float bloom = (exp(-de * 0.055) * 0.42 + exp(-de * 0.14) * 0.55) * glow_str;
	bloom *= mix(0.28, 1.0, lid_mask);

	// volumetric Loona radial core (vivid saturated outer rim -> luminous white-hot center)
	vec2 norm_p = (p - vec2(0.0, hs.y * 0.08)) / max(hs * vec2(0.92, 0.96), vec2(1.0));
	float r_dist = length(norm_p);
	float rim_mix = smoothstep(-0.5, -16.0, d);
	float core_mix = pow(smoothstep(0.92, 0.14, r_dist), 1.55);
	vec3 interior = mix(rim_col, mid_col, rim_mix);
	interior = mix(interior, core_col, core_mix * 0.90);

	// crisp little upper glossy catchlight orb
	if (spec_on > 0.5) {
		vec2 sp = p - vec2(0.0, -hs.y * 0.36);
		float s_dot = exp(-dot(sp, sp) / max(hs.x * hs.x * 0.016, 6.0));
		interior = mix(interior, vec3(1.0), s_dot * 0.55);
	}

	if (pupil_r > 0.5) {
		float pm = smoothstep(pupil_r - 1.5, pupil_r + 1.5, length(p));
		edge *= pm;
	}

	vec3 aura = mix(rim_col, mid_col, 0.35) * bloom;
	return aura + interior * edge * glow_str;
}

vec3 eval_one(vec2 px, vec2 center, vec2 hs, float tilt, float side_sign, int mode) {
	if (mode == 0) return vec3(0.0);
	vec2 p = px - center;
	vec3 col = vec3(0.0);
	if (mode == 1) {
		col += eval_squircle(p, hs, tilt);
	} else if (mode == 2) {
		vec2 pr = rot2(p, side_sign * 0.06);
		float d = sd_arc_eye(pr, 16.0, 44.0, 1.18, true);
		col += eval_neon_stroke(d, arc_thick, glow_str);
	} else if (mode == 3) {
		float d = sd_arc_eye(p, -10.0, 42.0, 1.08, false);
		col += eval_neon_stroke(d, arc_thick, glow_str);
	} else if (mode == 4) {
		float d = min(sd_seg(p, vec2(-32.0, -32.0), vec2(32.0, 32.0)), sd_seg(p, vec2(32.0, -32.0), vec2(-32.0, 32.0)));
		col += eval_neon_stroke(d, 7.0, glow_str);
	} else if (mode == 5) {
		float arm = side_sign * 28.0;
		float tip = -side_sign * 24.0;
		float d = min(sd_seg(p, vec2(arm, -26.0), vec2(tip, 0.0)), sd_seg(p, vec2(tip, 0.0), vec2(arm, 26.0)));
		col += eval_neon_stroke(d, 7.0, glow_str);
	}
	if (brow_on > 0.5 && mode == 1) {
		vec2 pr = rot2(p, tilt);
		vec2 bp = rot2(pr - vec2(0.0, -hs.y - 20.0), side_sign * brow_tilt);
		float bd = sd_seg(bp, vec2(-34.0, 0.0), vec2(34.0, 0.0));
		col += eval_neon_stroke(bd, 4.6, glow_str * 0.95);
	}
	return col;
}

void fragment() {
	vec2 px = UV * vp_size;
	vec3 c = bg_col;
	c += eval_one(px, c_l, hs_l, tilt_l, -1.0, mode_l);
	c += eval_one(px, c_r, hs_r, tilt_r, 1.0, mode_r);
	COLOR = vec4(clamp(c, vec3(0.0), vec3(1.0)), 1.0);
}
"""

var preset := "EMO / Loona"
var look := Vector2.ZERO  # -1..1 on each axis
var mood := "neutral"
var open := 1.0
var tilt := 0.0
var smile := 0.0
var size := 1.0
var shake := 0.0   # 0..1, how much the eyes tremble
var clock := 0.0
var tween: Tween
var pop_tween: Tween
var smooth_look := Vector2.ZERO
var micro_look := Vector2.ZERO
var micro_target := Vector2.ZERO
var micro_t := 1.8
var eye_pop := Vector2.ONE
var eye_rect: ColorRect
var eye_mat: ShaderMaterial

func _ready() -> void:
	eye_rect = ColorRect.new()
	eye_rect.size = Vector2(512, 384)
	eye_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eye_rect.show_behind_parent = true
	var sh := Shader.new()
	sh.code = LOONA_SHADER
	eye_mat = ShaderMaterial.new()
	eye_mat.shader = sh
	eye_rect.material = eye_mat
	add_child(eye_rect)
	eye_rect.visible = preset != "Classic"

func _mood_table() -> Dictionary:
	return CLASSIC_MOODS if preset == "Classic" else MOODS

func mood_open(m: String) -> float:
	var tbl := _mood_table()
	return float(tbl.get(m, MOODS["neutral"])["open"])

func set_preset(p: String) -> void:
	if not (p in PRESETS):
		return
	preset = p
	if eye_rect:
		eye_rect.visible = preset != "Classic"
	set_mood(mood)
	queue_redraw()

func set_mood(new_mood: String) -> void:
	var changed := mood != new_mood
	mood = new_mood
	var tbl := _mood_table()
	if tween:
		tween.kill()
	tween = create_tween().set_parallel()
	for key in tbl[mood]:
		var tw := tween.tween_property(self, key, tbl[mood][key], 0.2 if preset == "Classic" else 0.22)
		if preset != "Classic":
			tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if changed and preset != "Classic":
		if pop_tween:
			pop_tween.kill()
		eye_pop = Vector2(1.16, 0.84)
		pop_tween = create_tween()
		pop_tween.tween_property(self, "eye_pop", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif preset == "Classic":
		eye_pop = Vector2.ONE

func _process(delta: float) -> void:
	clock += delta
	if preset != "Classic":
		smooth_look = smooth_look.lerp(look, 1.0 - exp(-18.0 * delta))
		micro_t -= delta
		if micro_t <= 0.0:
			micro_t = randf_range(1.6, 3.6)
			micro_target = Vector2(randf_range(-0.07, 0.07), randf_range(-0.05, 0.05)) if mood in ["neutral", "tired", "bored"] else Vector2.ZERO
		micro_look = micro_look.lerp(micro_target, 1.0 - exp(-10.0 * delta))
		_update_shader()
	queue_redraw()

func _eye_centre(side: int, middle: Vector2, active_look: Vector2, idle_float: Vector2) -> Vector2:
	var tremble := Vector2(sin(clock * 57.0 + side * 1.7), cos(clock * 71.0 + side * 0.9)) * shake * 9.0
	var drift := Vector2.ZERO
	if mood == "bored":
		drift.x = sin(clock * 1.2) * 14.0
	elif mood == "suspicious":
		drift.x = sin(clock * 2.0) * 10.0
	elif mood == "laugh":
		drift.y = sin(clock * 28.0) * 5.0
	elif mood == "love":
		drift.y = sin(clock * 7.5) * 4.0
	elif mood == "yawn":
		drift.y = sin(clock * 3.0) * 4.0
	elif mood == "sleepy":
		drift.y = sin(clock * 2.0) * 2.5
	return middle + Vector2(side * 82.0, 0.0) + active_look * Vector2(44.0, 30.0) + idle_float + tremble + drift

func _update_shader() -> void:
	if eye_mat == null:
		return
	var vp := get_viewport_rect().size
	if vp.x < 10.0:
		vp = Vector2(512.0, 384.0)
	var middle := vp / 2.0
	var idle_float := Vector2(0.0, sin(clock * 2.2) * 1.8)
	var active_look := (smooth_look + micro_look).limit_length(1.15)
	var cl := _eye_centre(-1, middle, active_look, idle_float)
	var cr := _eye_centre(1, middle, active_look, idle_float)

	var persp_l := 1.0 - active_look.x * 0.075
	var persp_r := 1.0 + active_look.x * 0.075
	var lid_open := maxf(open, 0.10)
	var blink_stretch := 1.0 + (1.0 - minf(lid_open, 1.0)) * 0.16
	var hs := EYE_HALF * size * Vector2(blink_stretch, lid_open) * eye_pop
	var hs_l := hs * persp_l
	var hs_r := hs * persp_r

	var mode_l := 1
	var mode_r := 1
	var arc_thick := 10.0
	var brow_on := 0.0
	var brow_tilt := 0.0
	var top_lid := 0.0
	var pupil_r := 0.0
	var tilt_l := tilt
	var tilt_r := -tilt
	var glow_str := 1.0 + 0.04 * sin(clock * 2.6)
	var col_rim := RIM_COLOR
	var col_mid := COLOR
	var col_core := CORE_COLOR

	match mood:
		"happy", "laugh":
			mode_l = 2; mode_r = 2; arc_thick = 10.5
		"love":
			mode_l = 2; mode_r = 2; arc_thick = 11.0; glow_str *= 1.12
		"sleepy":
			mode_l = 3; mode_r = 3; arc_thick = 7.5; glow_str = 0.72 + 0.24 * sin(clock * 2.0)
		"yawn":
			mode_l = 3; mode_r = 3; arc_thick = 8.5; glow_str *= 0.92
		"faint":
			mode_l = 4; mode_r = 4
		"squeeze":
			mode_l = 5; mode_r = 5; glow_str *= 1.0 + 0.05 * sin(clock * 18.0)
		"wink":
			mode_l = 2; mode_r = 1; arc_thick = 9.5
		"dizzy", "thinking", "glitch", "dollar":
			mode_l = 0; mode_r = 0
		"angry":
			brow_on = 1.0; brow_tilt = -0.14
		"sad":
			brow_on = 1.0; brow_tilt = 0.08
		"plead":
			brow_on = 1.0; brow_tilt = 0.12
		"cold":
			brow_on = 1.0; brow_tilt = 0.12
			col_mid = ICE; col_rim = Color(0.18, 0.70, 1.0)
		"bored":
			top_lid = 0.42
		"tired":
			top_lid = 0.34; glow_str *= 0.85
		"exhausted":
			glow_str *= 0.65
		"suspicious":
			hs_l = EYE_HALF * size * Vector2(1.06, 0.54) * eye_pop
			hs_r = EYE_HALF * size * Vector2(1.06, 0.34) * eye_pop
			tilt_l = 0.22; tilt_r = -0.22
		"scared":
			pupil_r = 11.0
		"surprised":
			pupil_r = 15.0; glow_str *= 1.15
		"star":
			glow_str *= 1.18

	var cheek := hs.y * 0.16 if (lid_open > 0.72 and not (mood in ["angry", "sad", "scared", "surprised", "suspicious", "bored", "tired", "exhausted", "cold"])) else 0.0
	var rad := clampf(EYE_RADIUS * size * minf(lid_open * 1.35, 1.0), 6.0, 34.0)
	if mood == "suspicious":
		rad = 15.0

	eye_mat.set_shader_parameter("vp_size", vp)
	eye_mat.set_shader_parameter("bg_col", Vector3(DARK.r, DARK.g, DARK.b))
	eye_mat.set_shader_parameter("rim_col", Vector3(col_rim.r, col_rim.g, col_rim.b))
	eye_mat.set_shader_parameter("mid_col", Vector3(col_mid.r, col_mid.g, col_mid.b))
	eye_mat.set_shader_parameter("core_col", Vector3(col_core.r, col_core.g, col_core.b))
	eye_mat.set_shader_parameter("glow_str", glow_str)
	eye_mat.set_shader_parameter("c_l", cl)
	eye_mat.set_shader_parameter("c_r", cr)
	eye_mat.set_shader_parameter("hs_l", hs_l)
	eye_mat.set_shader_parameter("hs_r", hs_r)
	eye_mat.set_shader_parameter("tilt_l", tilt_l)
	eye_mat.set_shader_parameter("tilt_r", tilt_r)
	eye_mat.set_shader_parameter("radius", rad)
	eye_mat.set_shader_parameter("cheek_lift", cheek)
	eye_mat.set_shader_parameter("top_lid", top_lid)
	eye_mat.set_shader_parameter("pupil_r", pupil_r)
	eye_mat.set_shader_parameter("spec_on", 0.0 if (mood in ["tired", "exhausted", "bored", "suspicious"]) or lid_open < 0.4 else 1.0)
	eye_mat.set_shader_parameter("mode_l", mode_l)
	eye_mat.set_shader_parameter("mode_r", mode_r)
	eye_mat.set_shader_parameter("arc_thick", arc_thick)
	eye_mat.set_shader_parameter("brow_on", brow_on)
	eye_mat.set_shader_parameter("brow_tilt", brow_tilt)

func _draw() -> void:
	if preset == "Classic":
		draw_rect(get_viewport_rect(), CLASSIC_DARK)
		var middle := get_viewport_rect().size / 2
		for side in [-1, 1]:
			var tremble := Vector2(sin(clock * 57.0 + side * 1.7), cos(clock * 71.0 + side * 0.9)) * shake * 9.0
			var centre := middle + Vector2(side * 110, 0) + look * Vector2(50, 35) + tremble
			_draw_classic_eye(side, centre)
		return

	var middle := get_viewport_rect().size / 2.0
	var idle_float := Vector2(0.0, sin(clock * 2.2) * 1.8)
	var active_look := (smooth_look + micro_look).limit_length(1.15)
	for side in [-1, 1]:
		var centre := _eye_centre(side, middle, active_look, idle_float)
		_draw_loona_accents(side, centre)

# Foreground glowing accents drawn cleanly over the Loona SDF shader eyes
func _draw_loona_accents(side: int, centre: Vector2) -> void:
	if mood == "dizzy":
		draw_set_transform(centre, clock * 8.0 * side, eye_pop)
		var spiral := PackedVector2Array()
		for i in 64:
			spiral.append(Vector2(cos(i * 0.2), sin(i * 0.2)) * (3.0 + i * 0.8))
		draw_polyline(spiral, Color(COLOR.r, COLOR.g, COLOR.b, 0.24), 16.0, true)
		draw_polyline(spiral, COLOR, 7.0, true)
		draw_polyline(spiral, Color(1.0, 1.0, 1.0, 0.55), 2.5, true)
	elif mood == "thinking":
		draw_set_transform(centre, 0.0, eye_pop)
		for i in 8:
			var a := clock * 6.0 + i * TAU / 8.0
			var fade := float(i) / 8.0
			var col := Color(COLOR.r, COLOR.g, COLOR.b, 0.25 + 0.75 * fade)
			draw_circle(Vector2(cos(a), sin(a)) * 40.0, 8.0 + 9.0 * fade, Color(col.r, col.g, col.b, col.a * 0.30))
			draw_circle(Vector2(cos(a), sin(a)) * 40.0, 4.0 + 7.5 * fade, col)
	elif mood == "glitch":
		draw_set_transform(centre, 0.0, eye_pop)
		var burst := sin(clock * 9.0) > -0.3
		for j in 10:
			var y := -50.0 + j * 10.0
			var edge := absf(y + 5.0)
			var w := 48.0 - maxf(edge - 24.0, 0.0) * 0.85
			var shift := sin(clock * 43.0 + j * 5.7 + side) * (22.0 if j % 3 == 0 else 6.0) if burst else 0.0
			var col := PINK if (burst and j % 4 == 1) else COLOR
			draw_rect(Rect2(-w + shift, y, 2.0 * w, 9.0), col)
	elif mood == "dollar":
		draw_set_transform(centre, 0.0, eye_pop * (1.0 + 0.07 * sin(clock * 10.0)))
		draw_circle(Vector2.ZERO, 62.0, Color(GOLD.r, GOLD.g, GOLD.b, 0.20))
		draw_circle(Vector2.ZERO, 50.0, GOLD)
		draw_string(ThemeDB.fallback_font, Vector2(-26.0, 32.0), "$", HORIZONTAL_ALIGNMENT_CENTER, 52.0, 92, DARK)
	elif mood == "love":
		var blush_a := 0.74 + 0.18 * sin(clock * 6.0)
		var blush_col := Color(PINK.r, PINK.g, PINK.b, blush_a)
		draw_set_transform(centre + Vector2(side * 24.0, 38.0))
		draw_line(Vector2(-16.0, 0.0), Vector2(16.0, 0.0), Color(PINK.r, PINK.g, PINK.b, blush_a * 0.30), 30.0, true)
		draw_line(Vector2(-16.0, 0.0), Vector2(16.0, 0.0), blush_col, 20.0, true)
		draw_circle(Vector2(-16.0, 0.0), 10.0, blush_col)
		draw_circle(Vector2(16.0, 0.0), 10.0, blush_col)
		var sp := 0.65 + 0.35 * sin(clock * 10.0 + side)
		var sc := Color(1.0, 1.0, 1.0, 0.95 * sp)
		draw_set_transform(centre + Vector2(-side * 38.0, -44.0), clock * 1.8 * side, Vector2.ONE * sp)
		draw_line(Vector2(-14.0, 0.0), Vector2(14.0, 0.0), sc, 5.0, true)
		draw_line(Vector2(0.0, -14.0), Vector2(0.0, 14.0), sc, 5.0, true)
		draw_circle(Vector2.ZERO, 4.5, sc)
		var phase := fmod(clock * 0.75 + (0.45 if side == 1 else 0.0), 1.0)
		var alpha := sin(phase * PI)
		var hc := Color(PINK.r, PINK.g, PINK.b, 0.95 * alpha)
		var hp := Vector2(side * 46.0 + sin(phase * TAU) * 7.0, -34.0 - phase * 48.0)
		var r := 12.0
		draw_set_transform(centre + hp, 0.0, Vector2.ONE * (0.85 + 0.2 * alpha))
		draw_circle(Vector2(-r * 0.56, 0.0), r, hc)
		draw_circle(Vector2(r * 0.56, 0.0), r, hc)
		draw_colored_polygon(PackedVector2Array([Vector2(-r * 1.48, r * 0.32), Vector2(r * 1.48, r * 0.32), Vector2(0.0, r * 1.75)]), hc)
	elif mood == "star":
		var sp := 0.85 + 0.18 * sin(clock * 9.0 + side)
		draw_set_transform(centre, clock * 1.5 * side, Vector2.ONE * sp * eye_pop)
		draw_line(Vector2(-22.0, 0.0), Vector2(22.0, 0.0), Color.WHITE, 7.0, true)
		draw_line(Vector2(0.0, -22.0), Vector2(0.0, 22.0), Color.WHITE, 7.0, true)
		draw_circle(Vector2.ZERO, 7.5, Color.WHITE)
	elif mood == "plead":
		draw_set_transform(centre, -side * tilt, eye_pop)
		draw_circle(Vector2(-22.0, -24.0), 15.0, Color.WHITE)
		draw_circle(Vector2(18.0, 18.0), 7.5, Color.WHITE)
	elif mood == "shy":
		draw_set_transform(centre, -side * tilt, eye_pop)
		draw_circle(Vector2(-14.0, -16.0), 10.0, Color.WHITE)
		for n in 3:
			draw_line(Vector2(-38.0 + n * 20.0, 68.0), Vector2(-28.0 + n * 20.0, 52.0), PINK, 7.0, true)
	elif mood == "laugh":
		draw_set_transform(Vector2.ZERO)
		var joy := fmod(clock * 1.5, 1.0)
		draw_circle(centre + Vector2(side * 54.0, 12.0 + joy * 48.0), 8.0 * (1.0 - joy * 0.4), Color(0.65, 0.94, 1.0, 1.0 - joy))
	elif mood == "sad" and side == 1:
		draw_set_transform(Vector2.ZERO)
		var drop := fmod(clock * 0.7, 1.0)
		draw_circle(centre + Vector2(36.0, 42.0 + drop * 62.0), 8.5 * (1.0 - drop * 0.35), Color(0.60, 0.92, 1.0, 1.0 - drop))
	draw_set_transform(Vector2.ZERO)

# ---- Classic circle + custom EMO love eyes (preserved verbatim)
func _draw_classic_smile_eye(centre: Vector2) -> void:
	draw_set_transform(centre)
	draw_arc(Vector2.ZERO, 50, PI, TAU, 32, CLASSIC_COLOR, 24, true)

func _draw_classic_eye(side: int, centre: Vector2) -> void:
	if mood == "dizzy":
		draw_set_transform(centre, clock * 8.0 * side)
		var spiral := PackedVector2Array()
		for i in 64:
			spiral.append(Vector2(cos(i * 0.2), sin(i * 0.2)) * (3.0 + i * 0.8))
		draw_polyline(spiral, CLASSIC_COLOR, 7.0, true)
		return
	if mood == "love":
		var bob := sin(clock * 7.5) * 4.0
		var c := centre + Vector2(0.0, bob)
		draw_set_transform(c, side * 0.1)
		draw_arc(Vector2(0.0, 10.0), 48.0, PI + 0.12, TAU - 0.12, 36, CLASSIC_COLOR, 26.0, true)
		draw_circle(Vector2(cos(PI + 0.12), sin(PI + 0.12)) * 48.0 + Vector2(0.0, 10.0), 13.0, CLASSIC_COLOR)
		draw_circle(Vector2(cos(TAU - 0.12), sin(TAU - 0.12)) * 48.0 + Vector2(0.0, 10.0), 13.0, CLASSIC_COLOR)
		var blush_a := 0.72 + 0.18 * sin(clock * 6.0)
		var blush_col := Color(PINK.r, PINK.g, PINK.b, blush_a)
		draw_set_transform(c + Vector2(side * 24.0, 38.0))
		draw_line(Vector2(-16.0, 0.0), Vector2(16.0, 0.0), blush_col, 20.0, true)
		draw_circle(Vector2(-16.0, 0.0), 10.0, blush_col)
		draw_circle(Vector2(16.0, 0.0), 10.0, blush_col)
		var sp := 0.65 + 0.35 * sin(clock * 10.0 + side)
		var sc := Color(1.0, 1.0, 1.0, 0.95 * sp)
		draw_set_transform(c + Vector2(-side * 38.0, -44.0), clock * 1.8 * side, Vector2.ONE * sp)
		draw_line(Vector2(-14.0, 0.0), Vector2(14.0, 0.0), sc, 5.0, true)
		draw_line(Vector2(0.0, -14.0), Vector2(0.0, 14.0), sc, 5.0, true)
		draw_circle(Vector2.ZERO, 4.5, sc)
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
	if mood == "squeeze":
		draw_set_transform(centre)
		var arm := side * 28.0
		var tip := -side * 24.0
		draw_polyline(PackedVector2Array([Vector2(arm, -26), Vector2(tip, 0), Vector2(arm, 26)]), CLASSIC_COLOR, 14.0, true)
		for p in [Vector2(arm, -26), Vector2(tip, 0), Vector2(arm, 26)]:
			draw_circle(p, 7.0, CLASSIC_COLOR)
		return
	if mood == "yawn":
		draw_set_transform(centre + Vector2(0, -10 + sin(clock * 3.0) * 4.0))
		draw_arc(Vector2.ZERO, 46, 0.2, PI - 0.2, 24, CLASSIC_COLOR, 20, true)
		return
	if mood == "bored":
		draw_set_transform(centre)
		draw_circle(Vector2.ZERO, 55, CLASSIC_COLOR)
		draw_rect(Rect2(-60, -60, 120, 64), CLASSIC_DARK)
		return
	if mood == "suspicious":
		draw_set_transform(centre)
		draw_circle(Vector2.ZERO, 55, CLASSIC_COLOR)
		var lid := 70.0 if side == 1 else 28.0
		draw_set_transform(centre, -side * 0.28)
		draw_rect(Rect2(-70, -70, 140, lid), CLASSIC_DARK)
		return
	if mood == "laugh":
		draw_set_transform(centre + Vector2(0, sin(clock * 30.0) * 5.0))
		draw_arc(Vector2.ZERO, 50, PI, TAU, 32, CLASSIC_COLOR, 24, true)
		var joy := fmod(clock * 1.5, 1.0)
		draw_circle(Vector2(side * 52, 14 + joy * 50), 8.0 * (1.0 - joy * 0.4), Color(0.6, 0.88, 1.0, 1.0 - joy))
		return
	if mood == "thinking":
		draw_set_transform(centre)
		for i in 8:
			var a := clock * 6.0 + i * TAU / 8.0
			var fade := float(i) / 8.0
			draw_circle(Vector2(cos(a), sin(a)) * 40.0, 4.0 + 8.0 * fade, Color(CLASSIC_COLOR.r, CLASSIC_COLOR.g, CLASSIC_COLOR.b, 0.25 + 0.75 * fade))
		return
	if mood == "glitch":
		draw_set_transform(centre)
		var burst := sin(clock * 9.0) > -0.3
		for j in 11:
			var y := -55.0 + j * 10.0
			var w := sqrt(maxf(3025.0 - (y + 5.0) * (y + 5.0), 0.0))
			var shift := sin(clock * 43.0 + j * 5.7 + side) * (22.0 if j % 3 == 0 else 6.0) if burst else 0.0
			var col := Color(1.0, 0.38, 0.58) if (burst and j % 4 == 1) else CLASSIC_COLOR
			draw_rect(Rect2(-w + shift, y, 2.0 * w, 10.0), col)
		return
	if mood == "dollar":
		draw_set_transform(centre, 0.0, Vector2.ONE * (1.0 + 0.08 * sin(clock * 10.0)))
		draw_circle(Vector2.ZERO, 55, Color(1.0, 0.88, 0.35))
		draw_string(ThemeDB.fallback_font, Vector2(-26, 32), "$", HORIZONTAL_ALIGNMENT_CENTER, 52, 96, CLASSIC_DARK)
		return
	if mood == "faint":
		draw_set_transform(centre)
		draw_line(Vector2(-34, -34), Vector2(34, 34), CLASSIC_COLOR, 14.0, true)
		draw_line(Vector2(34, -34), Vector2(-34, 34), CLASSIC_COLOR, 14.0, true)
		return
	if mood == "shy":
		draw_set_transform(centre)
		draw_circle(Vector2.ZERO, 41, CLASSIC_COLOR)
		draw_circle(Vector2(-14, -14), 11, Color.WHITE)
		for n in 3:
			draw_line(Vector2(-44 + n * 22, 72), Vector2(-32 + n * 22, 54), Color(1.0, 0.38, 0.58), 7.0, true)
		return
	if mood == "wink" and side == -1:
		_draw_classic_smile_eye(centre)
		return
	if smile > 0.5:
		_draw_classic_smile_eye(centre)
		return
	draw_set_transform(centre, -side * tilt, Vector2(1, maxf(open, 0.08)))
	draw_circle(Vector2.ZERO, 55 * size, CLASSIC_COLOR)
	if size > 1.1 and mood == "plead":
		draw_circle(Vector2(-22, -24), 17, Color.WHITE)
		draw_circle(Vector2(20, 18), 8, Color.WHITE)
	if mood == "scared":
		draw_circle(Vector2.ZERO, 13, CLASSIC_DARK)
	if mood == "surprised":
		draw_circle(Vector2.ZERO, 18, CLASSIC_DARK)
	if mood == "sad" and side == 1:
		draw_set_transform(Vector2.ZERO)
		var drop := fmod(clock * 0.7, 1.0)
		draw_circle(centre + Vector2(28, 52 + drop * 70), 9.0 * (1.0 - drop * 0.5), Color(0.6, 0.88, 1.0, 1.0 - drop))
