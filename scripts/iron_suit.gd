extends Node
# Iron Man Mark VII suit-up sequence: full-monitor corner fly-in, hero pose,
# garage stabilizer hover, randomized supersonic flyby, and screen repulsor blasts.

const PropsScript := preload("res://scripts/props.gd")

const SUIT_FLY := 1.05         # seconds one armor piece takes to fly across the monitor
const SUIT_POSE_TIME := 1.25   # seconds hero pause ("i am... iron pet.") before thrusters ignite
const SUIT_HOVER_TIME := 4.2   # seconds hovering slowly in mid-air like Tony's garage test
const SUIT_ZOOM_TIME := 10.0   # seconds rocketing across the screen and blasting targets
const SUIT_LAND_TIME := 0.75   # seconds holding one of the 3 hero landing poses
const SUIT_ON_FOR := 40.0      # seconds keeping the full closed-mask suit on after landing

const SUIT_MODELS := [
	{
		"name": "Iron Man (Default)",
		"path": "res://assets/models/iron_suit.glb",
		"core": Color(0.55, 0.94, 1.0),
		"outer": Color(1.0, 0.48, 0.10),
		"parts": {
			"Boot_L":     ["foot_L", 0.05, "bottom_right", 0.8, Vector3(-0.3, 0.8, 0.4),   Vector3(0.45, -0.6, 0.55),  1.15, "boot_l"],
			"Boot_R":     ["foot_R", 0.18, "bottom_left",  0.8, Vector3(0.3, 0.8, 0.4),    Vector3(0.45, 0.6, -0.55),  1.00, "boot_r"],
			"Gauntlet_L": ["hand_L", 0.42, "mid_right",    0.9, Vector3(-0.2, -0.6, 0.6),  Vector3(-0.5, 0.8, 0.65),   0.82, "hand_l"],
			"Gauntlet_R": ["hand_R", 0.58, "top_left",     0.9, Vector3(0.2, -0.6, 0.6),   Vector3(-0.5, -0.8, -0.65), 0.70, "hand_r"],
			"Shoulder_L": ["body",   0.82, "top_right",    0.7, Vector3(-0.4, 0.3, 0.5),   Vector3(0.35, -0.7, 0.5),   0.52, "shoulder_l"],
			"Shoulder_R": ["body",   0.98, "mid_left",     0.7, Vector3(0.4, 0.3, 0.5),    Vector3(0.35, 0.7, -0.5),   0.40, "shoulder_r"],
			"Chest":      ["body",   1.28, "bottom_mid",   1.4, Vector3(0.5, 0.4, 0.7),    Vector3(0.55, 0.4, -0.35),  0.22, "chest"],
			"Helmet":     ["body",   1.75, "top_center",   1.3, Vector3(0.4, 0.25, 0.65),  Vector3(-0.45, -0.6, 0.4),  0.00, "helmet"],
		},
	},
	{
		"name": "Purple Armour",
		"path": "res://assets/models/purplearmour.blend",
		"core": Color(0.86, 0.72, 1.0),
		"outer": Color(0.52, 0.30, 1.0),
		"parts": {
			"Armor_Boot_L": ["foot_L", 0.05, "bottom_right", 0.8, Vector3(-0.3, 0.8, 0.4),   Vector3(0.45, -0.6, 0.55),  1.15, "boot_l"],
			"Armor_Boot_R": ["foot_R", 0.18, "bottom_left",  0.8, Vector3(0.3, 0.8, 0.4),    Vector3(0.45, 0.6, -0.55),  1.00, "boot_r"],
			"Armor_Arm_L":  ["hand_L", 0.42, "mid_right",    0.9, Vector3(-0.2, -0.6, 0.6),  Vector3(-0.5, 0.8, 0.65),   0.82, "hand_l"],
			"Armor_Arm_R":  ["hand_R", 0.58, "top_left",     0.9, Vector3(0.2, -0.6, 0.6),   Vector3(-0.5, -0.8, -0.65), 0.70, "hand_r"],
			"Armor_Belt":   ["body",   1.02, "mid_left",     1.0, Vector3(-0.35, 0.3, 0.5),  Vector3(0.35, -0.5, 0.4),   0.40, "belt"],
			"Armor_Belly":  ["body",   1.28, "bottom_mid",   1.4, Vector3(0.5, 0.4, 0.7),    Vector3(0.55, 0.4, -0.35),  0.22, "chest"],
			"Armor_Helmet": ["body",   1.70, "top_center",   1.3, Vector3(0.4, 0.25, 0.65),  Vector3(-0.45, -0.6, 0.4),  0.06, "helmet"],
			"Armor_Ears":   ["body",   1.82, "top_right",    1.1, Vector3(-0.3, 0.25, 0.55), Vector3(0.35, 0.5, -0.35),  0.03, "ears"],
			"Armor_Visor":  ["body",   1.90, "top_left",     1.2, Vector3(0.25, 0.2, 0.6),   Vector3(-0.35, -0.5, 0.3),  0.00, "visor"],
		},
	},
	{
		"name": "New Armour",
		"path": "res://assets/models/newarmour.blend",
		"core": Color(0.75, 0.65, 1.0),
		"outer": Color(0.35, 0.10, 0.90),
		"parts": {
			"Boot_L":     ["foot_L", 0.05, "bottom_right", 0.8, Vector3(-0.3, 0.8, 0.4),   Vector3(0.45, -0.6, 0.55),  1.15, "boot_l"],
			"Boot_R":     ["foot_R", 0.18, "bottom_left",  0.8, Vector3(0.3, 0.8, 0.4),    Vector3(0.45, 0.6, -0.55),  1.00, "boot_r"],
			"Gauntlet_L": ["hand_L", 0.42, "mid_right",    0.9, Vector3(-0.2, -0.6, 0.6),  Vector3(-0.5, 0.8, 0.65),   0.82, "hand_l"],
			"Gauntlet_R": ["hand_R", 0.58, "top_left",     0.9, Vector3(0.2, -0.6, 0.6),   Vector3(-0.5, -0.8, -0.65), 0.70, "hand_r"],
			"Shoulder_L": ["body",   0.82, "top_right",    0.7, Vector3(-0.4, 0.3, 0.5),   Vector3(0.35, -0.7, 0.5),   0.52, "shoulder_l"],
			"Shoulder_R": ["body",   0.98, "mid_left",     0.7, Vector3(0.4, 0.3, 0.5),    Vector3(0.35, 0.7, -0.5),   0.40, "shoulder_r"],
			"Chest":      ["body",   1.28, "bottom_mid",   1.4, Vector3(0.5, 0.4, 0.7),    Vector3(0.55, 0.4, -0.35),  0.22, "chest"],
			"Helmet":     ["body",   1.75, "top_center",   1.3, Vector3(0.4, 0.25, 0.65),  Vector3(-0.45, -0.6, 0.4),  0.00, "helmet"],
		},
	},
]

var pet: Node3D
var suit_parts: Array = []
var suit_idx := 0
var parts: Array = []
var phase := ""           # "", "in", "pose", "hover", "zoom", "hold", "out"
var t := 0.0
var hold := 0.0
var cur_thrust := 0.0
var prev_speed := 0.0
var trick_kind := ""       # "", "roll", "spin"
var trick_t := 0.0
var trick_len := 0.85
var trick_dir := 1.0
var trick_cd := 1.2
var hover_style := 0
var mask_open := false
var mask_t := 0.0
var mask_cd := 0.0

var win: Window
var cam: Camera3D
var overlay: Node2D
var area := Rect2i(0, 0, 1280, 720)
var ppm := 125.0

var flight_home := Vector2.ZERO
var waypoints: Array = []
var shots: Array = []
var fly_vel := Vector2.ZERO
var aim_dir := Vector2.ZERO
var aim_t := 0.0
var wake_cd := 0.0

func setup(owner_pet: Node3D) -> void:
	pet = owner_pet
	if pet.skeleton == null:
		return
	_setup_overlay()
	for def in SUIT_MODELS:
		var list: Array = []
		var path: String = def["path"]
		if ResourceLoader.exists(path):
			var scene: Node = (load(path) as PackedScene).instantiate()
			var plan: Dictionary = def["parts"]
			for part_name in plan:
				var mesh := scene.find_child(part_name, true, false) as MeshInstance3D
				var info: Array = plan[part_name]
				var idx: int = pet.skeleton.find_bone(info[0])
				if mesh == null or idx < 0:
					continue
				var attach := BoneAttachment3D.new()
				pet.skeleton.add_child(attach)
				attach.bone_name = info[0]
				mesh.get_parent().remove_child(mesh)
				mesh.owner = null
				attach.add_child(mesh)
				var rest: Transform3D = pet.skeleton.get_bone_global_rest(idx).affine_inverse()
				var center_local := mesh.get_aabb().get_center()
				mesh.transform = rest
				mesh.visible = false

				var fly := mesh.duplicate() as MeshInstance3D
				fly.visible = false
				win.add_child(fly)

				list.append({
					"node": mesh, "fly": fly, "attach": attach, "rest": rest, "center": center_local,
					"name": part_name, "delay": info[1], "corner": info[2], "fly_z": info[3],
					"arc": info[4], "bank": info[5], "out_delay": info[6], "role": info[7],
					"locked": false, "prev_screen": Vector2.ZERO, "has_prev": false,
				})
			scene.queue_free()
		suit_parts.append(list)
	if not suit_parts.is_empty():
		parts = suit_parts[0]

func _setup_overlay() -> void:
	win = Window.new()
	win.name = "SuitOverlayWin"
	win.visible = false
	win.own_world_3d = true
	win.borderless = true
	win.transparent = true
	win.transparent_bg = true
	win.always_on_top = true
	win.unfocusable = true
	win.mouse_passthrough = true
	win.gui_disable_input = true
	win.set_flag(Window.FLAG_NO_FOCUS, true)
	win.set_flag(Window.FLAG_MOUSE_PASSTHROUGH, true)
	add_child(win)

	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.2
	cam.position = Vector3(0, 1.45, 5)
	cam.current = true
	win.add_child(cam)

	var lt := DirectionalLight3D.new()
	lt.rotation_degrees = Vector3(-35, -30, 0)
	win.add_child(lt)

	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.environment.ambient_light_energy = 0.4
	win.add_child(env)

	overlay = PropsScript.new()
	overlay.visible = false
	win.add_child(overlay)

func make_anims(anim: AnimationPlayer, idle_clip: String) -> void:
	var lib := anim.get_animation_library("")
	var base_idle: Animation = anim.get_animation(idle_clip)
	var rest_hl := Vector3(0.91, 0.57, 0.08)
	var rest_hr := Vector3(-0.91, 0.57, 0.08)
	var rest_fl := Vector3(0.32, 0.14, 0.08)
	var rest_fr := Vector3(-0.32, 0.14, 0.08)

	var n := base_idle.length

	# 0. Tony Stark suit-up stance: arms extended wide to catch the flying armor pieces
	var suit_up: Animation = base_idle.duplicate(true)
	suit_up.loop_mode = Animation.LOOP_NONE
	suit_up.length = 3.0
	pet._set_bone_keys(suit_up, "root", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3.ZERO], [0.45, Vector3(0.0, -0.04, 0.0)], [2.4, Vector3(0.0, -0.03, 0.0)], [3.0, Vector3.ZERO],
	])
	pet._set_bone_keys(suit_up, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, pet._lean(0.0)], [0.45, pet._lean(-0.08)], [1.6, pet._lean(-0.10)], [2.5, pet._lean(-0.05)], [3.0, pet._lean(0.0)],
	])
	pet._set_bone_keys(suit_up, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hl], [0.45, Vector3(1.18, 0.72, 0.34)], [1.6, Vector3(1.12, 0.84, 0.42)], [2.5, Vector3(1.02, 0.64, 0.24)], [3.0, rest_hl],
	])
	pet._set_bone_keys(suit_up, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hr], [0.45, Vector3(-1.18, 0.72, 0.34)], [1.6, Vector3(-1.12, 0.84, 0.42)], [2.5, Vector3(-1.02, 0.64, 0.24)], [3.0, rest_hr],
	])
	pet._set_bone_keys(suit_up, "foot_L", Animation.TYPE_POSITION_3D, [
		[0.0, rest_fl], [0.45, Vector3(0.38, 0.14, 0.10)], [2.4, Vector3(0.38, 0.14, 0.10)], [3.0, rest_fl],
	])
	pet._set_bone_keys(suit_up, "foot_R", Animation.TYPE_POSITION_3D, [
		[0.0, rest_fr], [0.45, Vector3(-0.38, 0.14, -0.06)], [2.4, Vector3(-0.38, 0.14, -0.06)], [3.0, rest_fr],
	])
	for i in suit_up.get_track_count():
		suit_up.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
	lib.add_animation("iron_suit_up", suit_up)

	# 1. Garage stabilizer test hover (matches base_idle length so leftover tracks wrap seamlessly)
	var hover: Animation = base_idle.duplicate(true)
	hover.loop_mode = Animation.LOOP_LINEAR
	hover.length = n
	pet._set_bone_keys(hover, "root", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3(0.0, 0.05, 0.0)], [n * 0.5, Vector3(0.0, 0.12, 0.0)], [n, Vector3(0.0, 0.05, 0.0)],
	])
	pet._set_bone_keys(hover, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, pet._lean(-0.04, 0.04)], [n * 0.5, pet._lean(0.05, -0.05)], [n, pet._lean(-0.04, 0.04)],
	])
	pet._set_bone_keys(hover, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3(1.06, 0.42, 0.16)], [n * 0.5, Vector3(1.12, 0.47, 0.22)], [n, Vector3(1.06, 0.42, 0.16)],
	])
	pet._set_bone_keys(hover, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3(-1.06, 0.42, 0.16)], [n * 0.5, Vector3(-1.12, 0.39, 0.20)], [n, Vector3(-1.06, 0.42, 0.16)],
	])
	pet._set_bone_keys(hover, "foot_L", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3(0.38, 0.09, -0.06)], [n * 0.5, Vector3(0.41, 0.12, -0.10)], [n, Vector3(0.38, 0.09, -0.06)],
	])
	pet._set_bone_keys(hover, "foot_R", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3(-0.38, 0.09, -0.06)], [n * 0.5, Vector3(-0.41, 0.07, -0.04)], [n, Vector3(-0.38, 0.09, -0.06)],
	])
	for i in hover.get_track_count():
		hover.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
	lib.add_animation("iron_hover", hover)

	# 2. High-speed supersonic flight cruise (arms swept back, centered in viewport so rotations never clip)
	var fly: Animation = base_idle.duplicate(true)
	fly.loop_mode = Animation.LOOP_LINEAR
	fly.length = n
	pet._set_bone_keys(fly, "root", Animation.TYPE_POSITION_3D, [[0.0, Vector3(0.0, 0.18, 0.0)], [n, Vector3(0.0, 0.18, 0.0)]])
	pet._set_bone_keys(fly, "body", Animation.TYPE_ROTATION_3D, [[0.0, pet._lean(0.22)], [n * 0.5, pet._lean(0.26)], [n, pet._lean(0.22)]])
	pet._set_bone_keys(fly, "hand_L", Animation.TYPE_POSITION_3D, [[0.0, Vector3(0.86, 0.36, -0.34)], [n * 0.5, Vector3(0.90, 0.39, -0.36)], [n, Vector3(0.86, 0.36, -0.34)]])
	pet._set_bone_keys(fly, "hand_R", Animation.TYPE_POSITION_3D, [[0.0, Vector3(-0.86, 0.36, -0.34)], [n * 0.5, Vector3(-0.90, 0.39, -0.36)], [n, Vector3(-0.86, 0.36, -0.34)]])
	pet._set_bone_keys(fly, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, Vector3(0.28, 0.12, -0.20)], [n, Vector3(0.28, 0.12, -0.20)]])
	pet._set_bone_keys(fly, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, Vector3(-0.28, 0.04, -0.30)], [n, Vector3(-0.28, 0.04, -0.30)]])
	for i in fly.get_track_count():
		fly.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
	lib.add_animation("iron_fly", fly)

	# 2b. Three heroic upright landing poses (head/visor up, crisp knee-bend)
	var land_poses := [
		# 0: Classic right-fist slam, left arm swept back
		{
			"root": Vector3(0.0, -0.14, 0.0), "body": pet._lean(0.14, -0.14),
			"hand_R": Vector3(-0.46, 0.12, 0.44), "hand_L": Vector3(0.95, 0.56, -0.32),
			"foot_L": Vector3(0.36, 0.12, 0.28), "foot_R": Vector3(-0.34, 0.10, -0.22),
		},
		# 1: Left-palm slam, right arm swept back
		{
			"root": Vector3(0.0, -0.14, 0.0), "body": pet._lean(0.14, 0.14),
			"hand_L": Vector3(0.46, 0.12, 0.44), "hand_R": Vector3(-0.95, 0.56, -0.32),
			"foot_R": Vector3(-0.36, 0.12, 0.28), "foot_L": Vector3(0.34, 0.10, -0.22),
		},
		# 2: Double-fist power landing, wide stance, chest proud
		{
			"root": Vector3(0.0, -0.12, 0.0), "body": pet._lean(-0.08, 0.0),
			"hand_L": Vector3(0.74, 0.24, 0.30), "hand_R": Vector3(-0.74, 0.24, 0.30),
			"foot_L": Vector3(0.42, 0.12, 0.12), "foot_R": Vector3(-0.42, 0.12, 0.12),
		},
	]
	for li in land_poses.size():
		var lp: Dictionary = land_poses[li]
		var land: Animation = base_idle.duplicate(true)
		land.loop_mode = Animation.LOOP_NONE
		land.length = SUIT_LAND_TIME
		pet._set_bone_keys(land, "root", Animation.TYPE_POSITION_3D, [[0.0, lp["root"]], [0.48, lp["root"]], [SUIT_LAND_TIME, Vector3.ZERO]])
		pet._set_bone_keys(land, "body", Animation.TYPE_ROTATION_3D, [[0.0, lp["body"]], [0.48, lp["body"]], [SUIT_LAND_TIME, pet._lean(0.0)]])
		pet._set_bone_keys(land, "hand_L", Animation.TYPE_POSITION_3D, [[0.0, lp["hand_L"]], [0.48, lp["hand_L"]], [SUIT_LAND_TIME, rest_hl]])
		pet._set_bone_keys(land, "hand_R", Animation.TYPE_POSITION_3D, [[0.0, lp["hand_R"]], [0.48, lp["hand_R"]], [SUIT_LAND_TIME, rest_hr]])
		pet._set_bone_keys(land, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, lp["foot_L"]], [0.48, lp["foot_L"]], [SUIT_LAND_TIME, rest_fl]])
		pet._set_bone_keys(land, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, lp["foot_R"]], [0.48, lp["foot_R"]], [SUIT_LAND_TIME, rest_fr]])
		lib.add_animation("iron_land_%d" % li, land)

	# 3. Repulsor palm thrust (left / right)
	for side_is_left in [true, false]:
		var shoot: Animation = base_idle.duplicate(true)
		shoot.loop_mode = Animation.LOOP_NONE
		shoot.length = 0.50
		var punch := Vector3(0.58 if side_is_left else -0.58, 0.72, 0.88)
		var brace := Vector3(-1.02 if side_is_left else 1.02, 0.36, -0.22)
		var active_hand := "hand_L" if side_is_left else "hand_R"
		var idle_hand := "hand_R" if side_is_left else "hand_L"
		var active_rest := rest_hl if side_is_left else rest_hr
		pet._set_bone_keys(shoot, "root", Animation.TYPE_POSITION_3D, [[0.0, Vector3(0.0, 0.08, 0.0)], [0.50, Vector3(0.0, 0.08, 0.0)]])
		pet._set_bone_keys(shoot, "body", Animation.TYPE_ROTATION_3D, [
			[0.0, pet._lean(0.14)], [0.18, pet._lean(-0.08, -0.18 if side_is_left else 0.18)], [0.50, pet._lean(0.14)],
		])
		pet._set_bone_keys(shoot, active_hand, Animation.TYPE_POSITION_3D, [
			[0.0, active_rest * 0.5 + Vector3(0.4 if side_is_left else -0.4, 0.25, 0.0)],
			[0.14, punch], [0.34, punch], [0.50, Vector3(0.98 if side_is_left else -0.98, 0.36, -0.22)],
		])
		pet._set_bone_keys(shoot, idle_hand, Animation.TYPE_POSITION_3D, [[0.0, brace], [0.50, brace]])
		pet._set_bone_keys(shoot, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, Vector3(0.28, 0.05, -0.25)], [0.50, rest_fl]])
		pet._set_bone_keys(shoot, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, Vector3(-0.28, 0.05, -0.25)], [0.50, rest_fr]])
		lib.add_animation("iron_shoot_L" if side_is_left else "iron_shoot_R", shoot)

func sync_window() -> Rect2:
	var mon: Rect2i = pet.screen_area()
	if mon.size.x < 100 or mon.size.y < 100:
		mon = Rect2i(0, 0, 1280, 720)
	var win_pos: Vector2 = pet.pos if DisplayServer.get_name() == "headless" else Vector2(pet.get_window().position)
	var win_sz := Vector2(pet.get_window().size)
	if win_sz.y < 10.0:
		win_sz = Vector2(400.0, 400.0) * pet.pet_size
	var cur_ppm := win_sz.y / 3.2
	area = mon
	ppm = cur_ppm
	if win.position != mon.position or win.size != mon.size:
		win.position = mon.position
		win.size = mon.size
	cam.size = float(mon.size.y) / cur_ppm
	var pet_center_px := win_pos + win_sz * 0.5 - Vector2(mon.position)
	var px_off := pet_center_px - Vector2(mon.size) * 0.5
	cam.position = Vector3(-px_off.x / cur_ppm, 1.45 + px_off.y / cur_ppm, 5.0)
	var half_w := (float(mon.size.x) * 0.5) / cur_ppm
	var half_h := cam.size * 0.5
	return Rect2(cam.position.x - half_w, cam.position.y - half_h, half_w * 2.0, half_h * 2.0)

func world_to_px(world_pos: Vector3) -> Vector2:
	return Vector2(
		(world_pos.x - cam.position.x) * ppm + float(area.size.x) * 0.5,
		(cam.position.y - world_pos.y) * ppm + float(area.size.y) * 0.5
	)

func px_to_world(px: Vector2, z_depth := 0.0) -> Vector3:
	return Vector3(
		(px.x - float(area.size.x) * 0.5) / maxf(ppm, 1.0) + cam.position.x,
		cam.position.y - (px.y - float(area.size.y) * 0.5) / maxf(ppm, 1.0),
		z_depth
	)

func prep_overlay() -> Rect2:
	var cam_rect := sync_window() if win else Rect2(-2, -1, 4, 3)
	if win:
		win.visible = true
	if overlay and overlay.kind != "suit":
		if not parts.is_empty():
			var def: Dictionary = SUIT_MODELS[suit_idx]
			overlay.set_suit_colors(def["core"], def["outer"])
		overlay.start("suit")
	return cam_rect

func begin_external_suit_in(idx := -1) -> bool:
	if idx >= 0 and idx < suit_parts.size() and not suit_parts[idx].is_empty():
		suit_idx = idx
		parts = suit_parts[suit_idx]
	if parts.is_empty():
		return false
	mask_open = false
	mask_t = 0.0
	for part in parts:
		part["locked"] = false
		part["has_prev"] = false
		part["node"].visible = false
		part["fly"].visible = false
	prep_overlay()
	if overlay:
		var def: Dictionary = SUIT_MODELS[suit_idx]
		overlay.set_suit_colors(def["core"], def["outer"])
	return true

func show_locked_suit() -> void:
	_show_locked_suit()

func part_world_center(role_name: String) -> Vector3:
	return _part_world_center(role_name)

func screen_corner_world(tag: String, cam_rect: Rect2, z_depth: float) -> Vector3:
	var pad := 0.55
	var xl := cam_rect.position.x - pad
	var xr := cam_rect.end.x + pad
	var xm := cam_rect.get_center().x
	var yb := cam_rect.position.y - pad
	var yt := cam_rect.end.y + pad
	var ym := cam_rect.get_center().y
	match tag:
		"top_left":     return Vector3(xl, yt, z_depth)
		"top_right":    return Vector3(xr, yt, z_depth)
		"bottom_left":  return Vector3(xl, yb, z_depth)
		"bottom_right": return Vector3(xr, yb, z_depth)
		"mid_left":     return Vector3(xl, ym + cam_rect.size.y * 0.15, z_depth)
		"mid_right":    return Vector3(xr, ym + cam_rect.size.y * 0.20, z_depth)
		"bottom_mid":   return Vector3(lerpf(xl, xm, 0.45), yb, z_depth)
		_:              return Vector3(xm - cam_rect.size.x * 0.12, yt, z_depth)

func _part_world_center(role_name: String) -> Vector3:
	for part in parts:
		if part["role"] == role_name:
			var attach: BoneAttachment3D = part["attach"]
			var xf := attach.global_transform * (part["rest"] as Transform3D)
			return xf * (part["center"] as Vector3)
	return Vector3(0.0, 1.45, 0.0)

func _ease_out_back(x: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)

func _show_locked_suit() -> void:
	for part in parts:
		part["fly"].visible = false
		part["node"].visible = true
		part["node"].transparency = 0.0
		if suit_idx == 0 and part["role"] == "helmet" and mask_t > 0.001:
			var e := smoothstep(0.0, 1.0, mask_t)
			var pivot := Vector3(0.0, 1.78, -0.20)
			var rot := Basis(Vector3.RIGHT, deg_to_rad(-65.0) * e)
			var lift := Vector3(0.0, 0.14 * e, -0.06 * e)
			var xf := Transform3D(rot, pivot + lift - rot * pivot)
			part["node"].transform = (part["rest"] as Transform3D) * xf
		else:
			part["node"].transform = part["rest"]

func start_up(idx := -1) -> void:
	if phase != "":
		return
	if idx >= 0 and idx < suit_parts.size() and not suit_parts[idx].is_empty():
		suit_idx = idx
		parts = suit_parts[suit_idx]
	if parts.is_empty():
		return
	pet.rare_event_cd = pet.RARE_EVENT_COOLDOWN
	pet.perform("iron_suit_up", "suspicious", "suit up!", 5.2)
	pet.cues = []
	phase = "in"
	t = 0.0
	hold = SUIT_ON_FOR
	fly_vel = Vector2.ZERO
	aim_t = 0.0
	cur_thrust = 0.0
	prev_speed = 0.0
	trick_kind = ""
	trick_t = 0.0
	trick_cd = 1.2
	mask_open = false
	mask_t = 0.0
	mask_cd = randf_range(3.0, 6.5)
	for part in parts:
		part["locked"] = false
		part["has_prev"] = false
		part["node"].visible = false
		part["fly"].visible = false
	if win:
		sync_window()
		win.visible = true
	if overlay:
		var def: Dictionary = SUIT_MODELS[suit_idx]
		overlay.set_suit_colors(def["core"], def["outer"])
		overlay.start("suit")

func unsuit() -> void:
	if phase == "":
		return
	if phase == "hold":
		mask_open = false
		mask_t = 0.0
		phase = "out"
		t = 0.0
		for part in parts:
			part["has_prev"] = false
			part["node"].visible = false
			part["fly"].visible = true
		if win:
			sync_window()
			win.visible = true
		if overlay:
			overlay.start("suit")
		return
	hide()
	if pet.state == "suit_flight":
		pet.go_free()

func start_pose() -> void:
	phase = "pose"
	t = 0.0
	pet.cues = []
	pet.face.set_mood("suspicious")
	pet.say("i am... iron pet.")
	pet.fx("nod")
	pet.busy_time = maxf(pet.busy_time, pet.state_time + SUIT_POSE_TIME + 0.5)
	_show_locked_suit()
	if overlay:
		overlay.sync_suit_fx()

func start_hover() -> void:
	pet.set_state("suit_flight")
	phase = "hover"
	t = 0.0
	hold = SUIT_ON_FOR
	hover_style = randi() % 3
	flight_home = pet.pos
	fly_vel = Vector2.ZERO
	aim_t = 0.0
	pet.play("iron_hover")
	pet.face.set_mood("surprised")
	match hover_style:
		0:
			pet.say("testing flight systems...")
			pet.cues = [[1.5, "happy", "stabilizers... online!"], [1.4, "star", "ok, let's fly!"]]
		1:
			pet.say("calibrating thrusters...")
			pet.cues = [[1.4, "happy", "left... right... looking good!"], [1.4, "star", "full power!"]]
		_:
			pet.say("scanning perimeter...")
			pet.cues = [[1.6, "happy", "systems green!"], [1.4, "star", "3... 2... IGNITION!"]]
	pet.fx("iron_hover")
	_show_locked_suit()
	if win:
		sync_window()
		win.visible = true
	if overlay and overlay.kind != "suit":
		overlay.start("suit")

func start_zoom(low: Vector2, high: Vector2) -> void:
	phase = "zoom"
	t = 0.0
	wake_cd = 0.0
	aim_t = 0.0
	prev_speed = 0.0
	cur_thrust = 1.45
	trick_kind = ""
	trick_t = 0.0
	trick_cd = 0.9
	var span := high - low
	var home_x := clampf(flight_home.x, low.x, high.x)
	var zones := [
		Rect2(0.04, 0.06, 0.22, 0.22),
		Rect2(0.74, 0.06, 0.22, 0.22),
		Rect2(0.04, 0.36, 0.20, 0.22),
		Rect2(0.76, 0.36, 0.20, 0.22),
		Rect2(0.06, 0.60, 0.24, 0.20),
		Rect2(0.70, 0.60, 0.24, 0.20),
		Rect2(0.36, 0.06, 0.28, 0.18),
	]
	zones.shuffle()
	waypoints = [pet.pos]
	# Guarantee an explosive long-distance diagonal launch on the very first hop
	var go_left: bool = pet.pos.x > low.x + span.x * 0.5
	waypoints.append(Vector2(
		low.x + span.x * (randf_range(0.05, 0.22) if go_left else randf_range(0.78, 0.95)),
		low.y + span.y * randf_range(0.06, 0.24)
	))
	var min_hop := maxf(span.length() * 0.58, 550.0)
	for i in 12:
		var z: Rect2 = zones[i % zones.size()]
		var wp := Vector2(
			low.x + span.x * randf_range(z.position.x, z.end.x),
			low.y + span.y * randf_range(z.position.y, z.end.y)
		)
		var prev_wp: Vector2 = waypoints[waypoints.size() - 1]
		if wp.distance_to(prev_wp) < min_hop:
			var alt_z: Rect2 = zones[(i + 3) % zones.size()]
			wp = Vector2(
				low.x + span.x * randf_range(alt_z.position.x, alt_z.end.x),
				low.y + span.y * randf_range(alt_z.position.y, alt_z.end.y)
			)
		waypoints.append(wp)
	var last_air: Vector2 = waypoints[waypoints.size() - 1]
	last_air.y = minf(last_air.y, low.y + span.y * 0.42)
	waypoints[waypoints.size() - 1] = last_air
	waypoints.append(Vector2(home_x, high.y))

	sync_window()
	var sz := Vector2(area.size)
	var win_sz := Vector2(pet.get_window().size)
	if win_sz.y < 10.0:
		win_sz = Vector2(400.0, 400.0) * pet.pet_size
	var shot_count := randi_range(4, 6)
	var span_t := (SUIT_ZOOM_TIME - 2.1) / float(shot_count)
	shots.clear()
	var used_targets: Array = []
	for i in shot_count:
		var st := 0.95 + float(i) * span_t + randf_range(0.05, maxf(span_t - 0.35, 0.15))
		var u_approx := lerpf(st / SUIT_ZOOM_TIME, smoothstep(0.0, 1.0, st / SUIT_ZOOM_TIME), 0.55)
		var pet_px := _sample_path(u_approx) - Vector2(area.position) + win_sz * 0.5
		var hand_name := "Gauntlet_L" if randf() < 0.5 else "Gauntlet_R"
		var tgt := Vector2(sz.x * randf_range(0.10, 0.88), sz.y * randf_range(0.14, 0.78))
		for _retry in 8:
			var ok := tgt.distance_to(pet_px) >= 240.0
			if ok:
				for prev_t in used_targets:
					if tgt.distance_to(prev_t) < 160.0:
						ok = false
						break
			if ok:
				break
			tgt = Vector2(sz.x * randf_range(0.10, 0.88), sz.y * randf_range(0.14, 0.78))
		if tgt.distance_to(pet_px) < 220.0:
			tgt.x = sz.x * (randf_range(0.12, 0.28) if pet_px.x > sz.x * 0.5 else randf_range(0.72, 0.88))
		used_targets.append(tgt)
		shots.append({"t": st, "hand": hand_name, "target": tgt, "charged": false, "fired": false})
	pet.play("iron_fly")
	pet.face.set_mood("star")
	pet.say("MAXIMUM THRUST!")
	pet.cues = []
	pet.fx("iron_zoom")
	if overlay and overlay.kind == "suit":
		overlay.add_suit_wake(world_to_px(Vector3(0.0, 1.35, 0.0)), Vector2(0.0, -1.0), 46.0 * pet.pet_size)

func _sample_path(u: float) -> Vector2:
	var n := waypoints.size()
	if n == 0:
		return pet.pos
	if n == 1 or u <= 0.0:
		return waypoints[0]
	if u >= 1.0:
		return waypoints[n - 1]
	var scaled := u * float(n - 1)
	var i := clampi(int(floor(scaled)), 0, n - 2)
	var f := scaled - float(i)
	var p0: Vector2 = waypoints[maxi(i - 1, 0)]
	var p1: Vector2 = waypoints[i]
	var p2: Vector2 = waypoints[i + 1]
	var p3: Vector2 = waypoints[mini(i + 2, n - 1)]
	return p1.cubic_interpolate(p2, p0, p3, f)

func flight_tick(delta: float, low: Vector2, high: Vector2) -> void:
	if high.x <= low.x or high.y <= low.y:
		var win_sz := Vector2(pet.get_window().size)
		if win_sz.y < 10.0:
			win_sz = Vector2(400.0, 400.0) * pet.pet_size
		low = Vector2.ZERO
		high = Vector2(1280.0, 720.0) - win_sz
	pet.neglect = 0.0
	t += delta
	if phase == "hover":
		var climb := smoothstep(0.0, 1.0, clampf(t / 3.2, 0.0, 1.0))
		var hover_h := minf(340.0 * pet.pet_size, maxf((high.y - low.y) * 0.58, 160.0 * pet.pet_size))
		var drift_x := 0.0
		var bob_y := 0.0
		if hover_style == 0:
			drift_x = sin(t * 1.45) * 95.0 * pet.pet_size * climb
			bob_y = sin(t * 2.4) * 20.0 * pet.pet_size * climb
		elif hover_style == 1:
			var fig_ramp := smoothstep(0.0, 1.0, clampf(t / 1.8, 0.0, 1.0))
			hover_h *= 0.88
			drift_x = sin(t * 2.1) * 145.0 * pet.pet_size * fig_ramp
			bob_y = sin(t * 4.2) * 38.0 * pet.pet_size * fig_ramp
		else:
			var scan_ramp := smoothstep(0.0, 1.0, clampf(t / 1.4, 0.0, 1.0))
			hover_h *= 0.62
			drift_x = sin(t * 0.9) * 40.0 * pet.pet_size * scan_ramp
			bob_y = sin(t * 3.0) * 14.0 * pet.pet_size * scan_ramp
		var target := Vector2(
			clampf(flight_home.x + drift_x, low.x, high.x),
			clampf(high.y - hover_h * climb + bob_y, low.y, high.y)
		)
		var prev: Vector2 = pet.pos
		pet.pos = pet.pos.lerp(target, 1.0 - exp(-5.0 * delta))
		fly_vel = (pet.pos - prev) / maxf(delta, 0.001)
		_apply_window_pos()
		if t >= SUIT_HOVER_TIME:
			start_zoom(low, high)
		return
	if phase == "zoom":
		var u := clampf(t / SUIT_ZOOM_TIME, 0.0, 1.0)
		var u_eased := lerpf(u, 1.0 - pow(1.0 - u, 1.25), 0.35)
		var prev: Vector2 = pet.pos
		pet.pos = _sample_path(u_eased).clamp(low, high)
		fly_vel = (pet.pos - prev) / maxf(delta, 0.001)
		var speed := fly_vel.length()
		var accel := (speed - prev_speed) / maxf(delta, 0.001)
		prev_speed = speed
		var launch_flare := clampf(1.0 - t / 0.65, 0.0, 1.0) * 0.65
		var land_ease := clampf((1.0 - u) / 0.12, 0.0, 1.0)
		var target_thrust := (0.45 + (speed / 1200.0) * 0.70 + maxf(accel / 2200.0, 0.0) * 0.45 + launch_flare) * land_ease
		cur_thrust = lerpf(cur_thrust, clampf(target_thrust, 0.0, 1.5), 1.0 - exp(-10.0 * delta))
		if trick_t > 0.0:
			trick_t = maxf(trick_t - delta, 0.0)
			if trick_t <= 0.0:
				trick_kind = ""
		else:
			trick_cd -= delta
			if trick_cd <= 0.0 and speed > 340.0 and aim_t <= 0.0 and u > 0.12 and u < 0.78:
				var r := randf()
				if r < 0.45:
					trick_kind = "tornado"
					trick_len = 1.75
				elif r < 0.75:
					trick_kind = "roll"
					trick_len = 1.35
				else:
					trick_kind = "spin"
					trick_len = 1.25
				trick_t = trick_len
				trick_dir = 1.0 if fly_vel.x >= 0.0 else -1.0
				trick_cd = 1.15
				if overlay and overlay.kind == "suit":
					overlay.add_suit_wake(world_to_px(Vector3(0.0, 1.35, 0.0)), fly_vel.normalized(), 38.0 * pet.pet_size)
		aim_t = maxf(aim_t - delta, 0.0)
		_apply_window_pos()
		if u >= 1.0:
			pet.pos = Vector2(clampf(flight_home.x, low.x, high.x), high.y)
			_apply_window_pos()
			phase = "hold"
			fly_vel = Vector2.ZERO
			aim_t = 0.0
			cur_thrust = 0.0
			trick_kind = ""
			trick_t = 0.0
			mask_open = false
			mask_t = 0.0
			mask_cd = randf_range(3.0, 6.5)
			trigger_landing_pose("that was awesome!")

func _apply_window_pos() -> void:
	var ipos := Vector2i(roundi(pet.pos.x), roundi(pet.pos.y))
	if pet.get_window().position != ipos:
		pet.get_window().position = ipos

func subpixel_offset() -> Vector3:
	if not (phase in ["hover", "zoom"]):
		return Vector3.ZERO
	var rx: float = pet.pos.x - float(roundi(pet.pos.x))
	var ry: float = pet.pos.y - float(roundi(pet.pos.y))
	var scale_ppm := maxf(ppm, 1.0)
	return Vector3(rx / scale_ppm, -ry / scale_ppm, 0.0)

func trigger_landing_pose(line := "hyaaa!") -> void:
	if overlay and overlay.kind == "suit":
		sync_window()
		overlay.suit_jets.clear()
		overlay.suit_charges.clear()
		overlay.suit_trails.clear()
		overlay.suit_prev_nozzle.clear()
		overlay.add_suit_landing_shock(world_to_px(Vector3(0.0, 0.15, 0.0)))
		overlay.sync_suit_fx()
	var clip_name := "iron_land_%d" % (randi() % 3)
	pet.perform(clip_name, "star", line, SUIT_LAND_TIME + 1.0)
	pet.fx("pop")

func on_state_interrupted(new_state: String) -> void:
	if new_state != "suit_flight" and phase in ["hover", "zoom"]:
		phase = "hold"
		fly_vel = Vector2.ZERO
		aim_t = 0.0
		cur_thrust = 0.0
		mask_open = false
		mask_t = 0.0
		mask_cd = randf_range(3.0, 6.5)
		if overlay:
			overlay.stop()
		if win:
			win.visible = false

func hide() -> void:
	phase = ""
	fly_vel = Vector2.ZERO
	aim_t = 0.0
	cur_thrust = 0.0
	mask_open = false
	mask_t = 0.0
	mask_cd = 0.0
	shots.clear()
	for part in parts:
		part["node"].visible = false
		part["fly"].visible = false
		part["locked"] = false
		part["has_prev"] = false
	if overlay:
		overlay.stop()
	if win:
		win.visible = false

func body_fx_params(mode: String, fx_t: float) -> Array:
	# Returns [rot, pitch, yaw, lift]
	if mode == "iron_hover":
		if hover_style == 1:
			var bank := cos(fx_t * 2.1)
			return [
				-bank * 0.24,
				sin(fx_t * 4.2) * 0.14 + 0.04,
				bank * 0.34,
				sin(fx_t * 4.2) * 0.06,
			]
		if hover_style == 2:
			var scan := smoothstep(0.15, 0.85, clampf(fx_t / SUIT_HOVER_TIME, 0.0, 1.0))
			var crouch := clampf((fx_t - (SUIT_HOVER_TIME - 0.65)) / 0.65, 0.0, 1.0)
			return [
				sin(fx_t * 1.8) * 0.08 * (1.0 - crouch),
				0.22 * crouch + sin(fx_t * 2.0) * 0.05,
				scan * TAU,
				-0.06 * crouch + sin(fx_t * 3.0) * 0.04,
			]
		return [
			sin(fx_t * 2.1) * 0.13,
			sin(fx_t * 1.6) * 0.10 - 0.04,
			sin(fx_t * 1.1) * 0.22,
			sin(fx_t * 3.1) * 0.05,
		]
	var nx := clampf(fly_vel.x / 1000.0, -1.0, 1.0)
	var ny := clampf(fly_vel.y / 800.0, -1.0, 1.0)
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
		var aim_mix := clampf(aim_t / 0.18, 0.0, 1.0)
		yaw = lerpf(yaw, clampf(aim_dir.x * 0.65, -0.65, 0.65), aim_mix)
		rot = lerpf(rot, -aim_dir.x * 0.18, aim_mix)
		pitch = lerpf(pitch, clampf(aim_dir.y * 0.24, -0.22, 0.22), aim_mix)
	return [rot, pitch, yaw, 0.0]

func update(delta: float) -> void:
	if phase == "":
		return
	if phase == "hold":
		if suit_idx == 0:
			if hold < 1.5:
				mask_open = false
			else:
				mask_cd -= delta
				if mask_cd <= 0.0:
					mask_open = not mask_open
					mask_cd = randf_range(3.5, 7.0) if mask_open else randf_range(4.0, 8.5)
					if pet.state == "free":
						pet.fx("pop")
			mask_t = move_toward(mask_t, 1.0 if mask_open else 0.0, delta / 0.35)
		else:
			mask_open = false
			mask_t = 0.0
		_show_locked_suit()
		if pet.state == "fall" and not pet.shaken:
			if win:
				sync_window()
				win.visible = true
			if overlay:
				if overlay.kind != "suit":
					var def: Dictionary = SUIT_MODELS[suit_idx]
					overlay.set_suit_colors(def["core"], def["outer"])
					overlay.start("suit")
				overlay.suit_jets.clear()
				overlay.suit_charges.clear()
				var b_l := world_to_px(_part_world_center("boot_l") + Vector3(0.0, -0.10, 0.0))
				var b_r := world_to_px(_part_world_center("boot_r") + Vector3(0.0, -0.10, 0.0))
				var g_l := world_to_px(_part_world_center("hand_l") + Vector3(0.0, -0.06, 0.0))
				var g_r := world_to_px(_part_world_center("hand_r") + Vector3(0.0, -0.06, 0.0))
				var brake := clampf(0.45 + maxf(pet.vel.y / 650.0, 0.0) * 0.80, 0.40, 1.30)
				overlay.add_suit_jet(b_l, Vector2(0.06, 1.0).normalized(), brake, "boot_l")
				overlay.add_suit_jet(b_r, Vector2(-0.06, 1.0).normalized(), brake, "boot_r")
				overlay.add_suit_jet(g_l, Vector2(0.24, 1.0).normalized(), brake * 0.72, "hand_l")
				overlay.add_suit_jet(g_r, Vector2(-0.24, 1.0).normalized(), brake * 0.72, "hand_r")
				overlay.sync_suit_fx()
			return
		if win and overlay and overlay.kind == "suit":
			overlay.suit_jets.clear()
			overlay.suit_charges.clear()
			overlay.suit_trails.clear()
			overlay.suit_prev_nozzle.clear()
			overlay.sync_suit_fx()
			if not overlay.has_active_suit_fx():
				overlay.stop()
				win.visible = false
		hold -= delta
		if hold <= 0.0 and pet.state == "free":
			mask_open = false
			mask_t = 0.0
			phase = "out"
			t = 0.0
			for part in parts:
				part["has_prev"] = false
				part["node"].visible = false
				part["fly"].visible = true
			if win:
				sync_window()
				win.visible = true
			if overlay:
				overlay.start("suit")
		return

	if phase == "pose":
		t += delta
		sync_window()
		_show_locked_suit()
		if overlay and overlay.kind == "suit":
			overlay.suit_jets.clear()
			overlay.suit_charges.clear()
			overlay.sync_suit_fx()
		if t >= SUIT_POSE_TIME:
			start_hover()
		return

	if phase == "hover" or phase == "zoom":
		sync_window()
		if overlay and overlay.kind == "suit":
			overlay.suit_jets.clear()
			overlay.suit_charges.clear()
			var b_l := world_to_px(_part_world_center("boot_l") + Vector3(0.0, -0.10, 0.0))
			var b_r := world_to_px(_part_world_center("boot_r") + Vector3(0.0, -0.10, 0.0))
			var g_l := world_to_px(_part_world_center("hand_l") + Vector3(0.0, -0.06, 0.0))
			var g_r := world_to_px(_part_world_center("hand_r") + Vector3(0.0, -0.06, 0.0))
			if phase == "hover":
				var climb := smoothstep(0.0, 1.0, clampf(t / 3.2, 0.0, 1.0))
				var pre_ignite := clampf((t - (SUIT_HOVER_TIME - 0.55)) / 0.55, 0.0, 1.0) * 0.60
				var hp := 0.24 + climb * 0.36 + pre_ignite + 0.04 * sin(t * 9.0)
				var asym := cos(t * 2.1) * 0.16 if hover_style == 1 else 0.0
				overlay.add_suit_jet(b_l, Vector2(0.08, 1.0).normalized(), maxf(hp - asym, 0.18), "boot_l")
				overlay.add_suit_jet(b_r, Vector2(-0.08, 1.0).normalized(), maxf(hp + asym, 0.18), "boot_r")
				overlay.add_suit_jet(g_l, Vector2(0.28, 1.0).normalized(), maxf((hp - asym) * 0.72, 0.15), "hand_l")
				overlay.add_suit_jet(g_r, Vector2(-0.28, 1.0).normalized(), maxf((hp + asym) * 0.72, 0.15), "hand_r")
			else:
				var jet_dir := -fly_vel.normalized() if fly_vel.length() > 80.0 else Vector2(0.0, 1.0)
				var left_shooting := false
				var right_shooting := false
				for shot in shots:
					var st: float = shot["t"]
					if t >= st - 0.28 and t <= st + 0.30:
						if shot["hand"] == "Gauntlet_L":
							left_shooting = true
						else:
							right_shooting = true
				overlay.add_suit_jet(b_l, jet_dir, cur_thrust, "boot_l")
				overlay.add_suit_jet(b_r, jet_dir, cur_thrust, "boot_r")
				if not left_shooting:
					overlay.add_suit_jet(g_l, jet_dir, cur_thrust * 0.78, "hand_l")
				if not right_shooting:
					overlay.add_suit_jet(g_r, jet_dir, cur_thrust * 0.78, "hand_r")
				wake_cd -= delta
				if wake_cd <= 0.0 and fly_vel.length() > 360.0:
					wake_cd = 0.085
					overlay.add_suit_wake(world_to_px(Vector3(0.0, 1.35, 0.0)), fly_vel.normalized(), 34.0 * pet.pet_size)
				for shot in shots:
					var st: float = shot["t"]
					var hand_name: String = shot["hand"]
					var palm := g_l if hand_name == "Gauntlet_L" else g_r
					var tgt: Vector2 = shot["target"]
					if t >= st - 0.24 and not shot["fired"]:
						if not shot["charged"]:
							shot["charged"] = true
							pet.play("iron_shoot_L" if hand_name == "Gauntlet_L" else "iron_shoot_R")
							pet.anim.queue("iron_fly")
							pet.face.set_mood("star")
						aim_dir = (tgt - palm).normalized()
						aim_t = 0.28
						overlay.add_suit_charge(palm, clampf(1.0 - (st - t) / 0.24, 0.15, 1.0))
					if t >= st and not shot["fired"]:
						shot["fired"] = true
						overlay.add_suit_beam(palm, tgt)
						overlay.add_suit_impact(tgt)
						overlay.add_suit_snap(tgt)
						pet.say("pew!" if randi() % 2 == 0 else "target hit!")
			overlay.sync_suit_fx()
		return

	t += delta
	var cam_rect := sync_window() if win else Rect2(-2, -1, 4, 3)
	if overlay and overlay.kind == "suit":
		overlay.suit_jets.clear()
		overlay.suit_charges.clear()
	var done := step_armor_flight(t, phase == "in", cam_rect)
	if overlay and overlay.kind == "suit":
		overlay.sync_suit_fx()
	if done:
		if phase == "in":
			start_pose()
		else:
			hide()

func step_armor_flight(elapsed: float, is_in: bool, cam_rect: Rect2) -> bool:
	var done := true
	for part in parts:
		var node: MeshInstance3D = part["node"]
		var fly: MeshInstance3D = part["fly"]
		var attach: BoneAttachment3D = part["attach"]
		var p: float
		if is_in:
			p = clampf((elapsed - float(part["delay"])) / SUIT_FLY, 0.0, 1.0)
		else:
			p = 1.0 - clampf((elapsed - float(part["out_delay"])) / SUIT_FLY, 0.0, 1.0)

		var target_xf := attach.global_transform * (part["rest"] as Transform3D)
		var c_tgt := target_xf * (part["center"] as Vector3)

		if is_in and p >= 1.0:
			fly.visible = false
			node.visible = true
			node.transparency = 0.0
			node.transform = part["rest"]
			if not part["locked"]:
				part["locked"] = true
				if overlay:
					overlay.add_suit_snap(world_to_px(c_tgt))
				if part["role"] in ["chest", "helmet"]:
					pet.fx("pop")
		elif p <= 0.0:
			fly.visible = false
			node.visible = false
		else:
			node.visible = false
			fly.visible = true
			fly.transparency = 1.0 - clampf(p * 8.0, 0.0, 1.0)
			var ep := lerpf(pow(p, 1.35), _ease_out_back(p), smoothstep(0.45, 1.0, p))
			var fly_left := 1.0 - p
			var corner_world := screen_corner_world(part["corner"], cam_rect, float(part["fly_z"]))
			var cur_c := corner_world.lerp(c_tgt, ep) + (part["arc"] as Vector3) * sin(p * PI)
			var bank_angles: Vector3 = (part["bank"] as Vector3) * (fly_left * fly_left)
			var b := target_xf.basis * Basis.from_euler(bank_angles)
			fly.transform = Transform3D(b, cur_c - b * (part["center"] as Vector3))

			if overlay and overlay.kind == "suit":
				var sc := world_to_px(cur_c)
				var back_dir := (world_to_px(corner_world) - world_to_px(c_tgt)).normalized()
				if part["has_prev"]:
					var dv: Vector2 = sc - (part["prev_screen"] as Vector2)
					if dv.length() > 0.8:
						back_dir = -dv.normalized()
				if back_dir.length_squared() < 0.01:
					back_dir = Vector2(0.0, 1.0)
				var part_pwr := clampf(sin(p * PI) * 1.15, 0.38, 1.15)
				overlay.add_suit_jet(sc, back_dir, part_pwr, part["name"])
				part["prev_screen"] = sc
				part["has_prev"] = true

		if is_in and p < 1.0:
			done = false
		if not is_in and p > 0.0:
			done = false
	return done
