class_name EscapeRoomPuzzles
extends CanvasLayer

signal puzzle_solved(puzzle_id: String)
signal puzzle_closed()

var active_puzzle_id: String = ""
var target_code: String = ""
var current_input: String = ""
var puzzle_type: String = "numeric" # "numeric" | "colors"
var _verify_token: int = 0

var panel: PanelContainer
var title_lbl: Label
var hint_lbl: Label
var display_lbl: Label
var grid_box: GridContainer
var first_btn: Button

const SYMBOL_DEFS = [
	{"id": "FIRE", "label": "🔥 להבה", "color": Color("#ea580c")},
	{"id": "ICE", "label": "❄️ כפור", "color": Color("#0284c7")},
	{"id": "PRISM", "label": "💎 מנסרה", "color": Color("#9333ea")},
	{"id": "SUN", "label": "⚡ אנרגיה", "color": Color("#ca8a04")}
]

func _ready() -> void:
	layer = 20
	visible = false
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.04, 0.09, 0.78)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(440, 480)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0b1120")
	style.border_color = Color("#38bdf8")
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	title_lbl = Label.new()
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.add_theme_color_override("font_color", Color("#facc15"))
	vbox.add_child(title_lbl)

	hint_lbl = Label.new()
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.add_theme_font_size_override("font_size", 14)
	hint_lbl.add_theme_color_override("font_color", Color("#cbd5e1"))
	vbox.add_child(hint_lbl)

	var disp_panel := PanelContainer.new()
	var d_style := StyleBoxFlat.new()
	d_style.bg_color = Color("#020617")
	d_style.border_color = Color("#475569")
	d_style.set_border_width_all(2)
	d_style.set_corner_radius_all(8)
	d_style.set_content_margin_all(10)
	disp_panel.add_theme_stylebox_override("panel", d_style)
	vbox.add_child(disp_panel)

	display_lbl = Label.new()
	display_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	display_lbl.add_theme_font_size_override("font_size", 26)
	display_lbl.add_theme_color_override("font_color", Color("#38bdf8"))
	disp_panel.add_child(display_lbl)

	grid_box = GridContainer.new()
	grid_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid_box.add_theme_constant_override("h_separation", 10)
	grid_box.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid_box)

	var close_btn := Button.new()
	close_btn.text = "סגור מנעול (ESC / B)"
	close_btn.custom_minimum_size = Vector2(0, 40)
	close_btn.pressed.connect(close_puzzle)
	vbox.add_child(close_btn)

func open_numeric_lock(puzzle_id: String, title: String, subtitle: String, code: String) -> void:
	_verify_token += 1
	active_puzzle_id = puzzle_id
	puzzle_type = "numeric"
	target_code = code
	current_input = ""
	if is_instance_valid(title_lbl):
		title_lbl.text = title
	if is_instance_valid(hint_lbl):
		hint_lbl.text = subtitle
	_populate_numeric_grid()
	_refresh_display()
	visible = true
	if is_instance_valid(first_btn):
		first_btn.grab_focus()

func open_color_sequence_lock(puzzle_id: String, title: String, subtitle: String, sequence: Array[String]) -> void:
	_verify_token += 1
	active_puzzle_id = puzzle_id
	puzzle_type = "colors"
	target_code = ",".join(sequence)
	current_input = ""
	if is_instance_valid(title_lbl):
		title_lbl.text = title
	if is_instance_valid(hint_lbl):
		hint_lbl.text = subtitle
	_populate_color_grid()
	_refresh_display()
	visible = true
	if is_instance_valid(first_btn):
		first_btn.grab_focus()

func _populate_numeric_grid() -> void:
	if not is_instance_valid(grid_box):
		return
	for c in grid_box.get_children():
		c.queue_free()
	grid_box.columns = 3
	first_btn = null

	var keys: Array[String] = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "OK"]
	for k: String in keys:
		var btn := Button.new()
		btn.text = k
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 20)
		btn.pressed.connect(_on_num_key.bind(k))
		grid_box.add_child(btn)
		if first_btn == null:
			first_btn = btn

func _populate_color_grid() -> void:
	if not is_instance_valid(grid_box):
		return
	for c in grid_box.get_children():
		c.queue_free()
	grid_box.columns = 2
	first_btn = null

	for i in range(SYMBOL_DEFS.size()):
		var s: Dictionary = SYMBOL_DEFS[i]
		var btn := Button.new()
		btn.text = s["label"]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 18)
		var st := StyleBoxFlat.new()
		st.bg_color = s["color"]
		st.set_corner_radius_all(10)
		btn.add_theme_stylebox_override("normal", st)
		btn.pressed.connect(_on_symbol_key.bind(s["id"], i))
		grid_box.add_child(btn)
		if first_btn == null:
			first_btn = btn

	var clear_btn := Button.new()
	clear_btn.text = "איפוס רצף (C)"
	clear_btn.pressed.connect(_clear_input)
	grid_box.add_child(clear_btn)

func _on_num_key(k: String) -> void:
	if k == "C":
		_clear_input()
		return
	if k == "OK":
		_verify_solution()
		return
	if current_input.length() < target_code.length():
		current_input += k
		if is_instance_valid(AudioEngine6):
			AudioEngine6.play_keypad_beep(int(k) % 6)
		_refresh_display()
		if current_input.length() == target_code.length():
			_verify_solution()

func _on_symbol_key(sym_id: String, idx: int) -> void:
	if is_instance_valid(AudioEngine6):
		AudioEngine6.play_keypad_beep(idx)
	if current_input == "":
		current_input = sym_id
	else:
		current_input += "," + sym_id
	_refresh_display()
	var expected_count: int = target_code.split(",").size()
	var current_count: int = current_input.split(",").size()
	if current_count >= expected_count:
		_verify_solution()

func _clear_input() -> void:
	_verify_token += 1
	current_input = ""
	if is_instance_valid(AudioEngine6):
		AudioEngine6.play_keypad_beep(0)
	_refresh_display()

func _refresh_display() -> void:
	if not is_instance_valid(display_lbl):
		return
	if puzzle_type == "numeric":
		var masked: String = current_input
		while masked.length() < target_code.length():
			masked += " _ "
		display_lbl.text = masked
	else:
		if current_input == "":
			display_lbl.text = "[ בחר רצף סמלים ]"
		else:
			var parts: PackedStringArray = current_input.split(",")
			var icons: Array[String] = []
			for p: String in parts:
				for s: Dictionary in SYMBOL_DEFS:
					if str(s["id"]) == p:
						icons.append(str(s["label"]))
			display_lbl.text = " ➔ ".join(icons)

func _verify_solution() -> void:
	_verify_token += 1
	var my_token := _verify_token
	var solved_id := active_puzzle_id

	if current_input == target_code:
		if is_instance_valid(AudioEngine6):
			AudioEngine6.play_unlock_success()
		if is_instance_valid(display_lbl):
			display_lbl.add_theme_color_override("font_color", Color("#22c55e"))
			display_lbl.text = "✓ נפתח בהצלחה!"
		await get_tree().create_timer(0.55).timeout
		if not is_inside_tree() or my_token != _verify_token:
			return
		if is_instance_valid(display_lbl):
			display_lbl.add_theme_color_override("font_color", Color("#38bdf8"))
		visible = false
		emit_signal("puzzle_solved", solved_id)
	else:
		if is_instance_valid(AudioEngine6):
			AudioEngine6.play_error_buzz()
		if is_instance_valid(display_lbl):
			display_lbl.add_theme_color_override("font_color", Color("#ef4444"))
			display_lbl.text = "✗ קוד שגוי"
		await get_tree().create_timer(0.55).timeout
		if not is_inside_tree() or my_token != _verify_token:
			return
		if is_instance_valid(display_lbl):
			display_lbl.add_theme_color_override("font_color", Color("#38bdf8"))
		current_input = ""
		_refresh_display()

func close_puzzle() -> void:
	_verify_token += 1
	visible = false
	emit_signal("puzzle_closed")

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("skip_cutscene"):
		close_puzzle()
		get_viewport().set_input_as_handled()
