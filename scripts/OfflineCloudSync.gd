extends Node

const PROJECT_ID = "quest6-5625a"
const BASE_URL = "https://firestore.googleapis.com/v1/projects/" + PROJECT_ID + "/databases/(default)/documents"
const SAVE_FILE = "user://quest6_save.json"

var http_sync: HTTPRequest
var local_data: Dictionary = {
	"player_name": "שחקן",
	"max_unlocked_stage": 1,
	"completed_stages": {},
	"pending_sync": []
}

func _ready() -> void:
	http_sync = HTTPRequest.new()
	http_sync.timeout = 8.0
	http_sync.request_completed.connect(_on_sync_completed)
	add_child(http_sync)
	_load_local()
	flush_pending_sync()

func _load_local() -> void:
	if FileAccess.file_exists(SAVE_FILE):
		var f := FileAccess.open(SAVE_FILE, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				local_data.merge(parsed, true)
	PolarityState.player_name = local_data.get("player_name", "שחקן")
	PolarityState.max_unlocked_stage = int(local_data.get("max_unlocked_stage", 1))

func _save_local() -> void:
	local_data["player_name"] = PolarityState.player_name
	local_data["max_unlocked_stage"] = PolarityState.max_unlocked_stage
	var f := FileAccess.open(SAVE_FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(local_data, "\t"))
		f.close()

func record_stage_clear(stage_num: int, time_str: String) -> void:
	var key := str(stage_num)
	local_data["completed_stages"][key] = time_str
	if stage_num + 1 > PolarityState.max_unlocked_stage and stage_num < 10:
		PolarityState.max_unlocked_stage = stage_num + 1

	var pending: Array = local_data.get("pending_sync", [])
	pending.append({
		"name": PolarityState.player_name,
		"stage": stage_num,
		"time": time_str,
		"timestamp": Time.get_datetime_string_from_system(true) + "Z"
	})
	local_data["pending_sync"] = pending
	_save_local()
	flush_pending_sync()

func flush_pending_sync() -> void:
	var pending: Array = local_data.get("pending_sync", [])
	if pending.is_empty():
		return
	if http_sync.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return

	var item: Dictionary = pending[0]
	var payload := {
		"fields": {
			"name": {"stringValue": str(item.get("name", "שחקן"))},
			"time": {"stringValue": "שלב %s - %s" % [str(item.get("stage", 1)), str(item.get("time", "00:00"))]},
			"stage": {"integerValue": str(item.get("stage", 1))},
			"createdAt": {"timestampValue": str(item.get("timestamp", ""))}
		}
	}
	var headers := ["Content-Type: application/json"]
	http_sync.request(BASE_URL + "/leaderboard", headers, HTTPClient.METHOD_POST, JSON.stringify(payload))

func _on_sync_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and (response_code == 200 or response_code == 201):
		var pending: Array = local_data.get("pending_sync", [])
		if not pending.is_empty():
			pending.pop_front()
			local_data["pending_sync"] = pending
			_save_local()
			if not pending.is_empty():
				flush_pending_sync()
