extends Node2D
# 2D props rendered over the pet or monitor: food, file snacks, popcorn, ball, bubbles, rain/snow + umbrella, and Iron Suit VFX.
const GROUND := 381.0   # the floor, where the robot's feet are
var kind := ""
var t := 0.0
var ball_pos := Vector2.ZERO
var ball_vel := Vector2.ZERO
var ball_angle := 0.0
var steering := false    # the ball rolls gently towards steer_to
var steer_to := Vector2.ZERO
var bubbles: Array = []
var specks: Array = []   # rain drops or snow flakes: [x, y, speed, seed]
var umbrella := 0.0
var umbrella_target := 0.0
var food_item := ""
var food_colour := Color.WHITE
var food_topping := ""
const FOOD_EAT_START := 1.0   # seconds into the eat animation before the first bite / sip
const FOOD_EAT_LEN := 1.8     # seconds it takes to eat
# how big each food is drawn when he holds it, and which point of the drawing sits in his hands
const FOOD_FIT := {"watermelon": 0.7, "apple": 0.85, "orange": 0.9, "cola": 0.75, "milkshake": 0.75}
const FOOD_CENTRE := {"watermelon": Vector2(0, 0), "apple": Vector2(0, 0), "orange": Vector2(0, 0), "cola": Vector2(0, 8), "milkshake": Vector2(0, 12)}
var food_spot := Vector2(200.0, 280.0)   # set every frame from the snack bone
var food_scale := 0.0
var food_time := 0.0
# ---- iron suit nitro/afterburner jet shaders, ribbons, wakes, repulsor beams & impacts
const NITRO_THRUSTER_SHADER := """
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform float u_time = 0.0;
uniform float u_thrust = 0.6;
uniform float u_seed = 0.0;
uniform vec4 u_core_col : source_color = vec4(0.55, 0.94, 1.0, 1.0);
uniform vec4 u_outer_col : source_color = vec4(1.0, 0.48, 0.10, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	float u = UV.x;
	float v = (UV.y - 0.5) * 2.0;
	float pwr = clamp(u_thrust, 0.15, 1.6);

	float flow = u * 5.0 - u_time * (22.0 + pwr * 14.0) + u_seed * 6.3;
	float turb = vnoise(vec2(flow, v * 3.5 + u_seed)) * 0.65 + vnoise(vec2(flow * 2.1, v * 7.0)) * 0.35;

	// Jet nozzle profile: wide nitro core through the shock diamonds, then feathers out
	float width = mix(0.48, 0.32, smoothstep(0.0, 0.72, u)) * (1.0 - 0.50 * smoothstep(0.55, 1.0, u));
	width *= (0.90 + 0.22 * turb);
	float vd = abs(v + (turb - 0.5) * 0.16 * smoothstep(0.18, 0.95, u));

	// Soft outer plasma halo + inner jet stream
	float halo = exp(-(vd * vd) / max(0.018, width * width * 1.5)) * smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(0.32, 1.0, u));
	float jet = smoothstep(width, width * 0.14, vd) * smoothstep(0.0, 0.04, u) * (1.0 - smoothstep(0.28, 0.98, u));

	// Authentic Mach shock diamonds along the jet axis
	float cell = fract(u * (3.6 + pwr * 1.1) - u_time * 2.4);
	float diamond = 1.0 - smoothstep(0.0, 0.46, abs(cell - 0.5) * 1.5 + abs(v) / max(0.10, width * 0.72));
	float shock = pow(max(0.0, diamond), 1.45) * smoothstep(0.02, 0.10, u) * (1.0 - smoothstep(0.25, 0.85, u));

	// Bright nozzle ignition cap
	float nozzle = exp(-(u * u) / 0.012) * exp(-(v * v) / 0.12);

	vec3 col = mix(u_outer_col.rgb, u_core_col.rgb, clamp(jet * 0.65 + shock * 0.85 + nozzle * 0.9, 0.0, 1.0));
	col = mix(col, vec3(1.0), clamp(shock * 0.75 + nozzle * 0.85, 0.0, 0.95));

	float edge_v = 1.0 - smoothstep(0.68, 1.0, abs(v));
	float edge_u = smoothstep(0.0, 0.03, u) * (1.0 - smoothstep(0.75, 1.0, u));
	float intensity = clamp(halo * 0.55 + jet * 0.75 + shock * 0.95 + nozzle * 0.9, 0.0, 1.0) * edge_v * edge_u;
	float alpha = intensity * clamp(0.45 + 0.55 * pwr, 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
"""

const MEGA_BEAM_SHADER := """
shader_type canvas_item;
render_mode unshaded;

uniform float u_time = 0.0;
uniform float u_prog = 0.5;
uniform float u_aspect = 4.0;
uniform vec4 u_core_col : source_color = vec4(0.55, 0.94, 1.0, 1.0);
uniform vec4 u_outer_col : source_color = vec4(1.0, 0.48, 0.10, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	float u = UV.x;
	float v = (UV.y - 0.5) * 2.0;

	// Envelope: explosive snap-on, sustained roar, crisp taper
	float env_in = smoothstep(0.0, 0.07, u_prog);
	float env_out = 1.0 - smoothstep(0.80, 1.0, u_prog);
	float env = env_in * env_out;

	// Beam span lies in [0.14 .. 0.86] so muzzle & impact flares decay strictly to 0 before rect edges
	float bu = clamp((u - 0.14) / 0.72, 0.0, 1.0);
	float beam_mask = smoothstep(0.08, 0.15, u) * (1.0 - smoothstep(0.85, 0.92, u));
	float flare_mask = smoothstep(0.01, 0.08, u) * (1.0 - smoothstep(0.92, 0.99, u));

	float flow = bu * 11.0 - u_time * 30.0;
	float n1 = vnoise(vec2(flow, v * 3.2 + u_time * 4.5));
	float n2 = vnoise(vec2(flow * 2.4, v * 6.5 - u_time * 8.0));
	float turb = n1 * 0.65 + n2 * 0.35;

	float pulse = 1.0 + 0.16 * sin(bu * 18.0 - u_time * 38.0) + 0.10 * sin(u_time * 54.0);
	float width = (0.28 + 0.12 * bu) * env * pulse * (0.85 + 0.30 * turb);
	float vd = abs(v + (turb - 0.5) * 0.12 * env);

	float core = exp(-(vd * vd) / max(0.002, width * width * 0.10));
	float inner = smoothstep(width * 0.54, width * 0.08, vd);
	float sheath = pow(exp(-(vd * vd) / max(0.008, width * width * 0.72)), 1.3);

	// Dual counter-rotating helical plasma ribbons
	float h1 = sin(bu * 26.0 - u_time * 36.0) * width * 0.62;
	float h2 = sin(bu * 20.0 - u_time * 28.0 + 2.4) * width * 0.50;
	float helix = exp(-pow((v - h1) / max(0.04, width * 0.16), 2.0))
	            + exp(-pow((v - h2) / max(0.04, width * 0.16), 2.0));

	// Compact muzzle flare (u=0.14) and impact plasma corona (u=0.86)
	vec2 pm = vec2((u - 0.14) * u_aspect, v);
	vec2 ph = vec2((u - 0.86) * u_aspect, v);
	float muzzle = exp(-dot(pm, pm) * 4.8) * 1.15;
	float impact = exp(-dot(ph, ph) * 3.2) * (1.30 + 0.25 * sin(u_time * 42.0));

	vec3 beam_rim = u_core_col.rgb * vec3(0.22, 0.56, 1.0);
	vec3 col = mix(beam_rim, u_core_col.rgb, clamp(sheath * 0.45 + inner * 0.85 + helix * 0.70, 0.0, 1.0));
	col = mix(col, vec3(1.0), clamp(core * 1.15 + muzzle * 0.75 + impact * 0.70, 0.0, 1.0));

	float edge_v = 1.0 - smoothstep(0.42, 0.92, abs(v));
	float beam_a = clamp(sheath * 0.58 + inner * 0.90 + core + helix * 0.50, 0.0, 1.0) * beam_mask;
	float flare_a = clamp((muzzle + impact) * 0.85, 0.0, 1.0) * flare_mask;
	float raw_a = clamp(beam_a + flare_a, 0.0, 1.0) * env * edge_v;
	float alpha = clamp((raw_a - 0.018) / 0.982, 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
"""

const BLAST_FIREBALL_SHADER := """
shader_type canvas_item;
render_mode unshaded;

uniform float u_time = 0.0;
uniform float u_prog = 0.0;
uniform float u_seed = 0.0;
uniform float u_intensity = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.07 + vec2(17.3, 9.1);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);

	// Outwardly advecting, domain-warped billowing Cartesian turbulence (zero radial slices)
	vec2 dir = (r > 0.001) ? (p / r) : vec2(0.0, -1.0);
	vec2 flow = p * 3.1 - dir * (u_prog * 2.4) + vec2(u_seed * 3.7, -u_prog * 0.8 + u_seed * 1.9);
	vec2 warp = vec2(fbm(flow + vec2(1.4, 2.8)), fbm(flow + vec2(5.2, 1.3)));
	float billow = fbm(flow + warp * 1.55 + vec2(0.0, u_time * 1.6));
	float detail = fbm(p * 7.2 - dir * (u_prog * 4.0) + warp * 1.2 + u_seed);

	// Expanding multi-lobed cloud radius
	float rad = mix(0.18, 0.84, pow(u_prog, 0.48));
	float sdf = r - rad * (0.64 + 0.54 * billow);
	float cloud = smoothstep(0.18, -0.22, sdf) * (1.0 - smoothstep(0.46, 1.0, u_prog));
	float fire_mask = smoothstep(0.32, 0.72, billow * 0.7 + detail * 0.45 - r * 0.38) * cloud;
	float core = exp(-(r * r) / max(0.015, mix(0.16, 0.025, u_prog))) * (0.65 + 0.55 * detail) * (1.0 - smoothstep(0.15, 0.62, u_prog));

	// Crisp thin expanding pressure shockwave ring
	float ring_r = mix(0.10, 0.94, pow(u_prog, 0.62));
	float ring = exp(-pow((r - ring_r) / 0.028, 2.0)) * (1.0 - smoothstep(0.12, 0.82, u_prog));

	// Dark billowing smoke outer cloud -> deep crimson -> fiery orange -> incandescent white-gold core
	vec3 c_smoke = vec3(0.14, 0.11, 0.11);
	vec3 c_soot  = vec3(0.34, 0.12, 0.05);
	vec3 c_red   = vec3(0.95, 0.22, 0.03);
	vec3 c_org   = vec3(1.0, 0.54, 0.08);
	vec3 c_hot   = vec3(1.0, 0.96, 0.74);

	vec3 col = mix(c_smoke, c_soot, smoothstep(0.15, 0.55, detail));
	col = mix(col, c_red, smoothstep(0.10, 0.55, fire_mask));
	col = mix(col, c_org, smoothstep(0.40, 0.85, fire_mask + detail * 0.25));
	col = mix(col, c_hot, clamp(core * 1.1 + ring * 0.75, 0.0, 1.0));

	float edge = 1.0 - smoothstep(0.68, 0.95, r);
	float raw_a = (cloud * 0.94 + core + ring * 0.85) * edge * min(u_intensity, 1.35);
	float alpha = clamp((raw_a - 0.018) / 0.982, 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
"""

const FIRE_PLUME_SHADER := """
shader_type canvas_item;
render_mode unshaded;

uniform float u_time = 0.0;
uniform float u_prog = 0.0;
uniform float u_seed = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	// Taper upward along -y (local top) with turbulent licking flames
	float ny = p.y * 0.85 + 0.15;
	float sway = sin(p.y * 4.0 - u_time * 16.0 + u_seed) * 0.14 * (0.5 - p.y * 0.5);
	float n1 = vnoise(vec2(p.x * 3.5 + u_seed, p.y * 3.5 + u_time * 9.0));
	float n2 = vnoise(vec2(p.x * 7.0 - u_seed, p.y * 7.0 + u_time * 14.0));
	float turb = n1 * 0.65 + n2 * 0.35;

	float width = mix(0.62, 0.18, clamp((0.7 - p.y) / 1.4, 0.0, 1.0));
	float d = length(vec2((p.x + sway) / max(width, 0.12), ny)) - (0.48 + 0.44 * turb);
	float flame = smoothstep(0.18, -0.22, d);
	float hot = exp(-dot(vec2(p.x + sway, p.y - 0.12), vec2(p.x + sway, p.y - 0.12)) * 5.2);

	float life = (1.0 - smoothstep(0.25, 1.0, u_prog)) * smoothstep(0.0, 0.08, u_prog);
	float edge = 1.0 - smoothstep(0.65, 0.96, length(p));
	float raw_a = (flame * 0.88 + hot * 0.9) * life * edge;
	float alpha = clamp((raw_a - 0.02) / 0.98, 0.0, 1.0);

	vec3 c_smoke = vec3(0.26, 0.06, 0.02);
	vec3 c_red = vec3(0.98, 0.24, 0.03);
	vec3 c_org = vec3(1.0, 0.58, 0.08);
	vec3 c_hot = vec3(1.0, 0.95, 0.65);

	vec3 col = mix(c_smoke, c_red, smoothstep(0.0, 0.4, flame));
	col = mix(col, c_org, clamp(flame * 0.8 + turb * 0.35, 0.0, 1.0));
	col = mix(col, c_hot, clamp(hot * 0.95, 0.0, 1.0));
	COLOR = vec4(col, alpha);
}
"""

var suit_core_col := Color(0.55, 0.94, 1.0)
var suit_outer_col := Color(1.0, 0.48, 0.10)
var suit_jets: Array = []          # [pos, back_dir, power, tag]
var suit_trails: Array = []        # [from, to, age, max_age, width]
var suit_prev_nozzle: Dictionary = {}
var suit_charges: Array = []       # [pos, power]
var suit_beams: Array = []         # [from, to, age, max_age]
var suit_wakes: Array = []         # [pos, dir, age, max_age, rad]
var suit_impacts: Array = []       # [pos, age, max_age, cracks, seed]
var suit_sparks: Array = []        # [pos, vel, age, max_age, size]
var suit_rings: Array = []         # [pos, age, max_age]
var suit_smokes: Array = []        # [pos, vel, age, max_age, rad]
var suit_flames: Array = []        # [pos, vel, age, max_age, rad, seed]
var suit_debris: Array = []        # [pos, vel, rot, rot_vel, age, max_age, size, bounce_y]
var suit_slashes: Array = []       # [pos, dir, age, max_age, rad]
var suit_mega_beams: Array = []    # [from, to, age, max_age, width]
var suit_blasts: Array = []        # [pos, age, max_age, rad, intensity, seed]
var enemy_bolts: Array = []        # [pos, vel, age, max_age]
var _thruster_shader: Shader
var _mega_beam_shader: Shader
var _blast_shader: Shader
var _fire_shader: Shader
var _suit_jet_layer: Node2D
var _suit_top_layer: Node2D
var _suit_jet_rects: Array = []
var _mega_beam_rects: Array = []
var _blast_rects: Array = []
var _fire_rects: Array = []

func _ensure_suit_layers() -> void:
	if _thruster_shader == null:
		_thruster_shader = Shader.new()
		_thruster_shader.code = NITRO_THRUSTER_SHADER
	if _mega_beam_shader == null:
		_mega_beam_shader = Shader.new()
		_mega_beam_shader.code = MEGA_BEAM_SHADER
	if _blast_shader == null:
		_blast_shader = Shader.new()
		_blast_shader.code = BLAST_FIREBALL_SHADER
	if _fire_shader == null:
		_fire_shader = Shader.new()
		_fire_shader.code = FIRE_PLUME_SHADER
	if _suit_jet_layer == null:
		_suit_jet_layer = Node2D.new()
		_suit_jet_layer.z_index = 1
		add_child(_suit_jet_layer)
	if _suit_top_layer == null:
		_suit_top_layer = Node2D.new()
		_suit_top_layer.z_index = 2
		_suit_top_layer.draw.connect(draw_suit_top)
		add_child(_suit_top_layer)

func start(new_kind: String) -> void:
	stop()
	kind = new_kind
	t = 0.0
	visible = true
	if kind == "suit":
		_ensure_suit_layers()
	elif kind == "rain" or kind == "snow":
		var count := 70 if kind == "rain" else 45
		for i in count:
			var speed := randf_range(520.0, 700.0) if kind == "rain" else randf_range(35.0, 70.0)
			specks.append([randf_range(0.0, 400.0), randf_range(-100.0, GROUND), speed, randf_range(0.0, TAU)])

func stop() -> void:
	kind = ""
	visible = false
	bubbles.clear()
	specks.clear()
	umbrella = 0.0
	umbrella_target = 0.0
	steering = false
	suit_jets.clear()
	suit_trails.clear()
	suit_prev_nozzle.clear()
	suit_charges.clear()
	suit_beams.clear()
	suit_wakes.clear()
	suit_impacts.clear()
	suit_sparks.clear()
	suit_rings.clear()
	suit_smokes.clear()
	suit_flames.clear()
	suit_debris.clear()
	suit_slashes.clear()
	suit_mega_beams.clear()
	suit_blasts.clear()
	enemy_bolts.clear()
	for jr in _suit_jet_rects:
		(jr as ColorRect).visible = false
	for br in _mega_beam_rects:
		(br as ColorRect).visible = false
	for fr in _blast_rects:
		(fr as ColorRect).visible = false
	for flr in _fire_rects:
		(flr as ColorRect).visible = false
	if _suit_top_layer:
		_suit_top_layer.queue_redraw()
	modulate = Color.WHITE
	queue_redraw()

func _process(delta: float) -> void:
	if kind == "":
		return
	t += delta
	umbrella = move_toward(umbrella, umbrella_target, delta * 2.5)
	match kind:
		"ball":
			step_ball(delta)
		"bubbles":
			step_bubbles(delta)
		"rain", "snow":
			step_specks(delta)
		"popcorn":
			step_popcorn(delta)
		"suit":
			step_suit(delta)
		"food", "file_snack":
			pass   # position and size come from the snack bone (see update_food_spot)
	queue_redraw()

# ---- popcorn bucket (watching a video together)
var pop_side := 1       # side the video is on; the bucket sits on the other side of him
var pop_sit := false    # lowered mouth height when he is sitting instead of standing
var bite_t := -1.0      # seconds since the last handful was taken (-1 = none)
const HEAP := [Vector3(-14, -6, 8), Vector3(0, -10, 9), Vector3(14, -6, 8), Vector3(-7, -17, 8), Vector3(8, -17, 7.5),
		Vector3(0, -25, 7), Vector3(-19, -1, 6), Vector3(19, -1, 6), Vector3(-1, -3, 8)]

func start_popcorn(side: int, sit := false) -> void:
	stop()
	kind = "popcorn"
	pop_side = side
	pop_sit = sit
	t = 0.0
	bite_t = -1.0
	visible = true

func bite() -> void:
	bite_t = 0.0

func step_popcorn(delta: float) -> void:
	if bite_t >= 0.0:
		bite_t += delta
		if bite_t > 2.0:
			bite_t = -1.0

func puff(p: Vector2, r: float) -> void:
	draw_circle(p, r, Color(1.0, 0.96, 0.84))
	draw_circle(p + Vector2(-r * 0.35, -r * 0.3), r * 0.55, Color(1.0, 1.0, 0.95))
	draw_circle(p + Vector2(r * 0.4, r * 0.35), r * 0.4, Color(1.0, 0.85, 0.48))

func draw_popcorn() -> void:
	var pop := clampf(t / 0.35, 0.0, 1.0)
	var s := maxf((1.0 + 0.15 * sin(pop * PI)) * pop, 0.01)
	var base := Vector2(200.0 + pop_side * 108.0, 350.0)   # on the floor in front of him, on the video side, clear of his back
	var wobble := sin(bite_t * 30.0) * 0.06 if (bite_t >= 0.0 and bite_t < 0.5) else 0.0
	draw_set_transform(base, wobble, Vector2(s, s))
	for h in HEAP:
		puff(Vector2(h.x, h.y), h.z)
	# red and white striped bucket
	for i in 5:
		var x0 := lerpf(-22.0, 22.0, i / 5.0)
		var x1 := lerpf(-22.0, 22.0, (i + 1) / 5.0)
		var b0 := lerpf(-17.0, 17.0, i / 5.0)
		var b1 := lerpf(-17.0, 17.0, (i + 1) / 5.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(b1, 26), Vector2(b0, 26)]),
				Color(0.88, 0.12, 0.18) if i % 2 == 0 else Color(1.0, 0.97, 0.95))
	draw_rect(Rect2(-24, -3, 48, 5), Color(0.8, 0.08, 0.14))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var mouth_y := 236.0 if pop_sit else 210.0
	if bite_t >= 0.0 and bite_t < 0.7:   # a piece flies up to his mouth
		var k := bite_t / 0.7
		var start_pt := base + Vector2(0.0, -20.0)
		# flies to his far side (his mouth is turned away from you) and shrinks out of sight
		puff(start_pt.lerp(Vector2(200.0 + pop_side * 52.0, mouth_y), k) + Vector2(0.0, -45.0 * sin(k * PI)), 7.0 * (1.0 - 0.9 * k * k))
	if bite_t >= 0.6 and bite_t < 1.6:   # a few crumbs fall
		var fall := bite_t - 0.6
		for i in 3:
			draw_circle(Vector2(200.0 + pop_side * (60.0 + i * 8.0), mouth_y + 16.0 + fall * 70.0 + fall * fall * 20.0 * (i + 1)), 2.0, Color(1.0, 0.9, 0.5, 1.0 - fall))

func start_file_snack() -> void:
	stop()
	kind = "file_snack"
	food_item = "file_snack"
	t = 0.0
	food_scale = 0.0
	visible = true

func draw_file_snack() -> void:
	if food_scale < 0.02:
		return
	var s := food_scale * 0.9
	draw_set_transform(food_spot, 0.0, Vector2(s, s))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-18, -22), Vector2(8, -22), Vector2(18, -12), Vector2(18, 22), Vector2(-18, 22),
	]), Color(0.95, 0.97, 1.0))
	draw_colored_polygon(PackedVector2Array([
		Vector2(8, -22), Vector2(18, -12), Vector2(8, -12),
	]), Color(0.72, 0.82, 0.96))
	draw_polyline(PackedVector2Array([
		Vector2(-18, -22), Vector2(8, -22), Vector2(18, -12), Vector2(18, 22), Vector2(-18, 22), Vector2(-18, -22),
	]), Color(0.28, 0.45, 0.72), 2.0, true)
	for y in [-6, 2, 10]:
		draw_line(Vector2(-11, y), Vector2(11 if y < 10 else 4, y), Color(0.27, 0.71, 1.0), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ---- food: fruit, cold drink, milkshake
func start_food(item: String, colour: Color, topping := "") -> void:
	stop()
	kind = "food"
	food_item = item
	food_colour = colour
	food_topping = topping
	t = 0.0
	visible = true

func half_disc(r: float, offset := Vector2.ZERO, top := false) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 25:
		var a := PI * i / 24.0 + (PI if top else 0.0)
		pts.append(offset + Vector2(cos(a), sin(a)) * r)
	return pts

func draw_food() -> void:
	if food_scale < 0.02:
		return
	var eaten := clampf((food_time - FOOD_EAT_START) / FOOD_EAT_LEN, 0.0, 1.0)
	var left := 1.0 - eaten
	var fit: float = FOOD_FIT[food_item] * food_scale
	var centre: Vector2 = FOOD_CENTRE[food_item]
	draw_set_transform(food_spot - centre * fit, 0.0, Vector2(fit, fit))
	match food_item:
		"watermelon":
			draw_watermelon()
		"apple":
			draw_apple()
		"orange":
			draw_orange()
		"cola":
			draw_cola(left)
		"milkshake":
			draw_milkshake(left)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func draw_watermelon() -> void:
	var o := Vector2(0, -12)
	draw_colored_polygon(half_disc(36.0, o), Color(0.12, 0.45, 0.2))      # green rind
	draw_colored_polygon(half_disc(32.0, o), Color(0.88, 0.95, 0.75))     # pale band
	draw_colored_polygon(half_disc(28.0, o), Color(0.96, 0.27, 0.32))     # red flesh
	draw_line(o + Vector2(-28, 1), o + Vector2(28, 1), Color(1.0, 0.55, 0.6), 2.0)
	for sp in [Vector2(-14, 8), Vector2(0, 14), Vector2(14, 8), Vector2(-7, 1), Vector2(7, 1), Vector2(0, 5)]:
		draw_circle(o + sp + Vector2(0, 3), 2.6, Color(0.1, 0.07, 0.07))

func draw_apple() -> void:
	draw_circle(Vector2(-7, 2), 19.0, Color(0.86, 0.12, 0.16))
	draw_circle(Vector2(7, 2), 19.0, Color(0.86, 0.12, 0.16))
	draw_circle(Vector2(0, 7), 17.0, Color(0.78, 0.09, 0.14))
	draw_circle(Vector2(-10, -5), 5.0, Color(1, 1, 1, 0.35))
	draw_line(Vector2(0, -13), Vector2(3, -27), Color(0.4, 0.25, 0.1), 3.5)
	draw_colored_polygon(PackedVector2Array([Vector2(4, -22), Vector2(19, -30), Vector2(14, -16)]), Color(0.3, 0.7, 0.25))

func draw_orange() -> void:
	draw_circle(Vector2.ZERO, 25.0, Color(1.0, 0.56, 0.05))
	for i in 14:
		var a := i * 2.4
		var r := 6.0 + (i % 4) * 4.5
		draw_circle(Vector2(cos(a), sin(a)) * r, 1.4, Color(0.88, 0.4, 0.0))
	draw_circle(Vector2(-10, -9), 5.0, Color(1, 1, 1, 0.35))
	draw_circle(Vector2(0, -24), 3.5, Color(0.3, 0.6, 0.2))
	draw_colored_polygon(PackedVector2Array([Vector2(2, -25), Vector2(16, -33), Vector2(12, -20)]), Color(0.3, 0.7, 0.25))

# a clear sealed cup of dark cola: see-through glass, brown fizzy liquid, ice, flat lid, straw popping out
func draw_cola(left: float) -> void:
	var top_y := lerpf(36.0, -12.0, left)   # the level sinks as he drinks
	var glass := PackedVector2Array([Vector2(-23, -20), Vector2(23, -20), Vector2(17, 38), Vector2(-17, 38)])
	# the straw goes down into the drink (drawn first so the glass and liquid show over it)
	var base := Vector2(0, 30)
	var tip := Vector2(19, -66)
	for i in 8:
		draw_line(base.lerp(tip, i / 8.0), base.lerp(tip, (i + 1) / 8.0), Color(0.9, 0.12, 0.15) if i % 2 == 0 else Color.WHITE, 4.5)
	draw_colored_polygon(glass, Color(0.85, 0.95, 1.0, 0.16))
	var hw := lerpf(23.0, 17.0, (top_y + 20.0) / 58.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-hw, top_y), Vector2(hw, top_y), Vector2(17, 38), Vector2(-17, 38)]), Color(0.22, 0.1, 0.04, 0.9))
	draw_rect(Rect2(-hw, top_y, hw * 2.0, 3.0), Color(0.78, 0.55, 0.35, 0.9))   # light brown foam on top
	for cube in [[Vector2(-8, -2), 0.3], [Vector2(9, 12), -0.4], [Vector2(-4, 25), 0.5]]:
		if cube[0].y > top_y + 5.0:
			ice_cube(cube[0], cube[1])
	for fizz in [Vector2(-13, 8), Vector2(12, 0), Vector2(-14, 28), Vector2(4, 33), Vector2(14, 22)]:
		if fizz.y > top_y + 4.0:
			draw_circle(fizz, 1.8, Color(1.0, 0.85, 0.7, 0.55))
	draw_polyline(PackedVector2Array([glass[0], glass[3], glass[2], glass[1]]), Color(1, 1, 1, 0.85), 2.5)
	draw_line(Vector2(-18, -12), Vector2(-13, 32), Color(1, 1, 1, 0.45), 3.0)
	draw_rect(Rect2(-18, 38, 36, 4), Color(0.8, 0.9, 1.0, 0.8))
	# the sealed lid
	draw_colored_polygon(PackedVector2Array([Vector2(-19, -27), Vector2(-14, -34), Vector2(14, -34), Vector2(19, -27)]), Color(0.93, 0.94, 0.97))
	draw_rect(Rect2(-26, -28, 52, 9), Color(0.85, 0.87, 0.92))
	draw_rect(Rect2(-26, -28, 52, 3), Color(1, 1, 1, 0.6))

func glass_half_width(y: float) -> float:
	return lerpf(22.0, 15.0, (y + 14.0) / 56.0)

func ice_cube(centre: Vector2, rot: float) -> void:
	var pts := PackedVector2Array()
	for corner in [Vector2(-6, -6), Vector2(6, -6), Vector2(6, 6), Vector2(-6, 6)]:
		pts.append(centre + corner.rotated(rot))
	draw_colored_polygon(pts, Color(0.9, 0.97, 1.0, 0.55))
	pts.append(pts[0])
	draw_polyline(pts, Color(1, 1, 1, 0.85), 1.5)

func draw_cream() -> void:
	var cream := Color(1.0, 0.98, 0.95)
	draw_circle(Vector2(-10, -17), 9.0, cream)
	draw_circle(Vector2(10, -17), 9.0, cream)
	draw_circle(Vector2(0, -23), 10.0, cream)
	draw_circle(Vector2(0, -31), 6.0, cream)

# a different topping for every colour
func draw_topping(col: Color) -> void:
	match food_topping:
		"foam":   # plain frothy top, no cream
			draw_colored_polygon(half_disc(21.0, Vector2(0, -12), true), col.lightened(0.5))
			for b in [Vector2(-9, -22), Vector2(3, -27), Vector2(11, -20), Vector2(-3, -17)]:
				draw_circle(b, 3.0, col.lightened(0.7))
		"mint":
			draw_cream()
			draw_colored_polygon(PackedVector2Array([Vector2(0, -36), Vector2(-14, -48), Vector2(-4, -31)]), Color(0.2, 0.62, 0.3))
			draw_colored_polygon(PackedVector2Array([Vector2(0, -36), Vector2(12, -49), Vector2(4, -31)]), Color(0.3, 0.75, 0.38))
		"sprinkles":
			draw_cream()
			var sprinkle_cols := [Color(1.0, 0.3, 0.4), Color(1.0, 0.85, 0.2), Color(0.3, 0.8, 0.4), Color(0.4, 0.5, 1.0)]
			var spots := [Vector2(-12, -22), Vector2(-4, -31), Vector2(6, -28), Vector2(12, -20), Vector2(0, -22), Vector2(-9, -14), Vector2(8, -13)]
			for i in spots.size():
				draw_line(spots[i], spots[i] + Vector2(3, -2) if i % 2 == 0 else spots[i] + Vector2(2, 3), sprinkle_cols[i % 4], 2.2)
		"strawberry":
			draw_cream()
			draw_colored_polygon(PackedVector2Array([Vector2(-8, -40), Vector2(8, -40), Vector2(0, -26)]), Color(0.9, 0.15, 0.25))
			draw_circle(Vector2(0, -38), 8.0, Color(0.9, 0.15, 0.25))
			draw_colored_polygon(PackedVector2Array([Vector2(-7, -45), Vector2(0, -41), Vector2(7, -45), Vector2(0, -50)]), Color(0.3, 0.65, 0.3))
			for sd in [Vector2(-3, -36), Vector2(3, -37), Vector2(0, -31)]:
				draw_circle(sd, 1.0, Color(1.0, 0.9, 0.6))
		"choc":   # chocolate drizzle
			draw_cream()
			draw_polyline(PackedVector2Array([Vector2(-14, -20), Vector2(-5, -27), Vector2(3, -19), Vector2(10, -28), Vector2(15, -18)]), Color(0.32, 0.17, 0.1), 2.5)
			draw_polyline(PackedVector2Array([Vector2(-6, -33), Vector2(0, -35), Vector2(5, -32)]), Color(0.32, 0.17, 0.1), 2.0)
		_:   # cherry
			draw_cream()
			draw_circle(Vector2(-2, -38), 5.5, Color(0.85, 0.08, 0.15))
			draw_line(Vector2(-2, -43), Vector2(3, -51), Color(0.35, 0.55, 0.2), 2.0)

# a tall glass of milkshake with ice, a straw, whipped cream and a cherry
func draw_milkshake(left: float) -> void:
	var col := food_colour
	var top_y := lerpf(40.0, -8.0, left)   # the level sinks as he drinks
	var glass := PackedVector2Array([Vector2(-22, -14), Vector2(22, -14), Vector2(15, 42), Vector2(-15, 42)])
	draw_colored_polygon(glass, Color(0.85, 0.95, 1.0, 0.25))
	var hw := glass_half_width(top_y)
	draw_colored_polygon(PackedVector2Array([Vector2(-hw, top_y), Vector2(hw, top_y), Vector2(15, 42), Vector2(-15, 42)]), col)
	draw_colored_polygon(PackedVector2Array([Vector2(-hw, top_y), Vector2(hw, top_y), Vector2(hw - 1.0, top_y + 7.0), Vector2(-hw + 1.0, top_y + 7.0)]), col.lightened(0.35))
	for cube in [[Vector2(-9, -2), 0.3], [Vector2(9, 5), -0.4], [Vector2(-4, 19), 0.6], [Vector2(8, 27), -0.2]]:
		if cube[0].y > top_y + 4.0:
			ice_cube(cube[0], cube[1])
	var base := Vector2(6, 14)
	var tip := Vector2(20, -62)
	for i in 7:
		draw_line(base.lerp(tip, i / 7.0), base.lerp(tip, (i + 1) / 7.0), col.darkened(0.15) if i % 2 == 0 else Color.WHITE, 4.5)
	if left > 0.25:
		draw_topping(col)
	draw_polyline(PackedVector2Array([glass[0], glass[3], glass[2], glass[1]]), Color(1, 1, 1, 0.85), 2.5)
	draw_line(Vector2(-17, -8), Vector2(-12, 36), Color(1, 1, 1, 0.5), 3.0)
	draw_rect(Rect2(-18, 42, 36, 5), Color(0.8, 0.9, 1.0, 0.8))

# ---- ball
func step_ball(delta: float) -> void:
	if steering:
		ball_pos = ball_pos.lerp(steer_to, 1.0 - exp(-4.0 * delta))
		ball_vel = Vector2.ZERO
		return
	ball_vel.y += 900.0 * delta
	ball_pos += ball_vel * delta
	ball_angle += ball_vel.x * delta / 16.0
	var rest_y := GROUND - 16.0
	if ball_pos.y > rest_y:
		ball_pos.y = rest_y
		ball_vel.y *= -0.72
		ball_vel.x *= 0.92
		if absf(ball_vel.y) < 60.0:
			ball_vel.y = 0.0
	if ball_pos.x < 18.0:
		ball_pos.x = 18.0
		ball_vel.x = absf(ball_vel.x) * 0.9
	elif ball_pos.x > 382.0:
		ball_pos.x = 382.0
		ball_vel.x = -absf(ball_vel.x) * 0.9

func draw_ball() -> void:
	draw_set_transform(Vector2(ball_pos.x, GROUND - 4.0), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.25))  # shadow
	draw_set_transform(ball_pos, ball_angle)
	draw_circle(Vector2.ZERO, 16.0, Color(1.0, 0.45, 0.4))
	draw_line(Vector2(-16, 0), Vector2(16, 0), Color.WHITE, 5.0)
	draw_circle(Vector2.ZERO, 5.0, Color.WHITE)
	draw_set_transform(Vector2.ZERO)

# ---- bubbles
func add_bubble() -> void:
	bubbles.append({
		"p": Vector2(randf_range(90.0, 310.0), randf_range(300.0, 340.0)),
		"r": randf_range(16.0, 30.0),
		"age": 0.0,
		"seed": randf_range(0.0, TAU),
		"pop": -1.0,   # -1 = floating, otherwise seconds since it popped
		"fade": 1.0,   # 1 = fully visible, lower when close to the window edge
	})

func step_bubbles(delta: float) -> void:
	var keep: Array = []
	for b in bubbles:
		var p: Vector2 = b["p"]
		var r: float = b["r"]
		var pop: float = b["pop"]
		if pop >= 0.0:
			b["pop"] = pop + delta
			if pop + delta < 0.3:
				keep.append(b)
		else:
			var age: float = b["age"] + delta
			b["age"] = age
			p.y -= (45.0 + r) * delta
			p.x += sin(age * 2.0 + float(b["seed"])) * 18.0 * delta
			b["p"] = p
			# gap between the bubble and the window edge: it fades over ~0.5 s, then bursts
			var gap := minf(minf(p.x, 400.0 - p.x), p.y) - r
			b["fade"] = clampf((gap - 12.0) / 36.0, 0.0, 1.0)
			if gap <= 12.0:
				b["pop"] = 0.0
			keep.append(b)
	bubbles = keep

func pop_at(point: Vector2) -> bool:
	for b in bubbles:
		var p: Vector2 = b["p"]
		var r: float = b["r"]
		if float(b["pop"]) < 0.0 and p.distance_to(point) < r + 10.0:
			b["pop"] = 0.0
			return true
	return false

func alive_count() -> int:
	var n := 0
	for b in bubbles:
		if float(b["pop"]) < 0.0:
			n += 1
	return n

# the bubble closest to a point (or the point itself when there are none)
func nearest_alive(from: Vector2) -> Vector2:
	var best := from
	var best_dist := 100000.0
	for b in bubbles:
		var p: Vector2 = b["p"]
		if float(b["pop"]) < 0.0 and p.distance_to(from) < best_dist:
			best_dist = p.distance_to(from)
			best = p
	return best

func draw_bubbles() -> void:
	for b in bubbles:
		var p: Vector2 = b["p"]
		var r: float = b["r"]
		var pop: float = b["pop"]
		var f := lerpf(0.3, 1.0, float(b["fade"]))
		if pop < 0.0:
			draw_circle(p, r, Color(0.7, 0.9, 1.0, 0.14 * f))
			draw_arc(p, r, 0.0, TAU, 32, Color(0.75, 0.93, 1.0, 0.9 * f), 2.5, true)
			draw_arc(p, r * 0.68, PI * 1.1, PI * 1.5, 10, Color(1, 1, 1, 0.9 * f), 3.0, true)
		else:
			var k := pop / 0.3
			f = maxf(f, 0.6)   # the burst stays visible even right at the edge
			draw_arc(p, r * (1.0 + k * 0.8), 0.0, TAU, 32, Color(0.75, 0.93, 1.0, (1.0 - k) * f), 2.0, true)
			for i in 6:
				var a := i * TAU / 6.0
				draw_circle(p + Vector2(cos(a), sin(a)) * r * (0.8 + k * 1.4), 2.5, Color(1, 1, 1, (1.0 - k) * f))

# ---- rain and snow
func step_specks(delta: float) -> void:
	var rain := kind == "rain"
	for s in specks:
		s[1] = float(s[1]) + float(s[2]) * delta
		if not rain:
			s[0] = float(s[0]) + sin(t * 1.3 + float(s[3])) * 14.0 * delta
		var x := float(s[0])
		var y := float(s[1])
		# the umbrella keeps the robot dry (canopy spans ~112..342)
		var dx := (x - 226.0) / 114.0
		var dome_y := 86.0 - 52.0 * sqrt(maxf(1.0 - dx * dx, 0.0))
		var shielded := rain and umbrella >= 0.6 and absf(dx) < 1.0 and y >= dome_y
		if y > GROUND or shielded:
			s[0] = randf_range(0.0, 400.0)
			s[1] = randf_range(-60.0, -5.0)

func draw_specks() -> void:
	for s in specks:
		var x := float(s[0])
		var y := float(s[1])
		if kind == "rain":
			draw_line(Vector2(x, y), Vector2(x - 3.0, y + 14.0), Color(0.55, 0.75, 1.0, 0.8), 2.0)
		else:
			draw_circle(Vector2(x, y), 2.0 + fmod(float(s[3]), 2.0), Color(1, 1, 1, 0.9))

func _qbezier(a: Vector2, c: Vector2, b: Vector2, steps: int, rev := false) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(steps + 1):
		var u := float(steps - i if rev else i) / float(steps)
		pts.append(a.lerp(c, u).lerp(c.lerp(b, u), u))
	return pts

func draw_umbrella() -> void:
	if umbrella <= 0.01:
		return
	var open_k := 1.0 - pow(1.0 - clampf(umbrella, 0.0, 1.0), 3.0)
	var drop := (1.0 - open_k) * -48.0
	var bob := sin(t * 2.6) * 2.0 * open_k
	var pivot_pt := Vector2(234.0, 90.0 + drop + bob)
	var tilt := -0.30   # negative tilt angles bottom handle to the right, keeping his face clear
	var span := 120.0 * lerpf(0.2, 1.0, open_k)
	var height := 56.0 * lerpf(1.15, 1.0, open_k)

	draw_set_transform(pivot_pt, tilt)

	var apex := Vector2(0.0, -height)
	var handle_y := 188.0

	# shaft behind canopy + top ferrule + curved wooden J-hook handle
	draw_line(Vector2(0.0, -height - 12.0), Vector2(0.0, handle_y), Color(0.75, 0.78, 0.84), 4.0, true)
	draw_circle(Vector2(0.0, -height - 12.0), 3.2, Color(0.88, 0.9, 0.96))
	var hook_col := Color(0.55, 0.34, 0.2)
	draw_line(Vector2(0.0, handle_y - 16.0), Vector2(0.0, handle_y), hook_col, 7.0, true)
	draw_arc(Vector2(10.0, handle_y), 10.0, 0.0, PI, 16, hook_col, 7.0, true)
	draw_circle(Vector2(20.0, handle_y), 3.5, hook_col)

	# 5 rib curves from apex down to the front-curved rim
	var tips := [
		Vector2(-span, 0.0),
		Vector2(-span * 0.54, 9.0),
		Vector2(0.0, 12.0),
		Vector2(span * 0.54, 9.0),
		Vector2(span, 0.0),
	]
	var ctrls := [
		Vector2(-span * 0.82, -height * 0.92),
		Vector2(-span * 0.42, -height * 0.86),
		Vector2(0.0, -height * 0.84),
		Vector2(span * 0.42, -height * 0.86),
		Vector2(span * 0.82, -height * 0.92),
	]

	# subtle underside shadow under the canopy rim
	var under := PackedVector2Array([apex])
	under.append_array(_qbezier(apex, ctrls[0], tips[0], 8))
	for p in 4:
		for s_i in range(1, 9):
			var u := float(s_i) / 8.0
			var bp: Vector2 = tips[p].lerp(tips[p + 1], u)
			bp.y -= sin(u * PI) * 6.5 * open_k
			under.append(bp)
	under.append_array(_qbezier(apex, ctrls[4], tips[4], 8, true))
	draw_colored_polygon(under, Color(0.28, 0.06, 0.12, 0.35))

	# 4 alternating solid canopy panels with scalloped bottom edges
	var panel_cols := [Color(0.95, 0.34, 0.42), Color(1.0, 0.9, 0.84), Color(0.95, 0.34, 0.42), Color(1.0, 0.9, 0.84)]
	for p in 4:
		var poly := _qbezier(apex, ctrls[p], tips[p], 9)
		for s_i in range(1, 9):
			var u := float(s_i) / 8.0
			var bp: Vector2 = tips[p].lerp(tips[p + 1], u)
			bp.y -= sin(u * PI) * 6.5 * open_k
			poly.append(bp)
		poly.append_array(_qbezier(apex, ctrls[p + 1], tips[p + 1], 9, true))
		draw_colored_polygon(poly, panel_cols[p])

	# crisp rib lines & outer silhouette
	for i in range(1, 4):
		draw_polyline(_qbezier(apex, ctrls[i], tips[i], 9), Color(0.7, 0.2, 0.28, 0.75), 2.0, true)
	var rim := _qbezier(tips[0], ctrls[0], apex, 9)
	rim.append_array(_qbezier(apex, ctrls[4], tips[4], 9))
	for p in range(3, -1, -1):
		for s_i in range(1, 9):
			var u := float(s_i) / 8.0
			var bp: Vector2 = tips[p + 1].lerp(tips[p], u)
			bp.y -= sin(u * PI) * 6.5 * open_k
			rim.append(bp)
	draw_polyline(rim, Color(0.68, 0.18, 0.26), 2.5, true)

	# tiny metallic rib tips & glossy highlight on left dome
	for tip in tips:
		draw_circle(tip, 3.0, Color(0.88, 0.9, 0.96))
	draw_polyline(_qbezier(Vector2(-span * 0.74, -height * 0.22), Vector2(-span * 0.56, -height * 0.76), Vector2(-span * 0.16, -height * 0.86), 8), Color(1.0, 1.0, 1.0, 0.36), 4.0, true)

	# tiny raindrop splashes bouncing off the top of the dome
	if open_k >= 0.75:
		for sp in 3:
			var ph := fmod(t * 2.2 + float(sp) * 0.37, 1.0)
			var sx := lerpf(-span * 0.65, span * 0.65, fmod(float(sp) * 0.43 + 0.18, 1.0))
			var sy := -height * sqrt(maxf(1.0 - (sx / maxf(span, 1.0)) * (sx / maxf(span, 1.0)), 0.0))
			var splash_p := Vector2(sx + (ph - 0.5) * 14.0 * (-1.0 if sp == 0 else 1.0), sy - sin(ph * PI) * 10.0)
			draw_circle(splash_p, 2.2 * (1.0 - ph * 0.5), Color(0.75, 0.9, 1.0, (1.0 - ph) * 0.85))

	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	match kind:
		"popcorn":
			draw_popcorn()
		"food":
			draw_food()
		"file_snack":
			draw_file_snack()
		"ball":
			draw_ball()
		"bubbles":
			draw_bubbles()
		"rain":
			draw_specks()
			draw_umbrella()
		"snow":
			draw_specks()
		"suit":
			draw_suit()

func has_active_suit_fx() -> bool:
	return not suit_beams.is_empty() or not suit_wakes.is_empty() or not suit_impacts.is_empty() or not suit_sparks.is_empty() or not suit_rings.is_empty() or not suit_trails.is_empty() or not suit_smokes.is_empty() or not suit_flames.is_empty() or not suit_debris.is_empty() or not suit_slashes.is_empty() or not suit_mega_beams.is_empty() or not suit_blasts.is_empty() or not enemy_bolts.is_empty()

func set_suit_colors(core_col: Color, outer_col: Color) -> void:
	suit_core_col = core_col
	suit_outer_col = outer_col

func add_suit_jet(p: Vector2, back_dir: Vector2, power: float, _tag := "", core_col := Color(-1, 0, 0), outer_col := Color(-1, 0, 0), size_mul := 1.0) -> void:
	suit_jets.append([p, back_dir, power, _tag, core_col, outer_col, size_mul])
	if randf() < clampf(power * 0.75, 0.2, 0.95):
		var jitter := Vector2(randf_range(-16.0, 16.0), randf_range(-16.0, 16.0))
		var sp_vel := back_dir * randf_range(150.0, 360.0) * clampf(power, 0.4, 1.4) * size_mul + jitter
		suit_sparks.append([p + back_dir * randf_range(6.0, 18.0) * size_mul, sp_vel, 0.0, randf_range(0.14, 0.28), randf_range(2.2, 4.0) * clampf(size_mul, 0.65, 1.2)])

func sync_suit_fx() -> void:
	_ensure_suit_layers()
	_suit_jet_layer.visible = not suit_jets.is_empty()
	while _suit_jet_rects.size() < suit_jets.size():
		var cr := ColorRect.new()
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sm := ShaderMaterial.new()
		sm.shader = _thruster_shader
		sm.set_shader_parameter("u_seed", float(_suit_jet_rects.size()) * 1.37)
		cr.material = sm
		cr.visible = false
		_suit_jet_layer.add_child(cr)
		_suit_jet_rects.append(cr)
	for i in _suit_jet_rects.size():
		var cr: ColorRect = _suit_jet_rects[i]
		if i >= suit_jets.size():
			cr.visible = false
			continue
		var jet: Array = suit_jets[i]
		var p: Vector2 = jet[0]
		var bdir: Vector2 = (jet[1] as Vector2).normalized()
		var pwr := clampf(float(jet[2]), 0.15, 1.55)
		var sz_mul := float(jet[6]) if jet.size() > 6 else 1.0
		var length := (46.0 + 115.0 * pwr) * (0.94 + 0.08 * sin(t * 48.0 + float(i))) * sz_mul
		var height := (32.0 + 26.0 * pwr) * sz_mul
		cr.size = Vector2(length, height)
		cr.pivot_offset = Vector2(0.0, height * 0.5)
		cr.position = p - bdir * 4.0 - cr.pivot_offset
		cr.rotation = bdir.angle()
		cr.visible = true
		var sm := cr.material as ShaderMaterial
		var c_col: Color = jet[4] if (jet.size() > 4 and (jet[4] as Color).r >= 0.0) else suit_core_col
		var o_col: Color = jet[5] if (jet.size() > 5 and (jet[5] as Color).r >= 0.0) else suit_outer_col
		sm.set_shader_parameter("u_time", t)
		sm.set_shader_parameter("u_thrust", pwr)
		sm.set_shader_parameter("u_core_col", c_col)
		sm.set_shader_parameter("u_outer_col", o_col)
	_sync_shader_pool(_mega_beam_rects, suit_mega_beams.size(), _mega_beam_shader, _suit_top_layer, true)
	for i in _mega_beam_rects.size():
		var cr: ColorRect = _mega_beam_rects[i]
		if i >= suit_mega_beams.size():
			cr.visible = false
			continue
		var bm: Array = suit_mega_beams[i]
		var from_p: Vector2 = bm[0]
		var to_p: Vector2 = bm[1]
		var diff := to_p - from_p
		var dist := maxf(diff.length(), 10.0)
		var total_len := dist / 0.72
		var h := float(bm[4]) * 1.25
		cr.size = Vector2(total_len, h)
		cr.pivot_offset = Vector2(total_len * 0.14, h * 0.5)
		cr.position = from_p - cr.pivot_offset
		cr.rotation = diff.angle()
		cr.visible = true
		var sm := cr.material as ShaderMaterial
		sm.set_shader_parameter("u_time", t)
		sm.set_shader_parameter("u_prog", clampf(float(bm[2]) / maxf(float(bm[3]), 0.01), 0.0, 1.0))
		sm.set_shader_parameter("u_aspect", total_len / maxf(h, 1.0))
		sm.set_shader_parameter("u_core_col", suit_core_col)
		sm.set_shader_parameter("u_outer_col", suit_outer_col)
	_sync_shader_pool(_blast_rects, suit_blasts.size(), _blast_shader, _suit_top_layer, false)
	for i in _blast_rects.size():
		var cr: ColorRect = _blast_rects[i]
		if i >= suit_blasts.size():
			cr.visible = false
			continue
		var bl: Array = suit_blasts[i]
		var rad := float(bl[3])
		cr.size = Vector2(rad * 2.0, rad * 2.0)
		cr.position = (bl[0] as Vector2) - Vector2(rad, rad)
		cr.visible = true
		var sm := cr.material as ShaderMaterial
		sm.set_shader_parameter("u_time", t)
		sm.set_shader_parameter("u_prog", clampf(float(bl[1]) / maxf(float(bl[2]), 0.01), 0.0, 1.0))
		sm.set_shader_parameter("u_intensity", float(bl[4]))
		sm.set_shader_parameter("u_seed", float(bl[5]))
	_sync_shader_pool(_fire_rects, suit_flames.size(), _fire_shader, _suit_top_layer, true)
	for i in _fire_rects.size():
		var cr: ColorRect = _fire_rects[i]
		if i >= suit_flames.size():
			cr.visible = false
			continue
		var fl: Array = suit_flames[i]
		var r := float(fl[4]) * 1.65
		cr.size = Vector2(r * 2.0, r * 2.4)
		cr.pivot_offset = Vector2(r, r * 1.2)
		cr.position = (fl[0] as Vector2) - cr.pivot_offset
		var fvel: Vector2 = fl[1]
		cr.rotation = (fvel.angle() + PI * 0.5) if fvel.length_squared() > 900.0 else 0.0
		cr.visible = true
		var sm := cr.material as ShaderMaterial
		sm.set_shader_parameter("u_time", t)
		sm.set_shader_parameter("u_prog", clampf(float(fl[2]) / maxf(float(fl[3]), 0.01), 0.0, 1.0))
		sm.set_shader_parameter("u_seed", float(fl[5]))
	if _suit_top_layer:
		_suit_top_layer.queue_redraw()

func _sync_shader_pool(pool: Array, needed: int, sh: Shader, parent_layer: Node2D, behind := false) -> void:
	while pool.size() < needed:
		var cr := ColorRect.new()
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cr.show_behind_parent = behind
		var sm := ShaderMaterial.new()
		sm.shader = sh
		cr.material = sm
		cr.visible = false
		parent_layer.add_child(cr)
		pool.append(cr)

func add_suit_landing_shock(p: Vector2) -> void:
	suit_rings.append([p, 0.0, 0.50])
	for i in 16:
		var a := i * TAU / 16.0 + randf_range(-0.12, 0.12)
		var v := Vector2(cos(a), sin(a) * 0.40 - 0.12) * randf_range(110.0, 240.0)
		suit_sparks.append([p, v, 0.0, randf_range(0.22, 0.45), randf_range(2.5, 4.5)])

func add_suit_snap(p: Vector2) -> void:
	suit_rings.append([p, 0.0, 0.32])
	for i in 8:
		var a := i * TAU / 8.0 + randf_range(-0.2, 0.2)
		var v := Vector2(cos(a), sin(a)) * randf_range(65.0, 135.0)
		suit_sparks.append([p, v, 0.0, randf_range(0.16, 0.28), randf_range(2.5, 4.2)])

func add_suit_charge(p: Vector2, power: float) -> void:
	suit_charges.append([p, power])

func add_suit_wake(p: Vector2, dir: Vector2, rad: float) -> void:
	suit_wakes.append([p, dir, 0.0, 0.38, rad])

func add_suit_beam(from_p: Vector2, to_p: Vector2) -> void:
	suit_beams.append([from_p, to_p, 0.0, 0.30])
	for i in 6:
		var u := randf_range(0.15, 0.95)
		var pt := from_p.lerp(to_p, u)
		var v := Vector2(randf_range(-120.0, 120.0), randf_range(-120.0, 120.0))
		suit_sparks.append([pt, v, 0.0, randf_range(0.14, 0.26), randf_range(2.5, 4.5)])

func add_suit_impact(p: Vector2) -> void:
	var cracks: Array = []   # [PackedVector2Array, width]
	var count := randi_range(5, 6)
	for i in count:
		var a := float(i) * TAU / float(count) + randf_range(-0.35, 0.35)
		var segs := PackedVector2Array([Vector2.ZERO])
		var cur_a := a
		for s in randi_range(2, 3):
			cur_a += randf_range(-0.32, 0.32)
			segs.append(segs[segs.size() - 1] + Vector2(cos(cur_a), sin(cur_a)) * randf_range(7.0, 12.0))
		cracks.append([segs, randf_range(1.1, 1.6)])
	suit_impacts.append([p, 0.0, 3.4, cracks])
	suit_rings.append([p, 0.0, 0.35])
	for i in 10:
		var a := float(i) * TAU / 10.0 + randf_range(-0.2, 0.2)
		var v := Vector2(cos(a), sin(a)) * randf_range(110.0, 240.0)
		suit_sparks.append([p, v, 0.0, randf_range(0.18, 0.38), randf_range(2.2, 4.2)])

func add_fire_puff(p: Vector2, vel: Vector2, rad := 16.0, with_smoke := true) -> void:
	suit_flames.append([p + Vector2(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0)), vel + Vector2(randf_range(-25.0, 25.0), randf_range(-65.0, -20.0)), 0.0, randf_range(0.24, 0.44), rad, randf_range(0.0, 10.0)])
	if with_smoke and randf() < 0.72:
		suit_smokes.append([p + Vector2(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0)), vel * 0.3 + Vector2(randf_range(-18.0, 18.0), randf_range(-75.0, -35.0)), 0.0, randf_range(0.55, 0.95), rad * 1.15])
	if randf() < 0.45:
		suit_sparks.append([p, vel * 0.4 + Vector2(randf_range(-85.0, 85.0), randf_range(-120.0, 30.0)), 0.0, randf_range(0.22, 0.40), randf_range(2.0, 3.8)])

func add_slash_hit(p: Vector2, dir: Vector2, rad := 48.0) -> void:
	suit_slashes.append([p, dir.normalized() if dir.length_squared() > 0.01 else Vector2.RIGHT, 0.0, 0.26, rad])
	suit_rings.append([p, 0.0, 0.34])
	for i in 14:
		var a := dir.angle() + randf_range(-1.25, 1.25)
		var v := Vector2(cos(a), sin(a)) * randf_range(180.0, 420.0)
		suit_sparks.append([p, v, 0.0, randf_range(0.18, 0.36), randf_range(2.6, 4.8)])

func add_explosion(p: Vector2, rad := 130.0, intensity := 1.0, debris_count := 10, bounce_y := 99999.0) -> void:
	suit_blasts.append([p, 0.0, lerpf(0.55, 0.95, clampf(rad / 320.0, 0.0, 1.0)), rad, intensity, randf_range(0.0, 10.0)])
	suit_rings.append([p, 0.0, lerpf(0.36, 0.62, clampf(rad / 320.0, 0.0, 1.0))])
	for i in maxi(debris_count / 2, 4):
		var a := randf_range(0.0, TAU)
		var spd := randf_range(50.0, 180.0) * (rad / 120.0)
		suit_smokes.append([p + Vector2(cos(a), sin(a)) * rad * 0.12, Vector2(cos(a) * spd * 0.5, sin(a) * spd * 0.4 - 45.0), 0.0, randf_range(0.75, 1.35), randf_range(18.0, 34.0) * (rad / 130.0)])
		suit_flames.append([p + Vector2(cos(a), sin(a)) * rad * 0.14, Vector2(cos(a), sin(a)) * spd * 0.8, 0.0, randf_range(0.28, 0.52), randf_range(14.0, 26.0) * (rad / 130.0), randf_range(0.0, 10.0)])
	for i in debris_count:
		var a := randf_range(-PI * 0.95, -PI * 0.05) if p.y > bounce_y - 40.0 else randf_range(0.0, TAU)
		var spd := randf_range(180.0, 520.0) * clampf(rad / 130.0, 0.8, 1.7)
		suit_debris.append([p, Vector2(cos(a), sin(a)) * spd, randf_range(0.0, TAU), randf_range(-14.0, 14.0), 0.0, randf_range(0.65, 1.25), randf_range(4.0, 9.0), bounce_y])
	for i in debris_count * 2:
		var a := randf_range(0.0, TAU)
		var v := Vector2(cos(a), sin(a)) * randf_range(160.0, 520.0) * clampf(rad / 130.0, 0.8, 1.8)
		suit_sparks.append([p, v, 0.0, randf_range(0.24, 0.55), randf_range(2.4, 4.8)])

func add_mega_beam(from_p: Vector2, to_p: Vector2, duration := 1.4, width := 180.0) -> void:
	suit_mega_beams.append([from_p, to_p, 0.0, duration, width])

func update_mega_beam(idx: int, from_p: Vector2, to_p: Vector2) -> void:
	if idx >= 0 and idx < suit_mega_beams.size():
		suit_mega_beams[idx][0] = from_p
		suit_mega_beams[idx][1] = to_p

func add_enemy_bolt(from_p: Vector2, to_p: Vector2, speed := 1050.0) -> void:
	var dir := (to_p - from_p).normalized()
	if dir.length_squared() < 0.01:
		dir = Vector2.DOWN
	enemy_bolts.append([from_p, dir * speed, 0.0, 1.35])
	suit_sparks.append([from_p, dir * 180.0, 0.0, 0.14, 3.0])

func step_suit(delta: float) -> void:
	for i in range(suit_trails.size() - 1, -1, -1):
		var tr: Array = suit_trails[i]
		tr[2] = float(tr[2]) + delta
		if float(tr[2]) >= float(tr[3]):
			suit_trails.remove_at(i)
	for i in range(suit_sparks.size() - 1, -1, -1):
		var sp: Array = suit_sparks[i]
		sp[0] += (sp[1] as Vector2) * delta
		sp[1] = (sp[1] as Vector2) * 0.94
		sp[2] = float(sp[2]) + delta
		if float(sp[2]) >= float(sp[3]):
			suit_sparks.remove_at(i)
	for i in range(suit_rings.size() - 1, -1, -1):
		var rg: Array = suit_rings[i]
		rg[1] = float(rg[1]) + delta
		if float(rg[1]) >= float(rg[2]):
			suit_rings.remove_at(i)
	for i in range(suit_wakes.size() - 1, -1, -1):
		var wk: Array = suit_wakes[i]
		wk[2] = float(wk[2]) + delta
		if float(wk[2]) >= float(wk[3]):
			suit_wakes.remove_at(i)
	for i in range(suit_beams.size() - 1, -1, -1):
		var bm: Array = suit_beams[i]
		bm[2] = float(bm[2]) + delta
		if float(bm[2]) >= float(bm[3]):
			suit_beams.remove_at(i)
	for i in range(suit_impacts.size() - 1, -1, -1):
		var imp: Array = suit_impacts[i]
		var prev_age := float(imp[1])
		var new_age := prev_age + delta
		imp[1] = new_age
		if new_age < 2.4 and randf() < 0.30:
			suit_sparks.append([
				(imp[0] as Vector2) + Vector2(randf_range(-10.0, 10.0), randf_range(-6.0, 6.0)),
				Vector2(randf_range(-18.0, 18.0), randf_range(-55.0, -25.0)),
				0.0, randf_range(0.35, 0.70), randf_range(1.8, 3.2),
			])
		if new_age >= float(imp[2]):
			suit_impacts.remove_at(i)
	for i in range(suit_smokes.size() - 1, -1, -1):
		var sm: Array = suit_smokes[i]
		sm[0] += (sm[1] as Vector2) * delta
		sm[1] = (sm[1] as Vector2) * 0.96
		sm[2] = float(sm[2]) + delta
		if float(sm[2]) >= float(sm[3]):
			suit_smokes.remove_at(i)
	for i in range(suit_flames.size() - 1, -1, -1):
		var fl: Array = suit_flames[i]
		fl[0] += (fl[1] as Vector2) * delta
		fl[1] = (fl[1] as Vector2) * 0.93
		fl[2] = float(fl[2]) + delta
		if float(fl[2]) >= float(fl[3]):
			suit_flames.remove_at(i)
	for i in range(suit_debris.size() - 1, -1, -1):
		var db: Array = suit_debris[i]
		var dv: Vector2 = db[1]
		dv.y += 680.0 * delta
		var dp: Vector2 = db[0] + dv * delta
		var by: float = db[7]
		if dp.y > by:
			dp.y = by
			dv.y = -absf(dv.y) * 0.45
			dv.x *= 0.72
		db[0] = dp
		db[1] = dv
		db[2] = float(db[2]) + float(db[3]) * delta
		db[4] = float(db[4]) + delta
		if randf() < 0.35:
			suit_sparks.append([dp, Vector2(randf_range(-30.0, 30.0), randf_range(-60.0, -10.0)), 0.0, 0.18, 2.0])
		if float(db[4]) >= float(db[5]):
			suit_debris.remove_at(i)
	for i in range(suit_slashes.size() - 1, -1, -1):
		var sl: Array = suit_slashes[i]
		sl[2] = float(sl[2]) + delta
		if float(sl[2]) >= float(sl[3]):
			suit_slashes.remove_at(i)
	for i in range(suit_mega_beams.size() - 1, -1, -1):
		var mb: Array = suit_mega_beams[i]
		mb[2] = float(mb[2]) + delta
		if float(mb[2]) >= float(mb[3]):
			suit_mega_beams.remove_at(i)
	for i in range(suit_blasts.size() - 1, -1, -1):
		var bl: Array = suit_blasts[i]
		bl[1] = float(bl[1]) + delta
		if float(bl[1]) >= float(bl[2]):
			suit_blasts.remove_at(i)
	for i in range(enemy_bolts.size() - 1, -1, -1):
		var eb: Array = enemy_bolts[i]
		eb[0] = (eb[0] as Vector2) + (eb[1] as Vector2) * delta
		eb[2] = float(eb[2]) + delta
		if float(eb[2]) >= float(eb[3]):
			enemy_bolts.remove_at(i)
	if _suit_top_layer:
		_suit_top_layer.queue_redraw()

func draw_suit() -> void:
	# 1. Compact hairline impact cracks with smooth fade-out
	for imp in suit_impacts:
		var p: Vector2 = imp[0]
		var age: float = imp[1]
		var max_age: float = imp[2]
		var cracks: Array = imp[3]
		var fade := smoothstep(0.0, 1.0, clampf((max_age - age) / 1.8, 0.0, 1.0))
		var heat := clampf(1.0 - age / 0.75, 0.0, 1.0)
		var flash := clampf(1.0 - age / 0.18, 0.0, 1.0)
		var glass_col := Color(0.92, 0.97, 1.0).lerp(suit_core_col, heat * 0.85)
		glass_col.a = 0.82 * fade
		var depth_col := Color(0.05, 0.06, 0.10, 0.45 * fade)
		for crack in cracks:
			var raw: PackedVector2Array = crack[0]
			var w: float = crack[1]
			var pts := PackedVector2Array()
			var sh_pts := PackedVector2Array()
			for pt in raw:
				var gp := p + pt
				pts.append(gp)
				sh_pts.append(gp + Vector2(0.8, 0.8))
			draw_polyline(sh_pts, depth_col, w + 0.6, true)
			draw_polyline(pts, glass_col, w, true)
		if heat > 0.02:
			draw_circle(p, 5.5 * heat, Color(suit_core_col.r, suit_core_col.g, suit_core_col.b, 0.55 * heat * fade))
		if flash > 0.01:
			draw_circle(p, 34.0 * flash, Color(suit_core_col.r, suit_core_col.g, suit_core_col.b, 0.42 * flash))
			draw_circle(p, 16.0 * flash, Color(1.0, 1.0, 1.0, 0.88 * flash))

	# 2. Curved velocity exhaust ribbons behind jets + supersonic Mach cones
	for tr in suit_trails:
		var k := clampf(1.0 - float(tr[2]) / float(tr[3]), 0.0, 1.0)
		var w := float(tr[4]) * k
		var col_out := Color(suit_outer_col.r, suit_outer_col.g, suit_outer_col.b, 0.42 * k)
		var col_in := Color(suit_core_col.r, suit_core_col.g, suit_core_col.b, 0.62 * k)
		draw_line(tr[0], tr[1], col_out, w * 1.4, true)
		draw_line(tr[0], tr[1], col_in, w * 0.55, true)
	for wk in suit_wakes:
		var p: Vector2 = wk[0]
		var d: Vector2 = (wk[1] as Vector2).normalized()
		var prog := clampf(float(wk[2]) / float(wk[3]), 0.0, 1.0)
		var alpha := 1.0 - prog
		var rad := float(wk[4]) * (0.75 + 1.55 * prog)
		draw_set_transform(p, d.angle(), Vector2(0.36, 1.0))
		draw_arc(Vector2.ZERO, rad, 0.0, TAU, 28, Color(suit_core_col.r, suit_core_col.g, suit_core_col.b, 0.62 * alpha), 3.2 * alpha + 0.8, true)
		draw_arc(Vector2.ZERO, rad * 0.72, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.42 * alpha), 1.8 * alpha, true)
		draw_set_transform(Vector2.ZERO)
	for sm in suit_smokes:
		var prog := clampf(float(sm[2]) / float(sm[3]), 0.0, 1.0)
		var alpha := (1.0 - prog) * 0.58
		var r := float(sm[4]) * (0.65 + 0.95 * prog)
		draw_circle(sm[0], r, Color(0.16, 0.15, 0.18, alpha))
		draw_circle((sm[0] as Vector2) + Vector2(-r * 0.25, -r * 0.2), r * 0.65, Color(0.26, 0.24, 0.28, alpha * 0.7))

# Drawn in child Node2D (z_index = 2) above screen impacts
func draw_suit_top() -> void:
	if kind != "suit":
		return
	var canvas := _suit_top_layer
	for sp in suit_sparks:
		var k := clampf(1.0 - float(sp[2]) / float(sp[3]), 0.0, 1.0)
		var col := suit_core_col.lerp(suit_outer_col, 1.0 - k)
		col.a = k
		var p_sp: Vector2 = sp[0]
		var v_sp: Vector2 = sp[1]
		var streak := v_sp.normalized() * clampf(v_sp.length() * 0.045, 4.0, 16.0) * k
		canvas.draw_line(p_sp, p_sp - streak, col, float(sp[4]) * k, true)
	for rg in suit_rings:
		var prog := clampf(float(rg[1]) / float(rg[2]), 0.0, 1.0)
		var alpha := 1.0 - prog
		canvas.draw_arc(rg[0], 10.0 + 52.0 * prog, 0.0, TAU, 28, Color(suit_core_col.r, suit_core_col.g, suit_core_col.b, 0.85 * alpha), 3.8 * (1.0 - prog * 0.5), true)
		canvas.draw_arc(rg[0], 6.0 + 30.0 * prog, 0.0, TAU, 24, Color(suit_outer_col.r, suit_outer_col.g, suit_outer_col.b, 0.75 * alpha), 2.0, true)
	for ch in suit_charges:
		var p: Vector2 = ch[0]
		var pwr: float = ch[1]
		var r := 8.0 + 14.0 * pwr
		canvas.draw_circle(p, r * 1.45, Color(suit_core_col.r, suit_core_col.g, suit_core_col.b, 0.42 * pwr))
		canvas.draw_circle(p, r * 0.85, Color(suit_core_col.r, suit_core_col.g, suit_core_col.b, 0.82 * pwr))
		canvas.draw_circle(p, r * 0.42, Color(1.0, 1.0, 1.0, 1.0))
		canvas.draw_line(p - Vector2(r * 1.6, 0), p + Vector2(r * 1.6, 0), Color(1.0, 1.0, 1.0, 0.85 * pwr), 2.5)
		canvas.draw_line(p - Vector2(0, r * 1.6), p + Vector2(0, r * 1.6), Color(1.0, 1.0, 1.0, 0.85 * pwr), 2.5)
	for bm in suit_beams:
		var from_p: Vector2 = bm[0]
		var to_p: Vector2 = bm[1]
		var k := clampf(1.0 - float(bm[2]) / float(bm[3]), 0.0, 1.0)
		var diff := to_p - from_p
		var perp := Vector2(-diff.y, diff.x).normalized() if diff.length() > 1.0 else Vector2.UP
		canvas.draw_line(from_p, to_p, Color(suit_outer_col.r, suit_outer_col.g, suit_outer_col.b, 0.45 * k), 24.0 * k, true)
		canvas.draw_line(from_p, to_p, Color(suit_core_col.r, suit_core_col.g, suit_core_col.b, 0.88 * k), 11.5 * k, true)
		canvas.draw_line(from_p, to_p, Color(1.0, 1.0, 1.0, 0.98 * k), 4.8 * k, true)
		var arc_pts := PackedVector2Array([from_p])
		for s in range(1, 7):
			var u := float(s) / 7.0
			var jit := sin(t * 60.0 + float(s) * 2.7 + float(bm[2]) * 40.0) * 14.0 * k
			arc_pts.append(from_p.lerp(to_p, u) + perp * jit)
		arc_pts.append(to_p)
		canvas.draw_polyline(arc_pts, Color(1.0, 1.0, 1.0, 0.85 * k), 2.2 * k, true)
		canvas.draw_circle(from_p, 20.0 * k, Color(suit_core_col.r, suit_core_col.g, suit_core_col.b, 0.72 * k))
		canvas.draw_circle(from_p, 10.0 * k, Color(1.0, 1.0, 1.0, 0.96 * k))
	for db in suit_debris:
		var prog := clampf(float(db[4]) / float(db[5]), 0.0, 1.0)
		var alpha := 1.0 - prog * prog
		var sz := float(db[6])
		canvas.draw_set_transform(db[0], float(db[2]))
		canvas.draw_rect(Rect2(-sz, -sz * 0.45, sz * 2.0, sz * 0.9), Color(0.24, 0.26, 0.30, alpha))
		canvas.draw_rect(Rect2(-sz * 0.7, -sz * 0.25, sz * 1.4, sz * 0.5), Color(1.0, 0.48, 0.12, alpha * (1.0 - prog * 0.6)))
		canvas.draw_set_transform(Vector2.ZERO)
	for sl in suit_slashes:
		var prog := clampf(float(sl[2]) / float(sl[3]), 0.0, 1.0)
		var alpha := 1.0 - prog
		var d: Vector2 = sl[1]
		var r := float(sl[4]) * (0.75 + 0.65 * prog)
		canvas.draw_set_transform((sl[0] as Vector2) - d * r * 0.25, d.angle())
		canvas.draw_arc(Vector2.ZERO, r, -1.05, 1.05, 20, Color(suit_core_col.r, suit_core_col.g, suit_core_col.b, 0.90 * alpha), 7.0 * alpha + 1.0, true)
		canvas.draw_arc(Vector2.ZERO, r * 0.92, -0.85, 0.85, 16, Color(1.0, 1.0, 1.0, 0.95 * alpha), 3.0 * alpha, true)
		canvas.draw_set_transform(Vector2.ZERO)
	for mb in suit_mega_beams:
		var prog := clampf(float(mb[2]) / maxf(float(mb[3]), 0.01), 0.0, 1.0)
		var env := smoothstep(0.0, 0.08, prog) * (1.0 - smoothstep(0.78, 1.0, prog))
		var from_p: Vector2 = mb[0]
		var to_p: Vector2 = mb[1]
		var diff := to_p - from_p
		var perp := Vector2(-diff.y, diff.x).normalized() if diff.length() > 1.0 else Vector2.UP
		for arc_i in 2:
			var pts := PackedVector2Array([from_p])
			for s in range(1, 10):
				var u := float(s) / 10.0
				var jit := sin(t * 72.0 + float(s) * 3.1 + float(arc_i) * 4.5) * 26.0 * env
				pts.append(from_p.lerp(to_p, u) + perp * jit)
			pts.append(to_p)
			canvas.draw_polyline(pts, Color(suit_core_col.r, suit_core_col.g, suit_core_col.b, 0.72 * env), 3.2, true)
			canvas.draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.90 * env), 1.4, true)
	for eb in enemy_bolts:
		var p_eb: Vector2 = eb[0]
		var v_eb: Vector2 = eb[1]
		var dir := v_eb.normalized()
		var tail := p_eb - dir * 42.0
		canvas.draw_line(tail, p_eb, Color(1.0, 0.12, 0.08, 0.55), 12.0, true)
		canvas.draw_line(p_eb - dir * 28.0, p_eb, Color(1.0, 0.42, 0.12, 0.92), 6.0, true)
		canvas.draw_line(p_eb - dir * 14.0, p_eb, Color(1.0, 0.95, 0.85, 0.98), 2.8, true)
		canvas.draw_circle(p_eb, 5.5, Color(1.0, 0.35, 0.15, 0.75))
		canvas.draw_circle(p_eb, 2.8, Color(1.0, 0.98, 0.90, 1.0))
