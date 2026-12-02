extends Node3D

var hud: PolarityHUD
var puzzles: EscapeRoomPuzzles
var player_body: CharacterBody3D
var player_visual: Node3D
var hero_suit_mat: StandardMaterial3D
var hero_accent_mat: StandardMaterial3D
var hero_hair_mat: StandardMaterial3D
var wrist_band_mat: StandardMaterial3D
var left_leg: MeshInstance3D
var right_leg: MeshInstance3D
var left_arm: MeshInstance3D
var right_arm: MeshInstance3D
var hero_glasses: Node3D
var hero_braid: MeshInstance3D
var walk_phase: float = 0.0

# ספארק הכלב (Spark) - המלווה הנאמן ומכוון החידות!
var spark_root: Node3D
var spark_tail: MeshInstance3D
var spark_collar_mat: StandardMaterial3D
var spark_bob_phase: float = 0.0
var spark_guide_target: Vector3 = Vector3.ZERO
var spark_has_guide_target: bool = false

var camera_rig: Node3D
var cam: Camera3D
var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var room_root: Node3D
var menu_backdrop: Node3D
var menu_prism: MeshInstance3D

var fire_particles: CPUParticles3D
var ice_particles: CPUParticles3D

var click_target: Vector3 = Vector3.ZERO
var has_click_target: bool = false
var cam_yaw: float = 0.0
var is_in_menu: bool = true

var interactables: Array[Dictionary] = []
var polarity_nodes: Array[Dictionary] = []
var mechanism_visuals: Dictionary = {}
var current_stage_hint: String = ""

func _ready() -> void:
	_setup_environment()
	_setup_particles()
	_setup_player()
	_setup_spark()
	_setup_menu_backdrop()

	hud = PolarityHUD.new()
	add_child(hud)
	hud.start_game_requested.connect(_on_start_game_from_menu)
	hud.stage_selected.connect(_start_stage)
	hud.cutscene_finished.connect(_on_cutscene_finished)
	hud.hint_requested.connect(_on_hint_requested)
	hud.camera_rotate_requested.connect(_on_hud_camera_rotate)
	hud.camera_reset_requested.connect(_reset_camera_yaw)

	puzzles = EscapeRoomPuzzles.new()
	add_child(puzzles)
	puzzles.puzzle_solved.connect(_on_puzzle_solved)

	PolarityState.polarity_changed.connect(_apply_polarity_visuals)
	PolarityState.character_changed.connect(_on_character_changed)
	_on_character_changed(PolarityState.selected_character_id)
	AudioEngine6.set_music_active(false)

func _on_hud_camera_rotate(direction: float) -> void:
	cam_yaw += direction * 2.1 * get_process_delta_time()
	camera_rig.rotation.y = cam_yaw

func _reset_camera_yaw() -> void:
	cam_yaw = 0.0
	if camera_rig:
		var tw := create_tween()
		tw.tween_property(camera_rig, "rotation:y", 0.0, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _setup_environment() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#050914")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#38bdf8")
	env.ambient_light_energy = 0.60
	env.fog_enabled = true
	env.fog_light_color = Color("#0c4a6e")
	env.fog_density = 0.011
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-55, 35, 0)
	sun_light.light_color = Color("#fdba74")
	sun_light.light_energy = 1.45
	sun_light.shadow_enabled = true
	add_child(sun_light)

func _setup_particles() -> void:
	fire_particles = CPUParticles3D.new()
	fire_particles.amount = 90
	fire_particles.lifetime = 2.8
	fire_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fire_particles.emission_box_extents = Vector3(11, 0.5, 11)
	fire_particles.direction = Vector3(0, 1, 0)
	fire_particles.gravity = Vector3(0, 1.4, 0)
	fire_particles.initial_velocity_min = 0.5
	fire_particles.initial_velocity_max = 1.6
	var f_mesh := SphereMesh.new()
	f_mesh.radius = 0.06
	f_mesh.height = 0.12
	var f_mat := StandardMaterial3D.new()
	f_mat.albedo_color = Color("#fb923c")
	f_mat.emission_enabled = true
	f_mat.emission = Color("#ea580c")
	f_mat.emission_energy_multiplier = 2.5
	f_mesh.material = f_mat
	fire_particles.mesh = f_mesh
	fire_particles.emitting = false
	add_child(fire_particles)

	ice_particles = CPUParticles3D.new()
	ice_particles.amount = 110
	ice_particles.lifetime = 3.5
	ice_particles.position = Vector3(0, 5.5, 0)
	ice_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ice_particles.emission_box_extents = Vector3(11, 1.0, 11)
	ice_particles.direction = Vector3(0, -1, 0)
	ice_particles.gravity = Vector3(0, -0.8, 0)
	ice_particles.initial_velocity_min = 0.4
	ice_particles.initial_velocity_max = 1.2
	var i_mesh := BoxMesh.new()
	i_mesh.size = Vector3(0.08, 0.08, 0.08)
	var i_mat := StandardMaterial3D.new()
	i_mat.albedo_color = Color("#e0f2fe")
	i_mat.emission_enabled = true
	i_mat.emission = Color("#38bdf8")
	i_mat.emission_energy_multiplier = 2.0
	i_mesh.material = i_mat
	ice_particles.mesh = i_mesh
	ice_particles.emitting = true
	add_child(ice_particles)

func _setup_menu_backdrop() -> void:
	menu_backdrop = Node3D.new()
	add_child(menu_backdrop)

	menu_prism = MeshInstance3D.new()
	var prism_mesh := PrismMesh.new()
	prism_mesh.size = Vector3(2.4, 3.4, 2.4)
	var p_mat := StandardMaterial3D.new()
	p_mat.albedo_color = Color("#38bdf8")
	p_mat.emission_enabled = true
	p_mat.emission = Color("#0284c7")
	p_mat.emission_energy_multiplier = 1.4
	prism_mesh.material = p_mat
	menu_prism.mesh = prism_mesh
	menu_prism.position = Vector3(0, 2.5, 0)
	menu_backdrop.add_child(menu_prism)

func _setup_player() -> void:
	player_body = CharacterBody3D.new()
	player_body.position = Vector3(0, 1.0, 7.0)
	player_body.visible = false
	add_child(player_body)

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.9
	col.shape = cap
	player_body.add_child(col)

	player_visual = Node3D.new()
	player_body.add_child(player_visual)

	hero_suit_mat = StandardMaterial3D.new()
	hero_suit_mat.albedo_color = Color("#312e81")

	hero_accent_mat = StandardMaterial3D.new()
	hero_accent_mat.albedo_color = Color("#a855f7")
	hero_accent_mat.emission_enabled = true
	hero_accent_mat.emission = Color("#a855f7")
	hero_accent_mat.emission_energy_multiplier = 1.3

	hero_hair_mat = StandardMaterial3D.new()
	hero_hair_mat.albedo_color = Color("#451a03")

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color("#fed7aa")

	var boot_mat := StandardMaterial3D.new()
	boot_mat.albedo_color = Color("#0f172a")

	var torso := MeshInstance3D.new()
	var t_mesh := BoxMesh.new()
	t_mesh.size = Vector3(0.56, 0.72, 0.30)
	t_mesh.material = hero_suit_mat
	torso.mesh = t_mesh
	torso.position = Vector3(0, 0.12, 0)
	player_visual.add_child(torso)

	var chest_core := MeshInstance3D.new()
	var cc_mesh := CylinderMesh.new()
	cc_mesh.top_radius = 0.09
	cc_mesh.bottom_radius = 0.09
	cc_mesh.height = 0.05
	cc_mesh.material = hero_accent_mat
	chest_core.mesh = cc_mesh
	chest_core.rotation_degrees = Vector3(90, 0, 0)
	chest_core.position = Vector3(0, 0.24, 0.16)
	player_visual.add_child(chest_core)

	for side in [-1.0, 1.0]:
		var pad := MeshInstance3D.new()
		var p_mesh := SphereMesh.new()
		p_mesh.radius = 0.14
		p_mesh.height = 0.22
		p_mesh.material = hero_accent_mat
		pad.mesh = p_mesh
		pad.position = Vector3(side * 0.34, 0.40, 0)
		player_visual.add_child(pad)

	var head := MeshInstance3D.new()
	var h_mesh := SphereMesh.new()
	h_mesh.radius = 0.24
	h_mesh.height = 0.50
	h_mesh.material = skin_mat
	head.mesh = h_mesh
	head.position = Vector3(0, 0.74, 0)
	player_visual.add_child(head)

	var hair := MeshInstance3D.new()
	var hr_mesh := SphereMesh.new()
	hr_mesh.radius = 0.26
	hr_mesh.height = 0.44
	hr_mesh.material = hero_hair_mat
	hair.mesh = hr_mesh
	hair.position = Vector3(0, 0.82, -0.04)
	player_visual.add_child(hair)

	hero_braid = MeshInstance3D.new()
	var br_mesh := CapsuleMesh.new()
	br_mesh.radius = 0.07
	br_mesh.height = 0.55
	br_mesh.material = hero_hair_mat
	hero_braid.mesh = br_mesh
	hero_braid.position = Vector3(-0.18, 0.48, -0.18)
	hero_braid.rotation_degrees = Vector3(15, 0, -12)
	player_visual.add_child(hero_braid)

	hero_glasses = Node3D.new()
	hero_glasses.position = Vector3(0, 0.75, 0.23)
	for side in [-1.0, 1.0]:
		var rim := MeshInstance3D.new()
		var r_mesh := TorusMesh.new()
		r_mesh.inner_radius = 0.045
		r_mesh.outer_radius = 0.065
		r_mesh.material = boot_mat
		rim.mesh = r_mesh
		rim.rotation_degrees = Vector3(90, 0, 0)
		rim.position = Vector3(side * 0.085, 0, 0)
		hero_glasses.add_child(rim)
	player_visual.add_child(hero_glasses)

	left_arm = MeshInstance3D.new()
	var la_mesh := CapsuleMesh.new()
	la_mesh.radius = 0.09
	la_mesh.height = 0.58
	la_mesh.material = hero_suit_mat
	left_arm.mesh = la_mesh
	left_arm.position = Vector3(-0.38, 0.10, 0)
	player_visual.add_child(left_arm)

	right_arm = MeshInstance3D.new()
	var ra_mesh := CapsuleMesh.new()
	ra_mesh.radius = 0.09
	ra_mesh.height = 0.58
	ra_mesh.material = hero_suit_mat
	right_arm.mesh = ra_mesh
	right_arm.position = Vector3(0.38, 0.10, 0)
	player_visual.add_child(right_arm)

	var band := MeshInstance3D.new()
	var b_mesh := TorusMesh.new()
	b_mesh.inner_radius = 0.08
	b_mesh.outer_radius = 0.13
	wrist_band_mat = StandardMaterial3D.new()
	wrist_band_mat.albedo_color = Color("#ea580c")
	wrist_band_mat.emission_enabled = true
	wrist_band_mat.emission = Color("#ea580c")
	wrist_band_mat.emission_energy_multiplier = 2.4
	b_mesh.material = wrist_band_mat
	band.mesh = b_mesh
	band.position = Vector3(0, -0.14, 0)
	right_arm.add_child(band)

	left_leg = MeshInstance3D.new()
	var ll_mesh := CapsuleMesh.new()
	ll_mesh.radius = 0.11
	ll_mesh.height = 0.66
	ll_mesh.material = boot_mat
	left_leg.mesh = ll_mesh
	left_leg.position = Vector3(-0.15, -0.52, 0)
	player_visual.add_child(left_leg)

	right_leg = MeshInstance3D.new()
	var rl_mesh := CapsuleMesh.new()
	rl_mesh.radius = 0.11
	rl_mesh.height = 0.66
	rl_mesh.material = boot_mat
	right_leg.mesh = rl_mesh
	right_leg.position = Vector3(0.15, -0.52, 0)
	player_visual.add_child(right_leg)

	camera_rig = Node3D.new()
	camera_rig.position = Vector3(0, 1.4, 0)
	player_body.add_child(camera_rig)

	cam = Camera3D.new()
	cam.fov = 56.0
	cam.position = Vector3(0, 9.6, 12.6)
	cam.rotation_degrees = Vector3(-37, 0, 0)
	cam.current = true
	camera_rig.add_child(cam)

func _setup_spark() -> void:
	spark_root = Node3D.new()
	spark_root.position = Vector3(1.5, 0.45, 8.0)
	spark_root.visible = false
	add_child(spark_root)

	var fur_mat := StandardMaterial3D.new()
	fur_mat.albedo_color = Color("#d97706")

	var ear_mat := StandardMaterial3D.new()
	ear_mat.albedo_color = Color("#78350f")

	spark_collar_mat = StandardMaterial3D.new()
	spark_collar_mat.albedo_color = Color("#ea580c")
	spark_collar_mat.emission_enabled = true
	spark_collar_mat.emission = Color("#ea580c")
	spark_collar_mat.emission_energy_multiplier = 2.0

	var body_m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.42, 0.36, 0.68)
	bm.material = fur_mat
	body_m.mesh = bm
	spark_root.add_child(body_m)

	var head_m := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.36, 0.34, 0.38)
	hm.material = fur_mat
	head_m.mesh = hm
	head_m.position = Vector3(0, 0.24, 0.34)
	spark_root.add_child(head_m)

	var collar := MeshInstance3D.new()
	var cm := TorusMesh.new()
	cm.inner_radius = 0.14
	cm.outer_radius = 0.20
	cm.material = spark_collar_mat
	collar.mesh = cm
	collar.rotation_degrees = Vector3(65, 0, 0)
	collar.position = Vector3(0, 0.14, 0.22)
	spark_root.add_child(collar)

	for side in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.08, 0.22, 0.14)
		em.material = ear_mat
		ear.mesh = em
		ear.position = Vector3(side * 0.20, 0.22, 0.32)
		spark_root.add_child(ear)

	for lx in [-0.14, 0.14]:
		for lz in [-0.22, 0.22]:
			var leg := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.05
			lm.bottom_radius = 0.05
			lm.height = 0.28
			lm.material = ear_mat
			leg.mesh = lm
			leg.position = Vector3(lx, -0.26, lz)
			spark_root.add_child(leg)

	spark_tail = MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.03
	tm.bottom_radius = 0.05
	tm.height = 0.30
	tm.material = ear_mat
	spark_tail.mesh = tm
	spark_tail.position = Vector3(0, 0.16, -0.38)
	spark_tail.rotation_degrees = Vector3(-40, 0, 0)
	spark_root.add_child(spark_tail)

	var s_lbl := Label3D.new()
	s_lbl.text = "🐕 ספארק"
	s_lbl.position = Vector3(0, 0.72, 0.2)
	s_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s_lbl.font_size = 34
	s_lbl.outline_size = 6
	spark_root.add_child(s_lbl)

func _point_spark_to_next_target() -> String:
	for obj: Dictionary in interactables:
		var node: Node3D = obj["node"]
		if is_instance_valid(node) and node.visible:
			var t_str: String = str(obj.get("title", ""))
			if t_str.contains("שער") or t_str.contains("יציאה") or t_str.contains("חופש") or t_str.contains("✅"):
				continue
			spark_guide_target = node.global_position
			spark_has_guide_target = true
			return t_str
	spark_has_guide_target = false
	return ""

func _on_character_changed(char_id: String) -> void:
	var c_data := PolarityState.get_selected_character()
	if hero_suit_mat:
		hero_suit_mat.albedo_color = c_data.get("suit_color", Color("#312e81"))
	if hero_accent_mat:
		var acc: Color = c_data.get("accent_color", Color("#a855f7"))
		hero_accent_mat.albedo_color = acc
		hero_accent_mat.emission = acc
	if hero_hair_mat:
		match char_id:
			"sarah":
				hero_hair_mat.albedo_color = Color("#78350f")
			"ariel":
				hero_hair_mat.albedo_color = Color("#0f172a")
			"liam":
				hero_hair_mat.albedo_color = Color("#9a3412")
			"noa":
				hero_hair_mat.albedo_color = Color("#064e3b")
			_:
				hero_hair_mat.albedo_color = Color("#451a03")
	if hero_glasses:
		hero_glasses.visible = (char_id == "noa")
	if hero_braid:
		hero_braid.visible = (char_id == "ariel" or char_id == "sarah")

func _on_start_game_from_menu(stage_num: int) -> void:
	is_in_menu = false
	menu_backdrop.visible = false
	player_body.visible = true
	spark_root.visible = true
	AudioEngine6.set_stage_music(stage_num, PolarityState.is_ice())
	AudioEngine6.set_music_active(true)
	_start_stage(stage_num)

func _start_stage(stage_num: int) -> void:
	has_click_target = false
	spark_has_guide_target = false
	PolarityState.reset_stage_state(stage_num)
	_build_stage_room(stage_num)
	_apply_polarity_visuals(false)
	AudioEngine6.set_stage_music(stage_num, false)
	hud.play_stage_cutscene(stage_num)

func _on_cutscene_finished(stage_num: int) -> void:
	cam.fov = 56.0
	cam.position = Vector3(0, 9.6, 12.6)
	cam.rotation_degrees = Vector3(-37, 0, 0)
	AudioEngine6.set_music_active(true)
	var info: Dictionary = PolarityState.STAGES.get(stage_num, {})
	PolarityState.say("🐕 ספארק & הארכיטקט", "הב הב! " + str(info.get("mission", "חקור את החדר ומצא את הדרך החוצה.")))

func _on_hint_requested() -> void:
	var target_name := _point_spark_to_next_target()
	AudioEngine6.play_keypad_beep(4)
	var guide_note := ""
	if target_name != "":
		guide_note = " (ספארק פונה כעת לעבר: %s)" % target_name
	if current_stage_hint != "":
		PolarityState.say("🐕 ספארק מרחרח ומכוון" + guide_note, "הב הב! " + current_stage_hint)

func _unhandled_input(event: InputEvent) -> void:
	if is_in_menu or hud.main_menu_layer.visible:
		return
	if hud.is_cutscene_playing or puzzles.visible or hud.stage_select_panel.visible or hud.victory_panel.visible:
		return

	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		_reset_camera_yaw()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("shift_polarity"):
		PolarityState.toggle_polarity()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_hint"):
		_on_hint_requested()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("interact"):
		_interact_with_nearest()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_mouse_click(event.position)

func _get_camera_turn_input() -> float:
	var turn := 0.0
	if InputMap.has_action("cam_left") or InputMap.has_action("cam_right"):
		turn += Input.get_axis("cam_right", "cam_left")

	if Input.is_key_pressed(KEY_BRACKETLEFT):
		turn += 1.0
	if Input.is_key_pressed(KEY_BRACKETRIGHT):
		turn -= 1.0

	var joy_rx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	if absf(joy_rx) > 0.15:
		turn -= joy_rx

	var joy_lx := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	if absf(joy_lx) > 0.25 and Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() < 0.15:
		turn -= joy_lx * 0.75

	if Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT):
		turn += 1.0
	if Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT):
		turn -= 1.0

	return clampf(turn, -1.5, 1.5)

func _handle_mouse_click(screen_pos: Vector2) -> void:
	var from := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 90.0)
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var hit_pos: Vector3 = hit["position"]

		if is_instance_valid(spark_root) and spark_root.visible:
			var d_spark := Vector2(hit_pos.x, hit_pos.z).distance_to(Vector2(spark_root.global_position.x, spark_root.global_position.z))
			if d_spark < 1.5:
				_interact_with_spark()
				return

		click_target = Vector3(hit_pos.x, player_body.position.y, hit_pos.z)
		has_click_target = true

		for obj: Dictionary in interactables:
			var node: Node3D = obj["node"]
			if is_instance_valid(node) and node.visible:
				var d := Vector2(hit_pos.x, hit_pos.z).distance_to(Vector2(node.global_position.x, node.global_position.z))
				if d < 2.3 and player_body.global_position.distance_to(node.global_position) < 5.2:
					has_click_target = false
					_execute_verb_on(obj)
					return

func _interact_with_spark() -> void:
	var verb := hud.active_verb
	AudioEngine6.play_keypad_beep(3)
	match verb:
		"LOOK":
			PolarityState.say("👁️ בחינה: ספארק", "זהו ספארק, הכלב הנאמן שלך! הקולר שלו זוהר באנרגיית אש וקרח ומגיב למעברים בין הממדים.")
		"TAKE":
			PolarityState.say("✋ ספארק", "ליטפת את ספארק! הוא מכשכש בזנב ומוכן לעזור לך לפתור את החדר.")
		"USE":
			PolarityState.say("🔧 שימוש על ספארק", "ספארק מרחרח את החפץ בסקרנות, אבל מעדיף שתשתמש בו על מנעול או שער!")
		_:
			_on_hint_requested()

func _execute_verb_on(obj: Dictionary) -> void:
	var verb := hud.active_verb
	var title_txt: String = str(obj.get("title", "אובייקט"))
	var look_desc: String = str(obj.get("look_desc", ""))

	if verb == "LOOK" and look_desc != "":
		PolarityState.say("👁️ בחינה: " + title_txt, look_desc)
		return

	if verb == "TALK" and not title_txt.contains("ספארק"):
		PolarityState.say("💬 דיבור עם " + title_txt, "האובייקט דומם ואינו עונה. נסה '👁️ בחן', '✋ קח / הפעל' או לדבר עם ספארק 🐕!")
		return

	var cb: Callable = obj.get("callback", Callable())
	if cb.is_valid():
		cb.call()

func _physics_process(delta: float) -> void:
	if is_in_menu or hud.main_menu_layer.visible:
		if menu_prism:
			menu_prism.rotate_y(delta * 0.9)
		return

	if hud.is_cutscene_playing:
		cam_yaw += delta * 0.55
		camera_rig.rotation.y = cam_yaw
		cam.position = Vector3(0, 6.2, 13.0)
		cam.rotation_degrees = Vector3(-24, 0, 0)
		return

	if puzzles.visible or hud.stage_select_panel.visible or hud.victory_panel.visible:
		return

	var cam_turn := _get_camera_turn_input()
	if absf(cam_turn) > 0.02:
		cam_yaw += cam_turn * 2.1 * delta
		camera_rig.rotation.y = cam_yaw

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input_dir.length() > 0.1:
		has_click_target = false
		var yaw_basis := Basis(Vector3.UP, cam_yaw)
		var move_vec := (yaw_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		player_body.velocity.x = move_vec.x * 6.8
		player_body.velocity.z = move_vec.z * 6.8
		player_visual.rotation.y = atan2(move_vec.x, move_vec.z)
	elif has_click_target:
		var to_target := click_target - player_body.position
		to_target.y = 0
		if to_target.length() > 0.35:
			var move_vec := to_target.normalized()
			player_body.velocity.x = move_vec.x * 6.8
			player_body.velocity.z = move_vec.z * 6.8
			player_visual.rotation.y = atan2(move_vec.x, move_vec.z)
		else:
			has_click_target = false
			player_body.velocity = Vector3.ZERO
	else:
		player_body.velocity.x = move_toward(player_body.velocity.x, 0, 25.0 * delta)
		player_body.velocity.z = move_toward(player_body.velocity.z, 0, 25.0 * delta)

	var horiz_speed := Vector2(player_body.velocity.x, player_body.velocity.z).length()
	if horiz_speed > 0.3:
		walk_phase += delta * 11.0
		var swing := sin(walk_phase) * 0.45
		left_leg.rotation.x = swing
		right_leg.rotation.x = -swing
		left_arm.rotation.x = -swing * 0.8
		right_arm.rotation.x = swing * 0.8
	else:
		left_leg.rotation.x = move_toward(left_leg.rotation.x, 0.0, 8.0 * delta)
		right_leg.rotation.x = move_toward(right_leg.rotation.x, 0.0, 8.0 * delta)
		left_arm.rotation.x = move_toward(left_arm.rotation.x, 0.0, 8.0 * delta)
		right_arm.rotation.x = move_toward(right_arm.rotation.x, 0.0, 8.0 * delta)

	if not player_body.is_on_floor():
		player_body.velocity.y -= 18.0 * delta
	player_body.move_and_slide()

	if is_instance_valid(spark_root) and spark_root.visible:
		spark_bob_phase += delta * 9.0
		if spark_tail:
			spark_tail.rotation.z = sin(spark_bob_phase * 1.6) * 0.45
		var desired := player_body.position + Vector3(1.4, -0.55, 1.2)
		var to_s := desired - spark_root.position
		to_s.y = 0
		if to_s.length() > 0.35:
			spark_root.position += to_s.normalized() * minf(to_s.length(), 6.2 * delta)
			spark_root.rotation.y = atan2(to_s.x, to_s.z)
			spark_root.position.y = 0.45 + absf(sin(spark_bob_phase)) * 0.08
		else:
			spark_root.position.y = 0.45
			if spark_has_guide_target:
				var to_guide := spark_guide_target - spark_root.position
				to_guide.y = 0
				if to_guide.length() > 0.2:
					spark_root.rotation.y = atan2(to_guide.x, to_guide.z)

func _interact_with_nearest() -> void:
	var best_obj: Dictionary = {}
	var best_dist: float = 4.2
	for obj: Dictionary in interactables:
		var node: Node3D = obj["node"]
		if not is_instance_valid(node) or not node.visible:
			continue
		var d := player_body.global_position.distance_to(node.global_position)
		if d < best_dist:
			best_dist = d
			best_obj = obj
	if not best_obj.is_empty():
		_execute_verb_on(best_obj)
	elif is_instance_valid(spark_root) and player_body.global_position.distance_to(spark_root.global_position) < 3.5:
		_interact_with_spark()

# ==============================================================================
# חיווי ויזואלי למנגנונים שהופעלו + התמוססות/שקיעה חלקה של מחיצות
# ==============================================================================
func _mark_mechanism_active(mech_id: String, base_title: String) -> void:
	var info: Dictionary = mechanism_visuals.get(mech_id, {})
	if info.is_empty():
		return
	var mat: StandardMaterial3D = info.get("mat", null)
	var ring: MeshInstance3D = info.get("ring", null)
	var lbl: Label3D = info.get("lbl", null)
	var mesh_inst: MeshInstance3D = info.get("mesh", null)

	if mat:
		mat.albedo_color = Color("#22c55e")
		mat.emission = Color("#22c55e")
		mat.emission_energy_multiplier = 2.0
	if ring:
		ring.visible = true
		var r_mat := StandardMaterial3D.new()
		r_mat.albedo_color = Color("#22c55e")
		r_mat.emission_enabled = true
		r_mat.emission = Color("#22c55e")
		r_mat.emission_energy_multiplier = 2.2
		ring.material_override = r_mat
	if lbl and not lbl.text.begins_with("✅ "):
		lbl.text = "✅ " + base_title
	if mesh_inst:
		var tw := create_tween()
		tw.tween_property(mesh_inst, "scale", Vector3(1.22, 0.75, 1.22), 0.14).set_trans(Tween.TRANS_SINE)
		tw.tween_property(mesh_inst, "scale", Vector3(1.0, 1.0, 1.0), 0.22).set_trans(Tween.TRANS_BOUNCE)

func _apply_polarity_visuals(is_ice: bool) -> void:
	var env := world_env.environment
	fire_particles.emitting = not is_ice
	ice_particles.emitting = is_ice
	AudioEngine6.set_stage_music(PolarityState.current_stage, is_ice)

	if is_ice:
		env.background_color = Color("#04111f")
		env.ambient_light_color = Color("#38bdf8")
		env.fog_light_color = Color("#0c4a6e")
		sun_light.light_color = Color("#bae6fd")
		if wrist_band_mat:
			wrist_band_mat.albedo_color = Color("#38bdf8")
			wrist_band_mat.emission = Color("#38bdf8")
		if spark_collar_mat:
			spark_collar_mat.albedo_color = Color("#38bdf8")
			spark_collar_mat.emission = Color("#38bdf8")
	else:
		env.background_color = Color("#160704")
		env.ambient_light_color = Color("#fb923c")
		env.fog_light_color = Color("#451a03")
		sun_light.light_color = Color("#fed7aa")
		if wrist_band_mat:
			wrist_band_mat.albedo_color = Color("#ea580c")
			wrist_band_mat.emission = Color("#ea580c")
		if spark_collar_mat:
			spark_collar_mat.albedo_color = Color("#ea580c")
			spark_collar_mat.emission = Color("#ea580c")

	for entry: Dictionary in polarity_nodes:
		var node: Node3D = entry["node"]
		var mode: String = entry["mode"]
		if not is_instance_valid(node):
			continue
		var should_show := (mode == "ICE_ONLY" and is_ice) or (mode == "FIRE_ONLY" and not is_ice)
		var col_shape: CollisionShape3D = entry.get("collision", null)
		var mesh_inst: MeshInstance3D = entry.get("mesh", null)
		var base_y: float = entry.get("base_y", node.position.y)

		if col_shape:
			col_shape.disabled = not should_show

		if should_show:
			node.visible = true
			node.position.y = base_y - 1.4
			if mesh_inst:
				mesh_inst.scale = Vector3(1.0, 0.2, 1.0)
			var tw_in := create_tween()
			tw_in.tween_property(node, "position:y", base_y, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			if mesh_inst:
				tw_in.parallel().tween_property(mesh_inst, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		else:
			if node.visible:
				var tw_out := create_tween()
				tw_out.tween_property(node, "position:y", base_y - 1.5, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
				if mesh_inst:
					tw_out.parallel().tween_property(mesh_inst, "scale", Vector3(1.0, 0.12, 1.0), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
				tw_out.tween_callback(func():
					if is_instance_valid(node) and not should_show:
						node.visible = false
						node.position.y = base_y
						if mesh_inst:
							mesh_inst.scale = Vector3.ONE
				)
			else:
				node.visible = false
				node.position.y = base_y
				if mesh_inst:
					mesh_inst.scale = Vector3.ONE

# ==============================================================================
# בניית כל 10 חדרי אחוזת המראות (שלבים 1 עד 10 מלאים)
# ==============================================================================
func _build_stage_room(stage_num: int) -> void:
	if room_root and is_instance_valid(room_root):
		room_root.queue_free()
	interactables.clear()
	polarity_nodes.clear()
	mechanism_visuals.clear()

	room_root = Node3D.new()
	add_child(room_root)

	player_body.position = Vector3(0, 1.0, 7.5)
	if is_instance_valid(spark_root):
		spark_root.position = Vector3(1.5, 0.45, 8.2)
	cam_yaw = 0.0
	camera_rig.rotation.y = 0.0

	_create_box(Vector3(0, -0.25, 0), Vector3(24, 0.5, 24), Color("#1e293b"), "ALL", true)
	_create_box(Vector3(0, 2.5, -12), Vector3(24, 5, 0.6), Color("#0f172a"), "ALL", true)
	_create_box(Vector3(0, 2.5, 12), Vector3(24, 5, 0.6), Color("#0f172a"), "ALL", true)
	_create_box(Vector3(-12, 2.5, 0), Vector3(0.6, 5, 24), Color("#0f172a"), "ALL", true)
	_create_box(Vector3(12, 2.5, 0), Vector3(0.6, 5, 24), Color("#0f172a"), "ALL", true)

	match stage_num:
		1:
			_build_stage_1()
		2:
			_build_stage_2()
		3:
			_build_stage_3()
		4:
			_build_stage_4()
		5:
			_build_stage_5()
		6:
			_build_stage_6()
		7:
			_build_stage_7()
		8:
			_build_stage_8()
		9:
			_build_stage_9()
		10:
			_build_stage_10()

func _build_stage_1() -> void:
	current_stage_hint = "הפוך את החדר לממד הקרח (Q או RB) כדי להקפיא את קיר האש ולקרוא את הלוח הכחול. לאחר מכן הזן 4826 בכספת והשתמש במפתח על השער."
	_create_box(Vector3(4.5, 1.5, 1.5), Vector3(5.0, 3.0, 0.6), Color("#ea580c"), "FIRE_ONLY", true)
	_create_box(Vector3(0.0, 0.08, -2.5), Vector3(3.2, 0.2, 5.0), Color("#38bdf8"), "ICE_ONLY", true)

	_add_interactable(Vector3(-6.0, 1.2, 3.0), Color("#f97316"), "🔥 כתובת הלהבה", "ALL", func():
		PolarityState.record_clue("ספרות האש", "על הלוח הלוהט חרוטות שתי הספרות הראשונות: 4 - 8", "FIRE")
		PolarityState.say("כתובת הלהבה", "חרוט באש על הקיר: 'ראשית הקוד היא 48. המשכו קפוא מעבר לחומת האש.'")
	, "לוח אבן עתיק שעליו חרוטות ספרות זוהרות באש.")

	_add_interactable(Vector3(6.5, 1.2, -1.5), Color("#0ea5e9"), "❄️ לוח הכפור", "ICE_ONLY", func():
		PolarityState.record_clue("ספרות הכפור", "בתוך הקרח זוהרות שתי הספרות האחרונות: 2 - 6", "ICE")
		PolarityState.say("לוח הכפור", "קפוא בתוך הגביש: 'סיום הקוד הוא 26. הקוד המלא לכספת הוא 4826.'")
	, "גביש קרח שקוף שבתוכו נראות בבירור שתי ספרות.")

	_add_interactable(Vector3(-5.5, 1.2, -5.0), Color("#facc15"), "🔐 כספת המבואה", "ALL", func():
		if PolarityState.stage_flags.get("s1_unlocked", false):
			PolarityState.say("כספת המבואה", "הכספת כבר פתוחה! מפתח המבואה נמצא בתיק החפצים שלך.")
		else:
			puzzles.open_numeric_lock("s1_vault", "🔐 כספת מבואת הלהבה והכפור", "הזן את קוד 4 הספרות שנמצא בין שתי המציאויות", "4826")
	, "כספת פלדה כבדה עם לוח מקשים דיגיטלי בן 4 ספרות.", "s1_vault")

	_add_interactable(Vector3(0.0, 1.6, -10.8), Color("#22c55e"), "🚪 שער היציאה", "ALL", func():
		if PolarityState.has_item("master_key_1"):
			if hud.active_verb == "USE" and PolarityState.selected_item_id == "master_key_1":
				hud.show_stage_victory()
			else:
				PolarityState.say("שער היציאה", "יש לך את 🗝️ מפתח המבואה! בחר אותו בתיק החפצים ולחץ '🔧 השתמש ב...' על השער (או לחץ שוב כעת).")
				PolarityState.select_item("master_key_1")
				hud._set_active_verb("USE")
		else:
			PolarityState.say("שער היציאה", "השער נעול במנעול מפתח. עליך לפצח את הכספת ולקחת את מפתח היציאה.")
	, "שער היציאה הכבד של מבואת אחוזת המראות. יש בו חור מנעול מוזהב.")

func _build_stage_2() -> void:
	current_stage_hint = "מצא שני סמלים באש ושניים בקרח, והזן את הרצף המלא (להבה, כפור, מנסרה, אנרגיה) בעמוד המרכזי."
	_add_interactable(Vector3(-6.5, 1.2, 4.0), Color("#ea580c"), "🔥 מגילת החום", "FIRE_ONLY", func():
		PolarityState.record_clue("רצף 1-2 (אש)", "הסמל הראשון הוא 🔥 להבה, והשני הוא ❄️ כפור", "FIRE")
		PolarityState.say("מגילת החום", "רשום בדיו אדומה: 'צעד ראשון: 🔥 להבה. צעד שני: ❄️ כפור.'")
	)
	_add_interactable(Vector3(6.5, 1.2, 4.0), Color("#38bdf8"), "❄️ לוח הארכיון הקפוא", "ICE_ONLY", func():
		PolarityState.record_clue("רצף 3-4 (קרח)", "הסמל השלישי הוא 💎 מנסרה, והרביעי הוא ⚡ אנרגיה", "ICE")
		PolarityState.say("לוח הארכיון הקפוא", "חרוט בכפור: 'צעד שלישי: 💎 מנסרה. צעד רביעי: ⚡ אנרגיה.'")
	)
	_add_interactable(Vector3(0.0, 1.3, -4.0), Color("#a855f7"), "🔮 מנעול הסמלים", "ALL", func():
		if PolarityState.stage_flags.get("s2_unlocked", false):
			PolarityState.say("מנעול הסמלים", "המנעול כבר פוצח! דלת הספרייה פתוחה.")
		else:
			var seq: Array[String] = ["FIRE", "ICE", "PRISM", "SUN"]
			puzzles.open_color_sequence_lock("s2_symbols", "🔮 מנעול הארכיון התרמי", "בחר את 4 הסמלים לפי הסדר המפוצל", seq)
	, "", "s2_symbols")
	_add_interactable(Vector3(0.0, 1.6, -10.8), Color("#22c55e"), "🚪 יציאה מהספרייה", "ALL", func():
		if PolarityState.stage_flags.get("s2_unlocked", false):
			hud.show_stage_victory()
		else:
			PolarityState.say("יציאה מהספרייה", "דלת הספרייה חסומה עד שתזין את רצף 4 הסמלים.")
	)

func _build_stage_3() -> void:
	current_stage_hint = "עבור לממד האש והפשר את כל 3 שסתומי הקרח בחדר. לאחר מכן בדוק את השעון המרכזי (הקוד הוא 7391)."
	var valve_positions: Array[Vector3] = [Vector3(-7, 1.2, 2), Vector3(7, 1.2, 2), Vector3(-7, 1.2, -5)]
	for idx in range(3):
		var v_id := "valve_" + str(idx + 1)
		var v_title := "🧊 שסתום קפוא #" + str(idx + 1)
		_add_interactable(valve_positions[idx], Color("#0284c7"), v_title, "ALL", func():
			if PolarityState.is_ice():
				PolarityState.say("שסתום קפוא", "השסתום קפוא לגמרי! עבור לממד האש כדי להפשיר אותו.")
			else:
				PolarityState.stage_flags[v_id] = true
				_mark_mechanism_active(v_id, v_title)
				AudioEngine6.play_keypad_beep(idx + 1)
				var count := 0
				for k in ["valve_1", "valve_2", "valve_3"]:
					if PolarityState.stage_flags.get(k, false):
						count += 1
				PolarityState.record_clue("שסתומי קיטור", "הופשרו %d מתוך 3 שסתומים" % count, "FIRE")
				PolarityState.say("מערכת הקיטור", "הפשרת שסתום! (%d/3 הופשרו). כשהלחץ יגיע ל-3, השעון המרכזי יחשוף את הקוד." % count)
		, "", v_id)

	_add_interactable(Vector3(0, 1.4, -2), Color("#f59e0b"), "🕰️ שעון הלחץ המרכזי", "ALL", func():
		var ready_count := 0
		for k in ["valve_1", "valve_2", "valve_3"]:
			if PolarityState.stage_flags.get(k, false):
				ready_count += 1
		if ready_count < 3:
			PolarityState.say("שעון הלחץ", "המחוגים תקועים! חסרים עוד %d שסתומים להפשרה." % (3 - ready_count))
		else:
			_mark_mechanism_active("s3_clock_hub", "🕰️ שעון הלחץ המרכזי")
			PolarityState.record_clue("קוד השעון", "מחוגי השעון נעצרו על הספרות: 7 - 3 - 9 - 1", "FIRE")
			PolarityState.say("שעון הלחץ", "הלחץ שוחרר! המחוגים מצביעים על הקוד: 7391.")
	, "", "s3_clock_hub")

	_add_interactable(Vector3(0, 1.5, -10.8), Color("#22c55e"), "🔐 שער מגדל השעונים", "ALL", func():
		puzzles.open_numeric_lock("s3_clock", "🔐 מנעול מגדל השעונים", "הזן את קוד 4 הספרות של שעון הלחץ", "7391")
	)

func _build_stage_4() -> void:
	current_stage_hint = "עבור בזיגזג בין האש לקרח כדי לחצות את המחיצות ולאסוף את 4 רסיסי הרצף (אנרגיה, להבה, כפור, מנסרה)."
	_create_box(Vector3(-3.5, 1.5, 3.5), Vector3(14, 3, 0.5), Color("#ea580c"), "FIRE_ONLY", true)
	_create_box(Vector3(3.5, 1.5, -1.0), Vector3(14, 3, 0.5), Color("#38bdf8"), "ICE_ONLY", true)

	_add_interactable(Vector3(-8, 1.2, 5.5), Color("#ca8a04"), "🪞 רסיס מראה א'", "ALL", func():
		_mark_mechanism_active("m4_a", "🪞 רסיס מראה א'")
		PolarityState.record_clue("רסיס א'", "מיקום 1 ברצף: ⚡ אנרגיה", "FIRE")
		PolarityState.say("רסיס מראה א'", "השתקפות ראשונה: ⚡ אנרגיה.")
	, "", "m4_a")
	_add_interactable(Vector3(8, 1.2, 1.2), Color("#ea580c"), "🪞 רסיס מראה ב'", "FIRE_ONLY", func():
		_mark_mechanism_active("m4_b", "🪞 רסיס מראה ב'")
		PolarityState.record_clue("רסיס ב'", "מיקום 2 ברצף: 🔥 להבה", "FIRE")
		PolarityState.say("רסיס מראה ב'", "השתקפות שנייה: 🔥 להבה.")
	, "", "m4_b")
	_add_interactable(Vector3(-8, 1.2, -3.5), Color("#0284c7"), "🪞 רסיס מראה ג'", "ICE_ONLY", func():
		_mark_mechanism_active("m4_c", "🪞 רסיס מראה ג'")
		PolarityState.record_clue("רסיס ג'", "מיקום 3 ברצף: ❄️ כפור", "ICE")
		PolarityState.say("רסיס מראה ג'", "השתקפות שלישית: ❄️ כפור.")
	, "", "m4_c")
	_add_interactable(Vector3(8, 1.2, -6.5), Color("#9333ea"), "🪞 רסיס מראה ד'", "ALL", func():
		_mark_mechanism_active("m4_d", "🪞 רסיס מראה ד'")
		PolarityState.record_clue("רסיס ד'", "מיקום 4 ברצף: 💎 מנסרה", "ICE")
		PolarityState.say("רסיס מראה ד'", "השתקפות רביעית: 💎 מנסרה.")
	, "", "m4_d")
	_add_interactable(Vector3(0, 1.5, -10.8), Color("#22c55e"), "🔮 מראת היציאה", "ALL", func():
		var seq: Array[String] = ["SUN", "FIRE", "ICE", "PRISM"]
		puzzles.open_color_sequence_lock("s4_mirrors", "🔮 מנעול גלריית המראות", "סדר את 4 השתקפויות המראה", seq)
	)

func _build_stage_5() -> void:
	current_stage_hint = "בדוק את הטמפרטורה של המכלים בשני הממדים כדי להרכיב את הקוד 6159."
	_add_interactable(Vector3(-6, 1.2, 2), Color("#ea580c"), "🧪 מכל אלפא", "FIRE_ONLY", func():
		_mark_mechanism_active("s5_alpha", "🧪 מכל אלפא")
		PolarityState.record_clue("מכל אלפא (חם)", "במצב רתיחה המכל מציג: 61", "FIRE")
		PolarityState.say("מכל אלפא", "מד החום מראה: 61 מעלות קוטביות.")
	, "", "s5_alpha")
	_add_interactable(Vector3(6, 1.2, 2), Color("#38bdf8"), "🧪 מכל בטא", "ICE_ONLY", func():
		_mark_mechanism_active("s5_beta", "🧪 מכל בטא")
		PolarityState.record_clue("מכל בטא (קר)", "במצב קיפאון המכל מציג: 59", "ICE")
		PolarityState.say("מכל בטא", "מד הקור מראה: 59 מעלות מתחת לאפס.")
	, "", "s5_beta")
	_add_interactable(Vector3(0, 1.5, -10.8), Color("#22c55e"), "🔐 מסוף המעבדה", "ALL", func():
		puzzles.open_numeric_lock("s5_lab", "🔐 מסוף מעבדת מצבי הצבירה", "הזן את קוד התגובה (אלפא + בטא)", "6159")
	)

func _build_stage_6() -> void:
	current_stage_hint = "הקפא את קיר האש השמאלי כדי לבדוק את כור ההיתוך (84), ואז עבור לאש כדי להמיס את קיר הקרח הימני ולבדוק את תא הקירור (19). הקוד: 8419."
	_create_box(Vector3(-5.5, 1.5, 1.0), Vector3(6.5, 3.2, 0.6), Color("#ea580c"), "FIRE_ONLY", true)
	_create_box(Vector3(5.5, 1.5, 1.0), Vector3(6.5, 3.2, 0.6), Color("#38bdf8"), "ICE_ONLY", true)

	_add_interactable(Vector3(-6.5, 1.2, -3.5), Color("#f97316"), "🔥 כור היתוך הזכוכית", "ALL", func():
		_mark_mechanism_active("s6_melt", "🔥 כור היתוך הזכוכית")
		PolarityState.record_clue("כור ההיתוך", "מד הלחץ בכור ההיתוך מראה: 84", "FIRE")
		PolarityState.say("כור ההיתוך", "הזכוכית הותכה בטמפרטורה של 840 מעלות — שתי הספרות הראשונות הן 84.")
	, "", "s6_melt")
	_add_interactable(Vector3(6.5, 1.2, -3.5), Color("#0ea5e9"), "❄️ תא הקירור המהיר", "ALL", func():
		_mark_mechanism_active("s6_cool", "❄️ תא הקירור המהיר")
		PolarityState.record_clue("תא הקירור", "מד הקירור מציג את הספרות: 19", "ICE")
		PolarityState.say("תא הקירור", "הזכוכית התגבשה בשלמות! שתי הספרות האחרונות הן 19.")
	, "", "s6_cool")
	_add_interactable(Vector3(0.0, 1.5, -10.8), Color("#22c55e"), "🔐 כספת הכבשן", "ALL", func():
		puzzles.open_numeric_lock("s6_kiln", "🔐 מנעול כבשן הזכוכית", "הזן את קוד החישול (כור + קירור)", "8419")
	)

func _build_stage_7() -> void:
	current_stage_hint = "עבור לממד הקרח והפעל את כל 3 גבישי התהודה בחדר. לאחר מכן בדוק את פודיום הבדולח המרכזי (מנסרה, כפור, אנרגיה, להבה)."
	_create_box(Vector3(0.0, 1.5, 0.0), Vector3(11.0, 3.0, 0.6), Color("#ea580c"), "FIRE_ONLY", true)

	var crystal_positions: Array[Vector3] = [Vector3(-7.5, 1.2, 4.5), Vector3(7.5, 1.2, 4.5), Vector3(0.0, 1.2, -4.5)]
	for idx in range(3):
		var c_id := "crystal_" + str(idx + 1)
		var c_title := "💎 גביש תהודה #" + str(idx + 1)
		_add_interactable(crystal_positions[idx], Color("#38bdf8"), c_title, "ALL", func():
			if not PolarityState.is_ice():
				PolarityState.say("גביש תהודה", "החום מעמעם את הגביש! עבור לממד הקרח (Q / RB) כדי להטעין אותו.")
			else:
				PolarityState.stage_flags[c_id] = true
				_mark_mechanism_active(c_id, c_title)
				AudioEngine6.play_keypad_beep(idx + 2)
				var charged := 0
				for k in ["crystal_1", "crystal_2", "crystal_3"]:
					if PolarityState.stage_flags.get(k, false):
						charged += 1
				PolarityState.record_clue("טעינת גבישים", "נטענו %d מתוך 3 גבישי כפור" % charged, "ICE")
				PolarityState.say("גביש תהודה", "הגביש מנגן בתדר קוטבי! (%d/3 גבישים פעילים)." % charged)
		, "", c_id)

	_add_interactable(Vector3(0.0, 1.3, -1.8), Color("#a855f7"), "🔮 פודיום הבדולח", "ALL", func():
		var charged := 0
		for k in ["crystal_1", "crystal_2", "crystal_3"]:
			if PolarityState.stage_flags.get(k, false):
				charged += 1
		if charged < 3:
			PolarityState.say("פודיום הבדולח", "הפודיום כבוי. עליך להטעין עוד %d גבישים בממד הקרח." % (3 - charged))
		else:
			_mark_mechanism_active("s7_podium", "🔮 פודיום הבדולח")
			PolarityState.record_clue("הרמוניית הגבישים", "הרצף שהוקרן: 💎 מנסרה ➔ ❄️ כפור ➔ ⚡ אנרגיה ➔ 🔥 להבה", "ICE")
			PolarityState.say("פודיום הבדולח", "קרן אור חושפת את הרצף המלא: 💎 מנסרה, ❄️ כפור, ⚡ אנרגיה, 🔥 להבה!")
	, "", "s7_podium")

	_add_interactable(Vector3(0.0, 1.6, -10.8), Color("#22c55e"), "🚪 שער אולם הגבישים", "ALL", func():
		var seq: Array[String] = ["PRISM", "ICE", "SUN", "FIRE"]
		puzzles.open_color_sequence_lock("s7_crystals", "🔮 מנעול אולם הגבישים", "הזן את רצף 4 האלמנטים של פודיום הבדולח", seq)
	)

func _build_stage_8() -> void:
	current_stage_hint = "נווט במבוך על ידי החלפה מתמדת בין אש לקרח: קרא את 4 עמדות התצפית לפי הסדר לקבלת הקוד 5072."
	_create_box(Vector3(-4.0, 1.5, 4.5), Vector3(13.0, 3.0, 0.5), Color("#ea580c"), "FIRE_ONLY", true)
	_create_box(Vector3(4.0, 1.5, 0.5), Vector3(13.0, 3.0, 0.5), Color("#38bdf8"), "ICE_ONLY", true)
	_create_box(Vector3(-4.0, 1.5, -3.5), Vector3(13.0, 3.0, 0.5), Color("#ea580c"), "FIRE_ONLY", true)

	_add_interactable(Vector3(-8.5, 1.2, 6.2), Color("#f97316"), "🕯️ עמדת צל א'", "ALL", func():
		_mark_mechanism_active("s8_a", "🕯️ עמדת צל א'")
		PolarityState.record_clue("ספרה 1 (צל א')", "הספרה הראשונה במבוך היא: 5", "FIRE")
		PolarityState.say("עמדת צל א'", "חרוט על העמוד: 'הספרה הראשונה היא 5.'")
	, "", "s8_a")
	_add_interactable(Vector3(8.5, 1.2, 2.5), Color("#0ea5e9"), "❄️ עמדת צל ב'", "ICE_ONLY", func():
		_mark_mechanism_active("s8_b", "❄️ עמדת צל ב'")
		PolarityState.record_clue("ספרה 2 (צל ב')", "הספרה השנייה במבוך היא: 0", "ICE")
		PolarityState.say("עמדת צל ב'", "זוהר בכפור: 'הספרה השנייה היא 0.'")
	, "", "s8_b")
	_add_interactable(Vector3(-8.5, 1.2, -1.5), Color("#ea580c"), "🔥 עמדת צל ג'", "FIRE_ONLY", func():
		_mark_mechanism_active("s8_c", "🔥 עמדת צל ג'")
		PolarityState.record_clue("ספרה 3 (צל ג')", "הספרה השלישית במבוך היא: 7", "FIRE")
		PolarityState.say("עמדת צל ג'", "בוער באש: 'הספרה השלישית היא 7.'")
	, "", "s8_c")
	_add_interactable(Vector3(8.5, 1.2, -5.8), Color("#38bdf8"), "💎 עמדת צל ד'", "ALL", func():
		_mark_mechanism_active("s8_d", "💎 עמדת צל ד'")
		PolarityState.record_clue("ספרה 4 (צל ד')", "הספרה הרביעית במבוך היא: 2 (קוד מלא: 5072)", "ICE")
		PolarityState.say("עמדת צל ד'", "הספרה הרביעית היא 2! הקוד המלא לשער היציאה הוא 5072.")
	, "", "s8_d")
	_add_interactable(Vector3(0.0, 1.6, -10.8), Color("#22c55e"), "🔐 שער היציאה מהמבוך", "ALL", func():
		puzzles.open_numeric_lock("s8_maze", "🔐 מנעול מבוך הצללים התרמי", "הזן את קוד 4 הספרות שנאסף במבוך", "5072")
	)

func _build_stage_9() -> void:
	current_stage_hint = "הפעל 2 מוטות חום באש ו-2 מוטות קירור בקרח כדי לאזן את הכור המרכזי (רצף: להבה, אנרגיה, כפור, מנסרה)."
	_add_interactable(Vector3(-7.0, 1.2, 3.5), Color("#ea580c"), "🔥 מוט חום אלפא", "FIRE_ONLY", func():
		PolarityState.stage_flags["rod_fire_1"] = true
		_mark_mechanism_active("rod_fire_1", "🔥 מוט חום אלפא")
		AudioEngine6.play_keypad_beep(1)
		_check_stage_9_rods("מוט חום אלפא הופעל!")
	, "", "rod_fire_1")
	_add_interactable(Vector3(-7.0, 1.2, -3.5), Color("#f97316"), "🔥 מוט חום בטא", "FIRE_ONLY", func():
		PolarityState.stage_flags["rod_fire_2"] = true
		_mark_mechanism_active("rod_fire_2", "🔥 מוט חום בטא")
		AudioEngine6.play_keypad_beep(2)
		_check_stage_9_rods("מוט חום בטא הופעל!")
	, "", "rod_fire_2")
	_add_interactable(Vector3(7.0, 1.2, 3.5), Color("#38bdf8"), "❄️ מוט קירור גמא", "ICE_ONLY", func():
		PolarityState.stage_flags["rod_ice_1"] = true
		_mark_mechanism_active("rod_ice_1", "❄️ מוט קירור גמא")
		AudioEngine6.play_keypad_beep(3)
		_check_stage_9_rods("מוט קירור גמא הופעל!")
	, "", "rod_ice_1")
	_add_interactable(Vector3(7.0, 1.2, -3.5), Color("#0284c7"), "❄️ מוט קירור דלתא", "ICE_ONLY", func():
		PolarityState.stage_flags["rod_ice_2"] = true
		_mark_mechanism_active("rod_ice_2", "❄️ מוט קירור דלתא")
		AudioEngine6.play_keypad_beep(4)
		_check_stage_9_rods("מוט קירור דלתא הופעל!")
	, "", "rod_ice_2")

	_add_interactable(Vector3(0.0, 1.4, -1.5), Color("#facc15"), "⚛️ ליבת כור האיזון", "ALL", func():
		var active := _count_stage_9_rods()
		if active < 4:
			PolarityState.say("ליבת הכור", "הכור לא מאוזן! הופעלו %d מתוך 4 מוטות (2 באש ו-2 בקרח)." % active)
		else:
			_mark_mechanism_active("s9_core_hub", "⚛️ ליבת כור האיזון")
			PolarityState.record_clue("רצף יציבות הכור", "האיזון הושג: 🔥 להבה ➔ ⚡ אנרגיה ➔ ❄️ כפור ➔ 💎 מנסרה", "FIRE")
			PolarityState.say("ליבת הכור", "הכור מאוזן לחלוטין! הזן בשער היציאה: 🔥 להבה, ⚡ אנרגיה, ❄️ כפור, 💎 מנסרה.")
	, "", "s9_core_hub")

	_add_interactable(Vector3(0.0, 1.6, -10.8), Color("#22c55e"), "🚪 שער יציאת הכור", "ALL", func():
		if _count_stage_9_rods() < 4:
			PolarityState.say("שער הכור", "השער נעול בלחץ תרמי! אזן קודם את כל 4 מוטות הכור.")
		else:
			var seq: Array[String] = ["FIRE", "SUN", "ICE", "PRISM"]
			puzzles.open_color_sequence_lock("s9_reactor", "🔮 מנעול כור ההיתוך והקיפאון", "בחר את 4 סמלי יציבות הכור", seq)
	)

func _count_stage_9_rods() -> int:
	var c := 0
	for k in ["rod_fire_1", "rod_fire_2", "rod_ice_1", "rod_ice_2"]:
		if PolarityState.stage_flags.get(k, false):
			c += 1
	return c

func _check_stage_9_rods(msg: String) -> void:
	var c := _count_stage_9_rods()
	PolarityState.record_clue("איזון הכור", "הופעלו %d מתוך 4 מוטות בקרה" % c, "FIRE" if not PolarityState.is_ice() else "ICE")
	PolarityState.say("בקרת הכור", "%s (%d/4 מוטות פעילים). גש לליבת הכור המרכזית כשתסיים." % [msg, c])

func _build_stage_10() -> void:
	current_stage_hint = "שחרר את חותם הלהבה באש (96), שחרר את חותם הכפור בקרח (42), חצה את מחיצת האש אל ליבת הארכיטקט והזן 9642!"
	_create_box(Vector3(0.0, 1.5, -2.5), Vector3(16.0, 3.2, 0.6), Color("#ea580c"), "FIRE_ONLY", true)
	_create_box(Vector3(-4.5, 1.5, 2.5), Vector3(6.0, 3.0, 0.5), Color("#38bdf8"), "ICE_ONLY", true)
	_create_box(Vector3(4.5, 1.5, 2.5), Vector3(6.0, 3.0, 0.5), Color("#ea580c"), "FIRE_ONLY", true)

	_add_interactable(Vector3(-6.5, 1.2, 0.0), Color("#ea580c"), "🔥 חותם הלהבה העליון", "FIRE_ONLY", func():
		PolarityState.stage_flags["seal_fire"] = true
		_mark_mechanism_active("seal_fire", "🔥 חותם הלהבה העליון")
		AudioEngine6.play_keypad_beep(1)
		PolarityState.record_clue("חותם הלהבה (96)", "שוחרר חותם הלהבה! קוד האש הראשי: 96", "FIRE")
		PolarityState.say("חותם הלהבה", "חותם האש נשבר! שתי הספרות הראשונות של קוד הארכיטקט הן 96.")
	, "", "seal_fire")

	_add_interactable(Vector3(6.5, 1.2, 0.0), Color("#38bdf8"), "❄️ חותם הכפור העליון", "ICE_ONLY", func():
		PolarityState.stage_flags["seal_ice"] = true
		_mark_mechanism_active("seal_ice", "❄️ חותם הכפור העליון")
		AudioEngine6.play_keypad_beep(3)
		PolarityState.record_clue("חותם הכפור (42)", "שוחרר חותם הכפור! קוד הקרח המשלים: 42", "ICE")
		PolarityState.say("חותם הכפור", "חותם הכפור נשבר! שתי הספרות האחרונות של קוד הארכיטקט הן 42.")
	, "", "seal_ice")

	_add_interactable(Vector3(0.0, 1.4, -5.8), Color("#facc15"), "👑 מסוף ליבת הארכיטקט", "ALL", func():
		var f_ok: bool = PolarityState.stage_flags.get("seal_fire", false)
		var i_ok: bool = PolarityState.stage_flags.get("seal_ice", false)
		if not f_ok or not i_ok:
			PolarityState.say("הארכיטקט", "הליבה מוגנת! עליך לשחרר תחילה גם את חותם הלהבה וגם את חותם הכפור.")
		else:
			puzzles.open_numeric_lock("s10_core", "👑 ליבת הארכיטקט — פריצה סופית", "הזן את קוד המאסטר של אחוזת המראות", "9642")
	)

	_add_interactable(Vector3(0.0, 1.7, -10.8), Color("#22c55e"), "🌟 שער החופש (סיום המשחק)", "ALL", func():
		if PolarityState.stage_flags.get("s10_unlocked", false):
			hud.show_stage_victory()
		else:
			PolarityState.say("שער החופש", "השער ממתין לפריצת מסוף ליבת הארכיטקט!")
	)

func _on_puzzle_solved(puzzle_id: String) -> void:
	if puzzle_id == "s1_vault":
		PolarityState.stage_flags["s1_unlocked"] = true
		_mark_mechanism_active("s1_vault", "🔐 כספת המבואה")
		PolarityState.add_item("master_key_1", "מפתח המבואה", "🗝️", "פותח את שער היציאה של שלב 1")
		PolarityState.say("כספת המבואה", "הכספת נפתחה! אספת את 🗝️ מפתח המבואה. בחר אותו בתיק החפצים בצד ימין והשתמש בו על שער היציאה!")
	elif puzzle_id == "s2_symbols":
		PolarityState.stage_flags["s2_unlocked"] = true
		_mark_mechanism_active("s2_symbols", "🔮 מנעול הסמלים")
		PolarityState.say("מנעול הסמלים", "הרצף אושר! שער היציאה מהספרייה נפתח.")
	elif puzzle_id == "s10_core":
		PolarityState.stage_flags["s10_unlocked"] = true
		PolarityState.say("ליבת הארכיטקט", "הליבה נפרצה! אחוזת המראות התאזנה! גש אל שער החופש כדי לחתום את הניצחון!")
	elif puzzle_id in ["s3_clock", "s4_mirrors", "s5_lab", "s6_kiln", "s7_crystals", "s8_maze", "s9_reactor"]:
		hud.show_stage_victory()

func _create_box(pos: Vector3, sz: Vector3, col: Color, mode: String, has_collision: bool) -> MeshInstance3D:
	var body := StaticBody3D.new()
	body.position = pos
	room_root.add_child(body)

	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = sz
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	if mode == "FIRE_ONLY" or mode == "ICE_ONLY":
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.65
	box.material = mat
	mesh_inst.mesh = box
	body.add_child(mesh_inst)

	var col_shape: CollisionShape3D = null
	if has_collision:
		col_shape = CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = sz
		col_shape.shape = shape
		body.add_child(col_shape)

	if mode != "ALL":
		polarity_nodes.append({
			"node": body,
			"mode": mode,
			"collision": col_shape,
			"mesh": mesh_inst,
			"base_y": pos.y
		})
	return mesh_inst

func _add_interactable(pos: Vector3, col: Color, title_txt: String, mode: String, callback: Callable, look_desc: String = "", mech_id: String = "") -> void:
	var root := Node3D.new()
	root.position = pos
	room_root.add_child(root)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.85

	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.1, 1.8, 1.1)
	box.material = mat
	mesh_inst.mesh = box
	root.add_child(mesh_inst)

	var ring := MeshInstance3D.new()
	var t_mesh := TorusMesh.new()
	t_mesh.inner_radius = 0.78
	t_mesh.outer_radius = 0.92
	ring.mesh = t_mesh
	ring.rotation_degrees = Vector3(90, 0, 0)
	ring.position = Vector3(0, -0.82, 0)
	ring.visible = false
	root.add_child(ring)

	var lbl := Label3D.new()
	lbl.text = title_txt
	lbl.position = Vector3(0, 1.45, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 42
	lbl.outline_size = 8
	root.add_child(lbl)

	if mech_id != "":
		mechanism_visuals[mech_id] = {
			"mat": mat,
			"ring": ring,
			"lbl": lbl,
			"mesh": mesh_inst
		}

	interactables.append({
		"node": root,
		"title": title_txt,
		"look_desc": look_desc,
		"callback": callback
	})
	if mode != "ALL":
		polarity_nodes.append({
			"node": root,
			"mode": mode,
			"collision": null,
			"mesh": mesh_inst,
			"base_y": pos.y
		})
