extends Node

signal polarity_changed(is_ice_mode: bool)
signal stage_changed(stage_index: int)
signal inventory_updated()
signal clue_added(clue_data: Dictionary)
signal dialogue_requested(speaker: String, text: String)
signal character_changed(char_id: String)

enum Polarity { FIRE, ICE }

var current_polarity: Polarity = Polarity.FIRE
var current_stage: int = 1
var max_unlocked_stage: int = 1
var player_name: String = "שחר"
var selected_character_id: String = "sentinel"
var stage_start_msec: int = 0

var inventory: Array[Dictionary] = []
var selected_item_id: String = ""
var clues_log: Array[Dictionary] = []
var stage_flags: Dictionary = {}

# 5 דמויות ריאליסטיות בסגנון אולפן 3D (תואם לתמונות בתיקיית res://assets/portraits/)
const CHARACTERS = [
	{
		"id": "sarah",
		"name": "שרה (Sarah)",
		"role": "חוקרת התעלומות",
		"portrait": "res://assets/portraits/sarah.jpg",
		"suit_color": Color("#1e3a8a"),
		"accent_color": Color("#38bdf8")
	},
	{
		"id": "sentinel",
		"name": "סנטינל-X",
		"role": "מהנדס הממדים",
		"portrait": "res://assets/portraits/wizard.jpg",
		"suit_color": Color("#312e81"),
		"accent_color": Color("#a855f7")
	},
	{
		"id": "ariel",
		"name": "אריאל",
		"role": "סיירת הכפור",
		"portrait": "res://assets/portraits/ariel.jpg",
		"suit_color": Color("#0369a1"),
		"accent_color": Color("#7dd3fc")
	},
	{
		"id": "liam",
		"name": "ליאם",
		"role": "מומחה הלהבה",
		"portrait": "res://assets/portraits/liam.jpg",
		"suit_color": Color("#9a3412"),
		"accent_color": Color("#fb923c")
	},
	{
		"id": "noa",
		"name": "נועה",
		"role": "פורצת הצפנים",
		"portrait": "res://assets/portraits/noa.jpg",
		"suit_color": Color("#065f46"),
		"accent_color": Color("#34d399")
	}
]

const STAGES = {
	1: {
		"title": "שלב 1: מבואת הלהבה והכפור",
		"subtitle": "אולם הכניסה של הארכיטקט",
		"mission": "מצא את קוד הכספת הראשונה וחצה את גשר המציאויות אל דלת היציאה.",
		"cutscene_video": "res://assets/cutscenes/stage_01.ogv"
	},
	2: {
		"title": "שלב 2: ספריית הכתובות הנסתרות",
		"subtitle": "הארכיון התרמי",
		"mission": "הצלב בין רמזים שנחשפים רק בחום לבין סמלים המופיעים רק בקור.",
		"cutscene_video": "res://assets/cutscenes/stage_02.ogv"
	},
	3: {
		"title": "שלב 3: חדר השעונים והקיטור",
		"subtitle": "מגדל המנגנונים",
		"mission": "הפשר את 3 שסתומי הקרח בממד האש כדי לשחרר לחץ ולחשוף את קוד השעון.",
		"cutscene_video": "res://assets/cutscenes/stage_03.ogv"
	},
	4: {
		"title": "שלב 4: גלריית המראות השבורות",
		"subtitle": "אגף ההשתקפויות",
		"mission": "נווט בזיגזג בין מחיצות אש וקרח ושחזר את רצף 4 הסמלים.",
		"cutscene_video": "res://assets/cutscenes/stage_04.ogv"
	},
	5: {
		"title": "שלב 5: מעבדת מצבי הצבירה",
		"subtitle": "אגף האלכימיה",
		"mission": "בדוק את 3 מכלי הניסוי בשני הממדים והזן את קוד התגובה הכימית.",
		"cutscene_video": "res://assets/cutscenes/stage_05.ogv"
	},
	6: {
		"title": "שלב 6: כספת המנסרות",
		"subtitle": "הבנק התת-קרקעי",
		"mission": "פצח מנעול משולב של מספרים וצבעים המוגן במערכת אזעקה כפולה.",
		"cutscene_video": "res://assets/cutscenes/stage_06.ogv"
	},
	7: {
		"title": "שלב 7: חממת הקריסטל והלבה",
		"subtitle": "הגן הבוטני הקוטבי",
		"mission": "הובל אנרגיית אור דרך גבישי קרח מבלי להמיס את הנתיב.",
		"cutscene_video": "res://assets/cutscenes/stage_07.ogv"
	},
	8: {
		"title": "שלב 8: מצפה הכוכבים המפוצל",
		"subtitle": "הכיפה העליונה",
		"mission": "כייל את עדשות הטלסקופ בין שמי האש לשמי הכפור.",
		"cutscene_video": "res://assets/cutscenes/stage_08.ogv"
	},
	9: {
		"title": "שלב 9: מבוך הזיכרון המרחבי",
		"subtitle": "המרתף העמוק",
		"mission": "נווט בין חדרים שמשנים את המבנה שלהם בכל מעבר ממד.",
		"cutscene_video": "res://assets/cutscenes/stage_09.ogv"
	},
	10: {
		"title": "שלב 10: לשכת הארכיטקט — הליבה",
		"subtitle": "המבחן הסופי",
		"mission": "אזן את ליבת האש והקרח ופתח את השער הראשי של האחוזה.",
		"cutscene_video": "res://assets/cutscenes/stage_10.ogv"
	}
}

func _ready() -> void:
	_setup_input_actions()
	reset_stage_state(1)

func get_selected_character() -> Dictionary:
	for c: Dictionary in CHARACTERS:
		if str(c["id"]) == selected_character_id:
			return c
	return CHARACTERS[0]

func set_selected_character(char_id: String) -> void:
	selected_character_id = char_id
	emit_signal("character_changed", char_id)

func _setup_input_actions() -> void:
	_ensure_action("move_left", [KEY_A, KEY_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_ensure_action("move_right", [KEY_D, KEY_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_ensure_action("move_forward", [KEY_W, KEY_UP], JOY_AXIS_LEFT_Y, -1.0)
	_ensure_action("move_back", [KEY_S, KEY_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_ensure_action("cam_left", [KEY_J], JOY_AXIS_RIGHT_X, -1.0)
	_ensure_action("cam_right", [KEY_L], JOY_AXIS_RIGHT_X, 1.0)

	_ensure_button_action("shift_polarity", [KEY_Q, KEY_SPACE], [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_Y])
	_ensure_button_action("interact", [KEY_E, KEY_ENTER], [JOY_BUTTON_A])
	_ensure_button_action("toggle_hint", [KEY_H], [JOY_BUTTON_X])
	_ensure_button_action("skip_cutscene", [KEY_ESCAPE, KEY_SPACE], [JOY_BUTTON_START, JOY_BUTTON_B])

func _ensure_action(action_name: String, keys: Array[Key], joy_axis: JoyAxis, axis_dir: float) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, 0.25)
	for k: Key in keys:
		var ev := InputEventKey.new()
		ev.keycode = k
		InputMap.action_add_event(action_name, ev)
	var j_ev := InputEventJoypadMotion.new()
	j_ev.axis = joy_axis
	j_ev.axis_value = axis_dir
	InputMap.action_add_event(action_name, j_ev)

func _ensure_button_action(action_name: String, keys: Array[Key], joy_buttons: Array[JoyButton]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for k: Key in keys:
		var ev := InputEventKey.new()
		ev.keycode = k
		InputMap.action_add_event(action_name, ev)
	for b: JoyButton in joy_buttons:
		var j_ev := InputEventJoypadButton.new()
		j_ev.button_index = b
		InputMap.action_add_event(action_name, j_ev)

func reset_stage_state(stage_num: int) -> void:
	current_stage = clampi(stage_num, 1, 10)
	current_polarity = Polarity.FIRE
	selected_item_id = ""
	inventory.clear()
	clues_log.clear()
	stage_flags.clear()
	stage_start_msec = Time.get_ticks_msec()
	emit_signal("inventory_updated")
	emit_signal("stage_changed", current_stage)
	emit_signal("polarity_changed", false)

func toggle_polarity() -> void:
	current_polarity = Polarity.ICE if current_polarity == Polarity.FIRE else Polarity.FIRE
	emit_signal("polarity_changed", is_ice())

func is_ice() -> bool:
	return current_polarity == Polarity.ICE

func add_item(id: String, item_name: String, icon: String, desc: String) -> void:
	for item: Dictionary in inventory:
		if str(item["id"]) == id:
			return
	inventory.append({"id": id, "name": item_name, "icon": icon, "desc": desc})
	emit_signal("inventory_updated")

func has_item(id: String) -> bool:
	for item: Dictionary in inventory:
		if str(item["id"]) == id:
			return true
	return false

func select_item(id: String) -> void:
	selected_item_id = "" if selected_item_id == id else id
	emit_signal("inventory_updated")

func record_clue(title: String, detail: String, dimension_tag: String) -> void:
	for c: Dictionary in clues_log:
		if str(c["title"]) == title:
			return
	var entry := {"title": title, "detail": detail, "dimension": dimension_tag}
	clues_log.append(entry)
	emit_signal("clue_added", entry)

func say(speaker: String, text: String) -> void:
	emit_signal("dialogue_requested", speaker, text)

func get_elapsed_time_str() -> String:
	var sec := int(float(Time.get_ticks_msec() - stage_start_msec) / 1000.0)
	return "%02d:%02d" % [int(sec / 60.0), sec % 60]
