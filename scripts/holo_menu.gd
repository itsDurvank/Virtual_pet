extends Node
# Holographic bag menu: pet tosses the 3D bag to his left or right, the flap flips open,
# and a glowing hologram of menu options projects upward from the bag.

signal item_selected(id: int)
signal menu_closed

const BAG_MODEL_PATH := "res://assets/models/bag.glb"
const PANEL_W := 320
const RUNWAY_W := 120
const WIN_W := PANEL_W + RUNWAY_W
const WIN_H := 540
const THROW_TIME := 0.34
const OPEN_TIME := 0.28
const CLOSE_TIME := 0.26

var win: Window
var cam: Camera3D
var bag_pivot: Node3D
var bag_model: Node3D
var flap_hinge: Node3D

var beam_fx: Control
var panel: PanelContainer
var title_lbl: Label
var back_btn: Button
var list_box: VBoxContainer
var scroll: ScrollContainer

var phase := ""   # "", "wait_handoff", "throw", "open", "idle", "close"
var t := 0.0
var hover_t := 0.0
var side := -1    # -1 = left of pet, 1 = right of pet
var pet_scale := 1.0
var throw_start_3d := Vector3.ZERO
var warm_frames := 3   # pre-renders bag_glb tiny at startup so the first throw never hitches

var nav_stack: Array = []   # stack of {title: String, items: Array}
var root_page: Dictionary = {}

# Hologram scanline + beam overlay drawn behind the menu panel
class HoloBeamFX extends Control:
	var open_amt := 0.0
	var time_s := 0.0
	var bag_screen := Vector2(160.0, 392.0)

	func _draw() -> void:
		if open_amt <= 0.01:
			return
		var a := clampf(open_amt, 0.0, 1.0)
		var sc := size.y / float(WIN_H)
		var panel_bot := 325.0 * sc
		var top_y := lerpf(bag_screen.y - 8.0, panel_bot - 4.0, a)
		var half_top := lerpf(16.0, float(PANEL_W) * sc * 0.43, a)
		var half_bot := 14.0

		# Outer soft hologram triangle cone from bag emitter up to the bottom of the menu
		var pts_outer := PackedVector2Array([
			Vector2(bag_screen.x - half_bot, bag_screen.y),
			Vector2(bag_screen.x + half_bot, bag_screen.y),
			Vector2(bag_screen.x + half_top, top_y),
			Vector2(bag_screen.x - half_top, top_y),
		])
		var col_bot := Color(0.20, 0.94, 1.0, 0.52 * a)
		var col_top := Color(0.12, 0.78, 1.0, 0.12 * a)
		draw_polygon(pts_outer, PackedColorArray([col_bot, col_bot, col_top, col_top]))

		# Inner bright emitter core
		var pts_inner := PackedVector2Array([
			Vector2(bag_screen.x - 7.0, bag_screen.y),
			Vector2(bag_screen.x + 7.0, bag_screen.y),
			Vector2(bag_screen.x + half_top * 0.52, top_y),
			Vector2(bag_screen.x - half_top * 0.52, top_y),
		])
		var c_in_bot := Color(0.65, 0.99, 1.0, 0.68 * a)
		var c_in_top := Color(0.25, 0.88, 1.0, 0.16 * a)
		draw_polygon(pts_inner, PackedColorArray([c_in_bot, c_in_bot, c_in_top, c_in_top]))

		# Glowing edge rays framing the projection triangle
		draw_line(Vector2(bag_screen.x - half_bot, bag_screen.y), Vector2(bag_screen.x - half_top, top_y), Color(0.45, 0.96, 1.0, 0.40 * a), 1.5)
		draw_line(Vector2(bag_screen.x + half_bot, bag_screen.y), Vector2(bag_screen.x + half_top, top_y), Color(0.45, 0.96, 1.0, 0.40 * a), 1.5)

		# Subtle rising holographic scanlines inside the triangle
		var span := bag_screen.y - top_y
		if span > 16.0:
			for i in 5:
				var p := fmod(time_s * 0.75 + float(i) / 5.0, 1.0)
				var y := lerpf(bag_screen.y - 4.0, top_y + 4.0, p)
				var hw := lerpf(half_bot, half_top * 0.92, p)
				var la := sin(p * PI) * 0.35 * a
				draw_line(Vector2(bag_screen.x - hw, y), Vector2(bag_screen.x + hw, y), Color(0.55, 0.98, 1.0, la), 1.5)


func setup(p_scale: float = 1.0) -> void:
	pet_scale = p_scale
	_build_window()
	if DisplayServer.get_name() != "headless":
		win.size = Vector2i(2, 2)
		win.position = Vector2i(-200, -200)
		bag_pivot.scale = Vector3.ONE * 0.001
		win.visible = true
	else:
		warm_frames = 0


func is_open() -> bool:
	return phase != "" and phase != "close"


func prepare_open(throw_side: int, pet_win_pos: Vector2i, pet_win_size: Vector2i, screen_rect: Rect2i, page: Dictionary, p_scale: float) -> void:
	pet_scale = p_scale
	side = -1 if throw_side < 0 else 1
	root_page = page
	nav_stack = [root_page]
	_populate_page(root_page)

	var sc := clampf(pet_scale, 0.85, 1.25)
	var w := int(round(WIN_W * sc))
	var h := int(round(WIN_H * sc))
	var pw := int(round(PANEL_W * sc))
	var rw := w - pw
	win.size = Vector2i(w, h)

	# Panel + hover bag sit at overlap=108 from pet; the extra RUNWAY_W extends toward the pet so flight never clips
	var overlap := int(round(108.0 * pet_scale))
	var x: int
	var panel_x: int
	if side < 0:
		x = pet_win_pos.x - pw + overlap
		panel_x = 0
	else:
		x = pet_win_pos.x + pet_win_size.x - overlap - rw
		panel_x = rw
	var y := pet_win_pos.y + pet_win_size.y - h + int(round(28.0 * pet_scale))
	x = clampi(x, screen_rect.position.x + 8, maxi(screen_rect.position.x + 8, screen_rect.end.x - w - 8))
	y = clampi(y, screen_rect.position.y + 8, maxi(screen_rect.position.y + 8, screen_rect.end.y - h - 8))
	win.position = Vector2i(x, y)

	panel.offset_left = panel_x + 14
	panel.offset_right = panel_x + pw - 14

	if flap_hinge:
		flap_hinge.rotation.x = 0.0
	panel.visible = false
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.85, 0.15)
	beam_fx.open_amt = 0.0
	beam_fx.bag_screen = Vector2(float(panel_x) + float(pw) * 0.5, float(h) * 0.815)
	beam_fx.queue_redraw()
	phase = "wait_handoff"
	t = 0.0
	hover_t = 0.0


func launch_from(handoff_screen: Vector2 = Vector2.ZERO) -> void:
	if phase != "wait_handoff":
		return
	if handoff_screen != Vector2.ZERO:
		var local_px := handoff_screen - Vector2(win.position)
		throw_start_3d = cam.project_position(local_px, 5.0)
	else:
		throw_start_3d = _start_pos_3d()

	bag_pivot.visible = true
	bag_pivot.position = throw_start_3d
	bag_pivot.rotation = Vector3(0.25, float(side) * 0.4, float(side) * -0.45)
	bag_pivot.scale = Vector3.ONE * 0.34
	phase = "throw"
	t = 0.0
	win.visible = true


func close_menu(immediate: bool = false) -> void:
	if phase == "" or phase == "close":
		if immediate and win:
			win.visible = false
			phase = ""
		return
	if immediate:
		phase = ""
		win.visible = false
		menu_closed.emit()
		return
	phase = "close"
	t = 0.0


func _process(delta: float) -> void:
	if warm_frames > 0:
		warm_frames -= 1
		if warm_frames == 0 and phase == "":
			win.visible = false
			bag_pivot.scale = Vector3.ONE
		return
	if phase == "" or not win or not win.visible:
		return

	hover_t += delta
	beam_fx.time_s = hover_t

	match phase:
		"wait_handoff":
			return

		"throw":
			t += delta
			var p := clampf(t / THROW_TIME, 0.0, 1.0)
			var ease_p := 1.0 - pow(1.0 - p, 3.0)
			var end_p := _hover_pos_3d()
			var pos := throw_start_3d.lerp(end_p, ease_p)
			pos.y += sin(p * PI) * 0.52
			bag_pivot.position = pos
			bag_pivot.scale = Vector3.ONE * lerpf(0.34, 0.56, ease_p)
			bag_pivot.rotation = Vector3(
				lerpf(0.35, 0.18, ease_p),
				lerpf(float(side) * 0.5, float(-side) * 0.24, ease_p),
				lerpf(float(side) * -0.65, 0.0, ease_p)
			)
			if p >= 1.0:
				phase = "open"
				t = 0.0
				panel.visible = true

		"open":
			t += delta
			var p := clampf(t / OPEN_TIME, 0.0, 1.0)
			var overshoot := 1.0 + 2.2 * pow(p - 1.0, 3.0) + 1.2 * pow(p - 1.0, 2.0)
			if flap_hinge:
				flap_hinge.rotation.x = lerpf(0.0, 1.65, clampf(overshoot, 0.0, 1.15))
			var ui_p := smoothstep(0.15, 1.0, p)
			beam_fx.open_amt = ui_p
			beam_fx.queue_redraw()
			panel.modulate.a = ui_p
			panel.scale = Vector2(lerpf(0.82, 1.0, ui_p), lerpf(0.12, 1.0, ui_p))
			_update_bag_bob()
			if p >= 1.0:
				if flap_hinge:
					flap_hinge.rotation.x = 1.65
				panel.modulate.a = 1.0
				panel.scale = Vector2.ONE
				beam_fx.open_amt = 1.0
				phase = "idle"
				t = 0.0
				win.grab_focus()

		"idle":
			_update_bag_bob()
			beam_fx.queue_redraw()

		"close":
			t += delta
			var p := clampf(t / CLOSE_TIME, 0.0, 1.0)
			var ease_p := p * p
			var ui_inv := clampf(1.0 - p * 1.8, 0.0, 1.0)
			if flap_hinge:
				flap_hinge.rotation.x = lerpf(1.65, 0.0, minf(1.0, p * 1.8))
			beam_fx.open_amt = ui_inv
			beam_fx.queue_redraw()
			panel.modulate.a = ui_inv
			panel.scale = Vector2(lerpf(0.85, 1.0, ui_inv), lerpf(0.15, 1.0, ui_inv))
			var arc_pos := _hover_pos_3d().lerp(throw_start_3d, ease_p)
			arc_pos.y += sin(p * PI) * 0.35
			bag_pivot.position = arc_pos
			bag_pivot.rotation = Vector3(
				lerpf(0.18, 0.25, p),
				lerpf(float(-side) * 0.24, float(side) * 0.5, p),
				lerpf(0.0, float(side) * -0.45, p)
			)
			bag_pivot.scale = Vector3.ONE * lerpf(0.56, 0.06, ease_p)
			if p >= 1.0:
				phase = ""
				bag_pivot.visible = false
				panel.visible = false
				win.visible = false
				menu_closed.emit()


func _update_bag_bob() -> void:
	var base := _hover_pos_3d()
	bag_pivot.position = base + Vector3(0.0, sin(hover_t * 2.5) * 0.045, 0.0)
	bag_pivot.rotation = Vector3(
		0.18 + sin(hover_t * 1.9) * 0.04,
		float(-side) * 0.24 + cos(hover_t * 1.3) * 0.07,
		sin(hover_t * 2.1) * 0.03
	)


func _start_pos_3d() -> Vector3:
	return Vector3(float(-side) * 1.45, -1.55, 0.0)


func _hover_pos_3d() -> Vector3:
	# Center the hovering bag under the panel half of the window
	var x_off := (-float(RUNWAY_W) * 0.5 / float(WIN_W)) * (cam.size * (float(WIN_W) / float(WIN_H)))
	return Vector3(x_off if side < 0 else -x_off, -1.52, 0.0)


func _build_window() -> void:
	win = Window.new()
	win.name = "HoloBagMenuWin"
	win.visible = false
	win.own_world_3d = true
	win.borderless = true
	win.transparent = true
	win.transparent_bg = true
	win.always_on_top = true
	win.size = Vector2i(WIN_W, WIN_H)
	win.focus_exited.connect(_on_focus_exited)
	win.window_input.connect(_on_win_input)
	add_child(win)

	# 3D camera + lighting for the floating bag
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.2
	cam.position = Vector3(0.0, 0.0, 5.0)
	cam.current = true
	win.add_child(cam)

	var lt := DirectionalLight3D.new()
	lt.rotation_degrees = Vector3(-30, -28, 0)
	lt.light_energy = 1.15
	win.add_child(lt)

	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.90, 1.0)
	env.environment.ambient_light_energy = 0.55
	win.add_child(env)

	bag_pivot = Node3D.new()
	win.add_child(bag_pivot)

	var packed := load(BAG_MODEL_PATH) as PackedScene
	if packed:
		bag_model = packed.instantiate()
		bag_model.rotation.y = PI   # face the front pocket & flap toward the camera
		bag_pivot.add_child(bag_model)
		flap_hinge = bag_model.find_child("FlapHinge", true, false)

	# 2D UI layer for hologram beam + menu panel
	var root_ctrl := Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(root_ctrl)

	beam_fx = HoloBeamFX.new()
	beam_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	beam_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(beam_fx)

	panel = PanelContainer.new()
	panel.anchor_left = 0.0
	panel.anchor_right = 0.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = 14
	panel.offset_right = PANEL_W - 14
	panel.offset_top = 10
	panel.offset_bottom = 325
	panel.pivot_offset = Vector2(146, 315)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.11, 0.19, 0.84)
	sb.border_color = Color(0.28, 0.92, 1.0, 0.88)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0.15, 0.85, 1.0, 0.25)
	sb.shadow_size = 8
	panel.add_theme_stylebox_override("panel", sb)
	root_ctrl.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	panel.add_child(vbox)

	# Header bar with title + Back button
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	vbox.add_child(hdr)

	back_btn = Button.new()
	back_btn.text = "‹ Back"
	back_btn.visible = false
	back_btn.flat = true
	back_btn.add_theme_color_override("font_color", Color(0.55, 0.96, 1.0))
	back_btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	back_btn.add_theme_font_size_override("font_size", 13)
	back_btn.pressed.connect(_on_back)
	hdr.add_child(back_btn)

	title_lbl = Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_color_override("font_color", Color(0.62, 0.96, 1.0))
	title_lbl.add_theme_font_size_override("font_size", 14)
	hdr.add_child(title_lbl)

	var sep := HSeparator.new()
	var sep_sb := StyleBoxFlat.new()
	sep_sb.bg_color = Color(0.25, 0.88, 1.0, 0.35)
	sep_sb.content_margin_top = 1
	sep_sb.content_margin_bottom = 1
	sep.add_theme_stylebox_override("separator", sep_sb)
	vbox.add_child(sep)

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 3)
	scroll.add_child(list_box)


func _populate_page(page: Dictionary) -> void:
	for c in list_box.get_children():
		c.queue_free()

	title_lbl.text = page.get("title", "PET BAG")
	back_btn.visible = nav_stack.size() > 1
	scroll.scroll_vertical = 0

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.06, 0.22, 0.34, 0.45)
	btn_normal.border_color = Color(0.22, 0.78, 0.95, 0.25)
	btn_normal.set_border_width_all(1)
	btn_normal.set_corner_radius_all(6)
	btn_normal.content_margin_left = 10
	btn_normal.content_margin_right = 10
	btn_normal.content_margin_top = 5
	btn_normal.content_margin_bottom = 5

	var btn_hover := btn_normal.duplicate()
	btn_hover.bg_color = Color(0.14, 0.46, 0.65, 0.72)
	btn_hover.border_color = Color(0.45, 0.96, 1.0, 0.90)

	for entry in page.get("items", []):
		if entry.get("sep", false):
			var s := HSeparator.new()
			var s_sb := StyleBoxFlat.new()
			s_sb.bg_color = Color(0.22, 0.82, 1.0, 0.22)
			s.add_theme_stylebox_override("separator", s_sb)
			list_box.add_child(s)
			continue

		var b := Button.new()
		var label: String = entry.get("label", "")
		if entry.has("checked"):
			label = ("● " if entry["checked"] else "○ ") + label
		if entry.has("sub"):
			label += "   ›"
		b.text = label
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_color_override("font_color", Color(0.86, 0.97, 1.0))
		b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
		b.add_theme_stylebox_override("normal", btn_normal)
		b.add_theme_stylebox_override("hover", btn_hover)
		b.add_theme_stylebox_override("pressed", btn_hover)
		b.add_theme_stylebox_override("focus", btn_hover)

		if entry.has("sub"):
			var sub_page: Dictionary = entry["sub"]
			b.pressed.connect(func():
				nav_stack.append(sub_page)
				_populate_page(sub_page)
			)
		elif entry.has("id"):
			var id: int = entry["id"]
			b.pressed.connect(func():
				close_menu()
				item_selected.emit(id)
			)
		list_box.add_child(b)


func _on_back() -> void:
	if nav_stack.size() > 1:
		nav_stack.pop_back()
		_populate_page(nav_stack.back())


func _on_focus_exited() -> void:
	if is_open():
		close_menu()


func _on_win_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close_menu()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		close_menu()
