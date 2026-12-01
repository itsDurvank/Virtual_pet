extends Node3D

const PET_SIZE := 0.75      # 1.0 = original, smaller number = smaller pet
const THROW_SPEED := 1500.0  # higher = you must throw harder to make it angry
const NAP_AFTER := 90.0      # seconds without mouse movement before it goes to bed
const ASK_AWAY := 45.0       # seconds before it asks if you are still there

var face
var anim: AnimationPlayer
var bubble: Label

# what the pet is doing: free, busy, drag, fall, hop, hang or asleep
var state := "free"
var state_time := 0.0
var busy_time := 0.0
var asking := false
var cues: Array = []     # timed changes: [seconds to wait, mood, text]
var cue_time := 0.0

var angry := false
var grab := Vector2i.ZERO
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var press_mouse := Vector2i.ZERO
var press_hang := ""
var hang_side := ""

var last_mouse := Vector2i.ZERO
var quiet := 0.0        # how long the mouse has been still
var think := 4.0        # countdown to the next random action
var blink := 3.0
var glance := Vector2.ZERO
var glance_time := 0.0
var hops := 0
var hop_time := 0.0
var hop_dir := 1
var stroke := 0.0       # how much you have been stroking it
var pet_rest := 0.0
var asked_away := false
var butterfly
var bpos := Vector2.ZERO  # butterfly position, in the unscaled 400x400 window
var chase_side := 1
var chase_step := 0
var caught := false

func _ready() -> void:
	get_window().size = Vector2i(Vector2(400, 400) * PET_SIZE)

	# everything is created here, so there is nothing to set up by hand
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.2
	camera.position = Vector3(0, 1.45, 5)
	add_child(camera)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, -30, 0)
	add_child(light)

	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	surroundings.environment.ambient_light_energy = 0.4
	add_child(surroundings)

	var screen := SubViewport.new()
	screen.size = Vector2i(512, 384)
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(screen)
	face = load("res://face.gd").new()
	screen.add_child(face)

	var robot: Node3D = load("res://pet_robot.glb").instantiate()
	add_child(robot)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = screen.get_texture()
	var screen_mesh: MeshInstance3D = robot.find_child("Screen", true, false)
	screen_mesh.material_override = mat

	anim = robot.find_child("AnimationPlayer", true, false)
	# stop with a clear message if the model file is an old one
	for base in ["idle", "dangle", "sleep", "ask_pet", "hang_left", "hang_right", "hang_top",
			"land_soft", "land_hard", "wave", "wake_up", "eat", "petted"]:
		if not anim.has_animation(clip(base)):
			push_error("pet_robot.glb has no '%s'. It only has: %s" % [base, anim.get_animation_list()])
			set_process(false)
			set_process_input(false)
			return
	for base in ["idle", "dangle", "sleep", "ask_pet", "hang_left", "hang_right", "hang_top"]:
		anim.get_animation(clip(base)).loop_mode = Animation.LOOP_LINEAR

	make_bubble()
	butterfly = load("res://butterfly.gd").new()
	butterfly.scale = Vector2(PET_SIZE, PET_SIZE)
	butterfly.visible = false
	add_child(butterfly)

	# boot: start in bed, just above the taskbar on the right
	var area := screen_area()
	pos = Vector2(area.end - get_window().size) - Vector2(40, 0)
	get_window().position = Vector2i(pos)
	last_mouse = DisplayServer.mouse_get_position()
	wake()

func make_bubble() -> void:
	var holder := CenterContainer.new()
	holder.position = Vector2(0, 14) * PET_SIZE
	holder.scale = Vector2(PET_SIZE, PET_SIZE)
	holder.size = Vector2(400, 44)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1.0, 0.97, 0.9)
	box.set_corner_radius_all(16)
	box.set_content_margin_all(9)
	bubble = Label.new()
	bubble.add_theme_stylebox_override("normal", box)
	bubble.add_theme_color_override("font_color", Color(0.15, 0.12, 0.12))
	bubble.add_theme_font_size_override("font_size", 18)
	bubble.visible = false
	holder.add_child(bubble)

func say(text: String) -> void:
	bubble.text = text
	bubble.visible = text != ""

# ------------------------------------------------------------ helpers
# Godot may drop the "-loop" ending when it imports, so accept both names
func clip(base: String) -> String:
	return base if anim.has_animation(base) else base + "-loop"

func play(base: String) -> void:
	var animation := clip(base)
	anim.clear_queue()
	if anim.current_animation == animation:
		anim.stop()
	anim.play(animation, 0.15)

func screen_area() -> Rect2i:
	return DisplayServer.screen_get_usable_rect(get_window().current_screen)

func set_state(new_state: String) -> void:
	state = new_state
	state_time = 0.0
	asking = false
	cues = []
	cue_time = 0.0
	say("")
	if butterfly:
		butterfly.visible = false

# ------------------------------------------------------------ actions
func go_free() -> void:
	set_state("free")
	play("idle")
	face.set_mood("neutral")
	think = randf_range(3.0, 7.0)

# play an animation, then return to normal
func perform(base: String, mood: String, text := "", seconds := 0.0) -> void:
	set_state("busy")
	busy_time = seconds if seconds > 0.0 else anim.get_animation(clip(base)).length
	play(base)
	anim.queue(clip("idle"))
	face.set_mood(mood)
	say(text)

func wake() -> void:
	perform("wake_up", "sleepy")
	cues = [[2.2, "neutral", ""], [0.7, "sleepy", "*stretch*"], [1.5, "happy", "let's play!"]]
	busy_time += 1.0

func eat() -> void:
	perform("eat", "neutral", "snack time!")
	cues = [[1.0, "happy", "nom nom"]]

func ask_for_pet() -> void:
	perform("ask_pet", "plead", "pet me?", 8.0)
	asking = true

func pet() -> void:
	if pet_rest > 0.0:
		return
	pet_rest = 2.5
	perform("petted", "happy", "yay, thank you!" if asking else "hehe!")

func start_chase() -> void:
	set_state("chase")
	play("idle")
	face.set_mood("neutral")
	say("ooh, a butterfly!")
	chase_side = 1 if randf() < 0.5 else -1
	chase_step = 0
	caught = randf() < 0.35
	bpos = Vector2(200 + 230 * chase_side, 120)
	butterfly.position = bpos * PET_SIZE
	butterfly.visible = true

# watch it flutter, crouch, jump for it, then catch it or miss
func chase(delta: float, floor_y: float) -> void:
	var t := state_time
	var target: Vector2
	if t < 4.5:
		var path := Vector2(200 + sin(t * 2.1) * 135 * chase_side, 110 + sin(t * 3.7) * 45)
		target = Vector2(200 + 230 * chase_side, 120).lerp(path, minf(t, 1.0))
	elif t < 5.6:
		target = Vector2(200, 80)  # hovers just above the head
		if t > 5.0 and chase_step == 0:
			chase_step = 1
			say("")
			play("land_soft")  # crouch
	elif t < 6.3:
		if chase_step < 2:
			chase_step = 2
			play("hang_top")  # both hands up
		pos.y = floor_y - sin((t - 5.6) / 0.7 * PI) * 90.0 * PET_SIZE
		get_window().position = Vector2i(pos)
		target = Vector2(212, 104) if caught else Vector2(200 - 70 * chase_side, 25)
	else:
		if chase_step < 3:
			chase_step = 3
			pos.y = floor_y
			get_window().position = Vector2i(pos)
			play("land_soft")
			anim.queue(clip("idle"))
			face.set_mood("happy" if caught else "plead")
			say("you're my friend!" if caught else "aw, missed!")
		if caught and t < 8.6:
			target = Vector2(212, 104)  # sits on the sprout
		else:
			target = Vector2(200 - 300 * chase_side, -40)  # flies away
		if t > 10.0:
			go_free()
			return
	bpos = bpos.lerp(target, 1.0 - exp(-7.0 * delta))
	butterfly.position = (bpos + Vector2(0, sin(t * 11.0) * 3.0)) * PET_SIZE

func fall_asleep() -> void:
	asked_away = false
	set_state("asleep")
	play("sleep")
	face.set_mood("sleepy")
	say("z z z")

func hang(side: String) -> void:
	var area := screen_area()
	var low := Vector2(area.position)
	var high := Vector2(area.end - get_window().size)
	if side == "left":
		pos = Vector2(area.position.x - 150 * PET_SIZE, clampf(pos.y, low.y, high.y))
	elif side == "right":
		pos = Vector2(area.end.x - 250 * PET_SIZE, clampf(pos.y, low.y, high.y))
	else:
		pos = Vector2(clampf(pos.x, low.x, high.x), area.position.y - 112 * PET_SIZE)
	get_window().position = Vector2i(pos)
	hang_side = side
	set_state("hang")
	play("hang_" + side)
	face.set_mood("happy")
	cues = [[1.5, "neutral", ""]]

# which screen edge was the pet pushed into?
func edge_at(area: Rect2i) -> String:
	var middle := pos + Vector2(200, 250) * PET_SIZE  # centre of the robot in the window
	if middle.y < area.position.y + 120 * PET_SIZE:
		return "top"
	if middle.x < area.position.x + 110 * PET_SIZE:
		return "left"
	if middle.x > area.end.x - 110 * PET_SIZE:
		return "right"
	return ""

# ------------------------------------------------------------ mouse and keys
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):  # Esc closes the pet
		get_tree().quit()

	# test keys: click the pet once, then press 1, 2, 3 or 4
	if event is InputEventKey and event.pressed and not event.echo and state in ["free", "busy", "asleep"]:
		match event.keycode:
			KEY_1: wake()
			KEY_2: eat()
			KEY_3: ask_for_pet()
			KEY_4: start_chase()

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press_mouse = DisplayServer.mouse_get_position()
			press_hang = hang_side if state == "hang" else ""
			set_state("drag")
			grab = press_mouse - get_window().position
			pos = Vector2(get_window().position)
			vel = Vector2.ZERO
			face.set_mood("neutral")
			play("dangle")
		elif state == "drag":
			release()

	# stroking: move the mouse back and forth over the robot without clicking
	if event is InputEventMouseMotion and event.button_mask == 0:
		if (state == "free" or asking) and (event.position / PET_SIZE).distance_to(Vector2(200, 240)) < 110:
			stroke += event.relative.length()
			if stroke > 600.0:
				stroke = 0.0
				pet()

func release() -> void:
	var area := screen_area()
	var clicked := Vector2(DisplayServer.mouse_get_position() - press_mouse).length() < 6.0
	if clicked:
		if press_hang != "":
			hang(press_hang)
		elif pos.y >= area.end.y - get_window().size.y - 2:
			pet_rest = 0.0  # a click always counts
			pet()
		else:
			set_state("fall")
		return
	angry = vel.length() > THROW_SPEED
	var side := edge_at(area)
	if not angry and side != "":
		hang(side)
	else:
		set_state("fall")

# ------------------------------------------------------------ every frame
func _process(delta: float) -> void:
	var mouse := DisplayServer.mouse_get_position()
	quiet = 0.0 if mouse != last_mouse else quiet + delta
	last_mouse = mouse
	state_time += delta
	pet_rest -= delta
	stroke = maxf(stroke - 250.0 * delta, 0.0)

	if asked_away and quiet == 0.0 and state in ["free", "busy"]:
		asked_away = false
		perform("wave", "happy", "welcome back!", 2.5)

	update_face(delta, mouse)

	var area := screen_area()
	var low := Vector2(area.position)
	var high := Vector2(area.end - get_window().size)

	match state:
		"drag":
			var target := Vector2(mouse - grab)
			vel = vel.lerp((target - pos) / delta, 0.35)
			pos = target
			get_window().position = Vector2i(pos)
		"fall":
			vel.y += 2500.0 * delta
			pos += vel * delta
			if pos.x < low.x or pos.x > high.x:
				vel.x *= -0.5
			if pos.y < low.y:
				vel.y = maxf(vel.y, 0.0)
			pos = pos.clamp(low, high)
			get_window().position = Vector2i(pos)
			if pos.y >= high.y:
				if angry:
					perform("land_hard", "angry", "hey!", 3.0)
				else:
					perform("land_soft", "happy", "", 2.0)
				angry = false
		"hop":
			hop_time += delta / 0.45
			pos.x += hop_dir * 180.0 * delta
			if pos.x <= low.x or pos.x >= high.x:
				hop_dir = -hop_dir
			pos.x = clampf(pos.x, low.x, high.x)
			pos.y = high.y - sin(minf(hop_time, 1.0) * PI) * 70.0 * PET_SIZE
			get_window().position = Vector2i(pos)
			if hop_time >= 1.0:
				hops -= 1
				hop_time = 0.0
				play("land_soft")
				if hops <= 0:
					perform("land_soft", "neutral")
		"chase":
			chase(delta, high.y)
		"busy":
			if state_time >= busy_time:
				go_free()
		"asleep":
			if quiet == 0.0:  # you came back
				wake()
		"free":
			think_about_it(delta)

func update_face(delta: float, mouse: Vector2i) -> void:
	var centre := get_window().position + get_window().size / 2
	if state == "asleep":
		face.look = Vector2.ZERO
	elif state == "chase":
		face.look = ((bpos - Vector2(200, 230)) / 130.0).limit_length(1.0)
	elif glance_time > 0.0:
		glance_time -= delta
		face.look = face.look.lerp(glance, 0.15)
	else:
		face.look = (Vector2(mouse - centre) / 400.0).limit_length(1.0)

	if not cues.is_empty():
		cue_time += delta
		if cue_time >= cues[0][0]:
			face.set_mood(cues[0][1])
			say(cues[0][2])
			cues.pop_front()
			cue_time = 0.0

	blink -= delta
	if blink <= 0.0:
		blink = randf_range(2.0, 5.0)
		if face.mood == "neutral":
			var t := create_tween()
			t.tween_property(face, "open", 0.08, 0.07)
			t.tween_property(face, "open", 1.0, 0.1)

# random things it does when left alone
func think_about_it(delta: float) -> void:
	if quiet > NAP_AFTER:
		fall_asleep()
		return
	if quiet > ASK_AWAY and not asked_away:
		asked_away = true
		perform("wave", "plead", "are you there?", 4.0)
		return
	think -= delta
	if think > 0.0:
		return
	think = randf_range(3.0, 7.0)
	var roll := randi() % 12
	if roll < 3:
		hops = randi_range(2, 5)
		hop_time = 0.0
		hop_dir = 1 if randf() < 0.5 else -1
		set_state("hop")
	elif roll < 5:
		perform("wave", "happy")
	elif roll < 6:
		glance = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
		glance_time = 2.0
	elif roll < 7:
		eat()
	elif roll < 8:
		ask_for_pet()
	else:
		start_chase()
