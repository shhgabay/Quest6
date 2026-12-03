extends Node

var _sfx_player: AudioStreamPlayer
var _bgm_player: AudioStreamPlayer
var _bgm_gen: AudioStreamGeneratorPlayback
var is_muted: bool = false
var _bgm_enabled: bool = false
var _bgm_stage: int = 1
var _bgm_is_ice: bool = false
var _bgm_phase: float = 0.0
var _step_timer: float = 0.0
var _step_index: int = 0

func _ready() -> void:
	_sfx_player = AudioStreamPlayer.new()
	var sfx_gen := AudioStreamGenerator.new()
	sfx_gen.mix_rate = 22050.0
	sfx_gen.buffer_length = 0.25
	_sfx_player.stream = sfx_gen
	add_child(_sfx_player)
	_sfx_player.play()

	_bgm_player = AudioStreamPlayer.new()
	var bgm_gen := AudioStreamGenerator.new()
	bgm_gen.mix_rate = 22050.0
	bgm_gen.buffer_length = 0.35
	_bgm_player.volume_db = -14.0
	_bgm_player.stream = bgm_gen
	add_child(_bgm_player)
	_bgm_player.play()
	_bgm_gen = _bgm_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _process(delta: float) -> void:
	if is_muted or not _bgm_enabled or _bgm_gen == null:
		return
	_fill_bgm_buffer(delta)

func set_stage_music(stage_num: int, is_ice: bool) -> void:
	_bgm_stage = clampi(stage_num, 1, 10)
	_bgm_is_ice = is_ice
	_step_index = 0
	_step_timer = 0.0

func set_music_active(active: bool) -> void:
	_bgm_enabled = active

func toggle_mute() -> void:
	is_muted = !is_muted

func _get_stage_chord_freqs() -> PackedFloat32Array:
	var pitch_shift := 1.04 if _bgm_is_ice else 1.0
	match _bgm_stage:
		1:
			return PackedFloat32Array([110.0 * pitch_shift, 164.81 * pitch_shift, 196.0 * pitch_shift, 220.0 * pitch_shift])
		2:
			return PackedFloat32Array([123.47 * pitch_shift, 185.0 * pitch_shift, 246.94 * pitch_shift, 293.66 * pitch_shift])
		3:
			return PackedFloat32Array([130.81 * pitch_shift, 196.0 * pitch_shift, 261.63 * pitch_shift, 311.13 * pitch_shift])
		4:
			return PackedFloat32Array([146.83 * pitch_shift, 220.0 * pitch_shift, 277.18 * pitch_shift, 329.63 * pitch_shift])
		5:
			return PackedFloat32Array([98.0 * pitch_shift, 146.83 * pitch_shift, 196.0 * pitch_shift, 233.08 * pitch_shift])
		6:
			return PackedFloat32Array([110.0 * pitch_shift, 130.81 * pitch_shift, 164.81 * pitch_shift, 246.94 * pitch_shift])
		7:
			return PackedFloat32Array([164.81 * pitch_shift, 246.94 * pitch_shift, 329.63 * pitch_shift, 392.0 * pitch_shift])
		8:
			return PackedFloat32Array([87.31 * pitch_shift, 130.81 * pitch_shift, 174.61 * pitch_shift, 207.65 * pitch_shift])
		9:
			return PackedFloat32Array([138.59 * pitch_shift, 207.65 * pitch_shift, 277.18 * pitch_shift, 349.23 * pitch_shift])
		10:
			return PackedFloat32Array([110.0 * pitch_shift, 220.0 * pitch_shift, 261.63 * pitch_shift, 329.63 * pitch_shift])
		_:
			return PackedFloat32Array([110.0, 164.81, 220.0, 261.63])

func _fill_bgm_buffer(delta: float) -> void:
	var frames_available := _bgm_gen.get_frames_available()
	if frames_available <= 0:
		return

	var step_duration := 0.34 - (_bgm_stage * 0.012)
	if _bgm_is_ice:
		step_duration *= 1.12

	_step_timer += delta
	if _step_timer >= step_duration:
		_step_timer = 0.0
		_step_index = (_step_index + 1) % 8

	var notes := _get_stage_chord_freqs()
	var bass_freq: float = notes[0] * 0.5
	var arp_freq: float = notes[_step_index % notes.size()]
	var pad_freq: float = notes[1]

	var mix_rate := 22050.0
	var to_write := mini(frames_available, 512)
	for i in range(to_write):
		var t := _bgm_phase
		var bass := sin(TAU * bass_freq * t) * 0.24
		var arp := (1.0 if fmod(t * arp_freq, 1.0) < 0.5 else -1.0) * 0.07
		var pad := sin(TAU * pad_freq * t + sin(TAU * (1.5 + _bgm_stage * 0.25) * t) * 0.35) * 0.11

		if _bgm_stage in [3, 6, 9, 10] and _step_index % 2 == 0:
			var pulse_env := exp(-fmod(_step_timer, step_duration) * 14.0)
			bass += sin(TAU * (bass_freq * 2.0) * t) * 0.14 * pulse_env

		var sample := clampf(bass + arp + pad, -0.85, 0.85)
		_bgm_gen.push_frame(Vector2(sample, sample))
		_bgm_phase += 1.0 / mix_rate

func _play_tone_sequence(freqs: Array, duration_per_tone: float, wave_type: String = "sine", vol: float = 0.25) -> void:
	if is_muted or not is_instance_valid(_sfx_player):
		return
	var gen := _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if gen == null:
		return
	var mix_rate := 22050.0
	for f: float in freqs:
		var samples := int(duration_per_tone * mix_rate)
		for i in range(samples):
			var t := float(i) / mix_rate
			var env := 1.0 - (float(i) / float(maxi(samples, 1)))
			var raw := 0.0
			match wave_type:
				"saw":
					raw = 2.0 * (f * t - floor(0.5 + f * t))
				"square":
					raw = 1.0 if sin(TAU * f * t) >= 0.0 else -1.0
				_:
					raw = sin(TAU * f * t)
			var val := raw * env * vol
			if gen.can_push_buffer(1):
				gen.push_frame(Vector2(val, val))

func play_fire_shift() -> void:
	_play_tone_sequence([150.0, 220.0, 310.0], 0.07, "saw", 0.22)

func play_ice_shift() -> void:
	_play_tone_sequence([880.0, 1174.66, 1567.98], 0.07, "sine", 0.20)

func play_keypad_beep(digit_val: int = 1) -> void:
	var base := 440.0 + float(digit_val) * 55.0
	_play_tone_sequence([base], 0.06, "square", 0.14)

func play_error_buzz() -> void:
	_play_tone_sequence([190.0, 135.0], 0.09, "square", 0.18)

func play_unlock_success() -> void:
	_play_tone_sequence([523.25, 659.25, 783.99, 1046.5], 0.11, "sine", 0.26)
