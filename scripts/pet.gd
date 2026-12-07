extends Node3D

const SIZES := [0.55, 0.75, 1.0]   # small, medium, large (1.0 = original size)
const SIZE_NAMES := ["Small", "Medium", "Large"]
const EYE_PRESETS := ["Expressive", "Classic"]
const REMIND_CHOICES := [0, 15, 30, 45, 60]   # minutes between "drink water / stretch" reminders (0 = off)
const SETTINGS_FILE := "user://pet.cfg"
const THROW_SPEED := 1500.0  # higher = you must throw harder to make it angry
const NAP_AFTER := 90.0      # seconds without mouse movement before it goes to bed
const ASK_AWAY := 45.0       # seconds before it asks if you are still there
const BORED_AFTER := 20.0    # seconds of nothing before it gets bored
const SHAKE_NEEDED := 5.0    # quick back-and-forth shakes while held before it gets dizzy (lower = easier)
const FLEE_SPEED := 1800.0    # mouse speed (pixels per second) that scares him
const FLEE_CHANCE := 0.7     # chance he runs when you rush at him
const FLEE_COOLDOWN := 10.0  # seconds before he can run away again
const DIZZY_TIME := 3.5      # seconds of dizzy eyes + recovering, then the angry animation plays
const POMO_WORK := 25.0 * 60.0
const POMO_BREAK := 5.0 * 60.0
const PIVOT := Vector3(0, 0.2, 0)  # body wobbles and squashes around this point (near the feet)
const NEGLECT_ANGRY := 900.0   # 15 minutes without any attention and he gets angry
const FALL_BELOW := 25.0       # hungry / sleepy below this and he lets go when hung at the top
const LOW_STAT := 35.0         # below this a stat counts as "low" when he tells you how he is
const SLEEPY_SAY := 15.0       # energy below this: he says he is sleepy and his eyes droop
const DRAG_HOLD_TIME := 0.18   # seconds you must hold left-click before he attaches to your cursor
const DROWSY_AT := 10.0        # energy below this: no active play, only yawns and sleepy expressions
const SLEEP_AT := 5.0          # energy below this: he goes to sleep on his own
const BAD_STAT := 15.0         # below this it is "so hungry", "so sleepy"...
const RARE_EVENT_COOLDOWN := 300.0   # 5 minutes between rare autonomous events (butterfly, ball, bubbles, weather, peek, pounce)
# what he says to a refused pet / cookie while angry (add more lines here any time)
const STAND_PET := ["no no no!", "nope!", "not now!", "hmph! no!", "don't touch me!", "i'm still mad!", "no no no no!"]
const STAND_COOKIE := ["no! i don't want it!", "keep your cookie!", "a cookie won't fix this!", "hmph! not hungry!", "you can't buy me with a cookie!"]
const CORNER_PET := ["Go away, I don't wanna play.", "leave me alone!", "i'm not talking to you.", "hmph! not now.", "i said go away!", "i'm busy being mad.", "go away..."]
const CORNER_COOKIE := ["Go away! I don't want it.", "keep your cookie!", "i don't want anything from you!", "hmph! no cookies!", "not even a cookie will help!"]
const STAND_FOOD := ["no! i don't want it!", "keep your snack!", "food won't fix this!", "hmph! not hungry!", "you can't buy me with snacks!", "no thank you!"]
const CORNER_FOOD := ["Go away! I don't want it.", "keep your snack!", "i don't want anything from you!", "hmph! no snacks!", "not even a milkshake will help!"]
# ---- food: right-click -> Feed him
const M_FEEDS := 700   # + position in FEED_ITEMS
const FEED_ITEMS := [["Cookie", "cookie"], ["Fruit (surprise!)", "fruit"], ["Cold drink", "cola"], ["Milkshake", "milkshake"]]
# milkshake colours (a random one each time)
const SHAKE_COLOURS := {
	"green": Color(0.38, 0.86, 0.48), "blue": Color(0.38, 0.66, 0.96), "red": Color(0.95, 0.3, 0.36),
	"yellow": Color(0.99, 0.86, 0.36), "pink": Color(1.0, 0.62, 0.8), "purple": Color(0.7, 0.52, 0.95),
}
# each milkshake colour gets its own topping (so they don't all have a cherry)
const SHAKE_TOPPINGS := {"green": "mint", "blue": "sprinkles", "red": "strawberry", "yellow": "foam", "pink": "cherry", "purple": "choc"}
# what he says for each food: animation, starting mood/fx, and timed cues [delay, mood, text, fx]. stats = [food, joy, energy] gained
const FOODS := {
	"watermelon": {
		"anim": "eat", "mood": "star", "fx": "jump", "intro": "wow, watermelon!", "len": 6.2,
		"cues": [[1.2, "laugh", "nom nom nom", "munch"], [1.6, "happy", "so sweet!", "dance"], [1.6, "star", "so juicy!", "clap"]],
		"stats": [25.0, 5.0, 0.0],
	},
	"apple": {
		"anim": "eat", "mood": "happy", "fx": "pop", "intro": "ooh, an apple!", "len": 5.8,
		"cues": [[1.2, "happy", "crunch crunch", "munch"], [1.6, "squeeze", "*CRUNCH!*", "nod"], [1.4, "star", "so crispy!", "pop"]],
		"stats": [20.0, 4.0, 3.0],
	},
	"orange": {
		"anim": "eat", "mood": "happy", "fx": "", "intro": "yay, an orange!", "len": 6.0,
		"cues": [[1.2, "happy", "nom nom nom", "munch"], [1.6, "squeeze", "oooh, tangy!", "shiver"], [1.5, "wink", "so zesty!", "wink"]],
		"stats": [20.0, 4.0, 3.0],
	},
	"cola": {
		"anim": "drink", "mood": "surprised", "fx": "pop", "intro": "ooh, a cold drink!", "len": 6.4,
		"cues": [[1.0, "happy", "slurp slurp...", "sip"], [1.8, "surprised", "glug... *hic!* fizz!", "hiccup"], [1.8, "star", "ahh, so fizzy!", "jump"]],
		"stats": [8.0, 8.0, 6.0],
	},
	"milkshake": {
		"anim": "drink", "mood": "love", "fx": "clap", "intro": "yay, a %s milkshake!", "len": 6.4,
		"cues": [[1.1, "happy", "slurp slurp...", "sip"], [1.8, "cold", "brr... brain freeze!", "shiver"], [1.8, "happy", "worth it! so yummy!", "dance"]],
		"stats": [20.0, 12.0, 3.0],
	},
}
# ---- watching videos together (Windows only: a small hidden PowerShell helper looks for a video window with sound)
const M_WATCH := 8
const M_VIDEO_INFO := 9
const WATCH_START_AFTER := 3.0   # seconds of sustained video + sound before he joins you
const WATCH_END_AFTER := 8.0     # seconds without a video window before he stops watching
const WATCH_PAUSE_END_AFTER := 120.0  # seconds of paused video (window still open) before he stops waiting
const WATCH_COOLDOWN := 20.0     # seconds before he can sit down to watch again after being interrupted
const WATCH_SWITCH_MIN := 600.0  # 10 minutes minimum before switching between standing and sitting while watching
const WATCH_SWITCH_MAX := 900.0  # 15 minutes maximum before switching between standing and sitting while watching
const WATCH_TURN := 0.95         # most he turns his face left / right towards the video (radians, about 55 degrees)
const WATCH_LOOK_UP := 0.5       # most he tips his face up / down towards the video (radians). Flip the sign if he looks the wrong way
const VIDEO_PEAK_MIN := 0.01     # how loud sustained sound must be (0..1) to count as "a video is playing"
const VIDEO_HOLD := 3.0          # seconds a "video + sound" reading stays valid (quiet scenes, a half-written file)
const WATCH_BACK_MIN := 0.5      # rear 3/4 view while watching: how far round from straight-behind he is (radians) when the video is straight above him
const WATCH_BACK_MAX := 1.1      # ...and when the video is far off to one side
const WATCH_INTRO := ["movie time! popcorn!", "ooh, a video! popcorn time!", "popcorn! let's watch!", "What we watchingg"]
const WATCH_CHEW := ["crunch crunch", "nom nom nom", "mmm, popcorn!", "so buttery!", "*munch munch*", "crunchy!"]
const WATCH_PAUSE := ["paused?", "didnt like it?", "hey i was having fun", "umm? we not watching it?"]
const WATCH_PAUSE_DELAY := 2.0   # seconds of silence before asking if the video paused (avoids reel-reload flicker)
const WATCH_END := ["that was fun!", "the end! that was good!", "what a show!", "great movie!"]
const SHOW_TEST_MENU := true   # TESTING: shows "Testing" in the right-click menu. Set to false (or delete) for production
const AIR_STATES := ["hop", "walk", "pounce", "chase", "peek", "ball", "suit_flight", "spaceship", "volleyball", "basketball"]  # states where the window may be off the floor

# things it does by itself when left alone: [name, how often]
const RARE_EVENTS := ["chase", "ball", "bubbles", "rain", "snow", "peek", "pounce", "suit"]
const IDLE_ACTIONS := [
	["glance", 5], ["curious", 3], ["think", 2], ["wave", 2], ["wink", 2],
	["hop", 2], ["walk", 2], ["eat", 1], ["ask", 1], ["dance", 1],
	["sneeze", 1], ["hiccup", 1], ["yawn", 1], ["glitch", 1], ["shiver", 1],
	["chase", 2], ["ball", 2], ["bubbles", 2], ["pounce", 2], ["peek", 1], ["rain", 1], ["snow", 1], ["suit", 1],
]

# right-click menu: items shown under "Play" -> [label, action]
const PLAY_ITEMS := [
	["Dance", "dance"], ["Wink", "wink"], ["Wave", "wave"], ["Butterfly", "chase"],
	["Tickle", "tickle"], ["Sneeze", "sneeze"], ["Ball", "ball"], ["Bubbles", "bubbles"],
	["Rain", "rain"], ["Snow", "snow"], ["Walk around", "walk"], ["Popcorn movie", "watch_demo"],
	["spaceshipkill", "spaceshipkill"], ["Volleyball", "volleyball"], ["Basketball", "basketball"],
]
# ---- TESTING menu entries (remove together with SHOW_TEST_MENU for production)
const TEST_ACTIONS := [
	["Hop", "hop"], ["Snack", "eat"], ["Ask for pets", "ask"], ["Look around", "glance"], ["Curious", "curious"],
	["Yawn", "yawn"], ["Hiccup", "hiccup"], ["Think", "think"], ["Glitch", "glitch"], ["Shiver", "shiver"],
	["Peek-a-boo", "peek"], ["Pounce", "pounce"], ["Run away", "run"], ["Bow", "bow"], ["Nod", "nod"],
	["Shake no", "no"], ["Stretch", "stretch"], ["Shy", "shy"], ["Faint (hungry)", "faint"],
	["Watch video (video on right)", "watch_right"], ["Watch video (video on left)", "watch_left"], ["Faint (sleepy)", "faint_tired"], ["Bored", "bored"], ["Dollar eyes", "dollar"], ["Suspicious", "suspicious"],
	["Says he is hungry", "hungry"], ["Says he is lonely", "lonely"], ["Dizzy", "dizzy"], ["Wake up", "wake"], ["Iron suit up", "suit"], ["Dance", "dance"],
]
# [label, food, joy, energy]
const TEST_STATS := [
	["All full (100%)", 100, 100, 100], ["Okay (50%)", 50, 50, 50],
	["Hungry only", 20, 90, 90], ["Sleepy only", 90, 90, 20], ["Lonely only", 90, 20, 90],
	["Hungry + sleepy", 20, 90, 20], ["Hungry + lonely", 20, 20, 90], ["Sleepy + lonely", 90, 20, 20],
	["All low", 20, 20, 20], ["Really hungry (8%)", 8, 90, 90], ["Really lonely (8%)", 90, 8, 90],
	["Starving (3%, he faints)", 3, 90, 90],
]
const TEST_ANGER := [
	"Angry: standing, turned away", "Angry: sulk in the corner", "Tantrum over (can be forgiven now)",
	"Calm him down", "Ignored timer: jump to 15 min", "10-click sulk now",
	"Hang at top", "Hang at left edge", "Hang at right edge", "Hungry + hang at top (he falls)",
	"Sleepy + hang at top (he falls)",
]
const M_PET := 1
const M_STATUS := 2
const M_SLEEP := 3
const M_QUIET := 4
const M_POMO := 5
const M_QUIT := 6
const M_FEED := 7
const M_TEST_ACT := 400    # + position in TEST_ACTIONS
const M_TEST_STAT := 500   # + position in TEST_STATS
const M_TEST_ANGER := 600  # + position in TEST_ANGER
const M_PLAY := 100     # + position in PLAY_ITEMS
const M_SIZE := 200     # + size number
const M_REMIND := 300   # + position in REMIND_CHOICES
const M_EYES := 800     # + position in EYE_PRESETS
const M_SUIT := 900     # + position in IronSuitScript.SUIT_MODELS
const M_UNSUIT := 950

const PropsScript := preload("res://scripts/props.gd")
const VideoWatcherScript := preload("res://scripts/video_watcher.gd")
const IronSuitScript := preload("res://scripts/iron_suit.gd")
const SpaceshipKillScript := preload("res://scripts/spaceship_kill.gd")
const VolleyballScript := preload("res://scripts/volleyball.gd")
const BasketballScript := preload("res://scripts/basketball.gd")
const PackerScript := preload("res://scripts/file_packer.gd")
const HoloMenuScript := preload("res://scripts/holo_menu.gd")

var face
var anim: AnimationPlayer
var bubble: Label
var bubble_holder: CenterContainer
var props
var watcher
var suit
var spaceship_kill
var volleyball
var basketball
var packer
var pack_files := PackedStringArray()
var pack_phase := ""   # eat, choose, pull, type, putaway
var pack_t := 0.0
var pack_ext := "zip"
var pack_result := {}
var holo_menu
var bag_in_hand: Node3D
var bag_throw_t := -1.0
var bag_throw_side := -1
var bag_hand_idx := -1

var pet_size := 0.75
var size_idx := 1
var eye_preset := 0
var quiet_mode := false
var remind_min := 0
var remind_in := 0.0
var remind_water := true
var pomo_phase := "off"   # off, work or break
var pomo_left := 0.0

# how he feels, 0..100 (they slowly drop, and he asks for help when they get low)
var hunger := 100.0   # 100 = full
var happy := 80.0
var energy := 100.0
var save_timer := 60.0

# what the pet is doing: free, busy, drag, fall, hop, hang, asleep, chase, dizzy, walk, pounce, peek, ball, bubbles or weather
var state := "free"
var state_time := 0.0
var busy_time := 0.0
var asking := false
var cues: Array = []     # timed changes: [seconds to wait, mood, text]
var cue_time := 0.0
var cue_force := false   # show the cue text even in quiet mode
var follow := ""         # an action to do right after the current one
var sleep_after := false
var tired_nap := false
var wake_lock := 0.0   # seconds left of the wake-up animation: petting and clicks are ignored
var forced_sleep := false
var auto_wake_at_90 := false

var angry := false
var grab := Vector2i.ZERO
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var press_mouse := Vector2i.ZERO
var press_hang := ""
var press_state := ""
var pressing := false
var press_time := 0.0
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
var pet_streak := 0      # pets in a row, he says thank you after a few
var pet_streak_time := 0.0
var asked_away := false
var bored_done := false
var hover_done := false
var flee_cd := 3.0
var last_dist := 0.0
var faint_cd := 0.0
var rare_event_cd := RARE_EVENT_COOLDOWN
var butterfly
var bpos := Vector2.ZERO  # butterfly position, in the unscaled 400x400 window
var chase_side := 1
var chase_step := 0
var caught := false

# clicking
var pokes := 0
var poke_decay := 0.0
var sulk := 0.0
var sulk_forgive := false
var neglect := 0.0         # seconds without attention (pets, clicks, cookies)
var fall_reason := ""      # "hungry" / "tired": why he let go of the edge
var mad_mode := ""         # "" (not angry), "stand" or "corner"
var mad_phase := "sit"     # "go" (walking to the corner) or "sit"
var mad_time := 0.0        # tantrum seconds left: nothing works until it is over
var mad_side := 1
var mad_left := true
var mad_pets := 0
var mad_softened := false
var mad_reacting := false
var mad_react := 0.0
var mad_cd := 0.0
var last_mad_line := ""
var sentence_lock := 0.0   # while > 0 he is finishing a sentence: clicks on him are ignored

# clock
var last_hour := -1
var pending_hour := -1
var clock_check := 5.0

# walking, peeking, pouncing, ball, bubbles, weather
var walk_dir := 1
var walk_speed := 110.0
var walk_time := 4.0
var walk_run := false
var peek_edge := "right"   # left, right, top or bottom: the screen edge he peeks from
var last_peek_edge := ""
var peek_along := 0.0      # where along that edge
var peek_step := 0
var peek_from := Vector2.ZERO
var peek_target := Vector2.ZERO
var pounce_step := 0
var pounce_t := 0.0
var ball_side := 1
var ball_step := 0
var bubble_next := 0.0
var bubble_popped := 0
var last_bubble_react := ""
var weather_kind := "rain"
var weather_time := 9.0

# held-and-shaken detection
var shake_energy := 0.0
var shake_last := Vector2.ZERO
var shaken := false

# procedural body motion layered on top of the baked animations
var watch_enabled := true   # right-click -> "Watch videos with me"
var video_ok := false       # the helper started
var video_on := false       # a video window with sound was seen in the last few seconds
var video_hold := 0.0       # seconds left on the last "video + sound" reading
var video_rect := Rect2()
var video_centre := Vector2.ZERO   # where the video is on screen (he looks there)
var video_poll_t := 1.0
var video_playing_t := 0.0
var video_silent_t := 0.0
var video_sound_now := false
var video_has_win := false
var video_raw_silent_t := 0.0
var watch_pause_asked := false
var watch_side := 1         # 1 = video is on his right, -1 = on his left
var watch_phase := "watch"  # "watch" (looking) or "eat" (taking popcorn)
var watch_t := 0.0
var watch_wait := 2.0       # seconds until the next handful of popcorn
var watch_eat_len := 2.0
var watch_manual := false   # started from the menu (demo) instead of by a real video
var watch_cd := 0.0
var watch_sit := false      # randomly standing or sitting while eating popcorn, switches every 10-15 min
var watch_switch_t := 0.0
var watch_chew_cd := 0.0
var resume_watch := false   # moved while watching: resume popcorn in the new spot after landing

var pivot: Node3D
var cam: Camera3D
var skeleton: Skeleton3D
var snack_bone := -1      # the bone that carries the cookie: food is drawn on it too
var hand_r_bone := -1     # used to carry the laptop cleanly around his side without clipping
var cookie_node: Node3D   # the cookie in his hands during the eating animation (hidden while he eats popcorn)
var hp_node: Node3D
var hp_dancing := false
var hp_dance_idx := 0
var fx_mode := ""
var fx_time := 0.0
var fx_delay := 0.0
var fx_rot := 0.0
var fx_x := 0.0
var fx_y := 0.0
var fx_pitch := 0.0
var fx_yaw := 0.0
var fx_sx := 1.0
var fx_sy := 1.0

func _ready() -> void:
	load_settings()
	# the right-click menu is its own little window, so it can be bigger than the pet
	get_viewport().gui_embed_subwindows = false
	get_window().size = Vector2i(Vector2(400, 400) * pet_size)
	get_window().files_dropped.connect(on_files_dropped)

	# everything is created here, so there is nothing to set up by hand
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.2
	camera.position = Vector3(0, 1.45, 5)
	add_child(camera)
	cam = camera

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
	screen.msaa_2d = SubViewport.MSAA_4X
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(screen)
	face = load("res://scripts/face.gd").new()
	face.set_preset(EYE_PRESETS[eye_preset])
	screen.add_child(face)

	# the robot sits inside a pivot node so we can tilt and squash it without
	# fighting the baked animations
	pivot = Node3D.new()
	pivot.position = PIVOT
	add_child(pivot)
	var robot: Node3D = load("res://assets/models/pet_robot.glb").instantiate()
	robot.position -= PIVOT
	pivot.add_child(robot)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = screen.get_texture()
	cookie_node = robot.find_child("Cookie", true, false)
	skeleton = robot.find_child("Skeleton3D", true, false)
	watcher = VideoWatcherScript.new()
	suit = IronSuitScript.new()
	add_child(suit)
	spaceship_kill = SpaceshipKillScript.new()
	add_child(spaceship_kill)
	volleyball = VolleyballScript.new()
	add_child(volleyball)
	basketball = BasketballScript.new()
	add_child(basketball)
	if skeleton:
		snack_bone = skeleton.find_bone("snack")
		hand_r_bone = skeleton.find_bone("hand_R")
		suit.setup(self)
		spaceship_kill.setup(self)
		volleyball.setup(self)
		basketball.setup(self)
		setup_headphones()
	var bag_packed := load("res://assets/models/bag.glb") as PackedScene
	if bag_packed:
		bag_in_hand = bag_packed.instantiate()
		bag_in_hand.scale = Vector3.ONE * 0.40
		bag_in_hand.visible = false
		robot.add_child(bag_in_hand)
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
	make_watch_eat_anims()
	make_laptop_anims()
	make_bag_anims()
	make_dance_anims()
	suit.make_anims(anim, clip("idle"))
	spaceship_kill.make_anims(anim, clip("idle"))
	volleyball.make_anims(anim, clip("idle"))
	basketball.make_anims(anim, clip("idle"))

	make_bubble()
	butterfly = load("res://scripts/butterfly.gd").new()
	butterfly.scale = Vector2(pet_size, pet_size)
	butterfly.visible = false
	add_child(butterfly)
	props = PropsScript.new()
	props.scale = Vector2(pet_size, pet_size)
	props.visible = false
	add_child(props)
	packer = PackerScript.new()
	add_child(packer)
	packer.setup(robot, self, pet_size)
	packer.format_chosen.connect(_on_pack_format_chosen)
	packer.pack_cancelled.connect(_on_pack_cancelled)
	make_menu()

	# boot: start in bed, just above the taskbar on the right
	var area := screen_area()
	pos = Vector2(area.end - get_window().size) - Vector2(40, 0)
	get_window().position = Vector2i(pos)
	last_mouse = DisplayServer.mouse_get_position()
	last_hour = Time.get_datetime_dict_from_system()["hour"]
	remind_in = remind_min * 60.0
	wake(true)
	start_video_watcher()

func make_bubble() -> void:
	bubble_holder = CenterContainer.new()
	bubble_holder.position = Vector2(0, 14) * pet_size
	bubble_holder.scale = Vector2(pet_size, pet_size)
	bubble_holder.size = Vector2(400, 44)
	bubble_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bubble_holder)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1.0, 0.97, 0.9)
	box.set_corner_radius_all(16)
	box.set_content_margin_all(9)
	bubble = Label.new()
	bubble.add_theme_stylebox_override("normal", box)
	bubble.add_theme_color_override("font_color", Color(0.15, 0.12, 0.12))
	bubble.add_theme_font_size_override("font_size", 18)
	bubble.visible = false
	bubble.draw.connect(_draw_sleep_led)
	bubble_holder.add_child(bubble)

func _draw_sleep_led() -> void:
	if state != "asleep" or bubble.text != "z z z":
		return
	var w := bubble.size.x
	var h := bubble.size.y
	if w < 12.0 or h < 12.0:
		return
	var pad := 0.5
	var r := maxf(minf(15.5, minf(w, h) * 0.5 - pad), 2.0)
	var pts := PackedVector2Array([Vector2(w * 0.5, pad)])
	var corners := [
		[Vector2(w - pad - r, pad + r), -PI * 0.5],
		[Vector2(w - pad - r, h - pad - r), 0.0],
		[Vector2(pad + r, h - pad - r), PI * 0.5],
		[Vector2(pad + r, pad + r), PI],
	]
	for c in corners:
		var ctr: Vector2 = c[0]
		var a0: float = c[1]
		for si in 9:
			var ang := a0 + (PI * 0.5) * float(si) / 8.0
			pts.append(ctr + Vector2(cos(ang), sin(ang)) * r)
	pts.append(Vector2(w * 0.5, pad))

	var led_col := Color(0.15, 0.95, 1.0)
	if energy < 25.0:
		led_col = Color(1.0, 0.58, 0.12)
	elif energy >= 85.0:
		led_col = Color(0.20, 1.0, 0.55)

	# Dark recessed bezel track so both lit and unlit halves read clearly against the cream pill
	bubble.draw_polyline(pts, Color(0.08, 0.10, 0.14, 0.82), 4.5, true)
	bubble.draw_polyline(pts, Color(led_col.r, led_col.g, led_col.b, 0.25), 2.2, true)
	var frac := clampf(energy / 100.0, 0.0, 1.0)
	if frac <= 0.005:
		return
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var rem := total * frac
	var lit := PackedVector2Array([pts[0]])
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if rem >= seg:
			lit.append(pts[i + 1])
			rem -= seg
		else:
			lit.append(pts[i].lerp(pts[i + 1], rem / maxf(seg, 0.001)))
			break
	if lit.size() >= 2:
		var pulse := 0.85 + 0.15 * sin(float(Time.get_ticks_msec()) * 0.004)
		bubble.draw_polyline(lit, Color(led_col.r, led_col.g, led_col.b, 0.24 * pulse), 9.0, true)
		bubble.draw_polyline(lit, Color(led_col.r, led_col.g, led_col.b, 0.52 * pulse), 5.2, true)
		bubble.draw_polyline(lit, Color.WHITE.lerp(led_col, 0.55), 2.4, true)
		bubble.draw_circle(lit[lit.size() - 1], 2.8, Color.WHITE)

func say(text: String, force := false) -> void:
	if quiet_mode and not force:
		text = ""
	bubble.text = text
	bubble.visible = text != ""

# ------------------------------------------------------------ settings
func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_FILE) == OK:
		size_idx = clampi(int(cfg.get_value("pet", "size", 1)), 0, SIZES.size() - 1)
		eye_preset = clampi(int(cfg.get_value("pet", "eyes", 0)), 0, EYE_PRESETS.size() - 1)
		quiet_mode = bool(cfg.get_value("pet", "quiet", false))
		remind_min = int(cfg.get_value("pet", "remind", 0))
		hunger = float(cfg.get_value("pet", "hunger", 100.0))
		happy = float(cfg.get_value("pet", "happy", 80.0))
		energy = float(cfg.get_value("pet", "energy", 100.0))
		watch_enabled = bool(cfg.get_value("pet", "watch", true))
	pet_size = SIZES[size_idx]

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("pet", "size", size_idx)
	cfg.set_value("pet", "eyes", eye_preset)
	cfg.set_value("pet", "quiet", quiet_mode)
	cfg.set_value("pet", "remind", remind_min)
	cfg.set_value("pet", "hunger", hunger)
	cfg.set_value("pet", "happy", happy)
	cfg.set_value("pet", "energy", energy)
	cfg.set_value("pet", "watch", watch_enabled)
	cfg.save(SETTINGS_FILE)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_settings()
		stop_video_watcher()
		if packer:
			packer.wait_cleanup()

func _exit_tree() -> void:
	if packer:
		packer.wait_cleanup()

# change the pet size while it is running, keeping its feet and middle where they were
func apply_size() -> void:
	pet_size = SIZES[size_idx]
	var old_size := get_window().size
	var new_size := Vector2i(Vector2(400, 400) * pet_size)
	get_window().size = new_size
	bubble_holder.position = Vector2(0, 14) * pet_size
	bubble_holder.scale = Vector2(pet_size, pet_size)
	butterfly.scale = Vector2(pet_size, pet_size)
	props.scale = Vector2(pet_size, pet_size)
	if packer:
		packer.apply_scale(pet_size)
	pos += Vector2(old_size - new_size) * Vector2(0.5, 1.0)
	if state in ["free", "busy", "asleep", "watch", "pack"]:
		settle()
	save_settings()

# ------------------------------------------------------------ helpers
# Godot may drop the "-loop" ending when it imports, so accept both names
func clip(base: String) -> String:
	return base if anim.has_animation(base) else base + "-loop"

func play(base: String, speed := 1.0) -> void:
	var animation := clip(base)
	anim.clear_queue()
	if anim.current_animation == animation:
		anim.stop()
	anim.play(animation, 0.12, speed)

func screen_area() -> Rect2i:
	return DisplayServer.screen_get_usable_rect(get_window().current_screen)

# put the pet back on the floor, inside the screen
func settle() -> void:
	var area := screen_area()
	if area.size.x < 100 or area.size.y < 100:
		return
	var high := Vector2(area.end - get_window().size)
	pos = Vector2(clampf(pos.x, float(area.position.x), high.x), high.y)
	get_window().position = Vector2i(pos)

func set_state(new_state: String) -> void:
	if state == "watch" and new_state != "watch" and new_state != "drag":
		watch_cd = WATCH_COOLDOWN   # interrupted or finished: not straight back to the popcorn
	if not (new_state in ["drag", "fall"]):
		resume_watch = false
	if new_state != "fall":
		fall_reason = ""
	if state == "pack" and new_state != "pack":
		pack_phase = ""
		if packer:
			packer.show_choices(false)
			packer.follow_hand = false
			packer.set_laptop_pose(false, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0)
	if state in AIR_STATES and new_state != "drag":
		settle()
	if state == "suit_flight" and suit:
		suit.on_state_interrupted(new_state)
	if state == "spaceship" and new_state != "spaceship" and spaceship_kill:
		spaceship_kill.stop(suit != null and suit.phase == "hold")
	if state == "volleyball" and new_state != "volleyball" and volleyball:
		volleyball.stop()
	if state == "basketball" and new_state != "basketball" and basketball:
		basketball.stop()
	state = new_state
	if new_state != "mad":
		mad_mode = ""
	if new_state in ["chase", "ball", "bubbles", "weather", "peek", "pounce"]:
		rare_event_cd = RARE_EVENT_COOLDOWN
	state_time = 0.0
	pressing = false
	asking = false
	cues = []
	cue_time = 0.0
	cue_force = false
	follow = ""
	hp_dancing = false
	if hp_node:
		hp_node.visible = false
	sleep_after = false
	fx_mode = ""
	fx_time = 0.0
	fx_delay = 0.0
	if new_state != "asleep":
		forced_sleep = false
		auto_wake_at_90 = false
	else:
		if suit:
			suit.hide()
	say("")
	if butterfly:
		butterfly.visible = false
	if props:
		props.stop()

# change how he feels (all values 0..100)
func bump(food := 0.0, joy := 0.0, rest := 0.0) -> void:
	hunger = clampf(hunger + food, 0.0, 100.0)
	happy = clampf(happy + joy, 0.0, 100.0)
	energy = clampf(energy + rest, 0.0, 100.0)

func idle_mood() -> String:
	if energy < DROWSY_AT:
		return "exhausted"   # eyes almost closed
	if minf(hunger, happy) < BAD_STAT:
		return "sad"
	if energy < SLEEPY_SAY:
		return "tired"       # half-closed, drooping eyes
	return "neutral"

func greeting(h := -1) -> Array:
	if h < 0:
		h = Time.get_datetime_dict_from_system()["hour"]
	if h >= 5 and h < 12:
		return ["happy", "good morning!"]
	if h >= 12 and h < 17:
		return ["happy", "good afternoon!"]
	if h >= 17 and h < 22:
		return ["happy", "good evening!"]
	return ["sleepy", "it's night, so late!"]

# ------------------------------------------------------------ actions
func go_free() -> void:
	var wants_sleep := sleep_after and (quiet > 4.0 or tired_nap)
	var next := follow
	set_state("free")
	play("idle")
	face.set_mood(idle_mood())
	think = randf_range(7.0, 13.0)
	if wants_sleep:
		fall_asleep()
		forced_sleep = tired_nap
		auto_wake_at_90 = tired_nap
		tired_nap = false
		return
	if next != "":
		run_action(next)

# play an animation, then return to normal
func perform(base: String, mood: String, text := "", seconds := 0.0) -> void:
	set_state("busy")
	busy_time = seconds if seconds > 0.0 else anim.get_animation(clip(base)).length
	play(base)
	anim.queue(clip("idle"))
	face.set_mood(mood)
	say(text)

# do something by name (used by the random behaviour, the menu and the test keys)
func run_action(action: String) -> void:
	match action:
		"hop": start_hop()
		"wave": perform("wave", "happy", "hi hi!")
		"glance":
			glance = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
			glance_time = 2.0
		"eat": eat()
		"feed": eat(true)
		"ask": ask_for_pet()
		"chase": start_chase()
		"dance": dance()
		"wink": wink()
		"sneeze": sneeze()
		"curious": curious()
		"walk": start_walk()
		"run": start_walk(true, 1 if randf() < 0.5 else -1)
		"hiccup": hiccup()
		"yawn": yawn()
		"think": think_about()
		"glitch": glitch()
		"shiver": shiver()
		"peek": start_peek()
		"pounce": start_pounce()
		"ball": start_ball()
		"bubbles": start_bubbles()
		"watch_left": start_watch(-1, true)
		"watch_right": start_watch(1, true)
		"watch_demo": start_watch(1 if randf() < 0.5 else -1, true)
		"rain": start_weather("rain")
		"snow": start_weather("snow")
		"tickle": tickle()
		"bow": bow()
		"nod": nod()
		"no": shake_no("neutral", "no!")
		"stretch": stretch()
		"shy": shy()
		"faint": faint("x_x")
		"faint_tired": faint("so sleepy...", true)
		"dizzy": start_dizzy()
		"bored": bored()
		"dollar": dollar_eyes()
		"suspicious": suspicious()
		"hungry": hungry()
		"lonely": lonely()
		"status": status()
		"wake": wake()
		"suit":
			if suit:
				suit.start_up()
		"spaceshipkill":
			if spaceship_kill:
				spaceship_kill.start()
		"volleyball":
			if state == "volleyball":
				go_free()
			elif volleyball:
				volleyball.start()
		"basketball":
			if state == "basketball":
				go_free()
			elif basketball:
				basketball.start()
		"pet":
			pet_rest = 0.0
			pet()

func wake(boot := false) -> void:
	perform("wake_up", "sleepy")
	var hello := ["happy", "let's play!"]
	if boot:
		hello = greeting()
	cues = [[2.2, "neutral", ""], [0.7, "sleepy", "*stretch*"], [1.5, hello[0], hello[1]]]
	busy_time += 1.0
	wake_lock = busy_time
	fx("stretch", 2.4)

func eat(thanks := false) -> void:
	neglect = 0.0
	perform("eat", "neutral", "snack time!")
	cues = [[1.0, "happy", "nom nom"]]
	bump(30.0, 4.0, 0.0)
	if thanks:  # you fed him: he says thank you when he is done
		follow = "bow"

# right-click -> Feed him. Any food can win him over when he is angry.
func feed(kind: String) -> void:
	if _sulk_lock():
		return
	if try_appease("cookie" if kind == "cookie" else "food"):
		return
	neglect = 0.0
	if kind == "cookie":
		perform("eat", "love", "yay, a cookie!", 4.8)
		cues = [[0.9, "happy", "cronch cronch!", "munch"], [1.3, "love", "mmm, chocolate chip!", "love"], [1.2, "star", "best snack ever!", "pop"]]
		bump(30.0, 4.0, 0.0)
		follow = "bow"
		return
	var item := kind
	if kind == "fruit":
		item = ["watermelon", "apple", "orange"][randi() % 3]
	var d: Dictionary = FOODS[item]
	var intro: String = d["intro"]
	var colour := Color.WHITE
	var topping := ""
	if item == "milkshake":
		var names: Array = SHAKE_COLOURS.keys()
		var colour_name: String = names[randi() % names.size()]
		colour = SHAKE_COLOURS[colour_name]
		topping = SHAKE_TOPPINGS[colour_name]
		intro = intro % colour_name   # "yay, a green milkshake!"
	perform(d["anim"], d["mood"], intro, d["len"])
	cues = d["cues"].duplicate(true)
	if d["fx"] != "":
		fx(d["fx"])
	follow = "bow"   # says thank you at the end
	props.start_food(item, colour, topping)
	var gain: Array = d["stats"]
	bump(gain[0], gain[1], gain[2])

func ask_for_pet() -> void:
	perform("ask_pet", "plead", "pet me?", 8.0)
	asking = true

func pet(no_shy := false) -> void:
	if pet_rest > 0.0 or wake_lock > 0.0:   # still waking up: no reaction
		return
	pet_rest = 2.5
	neglect = 0.0
	bump(0.0, 10.0, 0.0)
	pet_streak += 1
	pet_streak_time = 30.0
	var grateful := pet_streak >= 3   # petted a lot in a short time
	var thanks := asking
	if randf() < 0.18 and not thanks and not grateful and not no_shy:
		perform("petted", "shy", "oh... stop it, you...")
		cues = [[1.6, "happy", "hehe"]]
		fx("shy")
		return
	perform("petted", "love", "yay, thank you!" if thanks else "hehe!")
	cues = [[2.0, "happy", ""]]
	fx("love")
	if grateful:
		pet_streak = 0
		follow = "bow"

# start a body motion (see body_fx); delay = seconds to wait before it starts
func fx(mode: String, delay := 0.0) -> void:
	fx_mode = mode
	fx_time = 0.0
	fx_delay = delay

# you shook it while holding it: it lands, spins, recovers, then gets angry
func start_dizzy() -> void:
	set_state("dizzy")
	play("land_soft")
	anim.queue(clip("idle"))
	face.set_mood("dizzy")
	say("x_x")
	cues = [[1.2, "dizzy", "so dizzy..."], [1.0, "sleepy", "...huh?"], [0.45, "neutral", ""],
			[0.4, "sleepy", ""], [0.35, "neutral", "?!"]]
	fx("dizzy")

func dance() -> void:
	var clip_name := "hp_dance_%d" % hp_dance_idx
	hp_dance_idx = (hp_dance_idx + 1 + (randi() % 2)) % 3
	perform(clip_name if anim.has_animation(clip_name) else "idle", "happy", "ooh, headphones!", 7.4)
	hp_dancing = hp_node != null and anim.has_animation(clip_name)
	var lines := [
		[[1.2, "star", "vibes~", "dance"], [1.8, "wink", "la la la~"], [1.8, "laugh", "feeling the beat!"], [1.4, "happy", "hehe!"]],
		[[1.2, "laugh", "clap clap!", "dance"], [1.8, "star", "bop bop~"], [1.8, "happy", "so catchy!"], [1.4, "wink", "yay!"]],
		[[1.2, "star", "disco time!", "dance"], [1.8, "happy", "woohoo~"], [1.8, "wink", "spin spin!"], [1.4, "laugh", "hehe!"]],
	]
	cues = lines[hp_dance_idx]
	bump(0.0, 8.0, -0.5)

func wink() -> void:
	perform("wave", "wink", "hi hi!")
	cues = [[1.2, "happy", ""]]
	fx("wink")
	bump(0.0, 3.0, 0.0)

func sneeze() -> void:
	perform("idle", "neutral", "", 3.8)
	cues = [[0.3, "squeeze", "ah..."], [0.9, "squeeze", "ahh..."], [0.7, "squeeze", "ACHOO!"], [1.0, "neutral", "*sniff*"]]
	fx("sneeze")

func curious() -> void:
	perform("idle", "neutral", "hm?", 3.6)
	cues = [[1.7, "neutral", "oh?"], [1.5, "happy", ""]]
	fx("curious")

# ---- new little reactions
func yawn(then_sleep := false) -> void:
	perform("idle", "yawn", "*yaaawn*", 3.0)
	cues = [[2.2, "sleepy", ""]]
	fx("yawn")
	sleep_after = then_sleep

func hiccup() -> void:
	perform("idle", "surprised", "hic!", 3.6)
	cues = [[0.35, "neutral", ""], [0.65, "surprised", "hic!"], [0.35, "neutral", ""],
			[0.65, "surprised", "hic!"], [0.35, "neutral", ""], [0.65, "neutral", "...excuse me"]]
	fx("hiccup")

func shiver() -> void:
	perform("idle", "cold", "brrr!", 3.5)
	cues = [[2.5, "neutral", "*sniff*"]]
	fx("shiver")

func nod() -> void:
	perform("idle", "happy", "yes!", 2.0)
	fx("nod")

func shake_no(mood: String, text: String) -> void:
	perform("idle", mood, text, 2.0)
	fx("shakeno")

func bow() -> void:
	perform("idle", "happy", "thank you!", 2.5)
	fx("bow")

func stretch() -> void:
	perform("idle", "happy", "*stretch*", 3.0)
	fx("stretch", 0.4)

func shy() -> void:
	perform("idle", "shy", "oh... stop...", 3.2)
	cues = [[1.8, "shy", "hehe..."], [1.0, "happy", ""]]
	fx("shy")

func tickle(line1 := "hehehe!", line2 := "stop it, haha!") -> void:
	perform("idle", "laugh", line1, 3.0)
	cues = [[1.5, "laugh", line2], [1.2, "happy", ""]] if line2 != "" else [[2.7, "happy", ""]]
	fx("laugh")
	bump(0.0, 6.0, -0.2)

func think_about() -> void:
	perform("idle", "thinking", "hmm...", 3.5)
	cues = [[2.2, "star", "aha!"], [1.0, "happy", ""]]
	fx("think")

func glitch() -> void:
	perform("idle", "glitch", "b-b-bzzt!", 2.5)
	cues = [[1.6, "neutral", "...rebooting"], [0.9, "neutral", ""]]
	fx("glitch")

func bored() -> void:
	perform("idle", "bored", "...", 3.2)
	cues = [[1.8, "bored", "*sigh*"], [1.0, "neutral", ""]]
	fx("eyeroll")

func suspicious() -> void:
	perform("idle", "suspicious", "...what?", 3.0)
	cues = [[1.6, "suspicious", "...are you okay?"], [1.2, "neutral", ""]]
	fx("lean")

func dollar_eyes() -> void:
	perform("idle", "dollar", "$$$", 2.5)
	fx("wink")

func faint(reason: String, tired := false) -> void:
	faint_cd = 120.0
	perform("land_hard", "faint", "x_x", 3.8)
	cues = [[1.0, "faint", reason], [1.8, "sleepy", "...huh?"], [0.8, "neutral", ""]]
	fx("faint")
	sleep_after = tired
	tired_nap = tired

func hungry() -> void:
	perform("idle", "plead", "i'm hungry...", 4.5)
	cues = [[2.2, "sad", "can i have a snack?"]]
	fx("rumble")

func lonely() -> void:
	perform("idle", "sad", "i'm lonely...", 4.5)
	cues = [[2.2, "plead", "play with me?"]]
	fx("slump")

# show how he feels. He only complains about what is really low, so it always matches his stats.
func status() -> void:
	var low_h := hunger < LOW_STAT
	var low_e := energy < SLEEPY_SAY
	var low_j := happy < LOW_STAT
	var count := int(low_h) + int(low_e) + int(low_j)
	var mood := "happy"
	var lines: Array = []
	if count == 0:
		if minf(hunger, minf(happy, energy)) > 60.0:
			lines = ["i feel great!"]
		else:
			lines = ["i'm okay"]
			mood = "neutral"
	elif count == 3:
		lines = ["i feel terrible...", "i need food, rest and a friend."]
		mood = "sad"
	else:
		var names := PackedStringArray()
		if low_h:
			names.append("so hungry" if hunger < BAD_STAT else "hungry")
		if low_e:
			names.append("so sleepy" if energy < SLEEP_AT else "sleepy")
		if low_j:
			names.append("so lonely" if happy < BAD_STAT else "lonely")
		lines = ["i'm " + " and ".join(names) + "..."]
		if count == 1:
			if low_h:
				lines.append("but i'm not tired or sad.")
			elif low_e:
				lines.append("but my tummy's full.")
			else:
				lines.append("but i'm fed and rested.")
		mood = "sad"
	if low_e:   # low energy shows in his eyes
		mood = "exhausted" if energy < SLEEP_AT else "tired"
	lines.append("JOY : %d%% | Energy : %d%% | Food : %d%%" % [int(happy), int(energy), int(hunger)])
	if pomo_phase != "off":
		lines.append("%s: %d min left" % ["focus" if pomo_phase == "work" else "break", int(ceil(pomo_left / 60.0))])
	if state == "asleep":   # woken up: gets up sleepy from bed, stretches, then slowly answers
		var gap := 2.4
		perform("wake_up", "sleepy", "", 5.6 + lines.size() * gap)
		wake_lock = busy_time
		fx("stretch", 2.4)
		cue_force = true
		cues = [[2.2, "sleepy", "mmm...?"], [1.6, "sleepy", "*yawn*"], [1.8, mood, lines[0]]]
		for i in range(1, lines.size()):
			cues.append([gap, mood, lines[i]])
		return
	perform("wave", mood, "", lines.size() * 2.0 + 0.5)
	cue_force = true
	say(lines[0], true)
	cues = []
	for i in range(1, lines.size()):
		cues.append([2.0, mood, lines[i]])

func start_hop() -> void:
	hops = randi_range(2, 5)
	hop_time = 0.0
	hop_dir = 1 if randf() < 0.5 else -1
	set_state("hop")

func start_chase() -> void:
	set_state("chase")
	play("idle")
	face.set_mood("neutral")
	say("ooh, a butterfly!")
	chase_side = 1 if randf() < 0.5 else -1
	chase_step = 0
	caught = randf() < 0.35
	bpos = Vector2(200 + 230 * chase_side, 120)
	butterfly.position = bpos * pet_size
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
		pos.y = floor_y - sin((t - 5.6) / 0.7 * PI) * 90.0 * pet_size
		get_window().position = Vector2i(pos)
		target = Vector2(212, 104) if caught else Vector2(200 - 70 * chase_side, 50)
	else:
		if chase_step < 3:
			chase_step = 3
			pos.y = floor_y
			get_window().position = Vector2i(pos)
			play("land_soft")
			anim.queue(clip("idle"))
			face.set_mood("star" if caught else "sad")
			say("you're my friend!" if caught else "aw, missed!")
			fx("dance" if caught else "slump")
			bump(0.0, 5.0 if caught else 1.0, -0.2)
		if caught and t < 8.6:
			target = Vector2(212, 104)  # sits on the sprout
		else:
			target = Vector2(200 - 300 * chase_side, -40)  # flies away
		if t > 10.0:
			go_free()
			return
	bpos = bpos.lerp(target, 1.0 - exp(-7.0 * delta))
	butterfly.position = (bpos + Vector2(0, sin(t * 11.0) * 3.0)) * pet_size
	# fade in/out near the window edge so it never looks cut off
	var edge := minf(minf(bpos.x, 400.0 - bpos.x), bpos.y) - 14.0
	butterfly.modulate.a = clampf(edge / 45.0, 0.0, 1.0)

func fall_asleep() -> void:
	asked_away = false
	set_state("asleep")
	forced_sleep = false
	play("sleep")
	face.set_mood("sleepy")
	say("z z z")

func hang(side: String) -> void:
	var area := screen_area()
	var low := Vector2(area.position)
	var high := Vector2(area.end - get_window().size)
	if side == "left":
		pos = Vector2(area.position.x - 150 * pet_size, clampf(pos.y, low.y, high.y))
	elif side == "right":
		pos = Vector2(area.end.x - 250 * pet_size, clampf(pos.y, low.y, high.y))
	else:
		pos = Vector2(clampf(pos.x, low.x, high.x), area.position.y - 112 * pet_size)
	get_window().position = Vector2i(pos)
	hang_side = side
	set_state("hang")
	play("hang_" + side)
	face.set_mood("happy")
	cues = [[1.5, "neutral", ""]]

# hanging from any screen edge (top, left or right): if he is too hungry or tired he lets go and falls
func hang_tick() -> void:
	if state_time < 3.0:
		return
	var starving := hunger < FALL_BELOW
	var tired := energy < SLEEPY_SAY
	if not starving and not tired:
		return
	fall_reason = "hungry" if (starving and (not tired or hunger <= energy)) else "tired"
	var peel := 120.0 * pet_size if hang_side == "left" else (-120.0 * pet_size if hang_side == "right" else 0.0)
	vel = Vector2(peel, 0.0)
	set_state("fall")

# ------------------------------------------------------------ anger (ignored for 15 minutes)
func start_mad(mode := "") -> void:
	if mode == "":
		mode = "stand" if randf() < 0.5 else "corner"
	var area := screen_area()
	var low_x := float(area.position.x)
	var high_x := float(area.end.x - get_window().size.x)
	set_state("mad")
	mad_mode = mode
	mad_time = randf_range(15.0, 20.0)   # how long the tantrum lasts
	mad_pets = 0
	mad_softened = false
	mad_reacting = false
	mad_react = 0.0
	mad_cd = 0.0
	mad_side = 1 if randf() < 0.5 else -1
	face.set_mood("angry")
	if mode == "corner":
		mad_phase = "go"
		mad_left = pos.x < (low_x + high_x) / 2.0
		walk_dir = -1 if mad_left else 1
		walk_speed = 170.0
		say("hmph! i'm going away.")
		cues = [[2.2, "angry", ""]]
		play("idle")
		fx("walk")
	else:
		mad_phase = "sit"
		say("hmph!")
		cues = [[2.0, "angry", ""]]
		play("idle")
		mad_pose()

func mad_pose() -> void:
	face.set_mood("sad" if mad_softened else "angry")
	if mad_mode == "corner":
		fx("madback")
		if anim.current_animation != "mad_sit":
			anim.clear_queue()
			anim.play("mad_sit", 0.25)
	else:
		fx("madside")

func mad_tick(delta: float, low: Vector2, high: Vector2) -> void:
	mad_cd -= delta
	if mad_phase == "go":   # walking to the corner
		var target := low.x if mad_left else high.x
		pos.x = move_toward(pos.x, target, 170.0 * pet_size * delta)
		pos.y = high.y
		get_window().position = Vector2i(pos)
		if absf(pos.x - target) < 1.0:
			mad_phase = "sit"
			mad_pose()
		return
	mad_time = maxf(mad_time - delta, 0.0)
	if mad_reacting:
		mad_react -= delta
		if mad_react <= 0.0:
			mad_reacting = false
			mad_cd = 2.0
			say("")
			mad_pose()
		return
	if mad_time <= 0.0 and not mad_softened:   # tantrum over: he is ready to be convinced
		mad_softened = true
		say("...hmph.")
		cues = [[2.2, "sad", ""]]
		face.set_mood("sad")
	# walking up to him while he is still angry
	if mad_time > 0.0 and mad_cd <= 0.0 and quiet == 0.0:
		var centre := Vector2(get_window().position) + Vector2(200, 240) * pet_size
		if Vector2(DisplayServer.mouse_get_position()).distance_to(centre) < 120.0 * pet_size:
			mad_refuse()

# "no no no" (standing) or "go away" (corner)
func mad_refuse(kind := "pet") -> void:
	if mad_reacting:
		return
	mad_reacting = true
	mad_react = 2.0
	face.set_mood("angry")
	if mad_mode == "corner":
		say(pick_line(CORNER_PET if kind == "pet" else (CORNER_FOOD if kind == "food" else CORNER_COOKIE)))
	else:
		say(pick_line(STAND_PET if kind == "pet" else (STAND_FOOD if kind == "food" else STAND_COOKIE)))
		fx("shakeno")   # shakes his head left and right

# a random line from the list, never the same one twice in a row
func pick_line(lines: Array) -> String:
	var choices := lines.duplicate()
	choices.erase(last_mad_line)
	last_mad_line = choices[randi() % choices.size()]
	return last_mad_line

# you tried to pet or feed him while he is angry. Returns true if he handled it.
func try_appease(kind: String) -> bool:
	if mad_mode == "":
		return false
	if mad_phase == "go" or mad_time > 0.0:
		mad_refuse(kind)
	elif kind == "cookie" or kind == "food":
		forgive("cookie")
	else:
		mad_pets += 1
		if mad_pets >= 2:
			forgive("pet")
		else:
			say("...hmph. again?")
			cues = [[1.8, "sad", ""]]
			face.set_mood("sad")
	return true

func forgive(kind: String) -> void:
	mad_mode = ""
	mad_pets = 0
	neglect = 0.0
	if kind == "cookie":
		perform("eat", "neutral", "food?! for me?!")
		cues = [[1.0, "happy", "nom nom... ok, i forgive you!"]]
		bump(30.0, 15.0, 0.0)
		follow = "bow"
	elif kind == "pet":
		perform("petted", "love", "ok... i forgive you!")
		cues = [[1.6, "happy", "don't ignore me again!"]]
		fx("love")
		bump(0.0, 15.0, 0.0)
	else:
		perform("wave", "happy", "i calmed down!", 2.5)

# which screen edge was the pet pushed into?
func edge_at(area: Rect2i) -> String:
	var middle := pos + Vector2(200, 250) * pet_size  # centre of the robot in the window
	if middle.y < area.position.y + 120 * pet_size:
		return "top"
	if middle.x < area.position.x + 110 * pet_size:
		return "left"
	if middle.x > area.end.x - 110 * pet_size:
		return "right"
	return ""

# ------------------------------------------------------------ walking, running away, pouncing, peeking
func start_walk(run := false, dir := 0) -> void:
	set_state("walk")
	play("idle")
	walk_run = run
	walk_dir = dir if dir != 0 else (1 if randf() < 0.5 else -1)
	walk_speed = 330.0 if run else 110.0
	walk_time = randf_range(1.0, 1.5) if run else randf_range(3.0, 6.0)
	face.set_mood("scared" if run else "happy")
	fx("walk")
	bump(0.0, 1.0, -0.3 if run else -0.1)

func start_flee(from_mouse: Vector2i) -> void:
	var centre_x := float(get_window().position.x) + 200.0 * pet_size
	start_walk(true, -1 if float(from_mouse.x) > centre_x else 1)
	say("eek!")

func walk_step(delta: float, low: Vector2, high: Vector2) -> void:
	pos.x += walk_dir * walk_speed * pet_size * delta
	if pos.x <= low.x:
		pos.x = low.x
		walk_dir = 1
	elif pos.x >= high.x:
		pos.x = high.x
		walk_dir = -1
	pos.y = high.y
	get_window().position = Vector2i(pos)
	if state_time >= walk_time:
		if walk_run:  # stops far away and peeks back
			perform("idle", "suspicious", "...", 3.4)
			cues = [[1.4, "suspicious", "is it gone?"], [1.4, "happy", "hehe!"]]
			fx("lean")
		else:
			go_free()

func start_pounce() -> void:
	var centre_x := float(get_window().position.x) + 200.0 * pet_size
	if absf(float(DisplayServer.mouse_get_position().x) - centre_x) < 180.0 * pet_size:
		curious()  # the cursor is too close to sneak up on
		return
	set_state("pounce")
	play("idle")
	face.set_mood("happy")
	say("is that a cursor?")
	pounce_step = 0
	pounce_t = 0.0

# sneak up on the cursor, crouch, jump, and catch it
func pounce(delta: float, low: Vector2, high: Vector2) -> void:
	var t := state_time
	var centre_x := pos.x + 200.0 * pet_size
	var dx := float(DisplayServer.mouse_get_position().x) - centre_x
	match pounce_step:
		0:
			if absf(dx) > 70.0 * pet_size and t < 7.0:
				pos.x = clampf(pos.x + signf(dx) * 230.0 * pet_size * delta, low.x, high.x)
				pos.y = high.y - absf(sin(t * 9.0)) * 4.0
				if t > 1.5:
					say("")
			else:
				pos.y = high.y
				pounce_t = t
				if t < 7.0:
					pounce_step = 1
					play("land_soft")  # crouch
					face.set_mood("neutral")
				else:
					pounce_step = 4
					say("aw, it got away")
					face.set_mood("sad")
					fx("slump")
		1:
			if t - pounce_t > 0.5:
				pounce_step = 2
				pounce_t = t
				play("hang_top")
		2:
			var k := (t - pounce_t) / 0.6
			pos.y = high.y - sin(minf(k, 1.0) * PI) * 100.0 * pet_size
			pos.x = clampf(pos.x + signf(dx) * 120.0 * pet_size * delta, low.x, high.x)
			if k >= 1.0:
				pounce_step = 3
				pounce_t = t
				pos.y = high.y
				play("land_soft")
				anim.queue(clip("idle"))
				face.set_mood("star")
				say("got your cursor!")
				fx("dance")
				bump(0.0, 6.0, -0.2)
		_:
			if t - pounce_t > 2.2:
				go_free()
				return
	get_window().position = Vector2i(pos)

# where the window sits while hiding (amount 0) or peeking in (amount 1) from a screen edge
func peek_pos(amount: float) -> Vector2:
	var area := screen_area()
	var s := pet_size
	var hidden: Vector2
	var shown: Vector2
	match peek_edge:
		"left":
			hidden = Vector2(area.position.x - 400.0 * s, peek_along)
			shown = Vector2(area.position.x - 150.0 * s, peek_along)
		"right":
			hidden = Vector2(area.end.x, peek_along)
			shown = Vector2(area.end.x - 250.0 * s, peek_along)
		"top":
			hidden = Vector2(peek_along, area.position.y - 400.0 * s)
			shown = Vector2(peek_along, area.position.y - 112.0 * s)
		_:
			hidden = Vector2(peek_along, area.end.y)
			shown = Vector2(peek_along, area.end.y - 270.0 * s)
	return hidden.lerp(shown, amount)

func start_peek() -> void:
	set_state("peek")
	face.set_mood("neutral")
	# a random edge (never the same one twice in a row) and a random spot along it
	var edges := ["left", "right", "top", "bottom"]
	edges.erase(last_peek_edge)
	peek_edge = edges[randi() % edges.size()]
	last_peek_edge = peek_edge
	peek_step = 0
	var area := screen_area()
	var lo := Vector2(area.position)
	var hi := Vector2(area.end - get_window().size)
	if peek_edge == "left" or peek_edge == "right":
		peek_along = randf_range(lerpf(lo.y, hi.y, 0.12), lerpf(lo.y, hi.y, 0.88))
	else:
		peek_along = randf_range(lerpf(lo.x, hi.x, 0.12), lerpf(lo.x, hi.x, 0.88))
	play("idle" if peek_edge == "bottom" else "hang_" + peek_edge)
	pos = peek_pos(0.0)
	get_window().position = Vector2i(pos)
	place_bubble()

# keep the speech bubble inside the part of the window that is actually on screen
func place_bubble() -> void:
	var s := pet_size
	var x0 := 0.0
	var x1 := 400.0
	var y := 14.0
	if state == "peek":
		var area := screen_area()
		var wp := Vector2(get_window().position)
		x0 = clampf((float(area.position.x) - wp.x) / s, 0.0, 400.0)
		x1 = clampf((float(area.end.x) - wp.x) / s, 0.0, 400.0)
		if x1 - x0 < 120.0:   # nearly hidden: no point in a bubble yet
			x0 = 0.0
			x1 = 400.0
		if peek_edge == "top" and peek_step < 3:
			y = 340.0   # hanging from the top: the bubble goes below him, where it is on screen
	bubble_holder.size = Vector2(x1 - x0, 44.0)
	bubble_holder.position = Vector2(x0, y) * s
	if state == "asleep" and bubble.visible:
		bubble.queue_redraw()

# hide, slide in from a screen edge, look around, then jump out: BOO!
func peek(low: Vector2, high: Vector2) -> void:
	var t := state_time
	if t < 0.7:
		pos = peek_pos(0.0)
	elif t < 1.5:
		pos = peek_pos(smoothstep(0.0, 1.0, (t - 0.7) / 0.8))
	elif t < 3.2:
		pos = peek_pos(1.0)
		if peek_step == 0:
			peek_step = 1
			face.set_mood("suspicious")
			say("...")
		if t > 2.3 and peek_step == 1:
			peek_step = 2
			face.set_mood("happy")
			say("peek-a-boo?")
	elif t < 3.8:
		if peek_step < 3:
			peek_step = 3
			peek_from = pos
			var span := high.x - low.x
			peek_target = Vector2(randf_range(low.x + span * 0.2, high.x - span * 0.2), high.y)
			face.set_mood("star")
			say("BOO!")
			play("hang_top")
		var k := (t - 3.2) / 0.6
		pos = peek_from.lerp(peek_target, smoothstep(0.0, 1.0, k))
		pos.y -= sin(k * PI) * 80.0 * pet_size
	else:
		if peek_step < 4:
			peek_step = 4
			pos = peek_target
			play("land_soft")
			anim.queue(clip("idle"))
			face.set_mood("happy")
			say("hehe, got you!")
			fx("dance")
			bump(0.0, 5.0, -0.1)
		if t > 5.5:
			go_free()
			return
	get_window().position = Vector2i(pos)
	place_bubble()

# ------------------------------------------------------------ ball, bubbles, weather
func start_ball() -> void:
	set_state("ball")
	play("idle")
	face.set_mood("surprised")
	say("ooh, a ball!")
	ball_side = 1 if randf() < 0.5 else -1
	ball_step = 0
	props.start("ball")
	props.ball_pos = Vector2(200 + 230 * ball_side, 220)
	props.ball_vel = Vector2(-ball_side * randf_range(220.0, 300.0), -250.0)

# watch the ball bounce, crouch, jump and kick it away
func ball(floor_y: float) -> void:
	var t := state_time
	if t > 1.0 and ball_step == 0:
		ball_step = 1
		face.set_mood("happy")
		say("")
	if t >= 3.5 and ball_step < 2:
		ball_step = 2
		props.steering = true
		props.steer_to = Vector2(200 + 75 * ball_side, 363)
	if t >= 4.6 and ball_step < 3:
		ball_step = 3
		play("land_soft")  # crouch
	if t >= 5.1 and t < 5.8:
		if ball_step < 4:
			ball_step = 4
			play("hang_top")
		var k := (t - 5.1) / 0.7
		pos.y = floor_y - sin(k * PI) * 80.0 * pet_size
		get_window().position = Vector2i(pos)
		if k >= 0.45 and ball_step < 5:
			ball_step = 5
			props.steering = false
			props.ball_vel = Vector2(-ball_side * randf_range(250.0, 380.0), -560.0)
			face.set_mood("star")
			say("goal!")
			fx("dance")
			bump(0.0, 5.0, -0.2)
	if t >= 5.8 and ball_step < 6:
		ball_step = 6
		pos.y = floor_y
		get_window().position = Vector2i(pos)
		play("land_soft")
		anim.queue(clip("idle"))
	if t >= 9.5:
		perform("idle", "happy", "that was fun!", 1.8)

func start_bubbles() -> void:
	set_state("bubbles")
	play("idle")
	face.set_mood("happy")
	say("ooh, bubbles!")
	cues = [[1.5, "happy", "pop them!"], [3.0, "happy", ""]]
	props.start("bubbles")
	bubble_next = 0.0
	bubble_popped = 0

# bubbles float up from below, click them to pop them
func bubbles(delta: float) -> void:
	var t := state_time
	if t < 6.0:
		bubble_next -= delta
		if bubble_next <= 0.0:
			bubble_next = 0.55
			props.add_bubble()
	if fx_mode != "" and fx_time > 2.6:   # a pop reaction is over
		fx_mode = ""
	if (t > 6.5 and props.alive_count() == 0) or t > 14.0:
		var popped := bubble_popped
		perform("idle", "happy" if popped >= 5 else "neutral", "got them all!" if popped >= 8 else ("that was fun!" if popped > 0 else "they floated away..."), 2.5)

# popping a bubble: dance, laugh, jump (wheee!) or clap (sometimes with a thank you). Never a shocked face.
func on_bubble_popped() -> void:
	bubble_popped += 1
	neglect = 0.0
	bump(0.0, 1.0, 0.0)
	var options := ["dance", "laugh", "jump", "clap"]
	options.erase(last_bubble_react)   # never the same reaction twice in a row
	var pick: String = options[randi() % options.size()]
	last_bubble_react = pick
	cue_time = 0.0
	match pick:
		"dance":
			face.set_mood("happy")
			say("la la la~")
			cues = [[1.3, "star", "yay!"], [1.3, "happy", ""]]
			fx("dance")
		"laugh":
			face.set_mood("laugh")
			say("hehe!")
			cues = [[1.2, "laugh", "haha!"], [1.2, "happy", ""]]
			fx("laugh")
		"jump":
			face.set_mood("star")
			say("wheee!")
			cues = [[1.0, "happy", ""]]
			fx("jump")
		"clap":
			face.set_mood("happy")
			say("*clap clap*")
			if randf() < 0.2:   # "thank you" only about once in 5 claps
				cues = [[1.1, "happy", "thank you!", "bow"], [1.8, "happy", ""]]
			else:
				cues = [[1.4, "happy", ""]]
			fx("clap")

func start_weather(kind: String) -> void:
	set_state("weather")
	play("idle")
	weather_kind = kind
	weather_time = randf_range(8.0, 11.0)
	props.start(kind)
	if kind == "rain":
		face.set_mood("sad")
		say("oh no, rain!")
		cues = [[1.8, "happy", "umbrella time!"], [3.0, "happy", "splish splash"]]
	else:
		face.set_mood("happy")
		say("ooh, snow!")
		cues = [[2.0, "cold", "brrr..."], [3.0, "happy", "...so pretty"]]
		fx("shiver")

func weather() -> void:
	props.umbrella_target = 1.0 if (weather_kind == "rain" and state_time > 2.0) else 0.0
	if state_time > weather_time:
		perform("wave", "happy", "it stopped!" if weather_kind == "rain" else "bye bye, snow!", 2.5)

# ------------------------------------------------------------ clicks, files, right-click menu
# clicking on him: stroke... tickle... "stop it!"... and after too many he sulks
func _sulk_lock() -> bool:
	if sulk <= 0.0:
		return false
	pokes = 0   # clicks while he sulks must not stack up into a second sulk
	sentence_lock = 1.0
	perform("idle", "angry", "hmph.", maxf(sulk, 1.5))
	fx("slump")
	return true

func poke() -> void:
	if wake_lock > 0.0 or state in ["volleyball", "basketball"]:   # still waking up or in a minigame: clicks do nothing
		return
	pokes += 1
	poke_decay = 5.0
	if _sulk_lock():
		return
	elif sulk_forgive:
		sulk_forgive = false
		pokes = 0
		perform("petted", "love", "ok... i forgive you!")
		cues = [[1.6, "happy", ""]]
		fx("love")
		bump(0.0, 15.0, 0.0)
	elif pokes >= 10:
		pokes = 0
		sulk = 7.0   # how many seconds he sulks
		sulk_forgive = true
		sentence_lock = 3.4   # he gets to finish his sentence, nobody can interrupt it
		perform("idle", "angry", "hmph!", 7.5)
		cues = [[1.2, "angry", "I won't talk to you now."], [2.2, "sad", "..."]]
		fx("slump")
		bump(0.0, -8.0, 0.0)
	elif pokes == 6:
		tickle("Stop it, it tickles!", "")
	elif pokes == 7:
		shake_no("angry", "Hey! enough!")
	elif pokes == 8:
		tickle("NOOO! Not anymore", "")
	elif pokes == 9:
		shake_no("angry", "AAAA!")
	elif pokes >= 5:
		shake_no("angry", "stop it!")
	elif pokes >= 3:
		tickle()
	else:
		pet_rest = 0.0
		pet(true)

# every click goes through the click pipeline above (no separate double-click reaction any more)
func on_click() -> void:
	poke()

# drop file(s) on him: he eats them, offers zip/rar/tar, pulls out his laptop, sits & types, and exports!
func on_files_dropped(files: PackedStringArray) -> void:
	if files.is_empty() or wake_lock > 0.0 or state in ["drag", "fall", "dizzy", "mad", "asleep"]:
		return
	if _sulk_lock():
		return
	if try_appease("cookie"):   # angry: a "snack" can win him over
		return
	pack_files = files.duplicate()
	set_state("pack")
	pack_phase = "eat"
	pack_t = 0.0
	neglect = 0.0
	play("eat", 2.8)
	anim.queue(clip("idle"))
	face.set_mood("dollar")
	var label := files[0].get_file() if files.size() == 1 else ("%d files" % files.size())
	if label.length() > 16:
		label = label.substr(0, 14) + ".."
	say("ooh, " + label + "!")
	cues = [[0.45, "happy", "nom nom!"], [0.85, "star", "pick a format!"]]
	props.start_file_snack()
	bump(15.0, 6.0, 0.0)

func make_menu() -> void:
	holo_menu = HoloMenuScript.new()
	add_child(holo_menu)
	holo_menu.setup(pet_size)
	holo_menu.item_selected.connect(on_menu)

func open_menu() -> void:
	if _sulk_lock():
		return
	if bag_throw_t >= 0.0 or not (holo_menu.phase in ["", "idle"]):
		return
	if holo_menu.is_open():
		holo_menu.close_menu()
		return

	var play_items: Array = []
	for i in PLAY_ITEMS.size():
		var item_label: String = PLAY_ITEMS[i][0]
		if PLAY_ITEMS[i][1] == "volleyball" and state == "volleyball":
			item_label = "Stop volleyball"
		elif PLAY_ITEMS[i][1] == "basketball" and state == "basketball":
			item_label = "Stop basketball"
		play_items.append({"label": item_label, "id": M_PLAY + i})
	var suit_items: Array = []
	for i in IronSuitScript.SUIT_MODELS.size():
		suit_items.append({
			"label": IronSuitScript.SUIT_MODELS[i]["name"],
			"id": M_SUIT + i,
			"checked": suit != null and suit.suit_idx == i,
		})
	if suit != null and suit.phase != "":
		suit_items.append({"sep": true})
		suit_items.append({"label": "Unsuit", "id": M_UNSUIT})
	play_items.append({"label": "Iron suit up", "sub": {"title": "IRON SUIT", "items": suit_items}})

	var size_items: Array = []
	for i in SIZES.size():
		size_items.append({"label": SIZE_NAMES[i], "id": M_SIZE + i, "checked": i == size_idx})

	var eye_items: Array = []
	for i in EYE_PRESETS.size():
		eye_items.append({"label": EYE_PRESETS[i], "id": M_EYES + i, "checked": i == eye_preset})

	var remind_items: Array = []
	for i in REMIND_CHOICES.size():
		var label := "Off" if REMIND_CHOICES[i] == 0 else "Every %d min" % REMIND_CHOICES[i]
		remind_items.append({"label": label, "id": M_REMIND + i, "checked": REMIND_CHOICES[i] == remind_min})

	var test_subs: Array = []
	if SHOW_TEST_MENU:
		var t_act: Array = []
		for i in TEST_ACTIONS.size():
			t_act.append({"label": TEST_ACTIONS[i][0], "id": M_TEST_ACT + i})
		var t_stat: Array = []
		for i in TEST_STATS.size():
			t_stat.append({"label": "Stats: " + TEST_STATS[i][0], "id": M_TEST_STAT + i})
		t_stat.append({"sep": true})
		t_stat.append({"label": "Show stats now (How are you?)", "id": M_STATUS})
		var t_anger: Array = []
		for i in TEST_ANGER.size():
			t_anger.append({"label": TEST_ANGER[i], "id": M_TEST_ANGER + i})
		test_subs = [
			{"sep": true},
			{"label": "Test: anger / hang / clicks", "sub": {"title": "TEST: ANGER / HANG", "items": t_anger}},
			{"label": "Test: stats", "sub": {"title": "TEST: STATS", "items": t_stat}},
			{"label": "Test: other actions", "sub": {"title": "TEST: ACTIONS", "items": t_act}},
		]

	var main_items: Array = []
	if state == "asleep":
		main_items.append({"label": "Wake up", "id": M_SLEEP})
		main_items.append({"label": "How are you?", "id": M_STATUS})
		main_items.append_array(test_subs)
	else:
		var feed_items: Array = []
		for i in FEED_ITEMS.size():
			feed_items.append({"label": FEED_ITEMS[i][0], "id": M_FEEDS + i})
		main_items.append({"label": "Feed him", "sub": {"title": "FEED HIM", "items": feed_items}})
		main_items.append({"label": "Pet me", "id": M_PET})
		main_items.append({"label": "Play", "sub": {"title": "PLAY", "items": play_items}})
		main_items.append({"label": "How are you?", "id": M_STATUS})
		main_items.append({"label": "Go to sleep", "id": M_SLEEP})
		main_items.append({"sep": true})
		main_items.append({"label": "Size", "sub": {"title": "SIZE", "items": size_items}})
		main_items.append({"label": "Eyes", "sub": {"title": "EYES", "items": eye_items}})
		main_items.append({"label": "Quiet mode", "id": M_QUIET, "checked": quiet_mode})
		if OS.get_name() == "Windows":
			main_items.append({"label": "Watch videos with me", "id": M_WATCH, "checked": watch_enabled})
			main_items.append({"label": "What do you see? (video check)", "id": M_VIDEO_INFO})
		main_items.append({"label": "Reminders", "sub": {"title": "REMINDERS", "items": remind_items}})
		if pomo_phase == "off":
			main_items.append({"label": "Start pomodoro (25 min)", "id": M_POMO})
		else:
			main_items.append({"label": "Stop pomodoro (%d min left)" % int(ceil(pomo_left / 60.0)), "id": M_POMO})
		main_items.append_array(test_subs)
		main_items.append({"sep": true})
		main_items.append({"label": "Quit", "id": M_QUIT})

	var area := screen_area()
	var wp := get_window().position
	var ws := get_window().size
	var left_space := wp.x - area.position.x
	var right_space := area.end.x - (wp.x + ws.x)
	var throw_side := -1 if left_space > right_space else 1
	if left_space >= 300 and right_space >= 300:
		throw_side = -1 if randf() < 0.5 else 1

	holo_menu.prepare_open(throw_side, wp, ws, area, {"title": "PET BAG", "items": main_items}, pet_size)

	# Reach behind back and toss the bag out to the chosen side; handoff happens at t=0.40s
	if state != "asleep" and anim and skeleton:
		var dir_name := "left" if throw_side < 0 else "right"
		var clip_name := ("bag_throw_hang_%s_%s" % [hang_side, dir_name]) if state == "hang" else ("bag_throw_" + dir_name)
		var return_clip := clip("hang_" + hang_side) if state == "hang" else clip("idle")
		if anim.has_animation(clip_name):
			anim.clear_queue()
			anim.play(clip_name, 0.08)
			anim.queue(return_clip)
			bag_throw_t = 0.0
			bag_throw_side = throw_side
			bag_hand_idx = skeleton.find_bone("hand_R" if throw_side < 0 else "hand_L")
			return

	holo_menu.launch_from(Vector2.ZERO)

# TESTING: trigger anger, hanging, stats and every other action by hand
func on_test_anger(i: int) -> void:
	match i:
		0: start_mad("stand")
		1: start_mad("corner")
		2: mad_time = 0.0
		3:
			if mad_mode != "":
				forgive("test")
		4: neglect = NEGLECT_ANGRY - 2.0   # he gets angry in a couple of seconds
		5:
			pokes = 9
			poke()
		6: hang("top")
		7: hang("left")
		8: hang("right")
		9:
			hunger = 15.0
			hang("top")
		10:
			energy = 15.0
			hang("top")

func on_menu(id: int) -> void:
	if state in ["drag", "fall", "dizzy"]:
		return
	if wake_lock > 0.0 and (id in [M_FEED, M_PET, M_STATUS, M_SLEEP, M_UNSUIT] or (id >= M_PLAY and id < M_PLAY + PLAY_ITEMS.size()) or (id >= M_SUIT and id < M_SUIT + IronSuitScript.SUIT_MODELS.size()) or (id >= M_FEEDS and id < M_FEEDS + FEED_ITEMS.size())):
		return
	if id >= M_TEST_ACT and id < M_TEST_ACT + TEST_ACTIONS.size():
		run_action(TEST_ACTIONS[id - M_TEST_ACT][1])
	elif id >= M_TEST_STAT and id < M_TEST_STAT + TEST_STATS.size():
		var row: Array = TEST_STATS[id - M_TEST_STAT]
		hunger = float(row[1])
		happy = float(row[2])
		energy = float(row[3])
	elif id >= M_TEST_ANGER and id < M_TEST_ANGER + TEST_ANGER.size():
		on_test_anger(id - M_TEST_ANGER)
	elif id >= M_FEEDS and id < M_FEEDS + FEED_ITEMS.size():
		feed(FEED_ITEMS[id - M_FEEDS][1])
	elif mad_mode != "" and id == M_PET:   # angry: pets only work after the tantrum
		try_appease("pet")
	elif mad_mode != "" and (id == M_STATUS or id == M_SLEEP or id == M_UNSUIT or (id >= M_PLAY and id < M_PLAY + PLAY_ITEMS.size()) or (id >= M_SUIT and id < M_SUIT + IronSuitScript.SUIT_MODELS.size())):
		mad_refuse()
	elif id >= M_PLAY and id < M_PLAY + PLAY_ITEMS.size():
		run_action(PLAY_ITEMS[id - M_PLAY][1])
	elif id >= M_SUIT and id < M_SUIT + IronSuitScript.SUIT_MODELS.size():
		if suit:
			suit.start_up(id - M_SUIT)
	elif id >= M_SIZE and id < M_SIZE + SIZES.size():
		size_idx = id - M_SIZE
		apply_size()
	elif id >= M_EYES and id < M_EYES + EYE_PRESETS.size():
		eye_preset = id - M_EYES
		face.set_preset(EYE_PRESETS[eye_preset])
		save_settings()
	elif id >= M_REMIND and id < M_REMIND + REMIND_CHOICES.size():
		remind_min = REMIND_CHOICES[id - M_REMIND]
		remind_in = remind_min * 60.0
		save_settings()
	else:
		match id:
			M_FEED: eat(true)
			M_UNSUIT:
				if suit:
					suit.unsuit()
			M_PET: run_action("pet")
			M_STATUS: status()
			M_SLEEP:
				if state == "asleep":
					wake()
				else:
					fall_asleep()
					forced_sleep = true
					auto_wake_at_90 = false
			M_VIDEO_INFO:
				perform("idle", "thinking", video_report(), 7.0)
			M_WATCH:
				watch_enabled = not watch_enabled
				save_settings()
				if not watch_enabled and state == "watch":
					go_free()
			M_QUIET:
				quiet_mode = not quiet_mode
				save_settings()
				if quiet_mode:
					say("")
				else:
					perform("wave", "happy", "i can talk again!", 2.5)
			M_POMO:
				if pomo_phase == "off":
					pomo_phase = "work"
					pomo_left = POMO_WORK
					perform("wave", "happy", "focus time! 25 min", 3.0)
				else:
					pomo_phase = "off"
					perform("wave", "neutral", "pomodoro stopped", 2.5)
			M_QUIT:
				save_settings()
				stop_video_watcher()
				get_tree().quit()

# reminders and the pomodoro timer
func remind() -> void:
	if quiet_mode:
		return
	if remind_water:
		perform("wave", "happy", "time to drink water!", 6.0)
		cues = [[3.0, "star", "stay hydrated!"]]
		fx("wink")
	else:
		perform("idle", "happy", "stretch break!", 6.0)
		cues = [[2.0, "happy", "stand up and stretch!"]]
		fx("stretch", 0.6)
	remind_water = not remind_water

func pomo_next() -> void:
	if pomo_phase == "work":
		pomo_phase = "break"
		pomo_left = POMO_BREAK
		perform("idle", "star", "break time! great job!", 5.0)
		cues = [[2.5, "happy", "5 min break~"]]
		fx("dance")
	else:
		pomo_phase = "work"
		pomo_left = POMO_WORK
		perform("wave", "happy", "back to work! you got this", 3.5)

# something special for the time of day
func hour_event(h: int) -> void:
	match h:
		8:
			perform("wave", "happy", "good morning!", 3.0)
		13:
			perform("eat", "happy", "lunch time!")
			cues = [[1.0, "happy", "nom nom"]]
			bump(25.0, 3.0, 0.0)
		20:
			perform("eat", "happy", "dinner time!")
			cues = [[1.0, "happy", "nom nom"]]
			bump(25.0, 3.0, 0.0)
		_:
			perform("idle", "yawn", "it's so late... sleep soon?", 4.0)
			cues = [[2.2, "sleepy", ""]]
			fx("yawn")

# ------------------------------------------------------------ mouse and keys
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):  # Esc exits minigame first, otherwise closes the pet
		if state in ["volleyball", "basketball"]:
			get_viewport().set_input_as_handled()
			sleep_after = false
			tired_nap = false
			follow = ""
			go_free()
			return
		save_settings()
		get_tree().quit()

	# test keys: click the pet once, then press a key
	# 1 wake  2 eat  3 ask  4 butterfly  5 dizzy  6 dance  7 wink  8 sneeze  9 curious  0 love
	# Q yawn  W hiccup  E shiver  R nod  T shake no  Y bow  U stretch  I shy  O tickle  P think
	# A glitch  S faint  D bored  F dollar eyes  G suspicious  H walk  J run away  K pounce
	# L peek-a-boo  Z ball  X bubbles  C rain  V snow  B hungry  N lonely  M how are you
	if event is InputEventKey and event.pressed and not event.echo and wake_lock <= 0.0 and sulk <= 0.0 and state in ["free", "busy", "asleep"]:
		test_key(event.keycode)

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if state == "volleyball" and volleyball:
			volleyball._handle_right_action()
			return
		if state == "basketball" and basketball:
			basketball._handle_pet_input(event)
			return
		if wake_lock > 0.0:   # still waking up: don't interrupt bed animation
			return
		open_menu()
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if state == "basketball" and basketball:
			basketball._handle_pet_input(event)
			return
		if event.pressed:
			if state == "volleyball" and volleyball:
				volleyball._trigger_hit("hard")
				return
			if state == "pack" and packer and packer.ui_holder.visible and packer.ui_holder.get_global_rect().has_point(event.position):
				return
			# a click on a bubble pops it instead of grabbing the pet
			if state == "bubbles" and props.pop_at(event.position / pet_size):
				on_bubble_popped()
				return
			if state == "mad":   # angry: he does not want to be touched
				if mad_phase == "sit":
					if not try_appease("pet"):
						mad_refuse()
				else:
					mad_refuse()
				return
			if sentence_lock > 0.0:   # let him finish what he is saying
				return
			if sulk > 0.0:
				poke()
				return
			if wake_lock > 0.0:   # still waking up: don't interrupt bed animation
				return
			neglect = 0.0
			fall_reason = ""
			pressing = true
			press_time = 0.0
			press_mouse = DisplayServer.mouse_get_position()
			press_hang = hang_side if state == "hang" else ""
			press_state = state
		else:
			if pressing:
				pressing = false
				_finish_click()
			elif state == "drag":
				release()

	# immediate drag as soon as cursor moves >= 4px while left button is held (no 0.18s lag)
	if event is InputEventMouseMotion and pressing and press_state != "asleep" and wake_lock <= 0.0:
		var m := DisplayServer.mouse_get_position()
		if Vector2(m - press_mouse).length() >= 4.0:
			_start_drag()
			pos = Vector2(m - grab)
			get_window().position = Vector2i(pos)
			return

	# stroking: move the mouse back and forth over the robot without clicking
	if event is InputEventMouseMotion and event.button_mask == 0:
		if (state == "free" or asking) and (event.position / pet_size).distance_to(Vector2(200, 240)) < 110:
			stroke += event.relative.length()
			if stroke > 600.0:
				stroke = 0.0
				pet()

func test_key(code: int) -> void:
	match code:
		KEY_1: wake()
		KEY_2: eat()
		KEY_3: ask_for_pet()
		KEY_4: start_chase()
		KEY_5: start_dizzy()
		KEY_6: dance()
		KEY_7: wink()
		KEY_8: sneeze()
		KEY_9: curious()
		KEY_0: run_action("pet")
		KEY_Q: yawn()
		KEY_W: hiccup()
		KEY_E: shiver()
		KEY_R: nod()
		KEY_T: shake_no("neutral", "no!")
		KEY_Y: bow()
		KEY_U: stretch()
		KEY_I: shy()
		KEY_O: tickle()
		KEY_P: think_about()
		KEY_A: glitch()
		KEY_S: faint("x_x")
		KEY_D: bored()
		KEY_F: dollar_eyes()
		KEY_G: suspicious()
		KEY_H: start_walk()
		KEY_J: start_walk(true, 1 if randf() < 0.5 else -1)
		KEY_K: start_pounce()
		KEY_L: start_peek()
		KEY_Z: start_ball()
		KEY_X: start_bubbles()
		KEY_C: start_weather("rain")
		KEY_V: start_weather("snow")
		KEY_B: hungry()
		KEY_N: lonely()
		KEY_M: status()

func _start_drag() -> void:
	if state == "asleep" or wake_lock > 0.0:
		pressing = false
		return
	var was_watching := press_state == "watch"
	pressing = false
	set_state("drag")
	resume_watch = was_watching
	grab = press_mouse - get_window().position
	pos = Vector2(get_window().position)
	vel = Vector2.ZERO
	shake_energy = 0.0
	shake_last = Vector2.ZERO
	shaken = false
	face.set_mood("neutral")
	play("dangle")

func _finish_click() -> void:
	var area := screen_area()
	if press_state == "asleep":
		wake()
	elif press_state in ["pack", "spaceship"]:
		return
	elif press_hang != "":
		hang(press_hang)
	elif pos.y >= area.end.y - get_window().size.y - 2:
		on_click()
	else:
		set_state("fall")

func release() -> void:
	var area := screen_area()
	var clicked := Vector2(DisplayServer.mouse_get_position() - press_mouse).length() < 6.0
	if clicked:
		_finish_click()
		return
	angry = vel.length() > THROW_SPEED
	var side := edge_at(area)
	if not angry and not shaken and side != "":
		hang(side)
	else:
		set_state("fall")

# ------------------------------------------------------------ every frame
func _process(delta: float) -> void:
	var mouse := DisplayServer.mouse_get_position()
	var mouse_speed := Vector2(mouse - last_mouse).length() / maxf(delta, 0.001)
	quiet = 0.0 if mouse != last_mouse else quiet + delta
	last_mouse = mouse
	state_time += delta
	fx_time += delta
	pet_rest -= delta
	wake_lock = maxf(wake_lock - delta, 0.0)
	sentence_lock -= delta
	pet_streak_time -= delta
	if pet_streak_time <= 0.0:
		pet_streak = 0
	if mad_mode == "" and state != "asleep":
		neglect += delta
	flee_cd -= delta
	faint_cd -= delta
	rare_event_cd = maxf(rare_event_cd - delta, 0.0)
	sulk = maxf(sulk - delta, 0.0)
	poke_decay -= delta
	if poke_decay <= 0.0:
		pokes = 0
	if quiet == 0.0:
		bored_done = false
	stroke = maxf(stroke - 250.0 * delta, 0.0)

	tick_stats(delta)
	if bag_throw_t >= 0.0:
		bag_throw_t += delta
		if bag_throw_t >= 0.16 and bag_throw_t < 0.40 and bag_in_hand and bag_hand_idx >= 0:
			bag_in_hand.visible = true
			bag_in_hand.global_position = skeleton.to_global(skeleton.get_bone_global_pose(bag_hand_idx).origin) + Vector3(float(bag_throw_side) * 0.08, -0.04, 0.0)
			bag_in_hand.rotation = Vector3(0.25, PI + float(bag_throw_side) * 0.4, float(bag_throw_side) * -0.45)
		elif bag_throw_t >= 0.40:
			var handoff_px := Vector2.ZERO
			if bag_in_hand and cam:
				handoff_px = Vector2(get_window().position) + cam.unproject_position(bag_in_hand.global_position)
			if bag_in_hand:
				bag_in_hand.visible = false
			bag_throw_t = -1.0
			holo_menu.launch_from(handoff_px)
	tick_timers(delta)
	video_tick(delta)
	watch_mouse(mouse, mouse_speed)

	if asked_away and quiet == 0.0 and state in ["free", "busy"]:
		asked_away = false
		perform("wave", "happy", "welcome back!", 2.5)

	update_face(delta, mouse)

	if pressing:
		if DisplayServer.get_name() != "headless" and not get_window().has_focus() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			pressing = false
			_finish_click()
		else:
			press_time += delta
			if press_state != "asleep" and wake_lock <= 0.0 and (Vector2(mouse - press_mouse).length() >= 4.0 or press_time >= DRAG_HOLD_TIME):
				_start_drag()

	var area := screen_area()
	var low := Vector2(area.position)
	var high := Vector2(area.end - get_window().size)

	match state:
		"drag":
			if DisplayServer.get_name() != "headless" and not get_window().has_focus() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				release()
				return
			var target := Vector2(mouse - grab)
			var raw := (target - pos) / maxf(delta, 0.001)
			track_shake(raw, delta)
			vel = vel.lerp(raw, 0.35)
			pos = target
			get_window().position = Vector2i(pos)
		"fall":
			var suited_fall: bool = suit != null and suit.phase == "hold" and not shaken
			if suited_fall:
				if anim.current_animation != "iron_hover":
					play("iron_hover")
				var dist_left := maxf(high.y - pos.y, 0.0)
				var target_vy := clampf(210.0 + dist_left * 1.15 + sin(state_time * 7.5) * 65.0, 180.0, 620.0) * pet_size
				vel.x = lerpf(vel.x, sin(state_time * 4.2) * 35.0 * pet_size, 1.0 - exp(-4.0 * delta))
				vel.y = lerpf(vel.y, target_vy, 1.0 - exp(-7.5 * delta))
			else:
				vel.y += 2500.0 * delta
			pos += vel * delta
			if pos.x < low.x or pos.x > high.x:
				vel.x *= -0.5
			if pos.y < low.y:
				vel.y = maxf(vel.y, 0.0)
			pos = pos.clamp(low, high)
			get_window().position = Vector2i(pos)
			if pos.y >= high.y:
				if shaken:
					if resume_watch:
						watch_cd = WATCH_COOLDOWN
					start_dizzy()  # dizzy first, the angry animation comes at the end
				elif suited_fall:
					suit.trigger_landing_pose("hyaaa!")
				elif angry:
					if resume_watch:
						watch_cd = WATCH_COOLDOWN
					perform("land_hard", "angry", "hey!", 3.0)
				elif fall_reason != "":   # he was too hungry / tired to keep hanging
					var weak := fall_reason == "hungry"
					fall_reason = ""
					var weak_mood := "sad" if weak else "sleepy"
					perform("land_hard", weak_mood, "oof!", 4.2)
					cues = [[0.9, weak_mood, "i'm too hungry to hang here..." if weak else "i'm too tired to hang here..."], [2.4, weak_mood, ""]]
				elif resume_watch and (watch_manual or (watch_enabled and video_ok and (video_on or video_silent_t <= (WATCH_PAUSE_END_AFTER if video_has_win else WATCH_END_AFTER)))):
					resume_watch = false
					if video_on and not watch_manual:
						video_centre = video_rect.get_center()
					var new_side := 1 if video_centre.x >= (pos.x + get_window().size.x / 2.0) else -1
					_resume_watch(new_side)
				else:
					perform("land_soft", "happy", "", 2.0)
				angry = false
				shaken = false
		"hop":
			hop_time += delta / 0.45
			pos.x += hop_dir * 180.0 * delta
			if pos.x <= low.x or pos.x >= high.x:
				hop_dir = -hop_dir
			pos.x = clampf(pos.x, low.x, high.x)
			pos.y = high.y - sin(minf(hop_time, 1.0) * PI) * 70.0 * pet_size
			get_window().position = Vector2i(pos)
			if hop_time >= 1.0:
				hops -= 1
				hop_time = 0.0
				play("land_soft")
				if hops <= 0:
					perform("land_soft", "neutral")
		"chase":
			chase(delta, high.y)
		"hang":
			hang_tick()
		"mad":
			mad_tick(delta, low, high)
		"walk":
			walk_step(delta, low, high)
		"pounce":
			pounce(delta, low, high)
		"peek":
			peek(low, high)
		"ball":
			ball(high.y)
		"bubbles":
			bubbles(delta)
		"weather":
			weather()
		"watch":
			watch_tick(delta)
		"pack":
			pack_tick(delta)
		"suit_flight":
			if suit:
				suit.flight_tick(delta, low, high)
		"spaceship":
			if spaceship_kill:
				spaceship_kill.tick(delta, low, high)
		"volleyball":
			if volleyball:
				volleyball.tick(delta, low, high)
		"basketball":
			if basketball:
				basketball.tick(delta, low, high)
		"busy":
			if hp_dancing:
				update_headphones()
			if state_time >= busy_time:
				go_free()
		"dizzy":
			if state_time >= DIZZY_TIME:
				perform("land_hard", "angry", "hey!", 3.0)
		"asleep":
			if forced_sleep:
				if auto_wake_at_90 and energy >= 90.0:  # slept long enough
					wake()
			elif quiet == 0.0:  # you came back
				wake()
		"free":
			think_about_it(delta)

	place_bubble()
	update_food_spot()
	body_fx(delta)
	if suit:
		suit.update(delta)
	if cookie_node:
		cookie_node.visible = state != "watch" and not (props.kind in ["food", "file_snack"])

# the food rides on the same bone as the cookie, so it is held in both hands and goes up to his mouth
func update_food_spot() -> void:
	if props == null or not (props.kind in ["food", "file_snack"]) or snack_bone < 0:
		return
	var bone := skeleton.get_bone_global_pose(snack_bone)
	var world := skeleton.global_transform * bone.origin
	props.food_spot = cam.unproject_position(world) / pet_size
	var at: float = props.t
	if anim.current_animation in [clip("eat"), "drink"]:
		at = anim.current_animation_position
	props.food_time = at
	var bs := bone.basis.get_scale().x   # 0 -> 1 as it appears, smaller with every bite, 0 when finished
	if props.food_item in ["cola", "milkshake"]:
		# a cup stays whole while he drinks (the level drops instead), and goes after the last sip
		if at < 0.45:
			props.food_scale = bs
		elif at < 2.7:
			props.food_scale = 1.0
		else:
			props.food_scale = clampf(bs / 0.42, 0.0, 1.0)
	else:
		props.food_scale = bs   # fruit gets bitten smaller

# his feelings drop slowly, and sleeping gives energy back
func tick_stats(delta: float) -> void:
	hunger = maxf(hunger - delta * 100.0 / 10800.0, 0.0)   # empty after 3 hours
	happy = maxf(happy - delta * 100.0 / 7200.0, 0.0)      # after 2 hours
	# he cannot stay joyful while hungry or tired: joy slowly sinks to a ceiling set by those two
	var joy_ceiling := minf(30.0 + hunger * 0.7, 40.0 + energy * 0.6)
	if happy > joy_ceiling:
		happy = maxf(happy - delta * 1.0, joy_ceiling)
	if state == "asleep":
		energy = minf(energy + delta * 100.0 / 600.0, 100.0)  # full after 10 minutes of sleep
	else:
		energy = maxf(energy - delta * 100.0 / 14400.0, 0.0)  # after 4 hours awake
	save_timer -= delta
	if save_timer <= 0.0:
		save_timer = 60.0
		save_settings()

func tick_timers(delta: float) -> void:
	clock_check -= delta
	if clock_check <= 0.0:
		clock_check = 5.0
		var h: int = Time.get_datetime_dict_from_system()["hour"]
		if h != last_hour:
			last_hour = h
			if h in [8, 13, 20, 23, 0, 1, 2, 3]:
				pending_hour = h
	if remind_min > 0:
		remind_in -= delta
		if remind_in <= 0.0:
			if state == "free":
				remind_in = remind_min * 60.0
				remind()
			else:
				remind_in = 15.0  # busy right now, try again soon
	if pomo_phase != "off":
		pomo_left -= delta
		if pomo_left <= 0.0:
			if state in ["free", "busy"]:
				pomo_next()
			else:
				pomo_left = 5.0

# suspicious when the cursor sits on him, runs away when you rush at him
func watch_mouse(mouse: Vector2i, mouse_speed: float) -> void:
	var centre := Vector2(get_window().position) + Vector2(200, 240) * pet_size
	var dist := Vector2(mouse).distance_to(centre)
	last_dist = dist
	if dist > 130.0 * pet_size:
		hover_done = false
	elif state == "free" and energy >= DROWSY_AT and quiet > 3.0 and not hover_done and not quiet_mode:
		hover_done = true
		suspicious()
		return

# counts quick direction changes of the held pet; enough of them = shaken
func track_shake(raw: Vector2, delta: float) -> void:
	shake_energy = maxf(shake_energy - delta, 0.0)
	if raw.length() > 500.0:
		if shake_last != Vector2.ZERO and raw.dot(shake_last) < 0.0:
			shake_energy += 1.0
		shake_last = raw
	if shaken:
		return
	if shake_energy >= SHAKE_NEEDED:
		shaken = true
		face.set_mood("scared")
		say("whoa-whoa-whoa!")
	elif shake_energy > 2.0 and face.mood != "scared":
		face.set_mood("scared")
	elif shake_energy < 1.0 and face.mood == "scared":
		face.set_mood("neutral")

# tilt, sway and squash of the whole robot, smoothed so it never snaps
func body_fx(delta: float) -> void:
	var t := maxf(fx_time - fx_delay, 0.0)
	var rot := 0.0     # lean left / right
	var off := 0.0     # slide left / right
	var lift := 0.0    # hop up
	var pitch := 0.0   # lean towards you
	var yaw := 0.0     # turn left / right
	var sx := 1.0
	var sy := 1.0
	match fx_mode:
		"dizzy":
			var fade := clampf(1.0 - (t - 1.6), 0.0, 1.0)  # sways hard, then calms down
			rot = sin(t * 6.0) * 0.1 * fade
			off = sin(t * 6.0 + 1.6) * 0.06 * fade
			sy = 1.0 + sin(t * 12.0) * 0.012 * fade
			if t > 2.2 and t < 3.4:  # shakes the head to snap out of it
				rot = sin((t - 2.2) * 24.0) * 0.045 * (1.0 - (t - 2.2) / 1.2)
		"dance":
			var bounce := cos(t * 14.0)
			rot = sin(t * 7.0) * 0.14
			sy = 1.0 + bounce * 0.05
			sx = 1.0 - bounce * 0.03
		"wink":
			sy = 1.0 - sin(clampf(t / 0.6, 0.0, 1.0) * PI) * 0.06
		"love":
			rot = sin(t * 9.0) * 0.05
			sx = 1.0 + sin(t * 12.0) * 0.02
		"sneeze":
			if t < 1.9:  # rears back...
				var k := t / 1.9
				rot = -0.08 * k
				sy = 1.0 + 0.05 * k
			else:  # ...and ACHOO
				var k := clampf((t - 1.9) / 0.7, 0.0, 1.0)
				rot = lerpf(0.1, 0.0, k)
				sy = lerpf(0.86, 1.0, k)
				sx = lerpf(1.06, 1.0, k)
		"curious":
			if t > 0.4 and t < 1.7:
				rot = 0.14
			elif t >= 1.7 and t < 3.2:
				rot = -0.14
		"slump":
			sy = 0.95
		"stretch":  # reaches up tall and thin
			var up := sin(clampf(t / 1.4, 0.0, 1.0) * PI)
			sy = 1.0 + 0.09 * up
			sx = 1.0 - 0.04 * up
			rot = -0.04 * up
		"yawn":
			var up := clampf(t / 1.4, 0.0, 1.0) * (1.0 - clampf((t - 2.2) / 0.6, 0.0, 1.0))
			sy = 1.0 + 0.07 * up
			sx = 1.0 - 0.03 * up
			rot = -0.07 * up
		"hiccup":  # a little jump on every hic
			var k := fmod(t, 1.0)
			if k < 0.25:
				var j := sin(k / 0.25 * PI)
				lift = 0.12 * j
				sy = 1.0 + 0.05 * j
		"shiver":
			rot = sin(t * 55.0) * 0.05
			off = sin(t * 47.0) * 0.02
			sy = 0.97
		"nod":
			var fade := 1.0 - clampf((t - 1.2) / 0.4, 0.0, 1.0)
			pitch = sin(t * 9.0) * 0.22 * fade
			sy = 1.0 - absf(sin(t * 9.0)) * 0.03 * fade
		"watch", "watcheat":   # turns his face to the video (left / right / up / down); only looks back at you when paused
			# rear 3/4 view: his back (right or left side) is towards you and his whole head-screen faces the video
			var aim := watch_aim()
			var settle_in := 0.0 if watch_phase == "put_hp" else clampf(maxf(state_time - 1.25, 0.0) / 0.9, 0.0, 1.0)
			var paused := watch_pause_asked
			var talking := paused and bubble != null and bubble.visible
			yaw = (float(watch_side) * 0.32 if paused else aim.x) * settle_in
			pitch = (-0.05 if paused else aim.y) * settle_in
			sy = 1.0 - 0.02 * settle_in
			if fx_mode == "watcheat":
				# reaches down to the bucket (leans towards it), then chews: head bobs and body bounces
				var reach := sin(clampf(t / 0.7, 0.0, 1.0) * PI)
				var chew := clampf((t - 0.6) / 0.3, 0.0, 1.0)
				rot = (-float(watch_side) * 0.09 if talking else watch_side * 0.07 * reach) + sin(t * 9.0) * 0.02 * chew
				pitch += 0.12 * reach + sin(t * 18.0) * 0.03 * chew
				lift = absf(sin(t * 9.0)) * 0.03 * chew
				sy += sin(t * 18.0) * 0.022 * chew
			else:
				if talking:
					rot = -float(watch_side) * 0.11
				else:
					rot = -float(watch_side) * 0.06 if paused else sin(state_time * 1.4) * 0.008
		"shakeno":
			var fade := 1.0 - clampf((t - 1.3) / 0.5, 0.0, 1.0)
			yaw = sin(t * 11.0) * 0.6 * fade
		"bow":
			var down := clampf(t / 0.5, 0.0, 1.0) * (1.0 - clampf((t - 1.3) / 0.5, 0.0, 1.0))
			pitch = 0.55 * down
			sy = 1.0 - 0.06 * down
		"shy":  # turns away and curls up a little
			var k := clampf(t / 0.5, 0.0, 1.0) * (1.0 - clampf((t - 2.6) / 0.5, 0.0, 1.0))
			yaw = 0.7 * k
			rot = 0.09 * k
			sy = 1.0 - 0.04 * k
		"laugh":
			rot = sin(t * 20.0) * 0.04
			lift = absf(sin(t * 10.0)) * 0.05
			sy = 1.0 + cos(t * 20.0) * 0.02
		"faint":  # topples over, lies there, gets back up
			var down := clampf(t / 0.5, 0.0, 1.0)
			var up := clampf((t - 2.6) / 0.7, 0.0, 1.0)
			rot = -0.95 * down * down * (1.0 - up)
		"walk":
			var fast := walk_speed > 200.0
			var rate := 14.0 if fast else 9.0
			rot = sin(t * rate) * (0.07 if fast else 0.05) - walk_dir * (0.1 if fast else 0.03)
			lift = absf(sin(t * rate)) * (0.1 if fast else 0.05)
			sy = 1.0 + cos(t * rate * 2.0) * 0.015
		"lean":
			rot = -0.07 * clampf(t / 0.4, 0.0, 1.0)
		"rumble":  # tummy rumbles
			sy = 1.0 + sin(t * 28.0) * 0.012
			off = sin(t * 3.0) * 0.01
		"glitch":
			rot = sin(t * 30.0) * 0.05
			sx = 1.0 + sin(t * 41.0) * 0.03
		"think":
			rot = -0.08 * clampf(t / 0.6, 0.0, 1.0)
			pitch = sin(t * 2.0) * 0.05
		"pop":
			sy = 1.0 - sin(clampf(t / 0.3, 0.0, 1.0) * PI) * 0.08
		"munch":   # chewing
			sy = 1.0 + sin(t * 14.0) * 0.025
			rot = sin(t * 7.0) * 0.02
			lift = absf(sin(t * 7.0)) * 0.015
		"sip":   # leans in and slurps
			pitch = 0.18 * clampf(t / 0.4, 0.0, 1.0) + sin(t * 6.0) * 0.03
			sy = 1.0 - sin(t * 6.0) * 0.01
		"madside":   # arms folded, turned away to one side
			yaw = mad_side * 1.0
			rot = mad_side * 0.03
			sy = 0.97
		"madback":   # back turned to you, sulking in the corner
			yaw = PI
			sy = 0.96
		"jump":   # one happy hop on the spot
			var k := clampf(t / 0.7, 0.0, 1.0)
			lift = sin(k * PI) * 0.2
			sy = 1.0 + sin(k * PI) * 0.07
			sx = 1.0 - sin(k * PI) * 0.03
		"clap":   # quick little bounces in time with the claps
			lift = absf(sin(t * 11.0)) * 0.04
			sx = 1.0 - sin(t * 22.0) * 0.02
			sy = 1.0 + sin(t * 22.0) * 0.02
		"iron_hover", "iron_zoom":
			if suit:
				var p: Array = suit.body_fx_params(fx_mode, t)
				rot = p[0]
				pitch = p[1]
				yaw = p[2]
				lift = p[3]
		"spaceship_look", "spaceship_combat", "spaceship_hero", "spaceship_beam":
			if spaceship_kill:
				var p: Array = spaceship_kill.body_fx_params(fx_mode, t)
				rot = p[0]
				pitch = p[1]
				yaw = p[2]
				lift = p[3]
		"volleyball":
			if volleyball:
				var p: Array = volleyball.body_fx_params()
				rot = p[0]
				pitch = p[1]
				yaw = p[2]
				lift = p[3]
		"basketball":
			if basketball:
				var p: Array = basketball.body_fx_params()
				rot = p[0]
				pitch = p[1]
				yaw = p[2]
				lift = p[3]
	if fx_mode == "" and state in ["free", "busy"] and bubble != null and bubble.visible:
		pitch = -0.06
		rot = 0.07
	if state == "drag":  # trembles while you shake it
		var s := 1.0 if shaken else clampf(shake_energy / SHAKE_NEEDED, 0.0, 1.0)
		rot = sin(state_time * 48.0) * 0.05 * s
	var blend := 1.0 - exp(-16.0 * delta)
	fx_rot = lerp_angle(fx_rot, rot, blend)
	fx_x = lerpf(fx_x, off, blend)
	fx_y = lerpf(fx_y, lift, blend)
	fx_pitch = lerpf(fx_pitch, pitch, blend)
	fx_yaw = lerp_angle(fx_yaw, yaw, blend)   # takes the short way round, so a side swap goes behind him, not through his front
	fx_sx = lerpf(fx_sx, sx, blend)
	fx_sy = lerpf(fx_sy, sy, blend)
	var sub: Vector3 = suit.subpixel_offset() if (suit and state == "suit_flight") else (spaceship_kill.subpixel_offset() if (spaceship_kill and state == "spaceship") else Vector3.ZERO)
	var rot_euler := Vector3(fx_pitch, fx_yaw, fx_rot)
	var center_off := Vector3.ZERO
	if state == "suit_flight" or (state == "spaceship" and spaceship_kill and spaceship_kill.is_airborne()):
		var c := Vector3(0.0, 1.15, 0.0)
		center_off = c - Basis.from_euler(rot_euler) * c
	pivot.position = PIVOT + center_off + Vector3(fx_x, fx_y, 0.0) + sub
	pivot.rotation = rot_euler
	pivot.scale = Vector3(fx_sx, fx_sy, fx_sx)

func update_face(delta: float, mouse: Vector2i) -> void:
	var centre := get_window().position + get_window().size / 2
	if state == "asleep":
		face.look = Vector2.ZERO
	elif state == "chase":
		face.look = ((bpos - Vector2(200, 230)) / 130.0).limit_length(1.0)
	elif state == "ball":
		face.look = face.look.lerp(((props.ball_pos - Vector2(200, 230)) / 130.0).limit_length(1.0), 0.3)
	elif state == "bubbles":
		var spot: Vector2 = props.nearest_alive(Vector2(200, 230))
		face.look = face.look.lerp(((spot - Vector2(200, 230)) / 130.0).limit_length(1.0), 0.2)
	elif state == "walk":
		face.look = face.look.lerp(Vector2(walk_dir * 0.8, 0.1), 0.2)
	elif state == "peek":
		var into := Vector2.ZERO   # looks towards the middle of the screen
		if peek_step < 3:
			into = {"left": Vector2(0.9, 0.0), "right": Vector2(-0.9, 0.0), "top": Vector2(0.0, 0.9), "bottom": Vector2(0.0, -0.7)}[peek_edge]
		face.look = face.look.lerp(into, 0.2)
	elif state == "watch":   # eyes only look at you when paused, otherwise keep watching the video
		var target_look := Vector2.ZERO if watch_pause_asked else watch_look()
		face.look = face.look.lerp(target_look, 0.12)
	elif state == "pack" and pack_phase in ["pull", "type"]:
		face.look = face.look.lerp(Vector2(0.0, 0.55), 0.15)
	elif state == "spaceship" and spaceship_kill:
		face.look = face.look.lerp(spaceship_kill.face_look(), 0.2)
	elif state == "volleyball" and volleyball:
		face.look = face.look.lerp(volleyball.face_look(), 0.35)
	elif state == "basketball" and basketball:
		face.look = face.look.lerp(basketball.face_look(), 0.35)
	elif state == "dizzy":  # eyes roll around
		var ring := 0.55 if state_time < 2.4 else 0.0
		face.look = face.look.lerp(Vector2(cos(state_time * 5.0), sin(state_time * 5.0)) * ring, 0.3)
	elif fx_mode == "eyeroll":  # rolls his eyes all the way round
		var a := -PI / 2.0 + fx_time * 4.0
		var ring := 0.85 if fx_time < 2.5 else 0.0
		face.look = face.look.lerp(Vector2(cos(a), sin(a)) * ring, 0.3)
	elif fx_mode == "curious":  # looks to one side, then the other
		face.look = face.look.lerp(Vector2(0.9 if fx_time < 1.7 else -0.9, -0.35), 0.15)
	elif glance_time > 0.0:
		glance_time -= delta
		face.look = face.look.lerp(glance, 0.15)
	else:
		face.look = (Vector2(mouse - centre) / 400.0).limit_length(1.0)

	# trembling eyes while held and shaken, while dizzy, and when cold
	var tremble := 0.0
	if state == "drag":
		tremble = 1.0 if shaken else clampf(shake_energy / SHAKE_NEEDED, 0.0, 1.0)
	elif state == "dizzy":
		tremble = 0.6 * clampf(1.0 - state_time / 3.0, 0.0, 1.0)
	elif fx_mode == "shiver":
		tremble = 0.45
	face.shake = lerpf(face.shake, tremble, 0.25)

	if not cues.is_empty():
		cue_time += delta
		if cue_time >= cues[0][0]:
			face.set_mood(cues[0][1])
			say(cues[0][2], cue_force)
			if cues[0].size() > 3:
				fx(cues[0][3])
			cues.pop_front()
			cue_time = 0.0

	if state == "free" and face.mood in ["neutral", "tired", "exhausted", "sad"]:
		var want := idle_mood()   # his eyes follow his energy and mood
		if want != face.mood:
			face.set_mood(want)

	blink -= delta
	if blink <= 0.0:
		blink = randf_range(2.0, 5.0)
		if face.mood in ["neutral", "tired", "exhausted"]:
			var base: float = face.mood_open(face.mood)
			var t := create_tween()
			t.tween_property(face, "open", 0.08, 0.07)
			t.tween_property(face, "open", base, 0.1)

# random things it does when left alone
func think_about_it(delta: float) -> void:
	if sulk > 0.0:
		return
	if neglect >= NEGLECT_ANGRY and mad_mode == "":
		start_mad()
		return
	if quiet > NAP_AFTER and pomo_phase != "work":
		yawn(true)  # yawns first, then goes to sleep
		return
	if not quiet_mode:
		if pending_hour >= 0:
			var h := pending_hour
			pending_hour = -1
			hour_event(h)
			return
		if quiet > BORED_AFTER and not bored_done and energy >= DROWSY_AT:
			bored_done = true
			bored()
			return
		if quiet > ASK_AWAY and not asked_away:
			asked_away = true
			if energy < DROWSY_AT:
				yawn(false)
			else:
				perform("wave", "plead", "are you there?", 4.0)
			return
	else:
		pending_hour = -1
	think -= delta
	if think > 0.0:
		return
	think = randf_range(7.0, 13.0)
	if quiet_mode or (pomo_phase == "work" and randf() < 0.8):
		if randf() < 0.4:
			run_action("glance")  # only looks around
		return
	# when he feels bad he says so
	if hunger < 5.0 and faint_cd <= 0.0:
		faint("so hungry...")
		return
	if energy < SLEEP_AT:   # too tired: goes to sleep on his own
		tired_nap = true
		yawn(true)
		return
	if energy < DROWSY_AT:  # under 10%: only yawns and sleepy resting, never dances/chases/plays
		var r := randf()
		if r < 0.45:
			yawn(false)
		elif r < 0.8:
			perform("idle", "sleepy", "i'm sleepy...", 3.5)
			cues = [[1.7, "exhausted", "i need a nap..."], [1.6, "exhausted", ""]]
			fx("slump")
		else:
			perform("idle", "sleepy", "", 2.8)
			fx("slump")
		return
	if energy < SLEEPY_SAY and randf() < 0.4:   # only says it, does not sleep yet
		perform("idle", "tired", "i'm sleepy...", 3.0)
		cues = [[1.5, "tired", "i need a nap..."], [1.5, "tired", ""]]
		return
	if hunger < 25.0 and randf() < 0.4:
		hungry()
		return
	if happy < 25.0 and randf() < 0.4:
		lonely()
		return
	run_action(pick_action())

func pick_action() -> String:
	var pool: Array = []
	var total := 0
	for a in IDLE_ACTIONS:
		if rare_event_cd > 0.0 and a[0] in RARE_EVENTS:
			continue
		pool.append(a)
		total += a[1]
	var roll := randi() % total
	for a in pool:
		roll -= a[1]
		if roll < 0:
			return a[0]
	return "glance"

# ------------------------------------------------------------ watching videos together
func start_video_watcher() -> void:
	if watcher:
		watcher.start()
		video_ok = watcher.ok

func stop_video_watcher() -> void:
	if watcher:
		watcher.stop()
	video_ok = false

func video_report() -> String:
	return watcher.report(watch_enabled, video_on, state) if watcher else ""

func video_read() -> void:
	if watcher == null:
		return
	var res: Dictionary = watcher.read_sample()
	video_ok = watcher.ok
	if not res.get("valid", false):
		return
	video_has_win = res.get("has_win", false)
	if video_has_win:
		video_rect = res["rect"]
	if not res.get("sound", false):
		video_sound_now = false
		return
	video_sound_now = true
	video_hold = VIDEO_HOLD

func on_floor() -> bool:
	return pos.y >= screen_area().end.y - get_window().size.y - 8

func video_tick(delta: float) -> void:
	watch_cd -= delta
	if watcher:
		watcher.restart_cd -= delta
	if not video_ok or not watch_enabled:
		video_on = false
		video_sound_now = false
		video_has_win = false
		video_raw_silent_t = 0.0
		return
	if state == "drag":
		return
	video_poll_t -= delta
	if video_poll_t <= 0.0:
		video_poll_t = 0.5
		video_read()
		var dbg := FileAccess.open("user://video_debug.txt", FileAccess.WRITE)
		if dbg:
			var st: String = watcher.status if watcher else ""
			dbg.store_string("watching: %s | video seen: %s | state: %s | %s\n" % [watch_enabled, video_hold > 0.0, state, st])
			dbg.close()
	video_raw_silent_t = 0.0 if video_sound_now else video_raw_silent_t + delta
	video_hold = maxf(video_hold - delta, 0.0)
	video_on = video_hold > 0.0
	if video_sound_now:
		video_playing_t += delta
	else:
		video_playing_t = 0.0
	if video_on:
		video_silent_t = 0.0
	else:
		video_silent_t += delta
	if state == "watch":
		if video_on and not watch_manual:
			watch_follow(video_rect.get_center())
		return
	if watch_cd > 0.0 or state != "free" or quiet > 4.0 or asked_away or wake_lock > 0.0 or not on_floor():
		return
	if video_on and video_playing_t >= WATCH_START_AFTER:
		var side := 1 if video_rect.get_center().x >= pos.x + get_window().size.x / 2.0 else -1
		video_centre = video_rect.get_center()
		start_watch(side, false)

func setup_headphones() -> void:
	var path := "res://assets/models/headphones.blend"
	if skeleton == null or not ResourceLoader.exists(path):
		return
	var idx := skeleton.find_bone("body")
	if idx < 0:
		return
	var scene := (load(path) as PackedScene).instantiate()
	var hp := scene.find_child("EMO_HP_Headphones", true, false) as Node3D
	if hp == null:
		scene.queue_free()
		return
	var attach := BoneAttachment3D.new()
	skeleton.add_child(attach)
	attach.bone_name = "body"
	var mount := Node3D.new()
	mount.transform = skeleton.get_bone_global_rest(idx).affine_inverse()
	attach.add_child(mount)
	hp.get_parent().remove_child(hp)
	hp.owner = null
	mount.add_child(hp)
	scene.queue_free()
	# Hide built-in sprout meshes and style headphones sleek grey
	for s_name in ["EMO_HP_SproutLeaf", "EMO_HP_SproutLeaf_001", "EMO_HP_SproutStem"]:
		var sn := hp.find_child(s_name, true, false) as Node3D
		if sn:
			sn.visible = false
	var grey_shell := StandardMaterial3D.new()
	grey_shell.albedo_color = Color(0.56, 0.58, 0.62)
	grey_shell.metallic = 0.25
	grey_shell.roughness = 0.32
	var grey_dark := StandardMaterial3D.new()
	grey_dark.albedo_color = Color(0.24, 0.25, 0.28)
	grey_dark.roughness = 0.70
	for m_name in ["EMO_HP_Cup_L", "EMO_HP_Cup_R", "EMO_HP_Headband", "EMO_HP_Stripe"]:
		var m := hp.find_child(m_name, true, false) as MeshInstance3D
		if m:
			m.material_override = grey_shell
	for m_name in ["EMO_HP_Cushion_L", "EMO_HP_Cushion_R", "EMO_HP_Pad_L", "EMO_HP_Pad_R", "EMO_HP_Joint_L", "EMO_HP_Joint_R"]:
		var m := hp.find_child(m_name, true, false) as MeshInstance3D
		if m:
			m.material_override = grey_dark
	hp_node = hp
	hp_node.visible = false

func update_headphones(keep_on := false) -> void:
	if hp_node == null:
		return
	var t := state_time
	var back_pos := Vector3(0.0, 0.55, -0.95)
	var top_pos := Vector3(0.0, 2.08, -0.25)
	var ear_pos := Vector3(0.0, 1.26, 0.02)
	var hp_scale := Vector3(0.64, 0.56, 0.56)
	if t < 0.20:
		hp_node.visible = false
	elif t < 1.25:
		hp_node.visible = true
		var u := smoothstep(0.20, 1.25, t)
		var pop := smoothstep(0.20, 0.48, t)
		if u < 0.52:
			var k := smoothstep(0.0, 0.52, u)
			hp_node.position = back_pos.lerp(top_pos, k)
			hp_node.rotation = Vector3(lerpf(-0.70, -0.18, k), 0.0, 0.0)
		else:
			var k := smoothstep(0.52, 1.0, u)
			hp_node.position = top_pos.lerp(ear_pos, k)
			hp_node.rotation = Vector3(lerpf(-0.18, 0.0, k), 0.0, 0.0)
		hp_node.scale = hp_scale * pop
	elif keep_on or t < 6.00:
		hp_node.visible = true
		hp_node.position = ear_pos
		hp_node.rotation = Vector3.ZERO
		hp_node.scale = hp_scale if keep_on else hp_scale * (1.0 + sin(t * 14.0) * 0.022)
	elif t < 7.25:
		hp_node.visible = true
		var u := smoothstep(6.00, 7.25, t)
		var shrink := 1.0 - smoothstep(6.90, 7.25, t)
		if u < 0.48:
			var k := smoothstep(0.0, 0.48, u)
			hp_node.position = ear_pos.lerp(top_pos, k)
			hp_node.rotation = Vector3(lerpf(0.0, -0.18, k), 0.0, 0.0)
		else:
			var k := smoothstep(0.48, 1.0, u)
			hp_node.position = top_pos.lerp(back_pos, k)
			hp_node.rotation = Vector3(lerpf(-0.18, -0.70, k), 0.0, 0.0)
		hp_node.scale = hp_scale * shrink
	else:
		hp_node.visible = false

func make_bag_anims() -> void:
	var lib := anim.get_animation_library("")
	var base_idle: Animation = anim.get_animation(clip("idle"))
	var rest_hl := Vector3(0.91, 0.57, 0.08)
	var rest_hr := Vector3(-0.91, 0.57, 0.08)

	# Smooth cubic reach-behind-back -> whip-forward -> follow-through -> rest
	for cfg in [[-1, "bag_throw_left", "hand_R", rest_hr], [1, "bag_throw_right", "hand_L", rest_hl]]:
		var s: float = float(cfg[0])
		var anim_name: String = cfg[1]
		var hand_bone: String = cfg[2]
		var rest_hand: Vector3 = cfg[3]

		var a: Animation = base_idle.duplicate(true)
		a.loop_mode = Animation.LOOP_NONE
		a.length = 0.86
		_set_bone_keys(a, "root", Animation.TYPE_POSITION_3D, [
			[0.0, Vector3.ZERO],
			[0.20, Vector3(0.0, -0.04, 0.0)],
			[0.40, Vector3(s * 0.04, 0.07, 0.0)],
			[0.62, Vector3(0.0, -0.02, 0.0)],
			[0.86, Vector3.ZERO],
		])
		_set_bone_keys(a, "body", Animation.TYPE_ROTATION_3D, [
			[0.0, _lean(0.0)],
			[0.14, _lean(0.04, s * 0.25)],
			[0.26, _lean(0.07, s * 0.46)],
			[0.42, _lean(-0.08, -s * 0.32)],
			[0.62, _lean(0.02, -s * 0.10)],
			[0.86, _lean(0.0)],
		])
		_set_bone_keys(a, "body", Animation.TYPE_SCALE_3D, [
			[0.0, Vector3.ONE],
			[0.24, Vector3(1.04, 0.94, 1.04)],
			[0.42, Vector3(0.96, 1.07, 0.96)],
			[0.66, Vector3.ONE],
			[0.86, Vector3.ONE],
		])
		_set_bone_keys(a, hand_bone, Animation.TYPE_POSITION_3D, [
			[0.0, rest_hand],
			[0.12, Vector3(s * 1.02, 0.56, -0.20)],
			[0.24, Vector3(s * 0.74, 0.58, -0.76)],
			[0.36, Vector3(s * 1.18, 0.88, 0.10)],
			[0.46, Vector3(s * 1.24, 1.04, 0.28)],
			[0.62, Vector3(s * 1.08, 0.76, 0.18)],
			[0.86, rest_hand],
		])
		for bone_name: String in ["root", "body", hand_bone]:
			var p: String = "PetRig/Skeleton3D:" + bone_name
			for ti in a.get_track_count():
				if str(a.track_get_path(ti)) == p:
					a.track_set_interpolation_type(ti, Animation.INTERPOLATION_CUBIC)
		lib.add_animation(anim_name, a)

		# One-handed bag throw variants while hanging (other hand keeps gripping the edge)
		for h_side: String in ["left", "right", "top"]:
			var h_clip := clip("hang_" + h_side)
			if not anim.has_animation(h_clip):
				continue
			var ha: Animation = anim.get_animation(h_clip).duplicate(true)
			ha.loop_mode = Animation.LOOP_NONE
			ha.length = 1.15
			var hp_path := "PetRig/Skeleton3D:" + hand_bone
			var hang_hand: Vector3 = rest_hand
			# Hold all non-throwing-hand tracks at their t=0 pose so looping back to hang_* at t=0 has zero snap
			for ti in ha.get_track_count():
				var tp := str(ha.track_get_path(ti))
				var tt := ha.track_get_type(ti)
				if tp == hp_path and tt == Animation.TYPE_POSITION_3D:
					hang_hand = ha.position_track_interpolate(ti, 0.0)
				elif tt in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D] and ha.track_get_key_count(ti) > 0:
					var v0 = ha.track_get_key_value(ti, 0)
					while ha.track_get_key_count(ti) > 0:
						ha.track_remove_key(ti, 0)
					ha.track_insert_key(ti, 0.0, v0)
					ha.track_insert_key(ti, 1.15, v0)
			_set_bone_keys(ha, hand_bone, Animation.TYPE_POSITION_3D, [
				[0.00, hang_hand],
				[0.14, Vector3(s * 0.98, hang_hand.y - 0.14, -0.22)],
				[0.26, Vector3(s * 0.72, hang_hand.y - 0.10, -0.74)],
				[0.38, Vector3(s * 1.15, hang_hand.y + 0.10, 0.12)],
				[0.48, Vector3(s * 1.20, hang_hand.y + 0.20, 0.26)],
				[0.70, hang_hand.lerp(Vector3(s * 1.05, hang_hand.y + 0.06, 0.14), 0.45)],
				[0.92, hang_hand.lerp(Vector3(s * 1.05, hang_hand.y + 0.06, 0.14), 0.12)],
				[1.15, hang_hand],
			])
			for ti in ha.get_track_count():
				if str(ha.track_get_path(ti)) == hp_path:
					ha.track_set_interpolation_type(ti, Animation.INTERPOLATION_CUBIC)
			lib.add_animation("bag_throw_hang_%s_%s" % [h_side, "left" if s < 0.0 else "right"], ha)


func make_dance_anims() -> void:
	var lib := anim.get_animation_library("")
	var base_idle: Animation = anim.get_animation(clip("idle"))
	var rest_hl := Vector3(0.91, 0.57, 0.08)
	var rest_hr := Vector3(-0.91, 0.57, 0.08)
	var rest_fl := Vector3(0.32, 0.14, 0.08)
	var rest_fr := Vector3(-0.32, 0.14, 0.08)

	# 3 varied dance moves sharing the smooth headphone grab (0..1.25s) and put-away (6.0..7.4s),
	# with hands kept wide/forward/low so they never overlap the earcups.
	var routines := [
		# 0: Groovy Bounce & Side-Step
		{
			"root": [
				[0.0, Vector3.ZERO], [1.25, Vector3.ZERO],
				[1.65, Vector3(0.0, 0.09, 0.0)], [2.05, Vector3.ZERO], [2.45, Vector3(0.0, 0.09, 0.0)], [2.85, Vector3.ZERO],
				[3.25, Vector3(0.0, 0.11, 0.0)], [3.65, Vector3.ZERO], [4.05, Vector3(0.0, 0.11, 0.0)], [4.45, Vector3.ZERO],
				[4.85, Vector3(0.0, 0.16, 0.0)], [5.25, Vector3.ZERO], [5.65, Vector3(0.0, 0.16, 0.0)], [6.00, Vector3.ZERO], [7.4, Vector3.ZERO],
			],
			"body": [
				[0.0, _lean(0.0)], [0.40, _lean(0.12, 0.15)], [0.80, _lean(-0.06, 0.0)], [1.25, _lean(0.0)],
				[1.70, _lean(0.06, -0.22)], [2.25, _lean(0.06, 0.22)], [2.80, _lean(0.06, -0.22)], [3.35, _lean(0.06, 0.22)],
				[3.90, _lean(-0.08, -0.18)], [4.45, _lean(-0.08, 0.18)], [5.00, _lean(0.08, -0.16)], [5.55, _lean(0.08, 0.16)],
				[6.00, _lean(0.0)], [6.55, _lean(-0.05, 0.0)], [7.05, _lean(0.12, -0.15)], [7.4, _lean(0.0)],
			],
			"hand_L": [
				[0.0, rest_hl], [0.40, Vector3(0.76, 0.55, -0.78)], [0.80, Vector3(0.86, 1.66, -0.14)], [1.25, Vector3(1.06, 0.72, 0.22)],
				[1.70, Vector3(1.12, 0.92, 0.34)], [2.25, Vector3(1.02, 0.48, 0.18)], [2.80, Vector3(1.12, 0.92, 0.34)], [3.35, Vector3(1.02, 0.48, 0.18)],
				[3.90, Vector3(1.10, 0.85, 0.42)], [4.45, Vector3(1.04, 0.55, 0.26)], [5.00, Vector3(1.12, 0.95, 0.36)], [5.55, Vector3(1.02, 0.52, 0.20)],
				[6.00, Vector3(1.06, 0.72, 0.22)], [6.55, Vector3(0.86, 1.66, -0.14)], [7.05, Vector3(0.76, 0.55, -0.78)], [7.4, rest_hl],
			],
			"hand_R": [
				[0.0, rest_hr], [0.40, Vector3(-0.76, 0.55, -0.78)], [0.80, Vector3(-0.86, 1.66, -0.14)], [1.25, Vector3(-1.06, 0.72, 0.22)],
				[1.70, Vector3(-1.02, 0.48, 0.18)], [2.25, Vector3(-1.12, 0.92, 0.34)], [2.80, Vector3(-1.02, 0.48, 0.18)], [3.35, Vector3(-1.12, 0.92, 0.34)],
				[3.90, Vector3(-1.04, 0.55, 0.26)], [4.45, Vector3(-1.10, 0.85, 0.42)], [5.00, Vector3(-1.02, 0.52, 0.20)], [5.55, Vector3(-1.12, 0.95, 0.36)],
				[6.00, Vector3(-1.06, 0.72, 0.22)], [6.55, Vector3(-0.86, 1.66, -0.14)], [7.05, Vector3(-0.76, 0.55, -0.78)], [7.4, rest_hr],
			],
			"foot_L": [[0.0, rest_fl], [1.70, Vector3(0.36, 0.26, 0.18)], [2.25, rest_fl], [3.90, Vector3(0.36, 0.26, 0.18)], [4.45, rest_fl], [7.4, rest_fl]],
			"foot_R": [[0.0, rest_fr], [2.25, Vector3(-0.36, 0.26, 0.18)], [2.80, rest_fr], [4.45, Vector3(-0.36, 0.26, 0.18)], [5.00, rest_fr], [7.4, rest_fr]],
		},
		# 1: Cute Paw Clap & Shimmy
		{
			"root": [
				[0.0, Vector3.ZERO], [1.25, Vector3.ZERO],
				[1.60, Vector3(0.0, 0.08, 0.0)], [2.00, Vector3.ZERO], [2.40, Vector3(0.0, 0.08, 0.0)], [2.80, Vector3.ZERO],
				[3.40, Vector3(0.0, 0.20, 0.0)], [3.85, Vector3.ZERO], [4.45, Vector3(0.0, 0.20, 0.0)], [4.90, Vector3.ZERO],
				[5.45, Vector3(0.0, 0.10, 0.0)], [6.00, Vector3.ZERO], [7.4, Vector3.ZERO],
			],
			"body": [
				[0.0, _lean(0.0)], [0.40, _lean(0.12, 0.15)], [0.80, _lean(-0.06, 0.0)], [1.25, _lean(0.0)],
				[1.70, _lean(0.10, -0.10)], [2.20, _lean(0.10, 0.10)], [2.70, _lean(0.10, -0.10)],
				[3.40, _lean(-0.08, 0.18)], [4.00, _lean(-0.08, -0.18)], [4.60, _lean(-0.08, 0.18)], [5.30, _lean(0.06, 0.0)],
				[6.00, _lean(0.0)], [6.55, _lean(-0.05, 0.0)], [7.05, _lean(0.12, -0.15)], [7.4, _lean(0.0)],
			],
			"hand_L": [
				[0.0, rest_hl], [0.40, Vector3(0.76, 0.55, -0.78)], [0.80, Vector3(0.86, 1.66, -0.14)], [1.25, Vector3(0.88, 0.65, 0.42)],
				[1.65, Vector3(0.32, 0.68, 0.68)], [2.00, Vector3(0.85, 0.66, 0.45)], [2.35, Vector3(0.32, 0.68, 0.68)], [2.75, Vector3(0.85, 0.66, 0.45)],
				[3.40, Vector3(1.06, 0.90, 0.36)], [4.00, Vector3(0.98, 0.52, 0.44)], [4.60, Vector3(1.06, 0.90, 0.36)], [5.30, Vector3(0.34, 0.70, 0.68)],
				[6.00, Vector3(0.88, 0.65, 0.42)], [6.55, Vector3(0.86, 1.66, -0.14)], [7.05, Vector3(0.76, 0.55, -0.78)], [7.4, rest_hl],
			],
			"hand_R": [
				[0.0, rest_hr], [0.40, Vector3(-0.76, 0.55, -0.78)], [0.80, Vector3(-0.86, 1.66, -0.14)], [1.25, Vector3(-0.88, 0.65, 0.42)],
				[1.65, Vector3(-0.32, 0.68, 0.68)], [2.00, Vector3(-0.85, 0.66, 0.45)], [2.35, Vector3(-0.32, 0.68, 0.68)], [2.75, Vector3(-0.85, 0.66, 0.45)],
				[3.40, Vector3(-0.98, 0.52, 0.44)], [4.00, Vector3(-1.06, 0.90, 0.36)], [4.60, Vector3(-0.98, 0.52, 0.44)], [5.30, Vector3(-0.34, 0.70, 0.68)],
				[6.00, Vector3(-0.88, 0.65, 0.42)], [6.55, Vector3(-0.86, 1.66, -0.14)], [7.05, Vector3(-0.76, 0.55, -0.78)], [7.4, rest_hr],
			],
			"foot_L": [[0.0, rest_fl], [3.40, Vector3(0.36, 0.30, 0.16)], [3.85, rest_fl], [4.45, Vector3(0.36, 0.30, 0.16)], [4.90, rest_fl], [7.4, rest_fl]],
			"foot_R": [[0.0, rest_fr], [3.40, Vector3(-0.36, 0.30, 0.16)], [3.85, rest_fr], [4.45, Vector3(-0.36, 0.30, 0.16)], [4.90, rest_fr], [7.4, rest_fr]],
		},
		# 2: Wide Disco Cheer & Twist
		{
			"root": [
				[0.0, Vector3.ZERO], [1.25, Vector3.ZERO],
				[1.75, Vector3(0.0, 0.14, 0.0)], [2.25, Vector3.ZERO], [2.75, Vector3(0.0, 0.14, 0.0)], [3.25, Vector3.ZERO],
				[3.85, Vector3(0.0, 0.22, 0.0)], [4.35, Vector3.ZERO], [4.95, Vector3(0.0, 0.22, 0.0)], [5.50, Vector3.ZERO],
				[6.00, Vector3.ZERO], [7.4, Vector3.ZERO],
			],
			"body": [
				[0.0, _lean(0.0)], [0.40, _lean(0.12, 0.15)], [0.80, _lean(-0.06, 0.0)], [1.25, _lean(0.0)],
				[1.75, _lean(-0.06, 0.26)], [2.50, _lean(0.06, -0.26)], [3.25, _lean(-0.06, 0.26)],
				[4.00, _lean(-0.10, -0.22)], [4.75, _lean(-0.10, 0.22)], [5.45, _lean(0.04, 0.0)],
				[6.00, _lean(0.0)], [6.55, _lean(-0.05, 0.0)], [7.05, _lean(0.12, -0.15)], [7.4, _lean(0.0)],
			],
			"hand_L": [
				[0.0, rest_hl], [0.40, Vector3(0.76, 0.55, -0.78)], [0.80, Vector3(0.86, 1.66, -0.14)], [1.25, Vector3(1.12, 0.85, 0.24)],
				[1.75, Vector3(1.18, 1.38, 0.28)], [2.50, Vector3(1.06, 0.52, 0.20)], [3.25, Vector3(1.18, 1.38, 0.28)],
				[4.00, Vector3(1.16, 1.44, 0.30)], [4.75, Vector3(1.08, 0.62, 0.24)], [5.45, Vector3(1.16, 1.36, 0.28)],
				[6.00, Vector3(1.12, 0.85, 0.24)], [6.55, Vector3(0.86, 1.66, -0.14)], [7.05, Vector3(0.76, 0.55, -0.78)], [7.4, rest_hl],
			],
			"hand_R": [
				[0.0, rest_hr], [0.40, Vector3(-0.76, 0.55, -0.78)], [0.80, Vector3(-0.86, 1.66, -0.14)], [1.25, Vector3(-1.12, 0.85, 0.24)],
				[1.75, Vector3(-1.06, 0.52, 0.20)], [2.50, Vector3(-1.18, 1.38, 0.28)], [3.25, Vector3(-1.06, 0.52, 0.20)],
				[4.00, Vector3(-1.08, 0.62, 0.24)], [4.75, Vector3(-1.16, 1.44, 0.30)], [5.45, Vector3(-1.16, 1.36, 0.28)],
				[6.00, Vector3(-1.12, 0.85, 0.24)], [6.55, Vector3(-0.86, 1.66, -0.14)], [7.05, Vector3(-0.76, 0.55, -0.78)], [7.4, rest_hr],
			],
			"foot_L": [[0.0, rest_fl], [1.75, Vector3(0.38, 0.28, 0.16)], [2.25, rest_fl], [3.85, Vector3(0.38, 0.30, 0.16)], [4.35, rest_fl], [7.4, rest_fl]],
			"foot_R": [[0.0, rest_fr], [2.75, Vector3(-0.38, 0.28, 0.16)], [3.25, rest_fr], [4.95, Vector3(-0.38, 0.30, 0.16)], [5.50, rest_fr], [7.4, rest_fr]],
		},
	]

	for ri in routines.size():
		var r: Dictionary = routines[ri]
		var a: Animation = base_idle.duplicate(true)
		a.loop_mode = Animation.LOOP_NONE
		a.length = 7.4
		for bone_name in r:
			var ttype := Animation.TYPE_ROTATION_3D if bone_name == "body" else Animation.TYPE_POSITION_3D
			_set_bone_keys(a, bone_name, ttype, r[bone_name])
		for i in a.get_track_count():
			a.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
		lib.add_animation("hp_dance_%d" % ri, a)

	# Standalone 1.25s put-headphones-on intro used before sitting down to watch a video
	var put_hp: Animation = base_idle.duplicate(true)
	put_hp.loop_mode = Animation.LOOP_NONE
	put_hp.length = 1.25
	_set_bone_keys(put_hp, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, _lean(0.0)], [0.40, _lean(0.12, 0.15)], [0.80, _lean(-0.06, 0.0)], [1.25, _lean(0.0)],
	])
	_set_bone_keys(put_hp, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hl], [0.40, Vector3(0.76, 0.55, -0.78)], [0.80, Vector3(0.86, 1.66, -0.14)], [1.25, rest_hl],
	])
	_set_bone_keys(put_hp, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hr], [0.40, Vector3(-0.76, 0.55, -0.78)], [0.80, Vector3(-0.86, 1.66, -0.14)], [1.25, rest_hr],
	])
	for i in put_hp.get_track_count():
		put_hp.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
	lib.add_animation("watch_put_hp", put_hp)

func make_watch_eat_anims() -> void:
	var lib := anim.get_animation_library("")
	var src: Animation = anim.get_animation(clip("eat"))
	var base_idle: Animation = anim.get_animation(clip("idle"))
	var sit_root := Vector3(0.0, -0.2, 0.0)
	var sit_fl := Vector3(0.48, 0.34, 0.54)
	var sit_fr := Vector3(-0.48, 0.34, 0.54)
	var sit_rl := Quaternion.from_euler(Vector3(-0.30, -0.20, 0.0))
	var sit_rr := Quaternion.from_euler(Vector3(-0.30, 0.20, 0.0))
	var sit_hl := Vector3(0.76, 0.45, 0.28)
	var sit_hr := Vector3(-0.76, 0.45, 0.28)

	var wsit: Animation = base_idle.duplicate(true)
	wsit.loop_mode = Animation.LOOP_LINEAR
	var wn := base_idle.length
	wsit.length = wn
	_set_bone_keys(wsit, "root", Animation.TYPE_POSITION_3D, [[0.0, sit_root], [wn, sit_root]])
	_set_bone_keys(wsit, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, _lean(0.05)], [wn * 0.5, _lean(0.07)], [wn, _lean(0.05)],
	])
	_set_bone_keys(wsit, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, sit_hl], [wn * 0.5, sit_hl + Vector3(0.0, 0.025, 0.0)], [wn, sit_hl],
	])
	_set_bone_keys(wsit, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, sit_hr], [wn * 0.5, sit_hr + Vector3(0.0, 0.025, 0.0)], [wn, sit_hr],
	])
	_set_bone_keys(wsit, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, sit_fl], [wn, sit_fl]])
	_set_bone_keys(wsit, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, sit_fr], [wn, sit_fr]])
	_set_bone_keys(wsit, "foot_L", Animation.TYPE_ROTATION_3D, [[0.0, sit_rl], [wn, sit_rl]])
	_set_bone_keys(wsit, "foot_R", Animation.TYPE_ROTATION_3D, [[0.0, sit_rr], [wn, sit_rr]])
	lib.add_animation("watch_sit", wsit)

	# drinking animation: lifts the cup gently to straw height and takes two slow sips instead of biting
	var drink: Animation = src.duplicate(true)
	var dl := drink.length
	_set_bone_keys(drink, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3(0.91, 0.57, 0.08)], [0.45, Vector3(0.28, 0.44, 0.90)], [1.15, Vector3(0.28, 0.50, 0.90)],
		[1.75, Vector3(0.28, 0.44, 0.90)], [2.35, Vector3(0.28, 0.50, 0.90)], [2.85, Vector3(0.28, 0.44, 0.90)], [dl, Vector3(0.91, 0.57, 0.08)],
	])
	_set_bone_keys(drink, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3(-0.91, 0.57, 0.08)], [0.45, Vector3(-0.28, 0.44, 0.90)], [1.15, Vector3(-0.28, 0.50, 0.90)],
		[1.75, Vector3(-0.28, 0.44, 0.90)], [2.35, Vector3(-0.28, 0.50, 0.90)], [2.85, Vector3(-0.28, 0.44, 0.90)], [dl, Vector3(-0.91, 0.57, 0.08)],
	])
	_set_bone_keys(drink, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, _lean(0.0)], [0.45, _lean(0.06)], [1.15, _lean(0.14)],
		[1.75, _lean(0.06)], [2.35, _lean(0.14)], [2.85, _lean(0.06)], [dl, _lean(0.0)],
	])
	lib.add_animation("drink", drink)

	for pair in [["eat_one_R", "hand_R", "hand_L", 0.91, -0.06, sit_hr, sit_hl], ["eat_one_L", "hand_L", "hand_R", -0.91, 0.06, sit_hl, sit_hr]]:
		var anim_name: String = pair[0]
		var active_hand: String = pair[1]
		var rest_hand: String = pair[2]
		var rest_x: float = pair[3]
		var mouth_x: float = pair[4]
		var sit_active_rest: Vector3 = pair[5]
		var sit_other_rest: Vector3 = pair[6]
		var a: Animation = src.duplicate(true)
		var a_sit: Animation = src.duplicate(true)
		for t in a.get_track_count():
			if a.track_get_type(t) != Animation.TYPE_POSITION_3D:
				continue
			var p := str(a.track_get_path(t))
			if rest_hand in p:
				for k in a.track_get_key_count(t):
					a.track_set_key_value(t, k, Vector3(rest_x, 0.58, 0.08))
					a_sit.track_set_key_value(t, k, sit_other_rest)
			elif active_hand in p:
				for k in a.track_get_key_count(t):
					var v: Vector3 = a.track_get_key_value(t, k)
					var blend := clampf((absf(v.x) - 0.26) / 0.65, 0.0, 1.0)
					v.x = lerpf(mouth_x, v.x, blend)
					a.track_set_key_value(t, k, v)
					var v_sit := v + (sit_active_rest - Vector3(-rest_x, 0.57, 0.08)) * blend
					a_sit.track_set_key_value(t, k, v_sit)
		lib.add_animation(anim_name, a)
		var sl := a_sit.length
		_set_bone_keys(a_sit, "root", Animation.TYPE_POSITION_3D, [[0.0, sit_root], [sl, sit_root]])
		_set_bone_keys(a_sit, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, sit_fl], [sl, sit_fl]])
		_set_bone_keys(a_sit, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, sit_fr], [sl, sit_fr]])
		_set_bone_keys(a_sit, "foot_L", Animation.TYPE_ROTATION_3D, [[0.0, sit_rl], [sl, sit_rl]])
		_set_bone_keys(a_sit, "foot_R", Animation.TYPE_ROTATION_3D, [[0.0, sit_rr], [sl, sit_rr]])
		lib.add_animation(anim_name + "_sit", a_sit)

func watch_idle_clip() -> String:
	return "watch_sit" if watch_sit else "idle"

# watches the video with popcorn on the taskbar: randomly stands or sits, switching every 10-15 min
func start_watch(side: int, manual := false) -> void:
	set_state("watch")
	watch_side = side
	watch_manual = manual
	watch_phase = "put_hp"
	watch_t = 0.0
	watch_wait = 2.6   # first handful of popcorn after a moment
	watch_pause_asked = false
	watch_sit = randf() < 0.5
	watch_switch_t = randf_range(WATCH_SWITCH_MIN, WATCH_SWITCH_MAX)
	watch_chew_cd = randf_range(30.0, 45.0)
	neglect = 0.0
	if manual:   # demo from the menu: pretend the video is up and to one side
		video_centre = Vector2(get_window().position + get_window().size / 2) + Vector2(side * 600.0, -300.0)
	play("watch_put_hp" if anim.has_animation("watch_put_hp") else watch_idle_clip())
	face.set_mood("star")
	say(WATCH_INTRO[randi() % WATCH_INTRO.size()])
	cues = [[2.2, "neutral", ""]]
	fx("watch")

# continues watching with popcorn in a new spot after being gently moved (keeps standing/sitting stance)
func _resume_watch(side: int) -> void:
	watch_cd = 0.0
	set_state("watch")
	watch_side = side
	watch_phase = "watch"
	watch_t = 0.0
	watch_wait = 1.5
	watch_pause_asked = false
	neglect = 0.0
	play(watch_idle_clip())
	face.set_mood("neutral")
	fx("watch")
	props.start_popcorn(side, watch_sit)

# the video moved: keep looking at it, and swap sides if it went to the other side of him
func watch_follow(centre: Vector2) -> void:
	video_centre = centre
	var dx := centre.x - (get_window().position.x + get_window().size.x / 2.0)
	var new_side := 1 if dx > 0.0 else -1
	if absf(dx) > 150.0 and new_side != watch_side:
		watch_side = new_side
		props.pop_side = new_side

# how he is turned: x = yaw (rear 3/4 view, back towards you, facing the side the video is on), y = pitch (tips up for a video above him)
func watch_aim() -> Vector2:
	var v := video_centre - Vector2(get_window().position + get_window().size / 2)
	var far := clampf(absf(v.x) / 450.0, 0.0, 1.0)
	var back := lerpf(WATCH_BACK_MIN, WATCH_BACK_MAX, far)   # how far round from straight-behind
	var turn := float(watch_side) * (PI - back)
	var tip := clampf(v.y / 400.0, -1.0, 0.4) * WATCH_LOOK_UP * 0.5   # a video above him (negative y) tips him back a little
	return Vector2(turn, tip)

# where his eyes point: towards the video (the turned head does most of the work)
func watch_look() -> Vector2:
	var v := video_centre - Vector2(get_window().position + get_window().size / 2)
	return Vector2(clampf(v.x / 350.0, -1.0, 1.0) * 0.7, clampf(v.y / 350.0, -0.7, 0.3) * 0.8)

func watch_tick(delta: float) -> void:
	neglect = 0.0
	watch_t += delta
	update_headphones(true)
	if watch_phase == "put_hp":
		if watch_t >= 1.25:
			watch_phase = "watch"
			watch_t = 0.0
			anim.clear_queue()
			anim.play(clip(watch_idle_clip()), 0.4)
			props.start_popcorn(watch_side, watch_sit)
		return
	watch_switch_t -= delta
	watch_chew_cd -= delta
	if watch_manual:
		if state_time > 40.0:
			end_watch()
			return
	elif not watch_enabled or not video_ok or video_silent_t > (WATCH_PAUSE_END_AFTER if video_has_win else WATCH_END_AFTER):
		end_watch()
		return
	else:
		if not watch_pause_asked and video_raw_silent_t >= WATCH_PAUSE_DELAY:
			watch_pause_asked = true
			var line: String = WATCH_PAUSE[randi() % WATCH_PAUSE.size()]
			var pause_mood := "plead"
			if line == "paused?":
				pause_mood = "surprised"
			elif line == "umm? we not watching it?":
				pause_mood = "suspicious"
			face.set_mood(pause_mood)
			say(line)
			cues = [[5.0, "neutral", ""]]
		elif watch_pause_asked and video_sound_now:
			watch_pause_asked = false
			face.set_mood("star")
			say("yay, it's back!")
			cues = [[1.8, "neutral", ""]]
			watch_wait = 2.0
	if watch_phase == "watch":
		if not watch_pause_asked and watch_switch_t <= 0.0:
			watch_sit = not watch_sit
			props.pop_sit = watch_sit
			watch_switch_t = randf_range(WATCH_SWITCH_MIN, WATCH_SWITCH_MAX)
			anim.clear_queue()
			anim.play(clip(watch_idle_clip()), 0.35)
		if not watch_pause_asked and watch_t >= watch_wait:
			watch_bite()
	elif watch_t >= watch_eat_len:   # done chewing: watches for a few seconds, then another handful
		watch_phase = "watch"
		watch_t = 0.0
		watch_wait = randf_range(3.0, 5.0)
		anim.clear_queue()
		anim.play(clip(watch_idle_clip()), 0.25)
		fx("watch")

# takes a handful of popcorn and eats it with one hand
func watch_bite() -> void:
	watch_phase = "eat"
	watch_t = 0.0
	var eat_clip := ("eat_one_R" if watch_side == 1 else "eat_one_L") + ("_sit" if watch_sit else "")
	watch_eat_len = anim.get_animation(eat_clip).length
	play(eat_clip)
	anim.queue(clip(watch_idle_clip()))
	fx("watcheat")
	props.bite()
	bump(0.4, 0.6, 0.0)
	if watch_chew_cd <= 0.0:
		watch_chew_cd = randf_range(30.0, 45.0)
		say(WATCH_CHEW[randi() % WATCH_CHEW.size()])
		cues = [[1.8, "neutral", ""]]

func end_watch() -> void:
	quiet = 0.0
	perform("wave", "happy", WATCH_END[randi() % WATCH_END.size()], 2.5)

# ------------------------------------------------------------ file eating + laptop compression
func _set_bone_keys(a: Animation, bone: String, track_type: int, keys: Array) -> void:
	var target_path := "PetRig/Skeleton3D:" + bone
	var idx := -1
	for t in a.get_track_count():
		if str(a.track_get_path(t)) == target_path and a.track_get_type(t) == track_type:
			idx = t
			break
	if idx < 0:
		idx = a.add_track(track_type)
		a.track_set_path(idx, target_path)
	else:
		while a.track_get_key_count(idx) > 0:
			a.track_remove_key(idx, 0)
	for pair in keys:
		a.track_insert_key(idx, float(pair[0]), pair[1])

# quaternion for a body lean (pitch) and twist (yaw)
func _lean(pitch: float, yaw := 0.0) -> Quaternion:
	return Quaternion.from_euler(Vector3(pitch, yaw, 0.0))

# keys for one hand that taps the keyboard: lifts, presses down, lifts again
func _tap_keys(home: Vector3, taps: Array, length: float, sway: float) -> Array:
	var keys: Array = [[0.0, home]]
	for t in taps:
		keys.append([t - 0.05, home + Vector3(0.0, 0.05, 0.0)])
		keys.append([t, home + Vector3(sway, -0.035, 0.0)])
		keys.append([t + 0.07, home + Vector3(0.0, 0.05, 0.0)])
	keys.append([length, home])
	return keys

# the laptop animations: reach behind his back and pull it out, sit down, tap tap tap, put it away
func make_laptop_anims() -> void:
	var lib := anim.get_animation_library("")
	var base_idle: Animation = anim.get_animation(clip("idle"))
	var rest_hl := Vector3(0.91, 0.57, 0.08)
	var rest_hr := Vector3(-0.91, 0.57, 0.08)
	var rest_fl := Vector3(0.32, 0.14, 0.08)
	var rest_fr := Vector3(-0.32, 0.14, 0.08)
	var sit_root := Vector3(0.0, -0.2, 0.0)             # he sits on the floor
	var sit_fl := Vector3(0.62, 0.34, 0.55)             # legs forward, feet either side of the laptop
	var sit_fr := Vector3(-0.62, 0.34, 0.55)
	var sit_rl := Quaternion.from_euler(Vector3(-0.30, -0.25, 0.0))   # toes up and a bit out
	var sit_rr := Quaternion.from_euler(Vector3(-0.30, 0.25, 0.0))
	var home_l := Vector3(0.24, 0.332, 0.917)           # hands resting just above the keys
	var home_r := Vector3(-0.24, 0.332, 0.917)
	var lean := 0.12

	# 1. snappy reach behind back, hops into his seat while whipping laptop forward, pops lid open
	var pull: Animation = base_idle.duplicate(true)
	pull.loop_mode = Animation.LOOP_NONE
	pull.length = 1.12
	_set_bone_keys(pull, "root", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3.ZERO], [0.28, Vector3.ZERO], [0.50, Vector3(0.0, 0.26, 0.0)],
		[0.72, Vector3(0.0, -0.24, 0.0)], [0.88, sit_root], [1.12, sit_root],
	])
	_set_bone_keys(pull, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, _lean(0.0)], [0.16, _lean(0.05, -0.45)], [0.34, _lean(0.06, -0.45)],
		[0.56, _lean(-0.04, -0.15)], [0.76, _lean(0.14, 0.0)], [0.95, _lean(lean)], [1.12, _lean(lean)],
	])
	_set_bone_keys(pull, "body", Animation.TYPE_SCALE_3D, [
		[0.0, Vector3.ONE], [0.26, Vector3(1.04, 0.94, 1.04)], [0.48, Vector3(0.95, 1.08, 0.95)],
		[0.72, Vector3(1.06, 0.90, 1.06)], [0.90, Vector3.ONE], [1.12, Vector3.ONE],
	])
	_set_bone_keys(pull, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hr], [0.14, Vector3(-1.02, 0.56, -0.22)], [0.26, Vector3(-0.74, 0.58, -0.78)],
		[0.44, Vector3(-1.05, 0.54, -0.10)], [0.62, Vector3(-0.82, 0.40, 0.62)],
		[0.78, Vector3(-0.34, 0.16, 0.90)], [0.95, Vector3(-0.34, 0.28, 0.90)], [1.12, home_r],
	])
	_set_bone_keys(pull, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hl], [0.28, Vector3(0.88, 0.58, 0.12)], [0.58, Vector3(0.68, 0.38, 0.70)],
		[0.78, Vector3(0.34, 0.16, 0.90)], [0.95, Vector3(0.34, 0.28, 0.90)], [1.12, home_l],
	])
	_set_bone_keys(pull, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, rest_fl], [0.30, rest_fl], [0.68, sit_fl], [1.12, sit_fl]])
	_set_bone_keys(pull, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, rest_fr], [0.30, rest_fr], [0.68, sit_fr], [1.12, sit_fr]])
	_set_bone_keys(pull, "foot_L", Animation.TYPE_ROTATION_3D, [[0.0, Quaternion.IDENTITY], [0.30, Quaternion.IDENTITY], [0.68, sit_rl], [1.12, sit_rl]])
	_set_bone_keys(pull, "foot_R", Animation.TYPE_ROTATION_3D, [[0.0, Quaternion.IDENTITY], [0.30, Quaternion.IDENTITY], [0.68, sit_rr], [1.12, sit_rr]])
	lib.add_animation("laptop_pull", pull)

	# 2. sitting and typing: "tap tap tap" ... pause ... "tap tap tap tap tap", the two hands taking turns
	var typing: Animation = base_idle.duplicate(true)
	typing.loop_mode = Animation.LOOP_LINEAR
	var n := base_idle.length
	typing.length = n
	var taps_l := [0.10, 0.42, 1.11, 1.43]
	var taps_r := [0.26, 0.95, 1.27, 1.59]
	_set_bone_keys(typing, "root", Animation.TYPE_POSITION_3D, [[0.0, sit_root], [n, sit_root]])
	_set_bone_keys(typing, "body", Animation.TYPE_SCALE_3D, [[0.0, Vector3.ONE], [n, Vector3.ONE]])
	var bob: Array = [[0.0, _lean(lean)]]
	var all_taps := taps_l + taps_r
	all_taps.sort()
	for t in all_taps:   # he nods a little with every key
		bob.append([t - 0.04, _lean(lean)])
		bob.append([t + 0.02, _lean(lean + 0.03, 0.02 if taps_l.has(t) else -0.02)])
		bob.append([t + 0.10, _lean(lean)])
	bob.append([n, _lean(lean)])
	_set_bone_keys(typing, "body", Animation.TYPE_ROTATION_3D, bob)
	_set_bone_keys(typing, "hand_L", Animation.TYPE_POSITION_3D, _tap_keys(home_l, taps_l, n, 0.03))
	_set_bone_keys(typing, "hand_R", Animation.TYPE_POSITION_3D, _tap_keys(home_r, taps_r, n, -0.03))
	_set_bone_keys(typing, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, sit_fl], [n, sit_fl]])
	_set_bone_keys(typing, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, sit_fr], [n, sit_fr]])
	_set_bone_keys(typing, "foot_L", Animation.TYPE_ROTATION_3D, [[0.0, sit_rl], [n * 0.5, Quaternion.from_euler(Vector3(-0.24, -0.25, 0.0))], [n, sit_rl]])
	_set_bone_keys(typing, "foot_R", Animation.TYPE_ROTATION_3D, [[0.0, sit_rr], [n * 0.5, Quaternion.from_euler(Vector3(-0.36, 0.25, 0.0))], [n, sit_rr]])
	lib.add_animation("laptop_type", typing)

	# 3. snappy close, hop up to standing, tuck laptop cleanly behind back
	var putaway: Animation = base_idle.duplicate(true)
	putaway.loop_mode = Animation.LOOP_NONE
	putaway.length = 0.90
	_set_bone_keys(putaway, "root", Animation.TYPE_POSITION_3D, [
		[0.0, sit_root], [0.16, sit_root], [0.34, Vector3(0.0, 0.16, 0.0)], [0.50, Vector3.ZERO], [0.90, Vector3.ZERO],
	])
	_set_bone_keys(putaway, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, _lean(lean)], [0.32, _lean(0.05, 0.0)], [0.55, _lean(0.05, -0.38)], [0.72, _lean(0.06, -0.45)], [0.90, _lean(0.0)],
	])
	_set_bone_keys(putaway, "body", Animation.TYPE_SCALE_3D, [
		[0.0, Vector3.ONE], [0.16, Vector3(1.04, 0.94, 1.04)], [0.34, Vector3(0.96, 1.06, 0.96)], [0.52, Vector3.ONE], [0.90, Vector3.ONE],
	])
	_set_bone_keys(putaway, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, home_r], [0.18, Vector3(-0.34, 0.16, 0.90)], [0.40, Vector3(-0.88, 0.44, 0.56)],
		[0.56, Vector3(-1.05, 0.52, -0.12)], [0.72, Vector3(-0.74, 0.58, -0.78)], [0.82, Vector3(-1.00, 0.56, -0.22)], [0.90, rest_hr],
	])
	_set_bone_keys(putaway, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, home_l], [0.18, Vector3(0.34, 0.16, 0.90)], [0.45, Vector3(0.84, 0.50, 0.40)], [0.75, rest_hl], [0.90, rest_hl],
	])
	_set_bone_keys(putaway, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, sit_fl], [0.45, rest_fl], [0.90, rest_fl]])
	_set_bone_keys(putaway, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, sit_fr], [0.45, rest_fr], [0.90, rest_fr]])
	_set_bone_keys(putaway, "foot_L", Animation.TYPE_ROTATION_3D, [[0.0, sit_rl], [0.45, Quaternion.IDENTITY], [0.90, Quaternion.IDENTITY]])
	_set_bone_keys(putaway, "foot_R", Animation.TYPE_ROTATION_3D, [[0.0, sit_rr], [0.45, Quaternion.IDENTITY], [0.90, Quaternion.IDENTITY]])
	lib.add_animation("laptop_putaway", putaway)
	for smooth_anim in [pull, putaway]:   # soft, flowing movement between the keys
		for i in smooth_anim.get_track_count():
			smooth_anim.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)

	# 4. sulking seated pose in the corner (same seated height/legs as laptop without the laptop)
	var mad_sit: Animation = base_idle.duplicate(true)
	mad_sit.loop_mode = Animation.LOOP_LINEAR
	mad_sit.length = n
	var sulk_fl := Vector3(0.42, 0.34, 0.54)
	var sulk_fr := Vector3(-0.42, 0.34, 0.54)
	var sulk_rl := Quaternion.from_euler(Vector3(-0.30, -0.18, 0.0))
	var sulk_rr := Quaternion.from_euler(Vector3(-0.30, 0.18, 0.0))
	var sulk_hl := Vector3(0.48, 0.42, 0.50)
	var sulk_hr := Vector3(-0.48, 0.42, 0.50)
	_set_bone_keys(mad_sit, "root", Animation.TYPE_POSITION_3D, [[0.0, sit_root], [n, sit_root]])
	_set_bone_keys(mad_sit, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, _lean(0.13)], [n * 0.5, _lean(0.17)], [n, _lean(0.13)],
	])
	_set_bone_keys(mad_sit, "body", Animation.TYPE_SCALE_3D, [
		[0.0, Vector3.ONE], [n * 0.5, Vector3(1.01, 0.99, 1.01)], [n, Vector3.ONE],
	])
	_set_bone_keys(mad_sit, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, sulk_hl], [n * 0.5, sulk_hl + Vector3(0.0, -0.02, 0.01)], [n, sulk_hl],
	])
	_set_bone_keys(mad_sit, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, sulk_hr], [n * 0.5, sulk_hr + Vector3(0.0, -0.02, 0.01)], [n, sulk_hr],
	])
	_set_bone_keys(mad_sit, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, sulk_fl], [n, sulk_fl]])
	_set_bone_keys(mad_sit, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, sulk_fr], [n, sulk_fr]])
	_set_bone_keys(mad_sit, "foot_L", Animation.TYPE_ROTATION_3D, [[0.0, sulk_rl], [n, sulk_rl]])
	_set_bone_keys(mad_sit, "foot_R", Animation.TYPE_ROTATION_3D, [[0.0, sulk_rr], [n, sulk_rr]])
	lib.add_animation("mad_sit", mad_sit)

func _on_pack_format_chosen(fmt: String) -> void:
	if state != "pack" or pack_phase != "choose":
		return
	packer.show_choices(false)
	pack_ext = fmt
	pack_phase = "pull"
	pack_t = 0.0
	pack_result = {}
	cues = []
	play("laptop_pull")
	face.set_mood("neutral")
	say("getting my laptop...")

func _on_pack_cancelled() -> void:
	if state != "pack":
		return
	packer.show_choices(false)
	perform("wave", "happy", "maybe later!", 1.8)

func pack_tick(delta: float) -> void:
	neglect = 0.0
	pack_t += delta
	match pack_phase:
		"eat":
			if anim.current_animation == clip("eat") and anim.current_animation_position >= 2.30:
				anim.speed_scale = 1.0
			if pack_t >= 1.35:
				anim.speed_scale = 1.0
				pack_phase = "choose"
				pack_t = 0.0
				props.stop()
				face.set_mood("thinking")
				say("zip, rar, or tar?")
				packer.show_choices(true)
		"choose":
			if pack_t >= 45.0:
				_on_pack_cancelled()
		"pull":
			packer.follow_hand = false
			if pack_t < 0.25:   # quick snatch behind his back
				packer.set_laptop_pose(false, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0)
			elif pack_t < 0.72:   # swings forward while he jumps into his seat
				packer.from_pos = Vector3.ZERO
				packer.from_rot = Vector3.ZERO
				packer.follow_mix = 1.0
				packer.follow_arc = 0.0
				packer.follow_open = 0.0
				packer.follow_k = smoothstep(0.0, 1.0, (pack_t - 0.25) / 0.47)
				packer.follow_scale = lerpf(0.5, 1.0, clampf((pack_t - 0.25) / 0.14, 0.0, 1.0))
				packer.follow_hand = true
			elif pack_t < 0.86:   # drops cleanly onto the floor as he lands
				var k := smoothstep(0.0, 1.0, (pack_t - 0.72) / 0.14)
				var p: Vector3 = packer.last_pos.lerp(packer.floor_spot(), k)
				packer.set_laptop_pose(true, p, packer.last_rot.lerp(Vector3.ZERO, k), 1.0, 0.0)
			else:   # pops the lid open
				var open_k := smoothstep(0.0, 1.0, (pack_t - 0.86) / 0.24)
				packer.set_laptop_pose(true, packer.floor_spot(), Vector3.ZERO, 1.0, open_k)
			if pack_t >= 1.12:
				pack_phase = "type"
				pack_t = 0.0
				play("laptop_type")
				face.set_mood("thinking")
				say("tap tap tap... ." + pack_ext)
				packer.start_pack(pack_files, pack_ext)
		"type":
			packer.follow_hand = false
			packer.set_laptop_pose(true, packer.floor_spot(), Vector3.ZERO, 1.0, 1.0)
			packer.pulse_screen(pack_t)
			if not pack_result.get("done", false):
				var res: Dictionary = packer.poll_pack()
				if res.get("done", false):
					pack_result = res
			if pack_result.get("done", false) and pack_t >= 2.2:
				pack_phase = "putaway"
				pack_t = 0.0
				play("laptop_putaway")
				if pack_result.get("ok", false):
					face.set_mood("star")
					say("done! " + String(pack_result["out_path"]).get_file())
				else:
					face.set_mood("sad")
					say("oops: " + String(pack_result.get("error", "failed")))
		"putaway":
			var spot: Vector3 = packer.floor_spot()
			packer.follow_hand = false
			if pack_t < 0.18:   # snaps lid shut
				packer.set_laptop_pose(true, spot, Vector3.ZERO, 1.0, 1.0 - pack_t / 0.18)
			elif pack_t < 0.42:   # grabs it as he hops up
				packer.from_pos = spot
				packer.from_rot = Vector3.ZERO
				packer.follow_k = 1.0
				packer.follow_mix = smoothstep(0.0, 1.0, (pack_t - 0.18) / 0.24)
				packer.follow_arc = 0.0
				packer.follow_scale = 1.0
				packer.follow_open = 0.0
				packer.follow_hand = true
			elif pack_t < 0.74:   # zips it behind his back
				packer.from_pos = Vector3.ZERO
				packer.from_rot = Vector3.ZERO
				packer.follow_mix = 1.0
				packer.follow_arc = 0.0
				packer.follow_open = 0.0
				packer.follow_k = 1.0 - smoothstep(0.0, 1.0, (pack_t - 0.42) / 0.32)
				packer.follow_scale = lerpf(1.0, 0.45, clampf((pack_t - 0.58) / 0.16, 0.0, 1.0))
				packer.follow_hand = true
			else:
				packer.set_laptop_pose(false, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0)
			if pack_t >= 0.90:
				packer.follow_hand = false
				packer.set_laptop_pose(false, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0)
				if pack_result.get("ok", false):
					perform("wave", "happy", "exported " + String(pack_result["out_path"]).get_file() + "!", 2.8)
				else:
					go_free()
