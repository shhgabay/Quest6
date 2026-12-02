extends Node

var is_muted: bool = false
var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback

func _ready() -> void:
	player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.25
	player.stream = gen
	add_child(player)
	player.play()
	playback = player.get_stream_playback()

func toggle_mute() -> void:
	is_muted = !is_muted

func play_fire_shift() -> void:
	_play_sweep(260.0, 140.0, 0.22, 0.25)

func play_ice_shift() -> void:
	_play_sweep(520.0, 980.0, 0.24, 0.22)

func play_keypad_beep(pitch_idx: int = 0) -> void:
	var f := 440.0 + float(pitch_idx) * 55.0
	_play_sweep(f, f * 1.05, 0.08, 0.2)

func play_unlock_success() -> void:
	_play_sweep(440.0, 880.0, 0.35, 0.28)

func play_error_buzz() -> void:
	_play_sweep(160.0, 110.0, 0.25, 0.25)

func _play_sweep(f_start: float, f_end: float, duration: float, vol: float) -> void:
	if is_muted or playback == null:
		return
	var rate := 22050.0
	var frames := int(rate * duration)
	var available := playback.get_frames_available()
	frames = mini(frames, available)
	var phase := 0.0
	for i in range(frames):
		var t := float(i) / float(maxi(frames, 1))
		var freq := lerpf(f_start, f_end, t)
		var env := (1.0 - t) * vol
		var sample := sin(phase * TAU) * env
		playback.push_frame(Vector2(sample, sample))
		phase += freq / rate
