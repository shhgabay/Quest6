class_name PolarityHUD
extends CanvasLayer

signal start_game_requested(stage_num: int)
signal stage_selected(stage_num: int)
signal cutscene_finished(stage_num: int)
signal hint_requested()
signal verb_changed(verb_id: String)
signal camera_rotate_requested(direction: float)
signal camera_reset_requested()

var hud_root: Control
var top_bar: PanelContainer
var stage_title_lbl: Label
var timer_lbl: Label
var polarity_btn: Button
var mute_btn: Button
var inv_box: HBoxContainer
var inv_empty_lbl: Label
var clues_label: RichTextLabel
var dialogue_panel: PanelContainer
var dialogue_speaker: Label
var dialogue_text: Label

# סרגל פקודות הרפתקה (בחן / קח / השתמש ב / דבר עם)
var active_verb: String = "TAKE"
var verb_buttons: Dictionary = {}
var action_status_lbl: Label

# מסך פתיחה מיוחד (Main Menu)
var main_menu_layer: Control
var name_input: LineEdit
var char_cards_box: HBoxContainer
var char_preview_name: Label
var selected_start_stage: int = 1
var stage_pick_btn: Button

# חלונות קרדיטים ושיאים
var credits_panel: PanelContainer
var leaderboard_panel: PanelContainer
var leaderboard_text: RichTextLabel
var lb_http: HTTPRequest

# מערכת סרטוני מעבר (Cutscenes)
var cutscene_layer: Control
var video_player: VideoStreamPlayer
var anim_bg: ColorRect
var fire_rift_bar: ColorRect
var ice_rift_bar: ColorRect
var center_spark_flash: ColorRect
var cut_title: Label
var cut_sub: Label
var is_cutscene_playing: bool = false
var active_cutscene_stage: int = 1
var cutscene_tween: Tween

# חלונות קופצים במשחק (בורר שלבים + מסך ניצחון)
var stage_select_panel: PanelContainer
var victory_panel: PanelContainer
var victory_summary: Label

var _hud_cam_rot_dir: float = 0.0

func _ready() -> void:
	layer = 10
	_expand_game_window()
	_build_hud()
	_build_main_menu()
	_build_credits_panel()
	_build_leaderboard_panel()
	_build_cutscene_overlay()
	_build_stage_selector()
	_build_victory_panel()

	if is_instance_valid(PolarityState):
		if not PolarityState.polarity_changed.is_connected(_on_polarity_changed):
			PolarityState.polarity_changed.connect(_on_polarity_changed)
		if not PolarityState.stage_changed.is_connected(_on_stage_changed):
			PolarityState.stage_changed.connect(_on_stage_changed)
		if not PolarityState.inventory_updated.is_connected(_on_inventory_updated):
			PolarityState.inventory_updated.connect(_on_inventory_updated)
		if not PolarityState.clue_added.is_connected(_on_clue_added):
			PolarityState.clue_added.connect(_on_clue_added)
		if not PolarityState.dialogue_requested.is_connected(_on_dialogue_requested):
			PolarityState.dialogue_requested.connect(_on_dialogue_requested)

		_on_polarity_changed(PolarityState.is_ice())
		_on_stage_changed(PolarityState.current_stage)

	_set_active_verb("TAKE")
	show_main_menu()

func _expand_game_window() -> void:
	var win := get_window()
	if win and win.mode == Window.MODE_WINDOWED:
		var scr_size := DisplayServer.screen_get_size()
		var target_w := mini(1480, int(scr_size.x * 0.92))
		var target_h := mini(880, int(scr_size.y * 0.90))
		win.size = Vector2i(target_w, target_h)
		win.position = (scr_size - win.size) / 2.0

func _process(_delta: float) -> void:
	if is_instance_valid(timer_lbl) and not is_cutscene_playing and is_instance_valid(main_menu_layer) and not main_menu_layer.visible:
		timer_lbl.text = "⏱ " + PolarityState.get_elapsed_time_str()
	if absf(_hud_cam_rot_dir) > 0.01 and not is_cutscene_playing and is_instance_valid(main_menu_layer) and not main_menu_layer.visible:
		emit_signal("camera_rotate_requested", _hud_cam_rot_dir)

func show_main_menu() -> void:
	_hud_cam_rot_dir = 0.0
	if is_instance_valid(hud_root):
		hud_root.visible = false
	if is_instance_valid(main_menu_layer):
		main_menu_layer.visible = true
	if is_instance_valid(AudioEngine6):
		AudioEngine6.set_music_active(false)
	if is_instance_valid(name_input):
		name_input.text = PolarityState.player_name
	_refresh_character_cards()

func hide_main_menu() -> void:
	if is_instance_valid(main_menu_layer):
		main_menu_layer.visible = false
	if is_instance_valid(hud_root):
		hud_root.visible = true

# ==============================================================================
# מסך פתיחה יוקרתי ומיוחד
# ==============================================================================
func _build_main_menu() -> void:
	main_menu_layer = Control.new()
	main_menu_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(main_menu_layer)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_menu_layer.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(1040, 680)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.05, 0.11, 0.88)
	st.border_color = Color("#38bdf8")
	st.set_border_width_all(3)
	st.set_corner_radius_all(22)
	st.set_content_margin_all(24)
	card.add_theme_stylebox_override("panel", st)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var sub_badge := Label.new()
	sub_badge.text = "✦ אחוזת המראות של הארכיטקט  •  הרפתקת 3D ומציאויות מקבילות (בליווי ספארק 🐕) ✦"
	sub_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_badge.add_theme_font_size_override("font_size", 15)
	sub_badge.add_theme_color_override("font_color", Color("#38bdf8"))
	vbox.add_child(sub_badge)

	var title := Label.new()
	title.text = "שליט המימדים 6: 🔥 אש וקרח ❄️"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color("#facc15"))
	vbox.add_child(title)

	var top_inputs := HBoxContainer.new()
	top_inputs.alignment = BoxContainer.ALIGNMENT_CENTER
	top_inputs.add_theme_constant_override("separation", 14)
	vbox.add_child(top_inputs)

	stage_pick_btn = Button.new()
	stage_pick_btn.text = "🏛 שלב התחלה: 1"
	stage_pick_btn.custom_minimum_size = Vector2(200, 42)
	stage_pick_btn.pressed.connect(_on_cycle_start_stage_pressed)
	top_inputs.add_child(stage_pick_btn)

	name_input = LineEdit.new()
	name_input.placeholder_text = "הזן את שמך לטבלת השיאים..."
	name_input.text = PolarityState.player_name
	name_input.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	name_input.custom_minimum_size = Vector2(280, 42)
	name_input.add_theme_font_size_override("font_size", 17)
	name_input.text_changed.connect(_on_player_name_changed)
	top_inputs.add_child(name_input)

	var name_lbl := Label.new()
	name_lbl.text = ":שם השחקן"
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.add_theme_color_override("font_color", Color("#e2e8f0"))
	top_inputs.add_child(name_lbl)

	var char_head := Label.new()
	char_head.text = "בחר את הדמות שלך למסע בין הממדים (ספארק הכלב מצטרף אליך אוטומטית!):"
	char_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	char_head.add_theme_font_size_override("font_size", 18)
	char_head.add_theme_color_override("font_color", Color("#cbd5e1"))
	vbox.add_child(char_head)

	char_cards_box = HBoxContainer.new()
	char_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	char_cards_box.add_theme_constant_override("separation", 14)
	char_cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(char_cards_box)

	char_preview_name = Label.new()
	char_preview_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	char_preview_name.add_theme_font_size_override("font_size", 18)
	char_preview_name.add_theme_color_override("font_color", Color("#facc15"))
	vbox.add_child(char_preview_name)

	var actions_row := HBoxContainer.new()
	actions_row.alignment = BoxContainer.ALIGNMENT_CENTER
	actions_row.add_theme_constant_override("separation", 18)
	vbox.add_child(actions_row)

	var credits_btn := Button.new()
	credits_btn.text = "🎬 קרדיטים"
	credits_btn.custom_minimum_size = Vector2(170, 50)
	credits_btn.add_theme_font_size_override("font_size", 18)
	credits_btn.pressed.connect(_on_open_credits_pressed)
	actions_row.add_child(credits_btn)

	var lb_btn := Button.new()
	lb_btn.text = "🏆 טבלת שיאים"
	lb_btn.custom_minimum_size = Vector2(190, 50)
	lb_btn.add_theme_font_size_override("font_size", 18)
	lb_btn.pressed.connect(_open_leaderboard)
	actions_row.add_child(lb_btn)

	var play_btn := Button.new()
	play_btn.text = "🚀 התחל הרפתקה"
	play_btn.custom_minimum_size = Vector2(260, 54)
	play_btn.add_theme_font_size_override("font_size", 22)
	var p_st := StyleBoxFlat.new()
	p_st.bg_color = Color("#ea580c")
	p_st.border_color = Color("#facc15")
	p_st.set_border_width_all(2)
	p_st.set_corner_radius_all(12)
	play_btn.add_theme_stylebox_override("normal", p_st)
	play_btn.pressed.connect(_on_start_adventure_pressed)
	actions_row.add_child(play_btn)

func _on_cycle_start_stage_pressed() -> void:
	selected_start_stage = (selected_start_stage % 10) + 1
	if is_instance_valid(stage_pick_btn):
		stage_pick_btn.text = "🏛 שלב התחלה: %d" % selected_start_stage
	if is_instance_valid(AudioEngine6):
		AudioEngine6.play_keypad_beep(selected_start_stage % 5)

func _on_player_name_changed(new_txt: String) -> void:
	var clean := new_txt.strip_edges()
	PolarityState.player_name = clean if clean != "" else "שחקן"

func _on_open_credits_pressed() -> void:
	if is_instance_valid(credits_panel):
		credits_panel.visible = true

func _on_start_adventure_pressed() -> void:
	if is_instance_valid(OfflineCloudSync):
		OfflineCloudSync._save_local()
	hide_main_menu()
	emit_signal("start_game_requested", selected_start_stage)

func _refresh_character_cards() -> void:
	if not is_instance_valid(char_cards_box):
		return
	for c in char_cards_box.get_children():
		c.queue_free()

	for c_data: Dictionary in PolarityState.CHARACTERS:
		var cid: String = str(c_data["id"])
		var is_sel: bool = (cid == PolarityState.selected_character_id)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(180, 275)
		var b_st := StyleBoxFlat.new()
		b_st.bg_color = Color("#0f172a") if not is_sel else Color("#1e293b")
		b_st.border_color = Color("#facc15") if is_sel else Color("#334155")
		b_st.set_border_width_all(3 if is_sel else 1)
		b_st.set_corner_radius_all(14)
		btn.add_theme_stylebox_override("normal", b_st)

		var inner := VBoxContainer.new()
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 8
		inner.offset_right = -8
		inner.offset_top = 8
		inner.offset_bottom = -8
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(inner)

		var tex_rect := TextureRect.new()
		tex_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.texture = _load_or_generate_portrait(c_data)
		inner.add_child(tex_rect)

		var n_lbl := Label.new()
		n_lbl.text = str(c_data["name"])
		n_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n_lbl.add_theme_font_size_override("font_size", 15)
		n_lbl.add_theme_color_override("font_color", Color("#facc15") if is_sel else Color("#f8fafc"))
		inner.add_child(n_lbl)

		var r_lbl := Label.new()
		r_lbl.text = str(c_data["role"])
		r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r_lbl.add_theme_font_size_override("font_size", 12)
		r_lbl.add_theme_color_override("font_color", Color("#94a3b8"))
		inner.add_child(r_lbl)

		btn.pressed.connect(_on_character_card_selected.bind(cid))
		char_cards_box.add_child(btn)

	var sel_data := PolarityState.get_selected_character()
	if is_instance_valid(char_preview_name):
		char_preview_name.text = "דמות נבחרת: %s — %s" % [str(sel_data["name"]), str(sel_data["role"])]

func _on_character_card_selected(cid: String) -> void:
	PolarityState.set_selected_character(cid)
	if is_instance_valid(AudioEngine6):
		AudioEngine6.play_keypad_beep(2)
	_refresh_character_cards()

func _load_or_generate_portrait(c_data: Dictionary) -> Texture2D:
	var path: String = str(c_data.get("portrait", ""))
	if path != "" and ResourceLoader.exists(path):
		var tex = load(path)
		if tex is Texture2D:
			var w: float = tex.get_width()
			var h: float = tex.get_height()
			if w > h * 1.1:
				var atlas := AtlasTexture.new()
				atlas.atlas = tex
				var crop_w: float = h * 0.62
				atlas.region = Rect2((w - crop_w) * 0.5, h * 0.04, crop_w, h * 0.92)
				return atlas
			return tex
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var bg_col: Color = c_data.get("suit_color", Color("#1e293b"))
	var acc_col: Color = c_data.get("accent_color", Color("#38bdf8"))
	for y in range(128):
		for x in range(128):
			var d := Vector2(x, y).distance_to(Vector2(64, 64))
			if d > 60:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif d > 54:
				img.set_pixel(x, y, acc_col)
			else:
				img.set_pixel(x, y, bg_col)
	return ImageTexture.create_from_image(img)

# ==============================================================================
# חלון קרדיטים וחלון טבלת שיאים
# ==============================================================================
func _build_credits_panel() -> void:
	credits_panel = PanelContainer.new()
	credits_panel.visible = false
	credits_panel.set_anchors_preset(Control.PRESET_CENTER)
	credits_panel.custom_minimum_size = Vector2(540, 380)
	credits_panel.offset_left = -270
	credits_panel.offset_right = 270
	credits_panel.offset_top = -190
	credits_panel.offset_bottom = 190
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#070d19")
	st.border_color = Color("#facc15")
	st.set_border_width_all(3)
	st.set_corner_radius_all(18)
	st.set_content_margin_all(24)
	credits_panel.add_theme_stylebox_override("panel", st)
	add_child(credits_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	credits_panel.add_child(vbox)

	var title := Label.new()
	title.text = "🎬 קרדיטים — שליט המימדים 6: אש וקרח"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#facc15"))
	vbox.add_child(title)

	var body := RichTextLabel.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.bbcode_enabled = true
	body.text = "[center][b]רעיון, עיצוב ופיתוח ראשי:[/b]\nשחר גבאי (Shahar Gabay)\n\n[b]הקדשה מיוחדת:[/b]\nלאשתי וילדיי היקרים ❤️\n\n[b]טכנולוגיות ומנוע:[/b]\nGodot Engine 4  •  Firebase Cloud Firestore (Offline-First)\nתמיכה מלאה בג'ויסטיק, מקלדת ועכבר[/center]"
	vbox.add_child(body)

	var close := Button.new()
	close.text = "סגור קרדיטים"
	close.custom_minimum_size = Vector2(0, 42)
	close.pressed.connect(_on_close_credits_pressed)
	vbox.add_child(close)

func _on_close_credits_pressed() -> void:
	if is_instance_valid(credits_panel):
		credits_panel.visible = false

func _build_leaderboard_panel() -> void:
	lb_http = HTTPRequest.new()
	lb_http.timeout = 7.0
	lb_http.request_completed.connect(_on_lb_loaded)
	add_child(lb_http)

	leaderboard_panel = PanelContainer.new()
	leaderboard_panel.visible = false
	leaderboard_panel.set_anchors_preset(Control.PRESET_CENTER)
	leaderboard_panel.custom_minimum_size = Vector2(560, 430)
	leaderboard_panel.offset_left = -280
	leaderboard_panel.offset_right = 280
	leaderboard_panel.offset_top = -215
	leaderboard_panel.offset_bottom = 215
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#070d19")
	st.border_color = Color("#38bdf8")
	st.set_border_width_all(3)
	st.set_corner_radius_all(18)
	st.set_content_margin_all(24)
	leaderboard_panel.add_theme_stylebox_override("panel", st)
	add_child(leaderboard_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	leaderboard_panel.add_child(vbox)

	var title := Label.new()
	title.text = "🏆 טבלת שיאים — פורצי אחוזת המראות"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#38bdf8"))
	vbox.add_child(title)

	leaderboard_text = RichTextLabel.new()
	leaderboard_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	leaderboard_text.bbcode_enabled = true
	vbox.add_child(leaderboard_text)

	var close := Button.new()
	close.text = "סגור טבלת שיאים"
	close.custom_minimum_size = Vector2(0, 42)
	close.pressed.connect(_on_close_leaderboard_pressed)
	vbox.add_child(close)

func _on_close_leaderboard_pressed() -> void:
	if is_instance_valid(leaderboard_panel):
		leaderboard_panel.visible = false

func _open_leaderboard() -> void:
	if not is_instance_valid(leaderboard_panel) or not is_instance_valid(leaderboard_text):
		return
	leaderboard_panel.visible = true
	leaderboard_text.text = "[center][color=#94a3b8]טוען שיאים מהענן (ומציג שיאים מקומיים)...[/color][/center]"
	if is_instance_valid(lb_http) and is_instance_valid(OfflineCloudSync):
		var url := OfflineCloudSync.BASE_URL + "/leaderboard?pageSize=15"
		lb_http.request(url)

func _on_lb_loaded(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if not is_instance_valid(leaderboard_text):
		return
	var lines: Array[String] = []
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("documents"):
			var docs: Array = parsed["documents"]
			var rank := 1
			for d: Dictionary in docs:
				var fields: Dictionary = d.get("fields", {})
				var p_name: String = str(fields.get("name", {}).get("stringValue", "שחקן"))
				var p_time: String = str(fields.get("time", {}).get("stringValue", "--:--"))
				lines.append("[right][color=#facc15]#%d[/color]  [b]%s[/b]  —  [color=#38bdf8]%s[/color][/right]" % [rank, p_name, p_time])
				rank += 1

	var local_stages: Dictionary = OfflineCloudSync.local_data.get("completed_stages", {})
	if not local_stages.is_empty():
		lines.append("\n[right][color=#22c55e]--- השיאים האישיים שלך במכשיר זה ---[/color][/right]")
		for k in local_stages.keys():
			lines.append("[right]• שלב %s: [b]%s[/b][/right]" % [str(k), str(local_stages[k])])

	if lines.is_empty():
		leaderboard_text.text = "[center][color=#cbd5e1]עדיין אין שיאים רשומים. היה הראשון לפרוץ את החדרים![/color][/center]"
	else:
		leaderboard_text.text = "\n".join(lines)

# ==============================================================================
# ממשק המשחק הפעיל (HUD) — שטח מסך גדול + תיק חפצים מסודר + סרגל פקודות הרפתקה
# ==============================================================================
func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)

	top_bar = PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.custom_minimum_size = Vector2(0, 56)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.06, 0.12, 0.88)
	st.border_color = Color("#ea580c")
	st.border_width_bottom = 3
	st.set_content_margin_all(8)
	top_bar.add_theme_stylebox_override("panel", st)
	hud_root.add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	top_bar.add_child(hbox)

	var menu_btn := Button.new()
	menu_btn.text = "🏠 תפריט"
	menu_btn.pressed.connect(show_main_menu)
	hbox.add_child(menu_btn)

	var stages_btn := Button.new()
	stages_btn.text = "🏛 10 השלבים"
	stages_btn.pressed.connect(_on_toggle_stage_select_pressed)
	hbox.add_child(stages_btn)

	var spark_btn := Button.new()
	spark_btn.text = "🐕 שאל את ספארק"
	spark_btn.pressed.connect(_on_spark_hint_pressed)
	hbox.add_child(spark_btn)

	var rot_left_btn := Button.new()
	rot_left_btn.text = "↺ סובב שמאל"
	rot_left_btn.button_down.connect(_on_rot_left_down)
	rot_left_btn.button_up.connect(_on_rot_released)
	hbox.add_child(rot_left_btn)

	var rot_right_btn := Button.new()
	rot_right_btn.text = "↻ סובב ימין"
	rot_right_btn.button_down.connect(_on_rot_right_down)
	rot_right_btn.button_up.connect(_on_rot_released)
	hbox.add_child(rot_right_btn)

	var reset_cam_btn := Button.new()
	reset_cam_btn.text = "🎯 אפס מבט (R)"
	reset_cam_btn.pressed.connect(_on_reset_cam_pressed)
	hbox.add_child(reset_cam_btn)

	mute_btn = Button.new()
	mute_btn.text = "🔊 סאונד"
	mute_btn.pressed.connect(_on_toggle_mute_pressed)
	hbox.add_child(mute_btn)

	timer_lbl = Label.new()
	timer_lbl.text = "⏱ 00:00"
	timer_lbl.add_theme_font_size_override("font_size", 17)
	timer_lbl.add_theme_color_override("font_color", Color("#94a3b8"))
	hbox.add_child(timer_lbl)

	stage_title_lbl = Label.new()
	stage_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_title_lbl.add_theme_font_size_override("font_size", 17)
	stage_title_lbl.add_theme_color_override("font_color", Color("#f8fafc"))
	hbox.add_child(stage_title_lbl)

	polarity_btn = Button.new()
	polarity_btn.custom_minimum_size = Vector2(195, 40)
	polarity_btn.add_theme_font_size_override("font_size", 15)
	polarity_btn.pressed.connect(_on_polarity_toggle_pressed)
	hbox.add_child(polarity_btn)

	var side_vbox := VBoxContainer.new()
	side_vbox.anchor_left = 1.0
	side_vbox.anchor_right = 1.0
	side_vbox.anchor_top = 0.0
	side_vbox.offset_left = -275
	side_vbox.offset_right = -12
	side_vbox.offset_top = 66
	side_vbox.offset_bottom = 410
	side_vbox.add_theme_constant_override("separation", 8)
	hud_root.add_child(side_vbox)

	var clues_panel := PanelContainer.new()
	clues_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var c_st := StyleBoxFlat.new()
	c_st.bg_color = Color(0.04, 0.07, 0.14, 0.82)
	c_st.border_color = Color("#334155")
	c_st.set_border_width_all(2)
	c_st.set_corner_radius_all(12)
	c_st.set_content_margin_all(10)
	clues_panel.add_theme_stylebox_override("panel", c_st)
	side_vbox.add_child(clues_panel)

	var c_vbox := VBoxContainer.new()
	clues_panel.add_child(c_vbox)

	var c_head := Label.new()
	c_head.text = "📜 יומן רמזים"
	c_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	c_head.add_theme_color_override("font_color", Color("#facc15"))
	c_vbox.add_child(c_head)

	clues_label = RichTextLabel.new()
	clues_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	clues_label.bbcode_enabled = true
	clues_label.text = "[right][color=#94a3b8]חקור את החדר כדי לאסוף רמזים...[/color][/right]"
	c_vbox.add_child(clues_label)

	var inv_panel := PanelContainer.new()
	inv_panel.custom_minimum_size = Vector2(0, 125)
	var i_st := StyleBoxFlat.new()
	i_st.bg_color = Color(0.05, 0.09, 0.18, 0.88)
	i_st.border_color = Color("#facc15")
	i_st.set_border_width_all(2)
	i_st.set_corner_radius_all(12)
	i_st.set_content_margin_all(10)
	inv_panel.add_theme_stylebox_override("panel", i_st)
	side_vbox.add_child(inv_panel)

	var i_vbox := VBoxContainer.new()
	i_vbox.add_theme_constant_override("separation", 6)
	inv_panel.add_child(i_vbox)

	var i_head := Label.new()
	i_head.text = "🎒 תיק חפצים (לחץ לבחירת חפץ)"
	i_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	i_head.add_theme_font_size_override("font_size", 14)
	i_head.add_theme_color_override("font_color", Color("#facc15"))
	i_vbox.add_child(i_head)

	inv_empty_lbl = Label.new()
	inv_empty_lbl.text = "התיק ריק כרגע — השתמש ב-'✋ קח' על חפצים"
	inv_empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	inv_empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inv_empty_lbl.add_theme_font_size_override("font_size", 12)
	inv_empty_lbl.add_theme_color_override("font_color", Color("#94a3b8"))
	i_vbox.add_child(inv_empty_lbl)

	inv_box = HBoxContainer.new()
	inv_box.alignment = BoxContainer.ALIGNMENT_END
	inv_box.add_theme_constant_override("separation", 6)
	i_vbox.add_child(inv_box)

	var bottom_vbox := VBoxContainer.new()
	bottom_vbox.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_vbox.offset_top = -155
	bottom_vbox.offset_left = 18
	bottom_vbox.offset_right = -18
	bottom_vbox.offset_bottom = -10
	bottom_vbox.add_theme_constant_override("separation", 6)
	bottom_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(bottom_vbox)

	dialogue_panel = PanelContainer.new()
	dialogue_panel.visible = false
	var d_st := StyleBoxFlat.new()
	d_st.bg_color = Color(0.03, 0.05, 0.11, 0.92)
	d_st.border_color = Color("#38bdf8")
	d_st.set_border_width_all(2)
	d_st.set_corner_radius_all(10)
	d_st.set_content_margin_all(9)
	dialogue_panel.add_theme_stylebox_override("panel", d_st)
	bottom_vbox.add_child(dialogue_panel)

	var d_vbox := VBoxContainer.new()
	dialogue_panel.add_child(d_vbox)

	dialogue_speaker = Label.new()
	dialogue_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dialogue_speaker.add_theme_color_override("font_color", Color("#facc15"))
	d_vbox.add_child(dialogue_speaker)

	dialogue_text = Label.new()
	dialogue_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_vbox.add_child(dialogue_text)

	var verb_panel := PanelContainer.new()
	var v_st := StyleBoxFlat.new()
	v_st.bg_color = Color(0.03, 0.05, 0.12, 0.90)
	v_st.border_color = Color("#475569")
	v_st.set_border_width_all(2)
	v_st.set_corner_radius_all(12)
	v_st.set_content_margin_all(8)
	verb_panel.add_theme_stylebox_override("panel", v_st)
	bottom_vbox.add_child(verb_panel)

	var v_hbox := HBoxContainer.new()
	v_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	v_hbox.add_theme_constant_override("separation", 12)
	verb_panel.add_child(v_hbox)

	var verbs_def := [
		{"id": "TALK", "label": "💬 דבר עם [4]"},
		{"id": "USE", "label": "🔧 השתמש ב... [3]"},
		{"id": "TAKE", "label": "✋ קח / הפעל [2]"},
		{"id": "LOOK", "label": "👁️ בחן [1]"}
	]
	for vd: Dictionary in verbs_def:
		var vid: String = str(vd["id"])
		var btn := Button.new()
		btn.text = str(vd["label"])
		btn.custom_minimum_size = Vector2(165, 40)
		btn.add_theme_font_size_override("font_size", 15)
		btn.pressed.connect(_set_active_verb.bind(vid))
		v_hbox.add_child(btn)
		verb_buttons[vid] = btn

	action_status_lbl = Label.new()
	action_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	action_status_lbl.add_theme_font_size_override("font_size", 15)
	action_status_lbl.add_theme_color_override("font_color", Color("#38bdf8"))
	v_hbox.add_child(action_status_lbl)

func _on_toggle_stage_select_pressed() -> void:
	if is_instance_valid(stage_select_panel):
		stage_select_panel.visible = not stage_select_panel.visible

func _on_spark_hint_pressed() -> void:
	emit_signal("hint_requested")

func _on_rot_left_down() -> void:
	_hud_cam_rot_dir = 1.0

func _on_rot_right_down() -> void:
	_hud_cam_rot_dir = -1.0

func _on_rot_released() -> void:
	_hud_cam_rot_dir = 0.0

func _on_reset_cam_pressed() -> void:
	emit_signal("camera_reset_requested")

func _on_toggle_mute_pressed() -> void:
	if is_instance_valid(AudioEngine6) and is_instance_valid(mute_btn):
		AudioEngine6.toggle_mute()
		mute_btn.text = "🔇 מושתק" if AudioEngine6.is_muted else "🔊 סאונד"

func _on_polarity_toggle_pressed() -> void:
	if is_instance_valid(PolarityState):
		PolarityState.toggle_polarity()

func _set_active_verb(verb_id: String) -> void:
	active_verb = verb_id
	for k in verb_buttons.keys():
		var b: Button = verb_buttons[k]
		if not is_instance_valid(b):
			continue
		var is_sel: bool = (k == verb_id)
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#0284c7") if is_sel else Color("#1e293b")
		st.border_color = Color("#facc15") if is_sel else Color("#475569")
		st.set_border_width_all(2 if is_sel else 1)
		st.set_corner_radius_all(8)
		b.add_theme_stylebox_override("normal", st)

	_update_action_status_text()
	emit_signal("verb_changed", verb_id)

func _update_action_status_text() -> void:
	if not is_instance_valid(action_status_lbl):
		return
	var sel_item_name := ""
	for it: Dictionary in PolarityState.inventory:
		if str(it.get("id", "")) == PolarityState.selected_item_id:
			sel_item_name = str(it.get("icon", "")) + " " + str(it.get("name", ""))
			break

	match active_verb:
		"LOOK":
			action_status_lbl.text = "פעולה: 👁️ בחן | סיבוב מצלמה: [ / ] או ג'ויסטיק | איפוס: R"
		"TAKE":
			action_status_lbl.text = "פעולה: ✋ קח / הפעל | סיבוב מצלמה: [ / ] או ג'ויסטיק | איפוס: R"
		"USE":
			if sel_item_name != "":
				action_status_lbl.text = "פעולה: 🔧 השתמש ב-[%s] על יעד בחדר" % sel_item_name
			else:
				action_status_lbl.text = "פעולה: 🔧 השתמש ב... (בחר חפץ מהתיק בצד ימין)"
		"TALK":
			action_status_lbl.text = "פעולה: 💬 דבר עם — לחץ על ספארק 🐕 או על עמדה"

func _build_cutscene_overlay() -> void:
	cutscene_layer = Control.new()
	cutscene_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	cutscene_layer.visible = false
	add_child(cutscene_layer)

	anim_bg = ColorRect.new()
	anim_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	anim_bg.color = Color(0.01, 0.02, 0.06, 0.42)
	cutscene_layer.add_child(anim_bg)

	fire_rift_bar = ColorRect.new()
	fire_rift_bar.anchor_left = 0.5
	fire_rift_bar.anchor_right = 0.5
	fire_rift_bar.anchor_top = 0.0
	fire_rift_bar.anchor_bottom = 1.0
	fire_rift_bar.offset_left = -10
	fire_rift_bar.offset_right = 2
	fire_rift_bar.color = Color("#ea580c")
	cutscene_layer.add_child(fire_rift_bar)

	ice_rift_bar = ColorRect.new()
	ice_rift_bar.anchor_left = 0.5
	ice_rift_bar.anchor_right = 0.5
	ice_rift_bar.anchor_top = 0.0
	ice_rift_bar.anchor_bottom = 1.0
	ice_rift_bar.offset_left = -2
	ice_rift_bar.offset_right = 10
	ice_rift_bar.color = Color("#38bdf8")
	cutscene_layer.add_child(ice_rift_bar)

	center_spark_flash = ColorRect.new()
	center_spark_flash.anchor_left = 0.5
	center_spark_flash.anchor_right = 0.5
	center_spark_flash.anchor_top = 0.5
	center_spark_flash.anchor_bottom = 0.5
	center_spark_flash.offset_left = -6
	center_spark_flash.offset_right = 6
	center_spark_flash.offset_top = -180
	center_spark_flash.offset_bottom = 180
	center_spark_flash.color = Color("#facc15")
	cutscene_layer.add_child(center_spark_flash)

	video_player = VideoStreamPlayer.new()
	video_player.set_anchors_preset(Control.PRESET_FULL_RECT)
	video_player.expand = true
	video_player.visible = false
	video_player.finished.connect(_end_cutscene)
	cutscene_layer.add_child(video_player)

	var bottom_banner := PanelContainer.new()
	bottom_banner.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_banner.offset_top = -170
	bottom_banner.offset_left = 120
	bottom_banner.offset_right = -120
	bottom_banner.offset_bottom = -28
	var b_st := StyleBoxFlat.new()
	b_st.bg_color = Color(0.02, 0.04, 0.1, 0.88)
	b_st.border_color = Color("#facc15")
	b_st.set_border_width_all(2)
	b_st.set_corner_radius_all(16)
	b_st.set_content_margin_all(16)
	bottom_banner.add_theme_stylebox_override("panel", b_st)
	cutscene_layer.add_child(bottom_banner)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	bottom_banner.add_child(vbox)

	cut_sub = Label.new()
	cut_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cut_sub.add_theme_font_size_override("font_size", 17)
	cut_sub.add_theme_color_override("font_color", Color("#38bdf8"))
	vbox.add_child(cut_sub)

	cut_title = Label.new()
	cut_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cut_title.add_theme_font_size_override("font_size", 32)
	cut_title.add_theme_color_override("font_color", Color("#facc15"))
	vbox.add_child(cut_title)

	var skip_btn := Button.new()
	skip_btn.text = "המשך אל החדר ➔ (ESC / Start)"
	skip_btn.pressed.connect(_end_cutscene)
	vbox.add_child(skip_btn)

func play_stage_cutscene(stage_num: int) -> void:
	if cutscene_tween and cutscene_tween.is_valid():
		cutscene_tween.kill()
	active_cutscene_stage = stage_num
	is_cutscene_playing = true
	if is_instance_valid(cutscene_layer):
		cutscene_layer.visible = true

	var info: Dictionary = PolarityState.STAGES.get(stage_num, {})
	if is_instance_valid(cut_sub):
		cut_sub.text = "אחוזת המראות של הארכיטקט  •  " + str(info.get("subtitle", ""))
	if is_instance_valid(cut_title):
		cut_title.text = str(info.get("title", "שלב " + str(stage_num)))

	var vid_path: String = str(info.get("cutscene_video", ""))
	if vid_path == "":
		var auto_path := "res://assets/cutscenes/stage_%d.ogv" % stage_num
		if ResourceLoader.exists(auto_path):
			vid_path = auto_path

	if vid_path != "" and ResourceLoader.exists(vid_path) and is_instance_valid(video_player):
		var stream := load(vid_path)
		if stream:
			if is_instance_valid(fire_rift_bar):
				fire_rift_bar.visible = false
			if is_instance_valid(ice_rift_bar):
				ice_rift_bar.visible = false
			if is_instance_valid(center_spark_flash):
				center_spark_flash.visible = false
			video_player.stream = stream
			video_player.visible = true
			video_player.play()
			return

	if is_instance_valid(video_player):
		video_player.visible = false
	if is_instance_valid(fire_rift_bar):
		fire_rift_bar.visible = true
		fire_rift_bar.offset_left = -10
		fire_rift_bar.offset_right = 2
	if is_instance_valid(ice_rift_bar):
		ice_rift_bar.visible = true
		ice_rift_bar.offset_left = -2
		ice_rift_bar.offset_right = 10
	if is_instance_valid(center_spark_flash):
		center_spark_flash.visible = true
		center_spark_flash.modulate = Color(1.0, 1.0, 1.0, 0.95)
	if is_instance_valid(AudioEngine6):
		AudioEngine6.play_ice_shift()

	cutscene_tween = create_tween()
	if is_instance_valid(fire_rift_bar):
		cutscene_tween.tween_property(fire_rift_bar, "offset_left", -260.0, 1.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		cutscene_tween.parallel().tween_property(fire_rift_bar, "offset_right", -246.0, 1.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if is_instance_valid(ice_rift_bar):
		cutscene_tween.parallel().tween_property(ice_rift_bar, "offset_left", 246.0, 1.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		cutscene_tween.parallel().tween_property(ice_rift_bar, "offset_right", 260.0, 1.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if is_instance_valid(center_spark_flash):
		cutscene_tween.parallel().tween_property(center_spark_flash, "modulate:a", 0.0, 1.1)
	cutscene_tween.tween_interval(1.6)
	cutscene_tween.tween_callback(_end_cutscene)

func _end_cutscene() -> void:
	if not is_cutscene_playing:
		return
	is_cutscene_playing = false
	if cutscene_tween and cutscene_tween.is_valid():
		cutscene_tween.kill()
	if is_instance_valid(video_player):
		video_player.stop()
	if is_instance_valid(cutscene_layer):
		cutscene_layer.visible = false
	emit_signal("cutscene_finished", active_cutscene_stage)

func _build_stage_selector() -> void:
	stage_select_panel = PanelContainer.new()
	stage_select_panel.visible = false
	stage_select_panel.set_anchors_preset(Control.PRESET_CENTER)
	stage_select_panel.custom_minimum_size = Vector2(560, 420)
	stage_select_panel.offset_left = -280
	stage_select_panel.offset_right = 280
	stage_select_panel.offset_top = -210
	stage_select_panel.offset_bottom = 210
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#090f1e")
	st.border_color = Color("#facc15")
	st.set_border_width_all(3)
	st.set_corner_radius_all(16)
	st.set_content_margin_all(20)
	stage_select_panel.add_theme_stylebox_override("panel", st)
	add_child(stage_select_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	stage_select_panel.add_child(vbox)

	var head := Label.new()
	head.text = "🏛 בחירת חדר באחוזת המראות (10 שלבים)"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 22)
	head.add_theme_color_override("font_color", Color("#facc15"))
	vbox.add_child(head)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)

	for i in range(1, 11):
		var btn := Button.new()
		btn.text = PolarityState.STAGES[i]["title"]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_stage_select_button_pressed.bind(i))
		grid.add_child(btn)

	var close := Button.new()
	close.text = "סגור"
	close.pressed.connect(_on_close_stage_select_pressed)
	vbox.add_child(close)

func _on_stage_select_button_pressed(stage_num: int) -> void:
	if is_instance_valid(stage_select_panel):
		stage_select_panel.visible = false
	emit_signal("stage_selected", stage_num)

func _on_close_stage_select_pressed() -> void:
	if is_instance_valid(stage_select_panel):
		stage_select_panel.visible = false

func _build_victory_panel() -> void:
	victory_panel = PanelContainer.new()
	victory_panel.visible = false
	victory_panel.set_anchors_preset(Control.PRESET_CENTER)
	victory_panel.custom_minimum_size = Vector2(500, 320)
	victory_panel.offset_left = -250
	victory_panel.offset_right = 250
	victory_panel.offset_top = -160
	victory_panel.offset_bottom = 160
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#06131a")
	st.border_color = Color("#22c55e")
	st.set_border_width_all(3)
	st.set_corner_radius_all(16)
	st.set_content_margin_all(22)
	victory_panel.add_theme_stylebox_override("panel", st)
	add_child(victory_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	victory_panel.add_child(vbox)

	var title := Label.new()
	title.text = "🏆 החדר נפרץ בהצלחה!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("#22c55e"))
	vbox.add_child(title)

	victory_summary = Label.new()
	victory_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(victory_summary)

	var next_btn := Button.new()
	next_btn.text = "המשך לשלב הבא ➔"
	next_btn.custom_minimum_size = Vector2(0, 44)
	next_btn.pressed.connect(_on_victory_next_pressed)
	vbox.add_child(next_btn)

func _on_victory_next_pressed() -> void:
	if is_instance_valid(victory_panel):
		victory_panel.visible = false
	if PolarityState.current_stage >= 10:
		show_main_menu()
	else:
		var nxt := mini(PolarityState.current_stage + 1, 10)
		emit_signal("stage_selected", nxt)

func show_stage_victory() -> void:
	var t_str := PolarityState.get_elapsed_time_str()
	if is_instance_valid(OfflineCloudSync):
		OfflineCloudSync.record_stage_clear(PolarityState.current_stage, t_str)
	if is_instance_valid(AudioEngine6):
		AudioEngine6.play_unlock_success()

	if is_instance_valid(victory_summary):
		if PolarityState.current_stage >= 10:
			var char_name := str(PolarityState.get_selected_character().get("name", "הגיבור"))
			var cleared_count: int = OfflineCloudSync.local_data.get("completed_stages", {}).size()
			victory_summary.text = "🎉 סיכום מסע מלא — אחוזת המראות נכבשה!\n\n👤 שחקן: %s\n🦸 דמות: %s (בליווי ספארק 🐕)\n🏛 שלבים שהושלמו: %d / 10\n⏱ זמן ריצה: %s\n\nכל הכבוד! האש והקרח מאוזנים." % [
				PolarityState.player_name, char_name, maxi(cleared_count, 1), t_str
			]
		else:
			victory_summary.text = "כל הכבוד %s! %s הושלם בזמן %s!\nהשיא נשמר מקומית ותסונכרן לטבלת השיאים." % [
				PolarityState.player_name, PolarityState.STAGES[PolarityState.current_stage]["title"], t_str
			]
	if is_instance_valid(victory_panel):
		victory_panel.visible = true

func _on_polarity_changed(is_ice_mode: bool) -> void:
	if is_instance_valid(top_bar):
		var st: StyleBoxFlat = top_bar.get_theme_stylebox("panel")
		if st:
			if is_ice_mode:
				st.border_color = Color("#38bdf8")
			else:
				st.border_color = Color("#ea580c")
	if is_instance_valid(polarity_btn):
		polarity_btn.text = "❄️ מציאות: כפור (Q / RB)" if is_ice_mode else "🔥 מציאות: להבה (Q / RB)"
	if is_instance_valid(AudioEngine6):
		if is_ice_mode:
			AudioEngine6.play_ice_shift()
		else:
			AudioEngine6.play_fire_shift()

func _on_stage_changed(stage_index: int) -> void:
	if is_instance_valid(stage_title_lbl) and PolarityState.STAGES.has(stage_index):
		stage_title_lbl.text = PolarityState.STAGES[stage_index]["title"]
	if is_instance_valid(clues_label):
		clues_label.text = "[right][color=#94a3b8]חקור את החדר ואת חדר הקרח כדי לאסוף רמזים...[/color][/right]"
	if is_instance_valid(dialogue_panel):
		dialogue_panel.visible = false
	_on_inventory_updated()

func _on_inventory_updated() -> void:
	if not is_instance_valid(inv_box):
		return
	for c in inv_box.get_children():
		c.queue_free()
	var has_items := not PolarityState.inventory.is_empty()
	if is_instance_valid(inv_empty_lbl):
		inv_empty_lbl.visible = not has_items
	for item: Dictionary in PolarityState.inventory:
		var btn := Button.new()
		var item_id: String = str(item.get("id", ""))
		var is_sel: bool = PolarityState.selected_item_id == item_id
		btn.text = "%s %s" % [str(item.get("icon", "")), str(item.get("name", ""))]
		btn.custom_minimum_size = Vector2(120, 42)
		var b_st := StyleBoxFlat.new()
		b_st.bg_color = Color("#854d0e") if is_sel else Color("#1e293b")
		b_st.border_color = Color("#facc15") if is_sel else Color("#64748b")
		b_st.set_border_width_all(2)
		b_st.set_corner_radius_all(8)
		btn.add_theme_stylebox_override("normal", b_st)
		btn.pressed.connect(_on_inventory_item_pressed.bind(item_id))
		inv_box.add_child(btn)
	_update_action_status_text()

func _on_inventory_item_pressed(item_id: String) -> void:
	PolarityState.select_item(item_id)
	_set_active_verb("USE")
	if is_instance_valid(AudioEngine6):
		AudioEngine6.play_keypad_beep(2)

func _on_clue_added(_clue_data: Dictionary) -> void:
	if not is_instance_valid(clues_label):
		return
	var lines: Array[String] = []
	for c: Dictionary in PolarityState.clues_log:
		var col := "#38bdf8" if str(c.get("dimension", "")) == "ICE" else "#fb923c"
		lines.append("[right][color=%s]• %s:[/color] %s[/right]" % [col, str(c.get("title", "")), str(c.get("detail", ""))])
	clues_label.text = "\n".join(lines)

func _on_dialogue_requested(speaker: String, text: String) -> void:
	if is_instance_valid(dialogue_speaker):
		dialogue_speaker.text = speaker
	if is_instance_valid(dialogue_text):
		dialogue_text.text = text
	if is_instance_valid(dialogue_panel):
		dialogue_panel.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if is_cutscene_playing and event.is_action_pressed("skip_cutscene"):
		_end_cutscene()
		get_viewport().set_input_as_handled()
		return

	if not is_cutscene_playing and is_instance_valid(main_menu_layer) and not main_menu_layer.visible and event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1:
				_set_active_verb("LOOK")
			KEY_2:
				_set_active_verb("TAKE")
			KEY_3:
				_set_active_verb("USE")
			KEY_4:
				_set_active_verb("TALK")
