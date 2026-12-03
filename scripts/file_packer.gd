extends Node

signal format_chosen(fmt: String)
signal pack_cancelled

var laptop: Node3D
var lid_pivot: Node3D
var screen_mat: StandardMaterial3D
var hinge: Node3D            # the lid hinge of the Blender laptop (null for the simple box laptop)
var hinge_open_x := -1.83    # how far the hinge turns when the lid is open
var rest_y := 0.02           # distance from the laptop's origin down to the floor
var skeleton: Skeleton3D
var warm_frames := 4         # draws the laptop tiny for a few frames at start so the first real use doesn't hitch

# "follow the hand" mode: the laptop is positioned in _process, after the animation has moved the hand this
# frame, so it never lags a frame behind (that was the stutter when he grabs it)
var follow_hand := false
var follow_k := 0.0          # 0 = upright behind his back ... 1 = nearly flat in front
var follow_scale := 1.0
var follow_mix := 1.0        # 1 = fully in his hand, 0 = still at from_pos
var follow_arc := 0.0        # little hop while it travels between the floor and his hand
var follow_open := 0.0
var from_pos := Vector3.ZERO
var from_rot := Vector3.ZERO
var last_pos := Vector3.ZERO   # where the laptop was last frame while following
var last_rot := Vector3.ZERO

const LAPTOP_SCENE := "res://assets/models/laptop.blend"   # your laptop from Blender (falls back to a simple box laptop)
const LAPTOP_WIDTH := 0.68
const LAPTOP_Z := 0.90                       # where the laptop sits in front of him

var ui_holder: CenterContainer
var btn_zip: Button
var btn_rar: Button
var btn_tar: Button

var _thread: Thread
var _files := PackedStringArray()
var _ext := "zip"
var _out_path := ""
var _error := ""
var _exit_code := -1
var _running := false

func setup(parent_3d: Node3D, ui_parent: Node, pet_size: float) -> void:
	skeleton = parent_3d.find_child("Skeleton3D", true, false)
	_build_laptop(parent_3d)
	_build_ui(ui_parent, pet_size)

func apply_scale(pet_size: float) -> void:
	if ui_holder:
		ui_holder.position = Vector2(0, 62) * pet_size
		ui_holder.scale = Vector2(pet_size, pet_size)

func _build_laptop(parent_3d: Node3D) -> void:
	laptop = Node3D.new()
	laptop.visible = false
	parent_3d.add_child(laptop)
	screen_mat = StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.15, 0.65, 0.95)
	screen_mat.emission_enabled = true
	screen_mat.emission = Color(0.22, 0.78, 1.0)
	screen_mat.emission_energy_multiplier = 1.4
	if ResourceLoader.exists(LAPTOP_SCENE):
		var scene = load(LAPTOP_SCENE)
		if scene is PackedScene and _build_model_laptop(scene):
			return
	_build_box_laptop()

func _collect_meshes(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for c in node.get_children():
		_collect_meshes(c, out)

# bounding box of the given meshes, measured in the space of `space`
func _bounds(space: Node3D, meshes: Array) -> AABB:
	var inv := space.global_transform.affine_inverse()
	var out := AABB()
	var first := true
	for mi in meshes:
		var b: AABB = inv * mi.global_transform * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out

# loads the laptop made in Blender. Returns false if it can't be used (then the box laptop is used)
func _build_model_laptop(scene: PackedScene) -> bool:
	var holder := Node3D.new()
	laptop.add_child(holder)
	var model: Node3D = scene.instantiate()
	holder.add_child(model)
	var meshes: Array = []
	_collect_meshes(model, meshes)
	var found_hinge := model.find_child("Hinge", true, false)
	if meshes.is_empty() or not (found_hinge is Node3D):
		holder.queue_free()
		return false
	hinge = found_hinge as Node3D
	hinge_open_x = hinge.rotation.x
	if absf(hinge_open_x) < 0.3:   # saved with the lid shut: open it about 105 degrees
		hinge_open_x = -1.83
	# the keyboard faces the robot, the hinge is on the far side
	holder.rotation.y = PI
	var base_mesh := model.find_child("Base", true, false)
	var base_list: Array = [base_mesh] if base_mesh is MeshInstance3D else meshes
	var width := _bounds(laptop, base_list).size.x
	if width < 0.001:
		holder.queue_free()
		hinge = null
		return false
	holder.scale = Vector3.ONE * (LAPTOP_WIDTH / width)
	# centre the base on the laptop's origin
	var base_box := _bounds(laptop, base_list)
	var centre := base_box.get_center()
	holder.position = Vector3(-centre.x, 0.0, -centre.z)
	# find the floor (lowest point)
	rest_y = -_bounds(laptop, meshes).position.y
	# the screen glows with our own material (the Blender gradient can't be imported)
	var screen_mesh := model.find_child("Screen", true, false)
	if screen_mesh is MeshInstance3D:
		screen_mesh.material_override = screen_mat
	return true

# where the open laptop sits on the floor in front of him
func floor_spot() -> Vector3:
	return Vector3(0.0, rest_y + 0.005, LAPTOP_Z)

func _build_box_laptop() -> void:
	rest_y = 0.02
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.24, 0.27, 0.34)
	body_mat.metallic = 0.45
	body_mat.roughness = 0.35

	var keys_mat := StandardMaterial3D.new()
	keys_mat.albedo_color = Color(0.11, 0.13, 0.17)
	keys_mat.roughness = 0.6

	# Base keyboard deck
	var base := MeshInstance3D.new()
	var base_box := BoxMesh.new()
	base_box.size = Vector3(0.68, 0.04, 0.46)
	base.mesh = base_box
	base.material_override = body_mat
	laptop.add_child(base)

	var keys := MeshInstance3D.new()
	var keys_box := BoxMesh.new()
	keys_box.size = Vector3(0.56, 0.015, 0.24)
	keys.mesh = keys_box
	keys.position = Vector3(0.0, 0.022, -0.05)
	keys.material_override = keys_mat
	laptop.add_child(keys)

	# Hinged lid at the back edge (+Z is towards the user, -Z is away from the robot)
	# Wait: robot faces +Z (towards user), so laptop sits in front of robot at z ~ +0.85,
	# facing the robot (-Z). Hinge is on the +Z edge (far side from robot), screen faces -Z!
	lid_pivot = Node3D.new()
	lid_pivot.position = Vector3(0.0, 0.02, 0.22)
	laptop.add_child(lid_pivot)

	var lid := MeshInstance3D.new()
	var lid_box := BoxMesh.new()
	lid_box.size = Vector3(0.68, 0.44, 0.03)
	lid.mesh = lid_box
	lid.position = Vector3(0.0, 0.22, 0.0)
	lid.material_override = body_mat
	lid_pivot.add_child(lid)

	var screen := MeshInstance3D.new()
	var scr_box := BoxMesh.new()
	scr_box.size = Vector3(0.60, 0.36, 0.01)
	screen.mesh = scr_box
	screen.position = Vector3(0.0, 0.22, -0.014)
	screen.material_override = screen_mat
	lid_pivot.add_child(screen)

# where his right hand is, in the robot's own space (the laptop lives there too)
func hand_pos() -> Vector3:
	if not skeleton or not laptop:
		return Vector3(-1.0, 0.6, 0.0)
	var bone := skeleton.find_bone("hand_R")
	if bone < 0:
		return Vector3(-1.0, 0.6, 0.0)
	var robot: Node3D = laptop.get_parent()
	return robot.to_local(skeleton.to_global(skeleton.get_bone_global_pose(bone).origin))

# the laptop in his right hand: k = 0 tucked neatly at his right hip/back, 1 = centered flat between both hands in front
func carry_pose(k: float) -> Array:
	var offset := Vector3(lerpf(0.10, 0.34, k), lerpf(0.14, 0.02, k), lerpf(0.04, 0.0, k))
	var rot := Vector3(lerpf(-1.05, 0.0, k), lerpf(-0.45, 0.0, k), lerpf(0.18, 0.0, k))
	return [hand_pos() + offset, rot]

func _process(_delta: float) -> void:
	if follow_hand:
		var pose := carry_pose(follow_k)
		var pos: Vector3 = from_pos.lerp(pose[0], follow_mix)
		var rot: Vector3 = from_rot.lerp(pose[1], follow_mix)
		pos.y += sin(follow_mix * PI) * follow_arc
		last_pos = pos
		last_rot = rot
		set_laptop_pose(true, pos, rot, follow_scale, follow_open)
		return
	if warm_frames > 0 and laptop:
		# draw it once, tiny and hidden behind his body, so the graphics card prepares its shaders now
		warm_frames -= 1
		laptop.visible = warm_frames > 0
		if laptop.visible:
			laptop.position = Vector3(0.0, 0.8, -0.3)
			laptop.scale = Vector3.ONE * 0.03

func set_laptop_pose(show: bool, pos: Vector3, rot: Vector3, scl: float, open_amt: float) -> void:
	if not laptop:
		return
	laptop.visible = show and scl > 0.01
	if not laptop.visible:
		return
	laptop.position = pos
	laptop.rotation = rot
	laptop.scale = Vector3.ONE * scl
	# open_amt: 0 = folded flat over keyboard (-PI/2), 1 = open ~105 deg (+0.26 rad backward)
	var open_k := clampf(open_amt, 0.0, 1.0)
	if hinge:
		hinge.rotation.x = lerpf(0.0, hinge_open_x, open_k)
	else:
		lid_pivot.rotation.x = lerpf(-PI * 0.5, 0.26, open_k)

func pulse_screen(clock: float) -> void:
	if screen_mat:
		var glow := 1.0 + 0.55 * absf(sin(clock * 8.0))
		screen_mat.emission_energy_multiplier = glow

func _build_ui(ui_parent: Node, pet_size: float) -> void:
	ui_holder = CenterContainer.new()
	ui_holder.size = Vector2(400, 48)
	ui_holder.visible = false
	ui_parent.add_child(ui_holder)
	apply_scale(pet_size)

	var panel := PanelContainer.new()
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color(0.1, 0.11, 0.15, 0.94)
	pstyle.border_color = Color(0.27, 0.71, 1.0, 0.85)
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(14)
	pstyle.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", pstyle)
	ui_holder.add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)

	btn_zip = _make_pill_btn(".zip", Color(0.22, 0.58, 0.95))
	btn_zip.pressed.connect(func(): format_chosen.emit("zip"))
	row.add_child(btn_zip)

	btn_rar = _make_pill_btn(".rar", Color(0.68, 0.34, 0.86))
	btn_rar.pressed.connect(func(): format_chosen.emit("rar"))
	row.add_child(btn_rar)

	btn_tar = _make_pill_btn(".tar", Color(0.2, 0.68, 0.52))
	btn_tar.pressed.connect(func(): format_chosen.emit("tar"))
	row.add_child(btn_tar)

	var btn_cancel := _make_pill_btn("×", Color(0.35, 0.35, 0.4))
	btn_cancel.pressed.connect(func(): pack_cancelled.emit())
	row.add_child(btn_cancel)

func _make_pill_btn(label: String, bg: Color) -> Button:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	for state_name in ["normal", "hover", "pressed"]:
		var st := StyleBoxFlat.new()
		st.bg_color = bg.lightened(0.15) if state_name == "hover" else (bg.darkened(0.15) if state_name == "pressed" else bg)
		st.set_corner_radius_all(10)
		st.content_margin_left = 11
		st.content_margin_right = 11
		st.content_margin_top = 4
		st.content_margin_bottom = 4
		b.add_theme_stylebox_override(state_name, st)
	return b

func show_choices(visible_now: bool) -> void:
	if ui_holder:
		ui_holder.visible = visible_now
		if visible_now and btn_rar:
			var has_rar := find_rar_exe() != ""
			btn_rar.disabled = not has_rar
			btn_rar.tooltip_text = "" if has_rar else "WinRAR (Rar.exe) not found"

func find_rar_exe() -> String:
	for p in [
		"C:/Program Files/WinRAR/Rar.exe",
		"C:/Program Files (x86)/WinRAR/Rar.exe",
	]:
		if FileAccess.file_exists(p):
			return p
	var out := []
	if OS.execute("where.exe", PackedStringArray(["Rar.exe"]), out, false) == 0 and not out.is_empty():
		var found := String(out[0]).strip_edges().split("\n")[0].strip_edges()
		if found != "" and FileAccess.file_exists(found):
			return found
	return ""

func unique_archive_path(files: PackedStringArray, ext: String) -> String:
	var first := files[0]
	var base_dir := first.get_base_dir()
	var stem := "archive"
	if files.size() == 1:
		stem = first.get_file().get_basename()
		if DirAccess.dir_exists_absolute(first) or stem == "":
			stem = first.get_file()
	var candidate := base_dir.path_join("%s.%s" % [stem, ext])
	var idx := 1
	while FileAccess.file_exists(candidate) or DirAccess.dir_exists_absolute(candidate):
		candidate = base_dir.path_join("%s (%d).%s" % [stem, idx, ext])
		idx += 1
	return candidate

func start_pack(files: PackedStringArray, ext: String) -> void:
	wait_cleanup()
	_files = files.duplicate()
	_ext = ext
	_out_path = unique_archive_path(_files, ext)
	_error = ""
	_exit_code = -1
	_running = true
	_thread = Thread.new()
	_thread.start(_run_worker)

func _run_worker() -> void:
	var out := []
	var exe := ""
	var args := PackedStringArray()

	if _ext == "rar":
		exe = find_rar_exe()
		if exe == "":
			_error = "WinRAR not found"
			_exit_code = 1
			return
		args.append("a")
		args.append("-ep1")
		args.append("-r")
		args.append("-idq")
		args.append(_out_path)
		for f in _files:
			args.append(f)
	else:
		exe = "tar.exe"
		if _ext == "zip":
			args.append("-a")
		args.append("-cf")
		args.append(_out_path)
		var base_dir := _files[0].get_base_dir()
		args.append("-C")
		args.append(base_dir)
		for f in _files:
			var rel := f.get_file()
			if f.get_base_dir() != base_dir:
				rel = f
			args.append(rel)

	_exit_code = OS.execute(exe, args, out, true)
	if _exit_code != 0:
		var msg := "\n".join(out).strip_edges()
		_error = msg if msg != "" else ("exit code %d" % _exit_code)

func is_packing() -> bool:
	return _running

func poll_pack() -> Dictionary:
	if not _running:
		return {"done": false}
	if _thread != null and _thread.is_alive():
		return {"done": false}
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	_running = false
	var ok := _exit_code == 0 and FileAccess.file_exists(_out_path)
	return {
		"done": true,
		"ok": ok,
		"out_path": _out_path,
		"error": _error,
	}

func wait_cleanup() -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	_running = false
