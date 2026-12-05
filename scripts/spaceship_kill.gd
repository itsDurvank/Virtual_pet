extends Node
# "spaceshipkill" play event:
# Mothership enters from left -> pet looks up tired ("huh why do this guys even try") ->
# ship deploys flying drones & pet suits up -> stylish combat (blasters, kicks, slams) ->
# downed drones catch fire & crash onto taskbar/corners then blast ->
# pet fires high-powered beam destroying the mothership in a multi-stage blast.

const SPACESHIP_PATH := "res://assets/models/spaceship.glb"
const DRONE_PATH := "res://assets/models/drone.glb"
const DRONE_COUNT := 7
const SHIP_JET_CORE := Color(0.65, 0.95, 1.0)
const SHIP_JET_OUTER := Color(0.15, 0.48, 1.0)
const ENEMY_JET_CORE := Color(1.0, 0.91, 0.46)
const ENEMY_JET_OUTER := Color(1.0, 0.12, 0.10)
const DRONE_JET_SCALE := 0.80

var pet: Node3D
var suit: Node

var ship_root: Node3D
var ship_node: Node3D
var ship_mats: Array = []          # [StandardMaterial3D, base_emission_energy, base_emission_col]
var missile_root: Node3D
var drones: Array = []             # Array of Dictionaries

var phase := ""                    # "", "arrive", "deploy", "takeoff", "combat", "boss_missile", "knockdown", "furious", "hero_rise", "beam_charge", "beam_fire", "ship_blast", "land"
var t := 0.0
var airborne := false

var ship_start := Vector2.ZERO
var ship_home := Vector2.ZERO
var ship_pos := Vector2.ZERO
var ship_vel := Vector2.ZERO
var ship_rot := Vector3(0.14, 1.05, -0.10)
var ship_hover_t := 0.0
var ship_jet_pwr := 0.45
var ship_shake := 0.0
var ship_heat := 0.0
var ship_blast_step := 0
var ship_fire_cd := 1.8

var missile_active := false
var missile_pos := Vector2.ZERO
var missile_vel := Vector2.ZERO
var missile_fire_cd := 0.0
var knocked_landed := false
var knocked_wait := 0.0
var furious_blasted := false
var knock_hover := Vector2.ZERO

var pet_vel := Vector2.ZERO
var aim_dir := Vector2.LEFT
var cur_thrust := 0.4
var arrive_said := false
var deploy_suited := false

var beats: Array = []
var beat_idx := 0
var beat_t := 0.0
var beat_sub := "approach"         # "approach", "windup", "strike", "follow"
var beat_from := Vector2.ZERO
var beat_hit_done := false
var beat_charge_done := false
var wake_cd := 0.0
var hit_pause := 0.0
var dash_spin := 0.0
var trick_kind := ""
var trick_t := 0.0
var trick_len := 0.55
var trick_dir := 1.0
var aim_t := 0.0
var prev_trail_l := Vector2.ZERO
var prev_trail_r := Vector2.ZERO
var has_trail_prev := false

var beam_perch := Vector2.ZERO
var beam_idx := -1
var beam_pulse_cd := 0.0
var beam_said_fire := false

func setup(owner_pet: Node3D) -> void:
	pet = owner_pet
	suit = owner_pet.suit
	if suit == null or suit.win == null:
		return
	_build_ship()
	_build_missile()
	_build_drones()

func _build_ship() -> void:
	ship_root = Node3D.new()
	ship_root.name = "SpaceshipBoss"
	ship_root.visible = false
	suit.win.add_child(ship_root)

	if ResourceLoader.exists(SPACESHIP_PATH):
		ship_node = (load(SPACESHIP_PATH) as PackedScene).instantiate()
		ship_root.add_child(ship_node)
		for m in ship_node.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			# Clear baked 90-deg X node rotation on Ship so +Y is up and +Z is nose
			mi.rotation = Vector3.ZERO
			if mi.mesh == null:
				continue
			for s_i in mi.mesh.get_surface_count():
				var src_mat := mi.get_active_material(s_i)
				if src_mat is StandardMaterial3D:
					var dup := src_mat.duplicate() as StandardMaterial3D
					mi.set_surface_override_material(s_i, dup)
					ship_mats.append([dup, dup.emission_energy_multiplier, dup.emission])
	else:
		var fallback := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(5.0, 1.4, 3.6)
		fallback.mesh = box
		ship_root.add_child(fallback)
		ship_node = fallback

	var fill := OmniLight3D.new()
	fill.position = Vector3(3.0, 4.0, 6.0)
	fill.omni_range = 28.0
	fill.light_energy = 3.2
	fill.light_color = Color(0.90, 0.95, 1.0)
	ship_root.add_child(fill)

func _build_missile() -> void:
	missile_root = Node3D.new()
	missile_root.name = "BossMissile"
	missile_root.visible = false

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.18, 0.20, 0.25)
	body_mat.metallic = 0.88
	body_mat.roughness = 0.26

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(1.0, 0.18, 0.08)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.28, 0.08)
	head_mat.emission_energy_multiplier = 4.5

	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.14
	cyl.bottom_radius = 0.14
	cyl.height = 1.25
	body.mesh = cyl
	body.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	body.material_override = body_mat
	missile_root.add_child(body)

	var head := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.15
	cone.height = 0.48
	head.mesh = cone
	head.position = Vector3(0.0, 0.0, 0.86)
	head.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	head.material_override = head_mat
	missile_root.add_child(head)

	for fi in 4:
		var fin := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.38, 0.04, 0.28)
		fin.mesh = bm
		fin.position = Vector3(0.0, 0.0, -0.45)
		fin.rotation_degrees = Vector3(0.0, 0.0, float(fi) * 45.0)
		fin.material_override = head_mat
		missile_root.add_child(fin)

	suit.win.add_child(missile_root)

func _build_drones() -> void:
	var has_glb := ResourceLoader.exists(DRONE_PATH)
	var drone_scene: PackedScene = load(DRONE_PATH) as PackedScene if has_glb else null
	for i in DRONE_COUNT:
		var root := Node3D.new()
		root.name = "SpaceDrone_%d" % i
		root.visible = false
		if drone_scene:
			var model := drone_scene.instantiate() as Node3D
			# Flip glTF -Z nose to +Z so nose eye faces forward and engines sit at -Z
			model.rotation_degrees = Vector3(0.0, 180.0, 0.0)
			root.add_child(model)
		else:
			var body := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.35
			body.mesh = sph
			root.add_child(body)

		suit.win.add_child(root)
		drones.append({
			"node": root,
			"state": "hidden",
			"spawn_t": float(i) * 0.14,
			"pos": Vector2.ZERO,
			"vel": Vector2.ZERO,
			"patrol": Vector2.ZERO,
			"rot": Vector3.ZERO,
			"spin": Vector3.ZERO,
			"crash_target": Vector2.ZERO,
			"crash_kind": "taskbar",
			"burn_t": 0.0,
			"fire_cd": 0.0,
			"shot_cd": randf_range(0.65, 1.45),
			"seed": float(i) * 1.15,
		})

func make_anims(anim: AnimationPlayer, idle_clip: String) -> void:
	var lib := anim.get_animation_library("")
	var base_idle: Animation = anim.get_animation(idle_clip)
	var n := base_idle.length
	var rest_hl := Vector3(0.91, 0.57, 0.08)
	var rest_hr := Vector3(-0.91, 0.57, 0.08)
	var rest_fl := Vector3(0.32, 0.14, 0.08)
	var rest_fr := Vector3(-0.32, 0.14, 0.08)

	# 1. Flying jet-kick: chamber right knee then snap forward/up
	var kick: Animation = base_idle.duplicate(true)
	kick.loop_mode = Animation.LOOP_NONE
	kick.length = 0.56
	pet._set_bone_keys(kick, "root", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3(0.0, 0.12, 0.0)], [0.14, Vector3(0.0, 0.20, 0.0)], [0.34, Vector3(0.0, 0.16, 0.0)], [0.56, Vector3(0.0, 0.14, 0.0)],
	])
	pet._set_bone_keys(kick, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, pet._lean(0.18)], [0.12, pet._lean(0.10, -0.35)], [0.24, pet._lean(-0.28, 0.44)], [0.42, pet._lean(-0.22, 0.36)], [0.56, pet._lean(0.20)],
	])
	pet._set_bone_keys(kick, "foot_R", Animation.TYPE_POSITION_3D, [
		[0.0, rest_fr], [0.12, Vector3(-0.38, 0.34, -0.25)], [0.24, Vector3(-0.28, 0.58, 0.96)], [0.40, Vector3(-0.28, 0.54, 0.92)], [0.56, Vector3(-0.28, 0.10, -0.24)],
	])
	pet._set_bone_keys(kick, "foot_L", Animation.TYPE_POSITION_3D, [
		[0.0, rest_fl], [0.24, Vector3(0.34, 0.16, -0.38)], [0.56, Vector3(0.28, 0.10, -0.24)],
	])
	pet._set_bone_keys(kick, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hl], [0.24, Vector3(0.95, 0.55, -0.42)], [0.56, Vector3(0.86, 0.38, -0.32)],
	])
	pet._set_bone_keys(kick, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hr], [0.24, Vector3(-0.74, 0.72, 0.45)], [0.56, Vector3(-0.86, 0.38, -0.32)],
	])
	for i in kick.get_track_count():
		kick.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
	lib.add_animation("combat_kick", kick)

	# 2. Meteor air-slam: both arms overhead wind-up -> violent downward smash
	var slam: Animation = base_idle.duplicate(true)
	slam.loop_mode = Animation.LOOP_NONE
	slam.length = 0.60
	pet._set_bone_keys(slam, "root", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3(0.0, 0.16, 0.0)], [0.18, Vector3(0.0, 0.28, 0.0)], [0.34, Vector3(0.0, -0.06, 0.0)], [0.60, Vector3(0.0, 0.12, 0.0)],
	])
	pet._set_bone_keys(slam, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, pet._lean(0.10)], [0.18, pet._lean(-0.26)], [0.34, pet._lean(0.42)], [0.48, pet._lean(0.32)], [0.60, pet._lean(0.16)],
	])
	pet._set_bone_keys(slam, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hl], [0.18, Vector3(0.48, 1.06, 0.32)], [0.34, Vector3(0.44, 0.10, 0.78)], [0.60, Vector3(0.86, 0.38, -0.32)],
	])
	pet._set_bone_keys(slam, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hr], [0.18, Vector3(-0.48, 1.06, 0.32)], [0.34, Vector3(-0.44, 0.10, 0.78)], [0.60, Vector3(-0.86, 0.38, -0.32)],
	])
	pet._set_bone_keys(slam, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, rest_fl], [0.34, Vector3(0.36, 0.14, -0.24)], [0.60, rest_fl]])
	pet._set_bone_keys(slam, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, rest_fr], [0.34, Vector3(-0.36, 0.14, -0.24)], [0.60, rest_fr]])
	for i in slam.get_track_count():
		slam.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
	lib.add_animation("combat_slam", slam)

	# 3. Finale high-powered beam: wind-up charge -> double-palm + chest thrust
	var beam: Animation = base_idle.duplicate(true)
	beam.loop_mode = Animation.LOOP_NONE
	beam.length = 2.65
	pet._set_bone_keys(beam, "root", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3(0.0, 0.08, 0.0)], [0.85, Vector3(0.0, 0.14, 0.0)], [1.05, Vector3(0.0, 0.06, -0.06)], [2.40, Vector3(0.0, 0.08, -0.04)], [2.65, Vector3(0.0, 0.08, 0.0)],
	])
	pet._set_bone_keys(beam, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, pet._lean(0.04)], [0.75, pet._lean(0.14)], [1.05, pet._lean(-0.18)], [2.35, pet._lean(-0.14)], [2.65, pet._lean(0.0)],
	])
	pet._set_bone_keys(beam, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hl], [0.45, Vector3(0.84, 0.62, -0.10)], [0.88, Vector3(0.54, 0.62, 0.18)], [1.05, Vector3(0.34, 0.68, 0.96)], [2.35, Vector3(0.34, 0.68, 0.96)], [2.65, rest_hl],
	])
	pet._set_bone_keys(beam, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hr], [0.45, Vector3(-0.84, 0.62, -0.10)], [0.88, Vector3(-0.54, 0.62, 0.18)], [1.05, Vector3(-0.34, 0.68, 0.96)], [2.35, Vector3(-0.34, 0.68, 0.96)], [2.65, rest_hr],
	])
	pet._set_bone_keys(beam, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, rest_fl], [1.05, Vector3(0.38, 0.08, 0.22)], [2.65, rest_fl]])
	pet._set_bone_keys(beam, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, rest_fr], [1.05, Vector3(-0.38, 0.06, -0.26)], [2.65, rest_fr]])
	for i in beam.get_track_count():
		beam.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
	lib.add_animation("combat_beam", beam)
	# Keep reference to n unused warning away
	if n < 0.0:
		pass

func is_airborne() -> bool:
	return airborne

func start() -> void:
	if suit == null or suit.win == null or ship_root == null:
		return
	if suit.phase != "":
		suit.hide()
	pet.rare_event_cd = pet.RARE_EVENT_COOLDOWN
	pet.set_state("spaceship")
	pet.settle()
	suit.prep_overlay()

	var sz := Vector2(suit.area.size)
	if sz.x < 100.0 or sz.y < 100.0:
		sz = Vector2(1280.0, 720.0)
	var area_pos := Vector2(suit.area.position)
	pet.pos = pet.pos.clamp(area_pos, area_pos + sz - _win_sz())

	phase = "arrive"
	t = 0.0
	airborne = false
	pet_vel = Vector2.ZERO
	aim_dir = Vector2.LEFT
	cur_thrust = 0.4
	arrive_said = false
	deploy_suited = false
	ship_shake = 0.0
	ship_hover_t = 0.0
	ship_rot = Vector3(0.14, 1.05, -0.10)
	ship_jet_pwr = 0.45
	ship_heat = 0.0
	ship_blast_step = 0
	ship_fire_cd = randf_range(1.4, 2.2)
	missile_active = false
	missile_fire_cd = 0.0
	knocked_landed = false
	knocked_wait = 0.0
	furious_blasted = false
	if missile_root:
		missile_root.visible = false
	wake_cd = 0.0
	hit_pause = 0.0
	dash_spin = 0.0
	trick_kind = ""
	trick_t = 0.0
	aim_t = 0.0
	has_trail_prev = false
	beam_idx = -1
	beam_pulse_cd = 0.0
	beam_said_fire = false

	ship_start = Vector2(-240.0, sz.y * 0.16)
	ship_home = Vector2(sz.x * 0.26, sz.y * 0.21)
	ship_pos = ship_start
	ship_vel = Vector2.ZERO
	ship_root.visible = true
	_reset_ship_heat()
	_sync_ship_transform(Vector3(0.14, 1.05, -0.10))

	for d in drones:
		d["state"] = "hidden"
		(d["node"] as Node3D).visible = false

	pet.play("idle")
	pet.face.set_mood("neutral")
	pet.say("")
	pet.fx("spaceship_look")

func stop(keep_suit := false) -> void:
	phase = ""
	airborne = false
	pet_vel = Vector2.ZERO
	if ship_root:
		ship_root.visible = false
	if missile_root:
		missile_root.visible = false
	missile_active = false
	_reset_ship_heat()
	for d in drones:
		d["state"] = "hidden"
		(d["node"] as Node3D).visible = false
	if not keep_suit and suit:
		suit.hide()

func _reset_ship_heat() -> void:
	for entry in ship_mats:
		var mat: StandardMaterial3D = entry[0]
		mat.emission_energy_multiplier = float(entry[1])
		mat.emission = entry[2]

func _win_sz() -> Vector2:
	var ws := Vector2(pet.get_window().size)
	return Vector2(400.0, 400.0) * pet.pet_size if ws.y < 10.0 else ws

func _pet_px() -> Vector2:
	return pet.pos - Vector2(suit.area.position) + _win_sz() * 0.5

func _apply_pet_px(new_px: Vector2, low: Vector2, high: Vector2, _delta: float) -> void:
	pet.pos = (Vector2(suit.area.position) + new_px - _win_sz() * 0.5).clamp(low, high)
	var ipos := Vector2i(roundi(pet.pos.x), roundi(pet.pos.y))
	if pet.get_window().position != ipos:
		pet.get_window().position = ipos
	suit.sync_window()

func _steer_pet_to(target_px: Vector2, max_spd: float, accel: float, low: Vector2, high: Vector2, delta: float) -> float:
	var cur := _pet_px()
	var diff := target_px - cur
	var dist := diff.length()
	var desired_v := Vector2.ZERO
	if dist > 1.0:
		desired_v = (diff / dist) * minf(dist * 7.5, max_spd)
	var step_dt := minf(delta, 0.033)
	pet_vel = pet_vel.lerp(desired_v, 1.0 - exp(-accel * step_dt)).limit_length(max_spd)
	_apply_pet_px(cur + pet_vel * step_dt, low, high, step_dt)
	return _pet_px().distance_to(target_px)

func subpixel_offset() -> Vector3:
	if not airborne:
		return Vector3.ZERO
	var rx: float = pet.pos.x - float(roundi(pet.pos.x))
	var ry: float = pet.pos.y - float(roundi(pet.pos.y))
	var scale_ppm := maxf(suit.ppm, 1.0)
	return Vector3(rx / scale_ppm, -ry / scale_ppm, 0.0)

func face_look() -> Vector2:
	var tgt := ship_pos
	if missile_active and phase in ["boss_missile", "furious"]:
		tgt = missile_pos
	elif phase == "combat" and beat_idx < beats.size():
		var d_idx: int = beats[beat_idx]["drone"]
		if d_idx < drones.size():
			tgt = drones[d_idx]["pos"]
	var dv := tgt - _pet_px()
	return (dv / 360.0).limit_length(1.0)

func body_fx_params(mode: String, fx_t: float) -> Array:
	# [rot, pitch, yaw, lift]
	if mode == "spaceship_look":
		var tgt := missile_pos if (missile_active and phase in ["boss_missile", "furious"]) else ship_pos
		var dv := tgt - _pet_px()
		var yaw := clampf(dv.x / 480.0, -0.58, 0.58)
		var pitch := clampf(dv.y / 480.0, -0.38, 0.04)
		return [0.07 * signf(dv.x), pitch, yaw, 0.0]
	if mode == "spaceship_hero":
		var dv := (ship_pos - _pet_px()).normalized()
		return [-dv.x * 0.16, -0.06 + sin(fx_t * 3.8) * 0.05, clampf(dv.x * 0.65, -0.70, 0.70), sin(fx_t * 4.2) * 0.05]
	if mode == "spaceship_beam":
		var dv := (ship_pos - _pet_px()).normalized()
		var tremor := sin(fx_t * 68.0) * 0.035 if phase == "beam_fire" else 0.0
		return [-dv.x * 0.14 + tremor, clampf(dv.y * 0.28, -0.32, 0.18), clampf(dv.x * 0.72, -0.82, 0.82), 0.0]
	var nx := clampf(pet_vel.x / 1000.0, -1.0, 1.0)
	var ny := clampf(pet_vel.y / 800.0, -1.0, 1.0)
	var rot := -nx * 0.56
	var yaw := nx * 0.50
	var pitch := 0.48 + ny * 0.28
	if trick_t > 0.0:
		var prog := smoothstep(0.0, 1.0, 1.0 - trick_t / maxf(trick_len, 0.1))
		if trick_kind == "roll":
			rot += prog * TAU * trick_dir
		elif trick_kind == "spin":
			yaw += prog * TAU * trick_dir
		elif trick_kind == "tornado":
			yaw += prog * TAU * 2.0 * trick_dir
			rot += sin(prog * PI) * 0.28 * trick_dir
	if aim_t > 0.0:
		var aim_mix := clampf(aim_t / 0.16, 0.0, 1.0)
		yaw = lerpf(yaw, clampf(aim_dir.x * 0.68, -0.68, 0.68), aim_mix)
		rot = lerpf(rot, -aim_dir.x * 0.20, aim_mix)
		pitch = lerpf(pitch, clampf(aim_dir.y * 0.24, -0.22, 0.22), aim_mix)
	if pet.anim.current_animation == "combat_kick":
		rot = -aim_dir.x * 0.34
		yaw = clampf(aim_dir.x * 0.78, -0.82, 0.82)
		pitch = 0.10
	elif pet.anim.current_animation == "combat_slam":
		rot = -aim_dir.x * 0.18
		yaw = clampf(aim_dir.x * 0.56, -0.60, 0.60)
		pitch = 0.28
	return [rot, pitch, yaw, 0.0]

func _hover_ship(delta: float, amp_x: float, amp_y: float, pitch_target: float, bank_amp := 0.04) -> void:
	var target_pos := ship_home + Vector2(sin(ship_hover_t * 1.1) * amp_x, sin(ship_hover_t * 2.2) * amp_y)
	var k := 1.0 - exp(-8.5 * delta)
	ship_pos = ship_pos.lerp(target_pos, k)
	var target_rot := Vector3(
		pitch_target,
		1.05 + sin(ship_hover_t * 0.9) * 0.05,
		-0.10 + sin(ship_hover_t * 1.4) * bank_amp
	)
	ship_rot = Vector3(
		lerp_angle(ship_rot.x, target_rot.x, k),
		lerp_angle(ship_rot.y, target_rot.y, k),
		lerp_angle(ship_rot.z, target_rot.z, k)
	)

func _sync_ship_transform(euler_rot: Vector3) -> void:
	if ship_root == null:
		return
	var sz := Vector2(suit.area.size)
	var desired_px := clampf(sz.x * 0.23, 250.0, 420.0)
	var sc := desired_px / (9.55 * maxf(suit.ppm, 1.0))
	var jitter := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * ship_shake if ship_shake > 0.1 else Vector2.ZERO
	ship_root.position = suit.px_to_world(ship_pos + jitter, -0.35)
	ship_root.rotation = euler_rot
	ship_root.scale = Vector3.ONE * sc

func _emit_ship_thrusters(power: float) -> void:
	if suit.overlay == null or not ship_root.visible:
		return
	var xf := ship_root.global_transform
	var back3 := xf.basis * Vector3(0.0, 0.0, -1.0)
	var back_dir := Vector2(back3.x, -back3.y)
	back_dir = back_dir.normalized() if back_dir.length_squared() > 0.01 else Vector2(-1.0, 0.08).normalized()
	for lx in [-1.10, 1.10]:
		var nozzle_w := xf * Vector3(lx, 0.16, -3.05)
		suit.overlay.add_suit_jet(suit.world_to_px(nozzle_w), back_dir, power, "ship_%s" % str(lx), SHIP_JET_CORE, SHIP_JET_OUTER, 1.15)

func _setup_combat_beats(sz: Vector2) -> void:
	# Randomized tactical sectors + jittered crash points + shuffled combat moves
	var base_sectors := [
		Vector2(0.62, 0.44),
		Vector2(0.84, 0.21),
		Vector2(0.52, 0.17),
		Vector2(0.20, 0.46),
		Vector2(0.44, 0.56),
		Vector2(0.83, 0.54),
		Vector2(0.68, 0.24),
	]
	var patrols: Array = []
	for s in base_sectors:
		var jp := Vector2(
			clampf((s.x + randf_range(-0.045, 0.045)) * sz.x, 95.0, sz.x - 95.0),
			clampf((s.y + randf_range(-0.045, 0.045)) * sz.y, 85.0, sz.y - 140.0)
		)
		patrols.append(jp)
	patrols.shuffle()

	var crash_pool := [
		["taskbar", Vector2(sz.x * randf_range(0.64, 0.82), sz.y - 16.0)],
		["corner",  Vector2(sz.x - 42.0, 42.0)],
		["corner",  Vector2(42.0, 42.0)],
		["taskbar", Vector2(sz.x * randf_range(0.28, 0.44), sz.y - 16.0)],
		["corner",  Vector2(44.0, sz.y - 40.0)],
		["taskbar", Vector2(sz.x * randf_range(0.76, 0.90), sz.y - 16.0)],
		["corner",  Vector2(sz.x - 44.0, sz.y - 40.0)],
	]
	crash_pool.shuffle()
	for i in drones.size():
		drones[i]["patrol"] = patrols[i]
		drones[i]["crash_kind"] = crash_pool[i][0]
		drones[i]["crash_target"] = crash_pool[i][1]

	var style_pool := [
		"blaster_L", "blaster_R", "kick", "kick", "slam", "slam",
		"blaster_R" if randf() < 0.5 else "blaster_L",
	]
	style_pool.shuffle()
	var quips := {
		"blaster": ["pew!", "zap!", "gotcha!", "direct hit!", "bye bye!"],
		"kick":    ["hyaa!", "too slow!", "pow!", "outta here!"],
		"slam":    ["boom!", "smash!", "and stay down!", "grounded!"],
	}

	# Order drones via nearest-neighbor chaining from pet's current side so randomized routes flow smoothly
	var remaining: Array = []
	for i in drones.size():
		remaining.append(i)
	var cur := _pet_px()
	beats = []
	for bi in drones.size():
		var best_idx := 0
		var best_dist := 1e9
		for ri in remaining.size():
			var dist := cur.distance_to(patrols[remaining[ri]])
			if dist < best_dist:
				best_dist = dist
				best_idx = ri
		var d_id: int = remaining[best_idx]
		remaining.remove_at(best_idx)
		cur = patrols[d_id]
		var st: String = style_pool[bi]
		var q_key := "blaster" if st.begins_with("blaster") else st
		var q_list: Array = quips[q_key]
		beats.append({
			"drone": d_id,
			"style": st,
			"line": q_list[randi() % q_list.size()],
		})
	beat_idx = 0
	beat_t = 0.0
	beat_sub = "approach"
	beat_from = _pet_px()
	beat_hit_done = false
	beat_charge_done = false

func _step_drones(delta: float, sz: Vector2) -> void:
	var drone_sc := clampf(sz.x * 0.052, 52.0, 76.0) / maxf(suit.ppm, 1.0)
	var pet_target := _pet_px()
	for d in drones:
		var node: Node3D = d["node"]
		var st: String = d["state"]
		if st == "hidden" or st == "blasted":
			node.visible = false
			continue
		node.visible = true
		var p: Vector2 = d["pos"]
		var v: Vector2 = d["vel"]
		if st == "launch":
			var target: Vector2 = d["patrol"]
			var to_t := target - p
			v = v.lerp(to_t.normalized() * minf(to_t.length() * 4.5, 920.0), 1.0 - exp(-5.0 * delta))
			p += v * delta
			if p.distance_to(target) < 28.0:
				d["state"] = "patrol"
				d["shot_cd"] = randf_range(0.45, 1.15)
			d["rot"] = Vector3(0.12, atan2(v.x, 220.0), clampf(-v.x / 520.0, -0.45, 0.45))
		elif st == "patrol":
			var age := t + float(d["seed"])
			# Wide, smooth fighter-jet figure-8 strafing arcs instead of tight buzzing
			var target: Vector2 = (d["patrol"] as Vector2) + Vector2(sin(age * 1.15) * 115.0, sin(age * 2.3) * 34.0)
			target = target.clamp(Vector2(70.0, 65.0), Vector2(sz.x - 70.0, sz.y - 120.0))
			var desired := (target - p) * 2.6
			v = v.lerp(desired, 1.0 - exp(-4.5 * delta))
			p += v * delta
			var to_pet := pet_target - p
			var aim_yaw := atan2(to_pet.x, maxf(absf(to_pet.y), 140.0)) * 0.75
			d["rot"] = Vector3(0.14 + clampf(to_pet.y / 800.0, -0.15, 0.25), aim_yaw, clampf(-v.x / 380.0, -0.52, 0.52))
			if phase in ["deploy", "takeoff", "combat"]:
				d["shot_cd"] = float(d["shot_cd"]) - delta
				if float(d["shot_cd"]) <= 0.0 and suit.overlay:
					d["shot_cd"] = randf_range(1.15, 1.95)
					suit.overlay.add_enemy_bolt(p + to_pet.normalized() * 18.0, pet_target + Vector2(randf_range(-45.0, 45.0), randf_range(-30.0, 30.0)), 1040.0)
			if suit.overlay:
				var dxf := node.global_transform
				var b3 := dxf.basis * Vector3(0.0, 0.0, -1.0)
				var jdir := Vector2(b3.x, -b3.y)
				jdir = jdir.normalized() if jdir.length_squared() > 0.01 else Vector2(-0.5, 0.3).normalized()
				for lx in [-0.24, 0.24]:
					suit.overlay.add_suit_jet(suit.world_to_px(dxf * Vector3(lx, 0.02, -0.66)), jdir, 0.56, "dr_%s_%s" % [str(d["seed"]), str(lx)], ENEMY_JET_CORE, ENEMY_JET_OUTER, DRONE_JET_SCALE)
		elif st == "crashing":
			var ct: Vector2 = d["crash_target"]
			var to_ct := ct - p
			var dist := to_ct.length()
			var desired_v := to_ct.normalized() * 1650.0 + Vector2(0.0, 220.0)
			v = v.lerp(desired_v, 1.0 - exp(-12.5 * delta))
			p += v * delta
			d["rot"] = (d["rot"] as Vector3) + (d["spin"] as Vector3) * delta
			d["fire_cd"] = float(d["fire_cd"]) - delta
			if float(d["fire_cd"]) <= 0.0 and suit.overlay:
				d["fire_cd"] = 0.018
				suit.overlay.add_fire_puff(p, -v * 0.14, randf_range(14.0, 24.0), true)
			if dist < 34.0 or p.y >= sz.y - 16.0 or p.x <= 24.0 or p.x >= sz.x - 24.0 or p.y <= 24.0:
				p = p.clamp(Vector2(28.0, 28.0), Vector2(sz.x - 28.0, sz.y - 14.0))
				d["state"] = "burning"
				d["burn_t"] = 0.0
				v = Vector2(clampf(v.x * 0.18, -140.0, 140.0), 0.0 if d["crash_kind"] == "taskbar" else clampf(v.y * 0.12, -80.0, 80.0))
				if suit.overlay:
					suit.overlay.add_suit_impact(p)
					suit.overlay.add_fire_puff(p, Vector2(0, -70), 26.0, true)
		elif st == "burning":
			d["burn_t"] = float(d["burn_t"]) + delta
			p = (p + v * delta).clamp(Vector2(28.0, 28.0), Vector2(sz.x - 28.0, sz.y - 14.0))
			v *= 0.82
			d["rot"] = (d["rot"] as Vector3) + Vector3(4.0, 6.0, 5.0) * delta
			d["fire_cd"] = float(d["fire_cd"]) - delta
			if float(d["fire_cd"]) <= 0.0 and suit.overlay:
				d["fire_cd"] = 0.022
				suit.overlay.add_fire_puff(p, Vector2(0, -60), randf_range(18.0, 28.0), true)
			if float(d["burn_t"]) >= 0.24:
				d["state"] = "blasted"
				node.visible = false
				if suit.overlay:
					suit.overlay.add_explosion(p, 165.0, 1.25, 14, sz.y - 10.0)
		d["pos"] = p
		d["vel"] = v
		node.position = suit.px_to_world(p, 0.15)
		node.rotation = d["rot"]
		var sc_vec := Vector3.ONE * drone_sc
		if st == "crashing":
			sc_vec *= Vector3(0.86, 0.86, 0.86)
		elif st == "burning":
			sc_vec *= Vector3(1.15, 0.45, 1.15)
		node.scale = sc_vec

func _trigger_drone_crash(d: Dictionary, impulse_dir: Vector2) -> void:
	d["state"] = "crashing"
	d["burn_t"] = 0.0
	d["fire_cd"] = 0.0
	d["vel"] = impulse_dir.normalized() * 1050.0 + Vector2(0.0, 240.0)
	d["spin"] = Vector3(randf_range(16.0, 24.0), randf_range(-20.0, 20.0), randf_range(18.0, 26.0))
	var p: Vector2 = d["pos"]
	if suit.overlay:
		suit.overlay.add_fire_puff(p, Vector2.ZERO, 24.0, true)

func tick(delta: float, low: Vector2, high: Vector2) -> void:
	if phase == "" or suit == null:
		return
	if high.x <= low.x or high.y <= low.y:
		low = Vector2.ZERO
		high = Vector2(1280.0, 720.0) - _win_sz()
	ship_hover_t += delta
	if hit_pause > 0.0:
		hit_pause = maxf(hit_pause - delta, 0.0)
		if ship_root and ship_root.visible:
			_hover_ship(delta, 10.0, 8.0, 0.14)
			_sync_ship_transform(ship_rot)
			_emit_ship_thrusters(ship_jet_pwr)
		if suit.overlay:
			suit.overlay.sync_suit_fx()
		return
	pet.neglect = 0.0
	var cam_rect: Rect2 = suit.prep_overlay()
	var sz := Vector2(suit.area.size)
	if sz.x < 100.0 or sz.y < 100.0:
		sz = Vector2(1280.0, 720.0)
	var area_pos := Vector2(suit.area.position)
	pet.pos = pet.pos.clamp(area_pos, area_pos + sz - _win_sz())

	t += delta
	if suit.overlay:
		suit.overlay.suit_jets.clear()
		suit.overlay.suit_charges.clear()

	match phase:
		"arrive":
			var u := clampf(t / 1.15, 0.0, 1.0)
			var eu := 1.0 - pow(1.0 - u, 3.0)
			ship_pos = ship_start.lerp(ship_home, eu)
			var hover_y := sin(ship_hover_t * 2.2) * 8.0 * smoothstep(0.6, 1.0, u)
			ship_pos.y += hover_y
			ship_pos.x += sin(ship_hover_t * 1.1) * 10.0 * smoothstep(0.6, 1.0, u)
			var brake_pitch := sin(u * PI) * 0.14
			var bank := lerpf(-0.26, -0.10 + 0.04 * sin(ship_hover_t * 1.4), smoothstep(0.4, 1.0, u))
			ship_rot = Vector3(0.14 - brake_pitch, 1.05 + sin(ship_hover_t * 0.9) * 0.05 * smoothstep(0.6, 1.0, u), bank)
			ship_jet_pwr = lerpf(1.35, 0.48, u)
			if t >= 1.00 and not arrive_said:
				arrive_said = true
				pet.face.set_mood("bored")
				pet.say("huh why do this guys even try")
			if t >= 2.65:
				phase = "deploy"
				t = 0.0
				_setup_combat_beats(sz)
				pet.say("")
				pet.face.set_mood("suspicious")

		"deploy":
			var bay_flare := sin(clampf(t / 1.0, 0.0, 1.0) * PI) * 0.12
			_hover_ship(delta, 8.0, 8.0, 0.14 - bay_flare)
			ship_jet_pwr = 0.48

			for d in drones:
				if d["state"] == "hidden" and t >= float(d["spawn_t"]) * 0.65:
					d["state"] = "launch"
					d["pos"] = ship_pos + Vector2(22.0, 22.0)
					d["vel"] = Vector2(340.0, 140.0)
					if suit.overlay:
						suit.overlay.add_suit_snap(d["pos"])

			if t >= 0.20 and not deploy_suited:
				deploy_suited = true
				suit.begin_external_suit_in(randi() % 2)
				pet.play("iron_suit_up", 1.55)
				pet.say("alright, suit up!")

			var armor_done := false
			if deploy_suited:
				armor_done = suit.step_armor_flight((t - 0.20) * 1.55, true, cam_rect)
			if deploy_suited and armor_done and t >= 1.95:
				suit.show_locked_suit()
				airborne = true
				phase = "takeoff"
				t = 0.0
				wake_cd = 0.0
				has_trail_prev = false
				pet_vel = Vector2(0.0, -560.0)
				pet.play("iron_fly")
				pet.face.set_mood("star")
				pet.fx("spaceship_combat")
				pet.say("let's clear the sky!")
				if suit.overlay:
					suit.overlay.add_suit_landing_shock(_pet_px() + Vector2(0.0, 42.0))

		"takeoff":
			_hover_ship(delta, 10.0, 8.0, 0.14)
			ship_jet_pwr = 0.45

			var launch_target := Vector2(clampf(_pet_px().x, sz.x * 0.28, sz.x * 0.78), sz.y * 0.56)
			_steer_pet_to(launch_target, 1450.0, 14.0, low, high, delta)
			aim_dir = (drones[0]["pos"] as Vector2 - _pet_px()).normalized()
			_emit_pet_jets(1.25)
			if t >= 0.36:
				phase = "combat"
				t = 0.0
				beat_t = 0.0
				beat_sub = "approach"
				beat_hit_done = false
				beat_charge_done = false

		"combat":
			_hover_ship(delta, 10.0, 8.0, 0.14)
			ship_jet_pwr = 0.45
			if trick_t > 0.0:
				trick_t = maxf(trick_t - delta, 0.0)
				if trick_t <= 0.0:
					trick_kind = ""
			aim_t = maxf(aim_t - delta, 0.0)

			if beat_idx < beats.size():
				var b: Dictionary = beats[beat_idx]
				var d: Dictionary = drones[int(b["drone"])]
				var d_pos: Vector2 = d["pos"]
				var style: String = b["style"]
				beat_t += delta
				var cur_p := _pet_px()
				aim_dir = (d_pos - cur_p).normalized()

				if style.begins_with("blaster"):
					var is_left := style == "blaster_L"
					var side_off := -220.0 if cur_p.x < d_pos.x else 220.0
					var vantage := Vector2(
						clampf(d_pos.x + side_off, 105.0, sz.x - 105.0),
						clampf(d_pos.y + 80.0, 110.0, sz.y - 130.0)
					)
					var hand_role := "hand_l" if is_left else "hand_r"
					var palm: Vector2 = suit.world_to_px(suit.part_world_center(hand_role))
					if beat_sub == "approach":
						var dist := _steer_pet_to(vantage, 1500.0, 14.0, low, high, delta)
						if trick_t <= 0.0 and dist > 260.0 and beat_t < 0.05:
							trick_kind = "roll"
							trick_len = 0.45
							trick_t = trick_len
							trick_dir = 1.0 if (vantage.x - cur_p.x) >= 0.0 else -1.0
						if dist < 110.0 or beat_t >= 0.55:
							beat_sub = "windup"
							beat_t = 0.0
							trick_kind = ""
							trick_t = 0.0
							aim_t = 0.34
							pet.play("iron_shoot_L" if is_left else "iron_shoot_R", 1.15)
							pet.anim.queue("iron_fly")
					elif beat_sub == "windup":
						_steer_pet_to(vantage, 520.0, 11.0, low, high, delta)
						aim_t = 0.30
						suit.overlay.add_suit_charge(palm, clampf(beat_t / 0.16, 0.30, 1.15))
						if beat_t >= 0.16:
							beat_sub = "follow"
							beat_t = 0.0
							suit.overlay.add_suit_beam(palm, d_pos)
							suit.overlay.add_suit_impact(d_pos)
							suit.overlay.add_suit_snap(d_pos)
							pet.say(b["line"])
							_trigger_drone_crash(d, (d["crash_target"] as Vector2) - d_pos)
					else:
						_steer_pet_to(vantage + Vector2(-aim_dir.x * 40.0, 12.0), 420.0, 8.0, low, high, delta)
						if beat_t >= 0.18:
							_advance_beat()

				elif style == "kick":
					var in_dir := (d_pos - cur_p).normalized()
					if beat_sub == "approach":
						var dist := _steer_pet_to(d_pos - in_dir * 66.0, 1650.0, 15.0, low, high, delta)
						if trick_t <= 0.0 and dist > 280.0 and beat_t < 0.05:
							trick_kind = "spin"
							trick_len = 0.42
							trick_t = trick_len
							trick_dir = 1.0 if in_dir.x >= 0.0 else -1.0
						if dist < 140.0 or beat_t >= 0.52:
							beat_sub = "windup"
							beat_t = 0.0
							trick_kind = ""
							trick_t = 0.0
							aim_t = 0.32
							pet.play("combat_kick", 1.15)
							pet.anim.queue("iron_fly")
					elif beat_sub == "windup":
						var dist := _steer_pet_to(d_pos - in_dir * 34.0, 1350.0, 16.0, low, high, delta)
						aim_t = 0.28
						if (beat_t >= 0.13 and dist < 85.0) or beat_t >= 0.20:
							beat_sub = "follow"
							beat_t = 0.0
							suit.overlay.add_slash_hit(d_pos, in_dir, 78.0)
							suit.overlay.add_suit_wake(d_pos, in_dir, 56.0)
							pet.say(b["line"])
							_trigger_drone_crash(d, (d["crash_target"] as Vector2) - d_pos)
							hit_pause = 0.065
					else:
						_steer_pet_to(d_pos + Vector2(in_dir.x * 55.0, -32.0), 680.0, 8.0, low, high, delta)
						if beat_t >= 0.20:
							_advance_beat()

				elif style == "slam":
					var above := Vector2(d_pos.x, maxf(d_pos.y - 125.0, 76.0))
					var strike := Vector2(d_pos.x, minf(d_pos.y - 8.0, sz.y - 110.0))
					if beat_sub == "approach":
						var dist := _steer_pet_to(above, 1550.0, 14.5, low, high, delta)
						if dist < 95.0 or beat_t >= 0.52:
							beat_sub = "windup"
							beat_t = 0.0
							aim_t = 0.34
							pet.play("combat_slam", 1.15)
							pet.anim.queue("iron_fly")
					elif beat_sub == "windup":
						_steer_pet_to(above, 550.0, 12.0, low, high, delta)
						aim_t = 0.30
						if beat_t >= 0.14:
							beat_sub = "strike"
							beat_t = 0.0
					elif beat_sub == "strike":
						var dist := _steer_pet_to(strike, 2000.0, 24.0, low, high, delta)
						if dist < 54.0 or beat_t >= 0.20:
							beat_sub = "follow"
							beat_t = 0.0
							suit.overlay.add_slash_hit(d_pos, Vector2.DOWN, 84.0)
							suit.overlay.add_suit_wake(d_pos, Vector2.DOWN, 62.0)
							pet.say(b["line"])
							_trigger_drone_crash(d, Vector2(0.0, 1.0))
							hit_pause = 0.065
					else:
						_steer_pet_to(strike + Vector2(0.0, -52.0), 580.0, 8.0, low, high, delta)
						if beat_t >= 0.20:
							_advance_beat()

				var spd := pet_vel.length()
				cur_thrust = lerpf(cur_thrust, clampf(0.55 + spd / 950.0, 0.50, 1.50), 1.0 - exp(-12.0 * delta))
				_emit_pet_jets(cur_thrust)
				wake_cd -= delta
				if wake_cd <= 0.0 and spd > 520.0:
					wake_cd = 0.085
					suit.overlay.add_suit_wake(_pet_px(), pet_vel.normalized(), 38.0 * pet.pet_size)
				ship_fire_cd -= delta
				if ship_fire_cd <= 0.0 and suit.overlay:
					ship_fire_cd = randf_range(1.6, 2.5)
					for k in 2:
						suit.overlay.add_enemy_bolt(ship_pos + Vector2(62.0, float(k) * 14.0), _pet_px() + Vector2(randf_range(-50.0, 50.0), float(k - 1) * 35.0), 1120.0)
			else:
				trick_kind = ""
				trick_t = 0.0
				aim_t = 0.0
				phase = "boss_missile"
				t = 0.0
				knock_hover = Vector2(
					clampf(_pet_px().x + randf_range(-110.0, 110.0), sz.x * 0.46, sz.x * 0.84),
					sz.y * randf_range(0.30, 0.50)
				)
				pet.play("iron_hover")
				pet.face.set_mood("surprised")
				pet.say("huh?!")
				pet.fx("spaceship_combat")
				_launch_missile(ship_pos + Vector2(65.0, 20.0), knock_hover, 1550.0)

		"boss_missile":
			_hover_ship(delta, 8.0, 6.0, 0.24, 0.02)
			ship_jet_pwr = 0.50
			_steer_pet_to(knock_hover, 780.0, 7.0, low, high, delta)
			_emit_pet_jets(0.45)
			if missile_active:
				# Gently home Missile 1 onto the pet so it lands cleanly
				var to_p := (_pet_px() - missile_pos).normalized()
				missile_vel = missile_vel.lerp(to_p * 1550.0, 1.0 - exp(-6.0 * delta))
			if (missile_active and missile_pos.distance_to(_pet_px()) < 62.0) or t >= 0.85:
				var hit_p := _pet_px()
				missile_active = false
				if missile_root:
					missile_root.visible = false
				if suit.overlay:
					suit.overlay.add_explosion(hit_p, 200.0, 1.35, 16, sz.y - 10.0)
				phase = "knockdown"
				t = 0.0
				knocked_landed = false
				knocked_wait = 0.0
				# Knockback scatters naturally away from ship/impact so fall spot varies each run
				var push_x := randf_range(120.0, 360.0) if hit_p.x < sz.x * 0.72 else randf_range(-260.0, -80.0)
				if hit_p.x < sz.x * 0.42:
					push_x = randf_range(220.0, 420.0)
				pet_vel = Vector2(push_x, randf_range(640.0, 840.0))
				pet.play("dangle")
				pet.face.set_mood("scared")
				pet.say("woah—!!")

		"knockdown":
			_hover_ship(delta, 8.0, 6.0, 0.18, 0.03)
			ship_jet_pwr = 0.45
			var floor_px_y := high.y - float(suit.area.position.y) + _win_sz().y * 0.5
			if not knocked_landed:
				pet_vel.y += 2400.0 * delta
				var cur := _pet_px()
				var next_p := cur + pet_vel * minf(delta, 0.033)
				if next_p.y >= floor_px_y - 4.0:
					next_p.y = floor_px_y
					_apply_pet_px(next_p, low, high, delta)
					pet_vel = Vector2.ZERO
					knocked_landed = true
					airborne = false
					pet.play("land_hard")
					pet.face.set_mood("squeeze")
					pet.say("oof...!")
					if suit.overlay:
						suit.overlay.add_suit_landing_shock(next_p + Vector2(0.0, 34.0))
				else:
					_apply_pet_px(next_p, low, high, delta)
			else:
				knocked_wait += delta
				if knocked_wait >= 0.34:
					phase = "furious"
					t = 0.0
					furious_blasted = false
					pet.play("idle")
					pet.face.set_mood("angry")
					pet.say("...now i'm MAD.")
					pet.fx("spaceship_look")
					_launch_missile(ship_pos + Vector2(65.0, 20.0), _pet_px(), 1240.0)

		"furious":
			_hover_ship(delta, 8.0, 6.0, 0.20, 0.03)
			ship_jet_pwr = 0.45
			if suit.suit_idx == 0 and suit.mask_t < 1.0:
				suit.mask_t = move_toward(suit.mask_t, 1.0, delta / 0.14)
				suit.show_locked_suit()
			if t >= 0.38 and not furious_blasted:
				pet.say("ENOUGH!!")
			if not furious_blasted and ((missile_active and missile_pos.distance_to(_pet_px()) < 165.0) or t >= 0.86):
				furious_blasted = true
				var blast_p := missile_pos if missile_active else (_pet_px() + Vector2(-80.0, -80.0))
				missile_active = false
				if missile_root:
					missile_root.visible = false
				if suit.overlay:
					suit.overlay.add_suit_landing_shock(_pet_px() + Vector2(0.0, 32.0))
					suit.overlay.add_suit_snap(blast_p)
					suit.overlay.add_explosion(blast_p, 175.0, 1.3, 14, sz.y - 10.0)
			if furious_blasted and t >= 1.02:
				airborne = true
				phase = "hero_rise"
				t = 0.0
				beam_perch = Vector2(
					clampf(_pet_px().x + randf_range(-90.0, 90.0), sz.x * 0.54, sz.x * 0.84),
					sz.y * randf_range(0.46, 0.62)
				)
				pet.play("iron_hover")
				pet.face.set_mood("angry")
				pet.say("my turn.")
				pet.fx("spaceship_hero")
				if suit.overlay:
					suit.overlay.add_suit_landing_shock(_pet_px() + Vector2(0.0, 38.0))

		"hero_rise":
			_hover_ship(delta, 8.0, 6.0, 0.14)
			ship_jet_pwr = 0.45
			if suit.suit_idx == 0 and suit.mask_t > 0.0:
				suit.mask_t = move_toward(suit.mask_t, 0.0, delta / 0.16)
				suit.show_locked_suit()
			var dist := _steer_pet_to(beam_perch, 1150.0, 11.0, low, high, delta)
			_emit_pet_jets(1.15)
			if (t >= 0.65 and dist < 60.0) or t >= 0.85:
				if suit.suit_idx == 0:
					suit.mask_t = 0.0
					suit.show_locked_suit()
				phase = "beam_charge"
				t = 0.0
				pet.play("combat_beam")
				pet.face.set_mood("angry")
				pet.fx("spaceship_beam")

		"beam_charge":
			_hover_ship(delta, 8.0, 6.0, 0.14)
			ship_jet_pwr = 0.45

			var u := clampf(t / 1.25, 0.0, 1.0)
			_steer_pet_to(beam_perch, 940.0, 8.5, low, high, delta)
			aim_dir = (ship_pos - _pet_px()).normalized()
			_emit_pet_jets(0.60)

			var gl: Vector2 = suit.world_to_px(suit.part_world_center("hand_l"))
			var gr: Vector2 = suit.world_to_px(suit.part_world_center("hand_r"))
			var chest: Vector2 = suit.world_to_px(suit.part_world_center("chest"))
			var charge_pwr := clampf(u * 1.35, 0.25, 1.40)
			suit.overlay.add_suit_charge(gl, charge_pwr * 0.90)
			suit.overlay.add_suit_charge(gr, charge_pwr * 0.90)
			suit.overlay.add_suit_charge(chest, charge_pwr * 1.20)
			if randf() < 0.72:
				var ang := randf_range(0.0, TAU)
				var sp_pos: Vector2 = chest + Vector2(cos(ang), sin(ang)) * randf_range(45.0, 95.0)
				suit.overlay.suit_sparks.append([sp_pos, (chest - sp_pos).normalized() * 260.0, 0.0, 0.22, 3.2])

			if t >= 0.72 and not beam_said_fire:
				beam_said_fire = true
				pet.say("MAXIMUM BEAM!!")
			if t >= 1.22:
				phase = "beam_fire"
				t = 0.0
				beam_pulse_cd = 0.0
				var origin: Vector2 = _beam_origin()
				beam_idx = suit.overlay.suit_mega_beams.size()
				suit.overlay.add_mega_beam(origin, ship_pos, 1.65, 240.0 * clampf(pet.pet_size, 0.75, 1.20))
				suit.overlay.add_suit_wake(origin, (ship_pos - origin).normalized(), 62.0)

		"beam_fire":
			var u := clampf(t / 1.65, 0.0, 1.0)
			ship_shake = lerpf(4.0, 18.0, u)
			ship_heat = u
			ship_pos = ship_pos.lerp(ship_home + Vector2(-20.0 * u, -12.0 * u), 1.0 - exp(-10.0 * delta))
			ship_rot = Vector3(0.14 - 0.34 * u, 1.05 - 0.18 * u, -0.10 + 0.16 * sin(t * 32.0) * u)
			ship_jet_pwr = 0.35
			_apply_ship_heat(u)

			_steer_pet_to(beam_perch + (beam_perch - ship_pos).normalized() * 14.0 * sin(u * PI), 400.0, 8.0, low, high, delta)
			var origin: Vector2 = _beam_origin()
			suit.overlay.update_mega_beam(beam_idx, origin, ship_pos)
			suit.overlay.add_suit_charge(origin, 1.35)
			_emit_pet_jets(1.15)

			beam_pulse_cd -= delta
			if beam_pulse_cd <= 0.0:
				beam_pulse_cd = 0.085
				var bdir: Vector2 = (ship_pos - origin).normalized()
				suit.overlay.add_suit_wake(origin.lerp(ship_pos, 0.22), bdir, 48.0)
				suit.overlay.add_fire_puff(ship_pos + Vector2(randf_range(-46.0, 46.0), randf_range(-24.0, 24.0)), -bdir * 95.0, randf_range(20.0, 34.0), true)
				for _s in 4:
					var sa := randf_range(0.0, TAU)
					suit.overlay.suit_sparks.append([ship_pos, Vector2(cos(sa), sin(sa)) * randf_range(190.0, 460.0), 0.0, 0.34, 3.8])

			if t >= 1.65:
				phase = "ship_blast"
				t = 0.0
				ship_blast_step = 0
				ship_shake = 24.0
				suit.overlay.add_explosion(ship_pos, 360.0, 1.4, 26, sz.y - 10.0)
				pet.say("boom!!")

		"ship_blast":
			ship_shake = maxf(ship_shake - 12.0 * delta, 0.0)
			if ship_root.visible:
				ship_rot = Vector3(0.05 + t * 1.4, 1.05 + t * 0.9, -0.10 + t * 2.2)
			if t >= 0.14 and ship_blast_step == 0:
				ship_blast_step = 1
				suit.overlay.add_explosion(ship_pos + Vector2(-85.0, -20.0), 260.0, 1.3, 18, sz.y - 10.0)
				suit.overlay.add_explosion(ship_pos + Vector2(25.0, -40.0), 210.0, 1.25, 10, sz.y - 10.0)
			if t >= 0.28 and ship_blast_step == 1:
				ship_blast_step = 2
				suit.overlay.add_explosion(ship_pos + Vector2(90.0, 18.0), 285.0, 1.35, 18, sz.y - 10.0)
				suit.overlay.add_explosion(ship_pos + Vector2(-20.0, 26.0), 230.0, 1.25, 12, sz.y - 10.0)
				ship_root.visible = false
			if t >= 0.72 and ship_blast_step == 2:
				ship_blast_step = 3
				pet.play("iron_fly")
				pet.say("all clear!")
			_steer_pet_to(beam_perch, 400.0, 6.0, low, high, delta)
			_emit_pet_jets(0.45)
			if t >= 1.50:
				phase = "land"
				t = 0.0
				pet.fx("spaceship_combat")

		"land":
			var floor_px_y := high.y - float(suit.area.position.y) + _win_sz().y * 0.5
			var target_px := Vector2(_pet_px().x, floor_px_y)
			var dist := _steer_pet_to(target_px, 920.0, 8.5, low, high, delta)
			_emit_pet_jets(clampf(dist / 260.0, 0.18, 0.75))
			if dist < 12.0 or t >= 0.90:
				pet.pos.y = high.y
				pet.get_window().position = Vector2i(roundi(pet.pos.x), roundi(pet.pos.y))
				stop(true)
				suit.phase = "hold"
				suit.hold = 14.0
				suit.mask_open = false
				suit.mask_t = 0.0
				suit.mask_cd = 3.0
				suit.trigger_landing_pose("easy. nap time?")
				return

	if ship_root and ship_root.visible:
		suit.sync_window()
		_sync_ship_transform(ship_rot)
		_emit_ship_thrusters(ship_jet_pwr)
	_step_drones(delta, sz)
	_step_missile(delta)
	_step_enemy_deflect()
	if suit.overlay:
		suit.overlay.sync_suit_fx()

func _launch_missile(from_p: Vector2, target_p: Vector2, speed: float) -> void:
	missile_active = true
	missile_pos = from_p
	missile_vel = (target_p - from_p).normalized() * speed
	missile_fire_cd = 0.0
	if missile_root:
		missile_root.visible = true
	if suit.overlay:
		suit.overlay.add_suit_snap(from_p)

func _step_missile(delta: float) -> void:
	if not missile_active or missile_root == null:
		return
	missile_pos += missile_vel * delta
	var sz := Vector2(suit.area.size)
	if sz.x < 100.0 or sz.y < 100.0:
		sz = Vector2(1280.0, 720.0)
	var m_sc := clampf(sz.x * 0.048, 44.0, 68.0) / maxf(suit.ppm, 1.0)
	var dir := missile_vel.normalized()
	missile_root.position = suit.px_to_world(missile_pos, 0.25)
	missile_root.rotation = Vector3(-asin(clampf(-dir.y, -0.95, 0.95)), atan2(dir.x, 0.45), 0.0)
	missile_root.scale = Vector3.ONE * m_sc
	if suit.overlay:
		var back := -dir
		suit.overlay.add_suit_jet(missile_pos + back * 26.0, back, 1.15, "boss_msl", ENEMY_JET_CORE, ENEMY_JET_OUTER)
		missile_fire_cd -= delta
		if missile_fire_cd <= 0.0:
			missile_fire_cd = 0.025
			suit.overlay.add_fire_puff(missile_pos + back * 22.0, back * 140.0, 16.0, true)

func _step_enemy_deflect() -> void:
	if suit.overlay == null or not airborne:
		return
	var cur_p := _pet_px()
	var bolts: Array = suit.overlay.enemy_bolts
	for i in range(bolts.size() - 1, -1, -1):
		var bp: Vector2 = bolts[i][0]
		if bp.distance_to(cur_p) < 52.0:
			suit.overlay.add_suit_snap(bp)
			bolts.remove_at(i)

func _advance_beat() -> void:
	beat_idx += 1
	beat_t = 0.0
	beat_sub = "approach"
	beat_hit_done = false
	beat_charge_done = false

func _apply_ship_heat(u: float) -> void:
	var hot := Color(1.0, 0.42, 0.08).lerp(Color(1.0, 0.92, 0.65), clampf((u - 0.5) * 2.0, 0.0, 1.0))
	for entry in ship_mats:
		var mat: StandardMaterial3D = entry[0]
		mat.emission = (entry[2] as Color).lerp(hot, u)
		mat.emission_energy_multiplier = lerpf(float(entry[1]), 9.5, u)

func _beam_origin() -> Vector2:
	var gl: Vector2 = suit.world_to_px(suit.part_world_center("hand_l"))
	var gr: Vector2 = suit.world_to_px(suit.part_world_center("hand_r"))
	var chest: Vector2 = suit.world_to_px(suit.part_world_center("chest"))
	return gl.lerp(gr, 0.5).lerp(chest, 0.35)

func _emit_pet_jets(pwr: float) -> void:
	if suit.overlay == null:
		return
	var jdir := -pet_vel.normalized() if pet_vel.length() > 90.0 else Vector2(0.0, 1.0)
	var b_l: Vector2 = suit.world_to_px(suit.part_world_center("boot_l") + Vector3(0.0, -0.10, 0.0))
	var b_r: Vector2 = suit.world_to_px(suit.part_world_center("boot_r") + Vector3(0.0, -0.10, 0.0))
	suit.overlay.add_suit_jet(b_l, jdir, pwr, "sk_bl")
	suit.overlay.add_suit_jet(b_r, jdir, pwr, "sk_br")
	if phase in ["combat", "hero_rise", "land"]:
		var g_l: Vector2 = suit.world_to_px(suit.part_world_center("hand_l") + Vector3(0.0, -0.06, 0.0))
		var g_r: Vector2 = suit.world_to_px(suit.part_world_center("hand_r") + Vector3(0.0, -0.06, 0.0))
		var cur_an: String = pet.anim.current_animation
		if cur_an != "iron_shoot_L":
			suit.overlay.add_suit_jet(g_l, jdir, pwr * 0.72, "sk_hl")
		if cur_an != "iron_shoot_R":
			suit.overlay.add_suit_jet(g_r, jdir, pwr * 0.72, "sk_hr")
	if phase == "combat" and pet_vel.length() > 450.0:
		if has_trail_prev:
			suit.overlay.suit_trails.append([prev_trail_l, b_l, 0.0, 0.22, 8.0])
			suit.overlay.suit_trails.append([prev_trail_r, b_r, 0.0, 0.22, 8.0])
		prev_trail_l = b_l
		prev_trail_r = b_r
		has_trail_prev = true
	else:
		has_trail_prev = false
