extends Node
## 程序化古风修仙音效引擎：内存合成 14 种 AudioStreamWAV 短音效 + 8 声道池化防爆音

const SAMPLE_RATE := 22050
const POOL_SIZE := 8
const MIN_INTERVAL_MS := 35

var bgm_enabled: bool = true
var bgm_volume: float = 0.70
var sfx_volume: float = 0.85
var _bgm_player: AudioStreamPlayer
var _cur_bgm_track: String = ""
var _bgm_cache: Dictionary = {}
var sfx_enabled: bool = true
var reduce_shake: bool = false
var muted: bool:
	get:
		return not sfx_enabled
	set(v):
		sfx_enabled = not v

func set_muted(v: bool) -> void:
	sfx_enabled = not v

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _last_play_ms: Dictionary = {}

func _ready() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Master"
	add_child(_bgm_player)
	set_bgm_volume(bgm_volume)
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_build_all_sfx()

func set_bgm_volume(v: float) -> void:
	bgm_volume = clampf(v, 0.0, 1.0)
	if _bgm_player != null:
		_bgm_player.volume_db = linear_to_db(maxf(0.001, bgm_volume)) - 6.0
		if bgm_volume <= 0.005:
			_bgm_player.volume_linear = 0.0

func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)

func set_bgm_enabled(v: bool) -> void:
	bgm_enabled = v
	if _bgm_player == null:
		return
	if not v:
		_bgm_player.stop()
	elif not _cur_bgm_track.is_empty():
		play_bgm(_cur_bgm_track)

func play_bgm(track_name: String) -> void:
	if _bgm_player == null:
		_cur_bgm_track = track_name
		return
	if _cur_bgm_track == track_name and _bgm_player.playing:
		return
	_cur_bgm_track = track_name
	if not bgm_enabled:
		return
	var stream: AudioStream = _bgm_cache.get(track_name)
	if stream == null:
		for ext in ["mp3", "ogg", "wav"]:
			var path: String = "res://assets/audio/bgm_%s.%s" % [track_name, ext]
			if ResourceLoader.exists(path):
				stream = load(path) as AudioStream
				if stream != null:
					break
		if stream == null:
			stream = _build_pentatonic_bgm_fallback(track_name)
		if stream is AudioStreamWAV:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
		elif stream is AudioStreamMP3 or stream is AudioStreamOggVorbis:
			stream.loop = true
		_bgm_cache[track_name] = stream
	_bgm_player.stream = stream
	_bgm_player.play()

func _build_pentatonic_bgm_fallback(track_name: String) -> AudioStreamWAV:
	var notes: Array = [261.63, 293.66, 329.63, 392.0, 440.0, 392.0, 329.63, 293.66, 261.63, 329.63, 392.0, 440.0, 523.25, 440.0, 392.0, 293.66]
	if track_name == "battle":
		notes = [329.63, 392.0, 440.0, 523.25, 440.0, 392.0, 329.63, 293.66, 261.63, 329.63, 392.0, 523.25, 440.0, 392.0, 293.66, 261.63]
	var step: float = 0.45 if track_name == "battle" else 0.65
	var count: int = int(step * notes.size() * SAMPLE_RATE)
	var buffer: PackedByteArray = PackedByteArray()
	buffer.resize(count * 2)
	for i in range(count):
		var t: float = float(i) / SAMPLE_RATE
		var index: int = mini(int(t / step), notes.size() - 1)
		var local_t: float = t - index * step
		var freq: float = float(notes[index])
		var envelope: float = minf(local_t * 100.0, 1.0) * exp(-local_t * 4.0)
		var fade: float = minf(1.0, minf(t * 10.0, (float(count - i) / SAMPLE_RATE) * 10.0))
		var sample: float = (sin(TAU * freq * local_t) + 0.25 * sin(TAU * freq * 2.0 * local_t) + 0.1 * sin(TAU * freq * 3.0 * local_t)) * envelope * fade * 0.3
		buffer.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = buffer
	return wav

func has_sfx(sfx_name: String) -> bool:
	return _streams.has(sfx_name)

func get_sfx_count() -> int:
	return _streams.size()

func play_sfx(sfx_name: String, vol_db: float = -6.0, pitch_jitter: float = 0.08) -> void:
	if not sfx_enabled or sfx_volume <= 0.005 or not _streams.has(sfx_name):
		return
	var now_ms := Time.get_ticks_msec()
	var prev_ms := int(_last_play_ms.get(sfx_name, -9999))
	if now_ms - prev_ms < MIN_INTERVAL_MS:
		return
	_last_play_ms[sfx_name] = now_ms

	if _players.is_empty():
		return
	var player := _players[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _players.size()
	player.stream = _streams[sfx_name]
	player.volume_db = vol_db + linear_to_db(maxf(0.001, sfx_volume))
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play()

func _build_all_sfx() -> void:
	# 1. 玉石/木鱼清脆短音 (60ms)
	_streams["ui_click"] = _synth_tone(0.06, func(t: float, _p: float) -> float:
		var env := exp(-t * 55.0)
		return (sin(TAU * 980.0 * t) * 0.65 + sin(TAU * 1960.0 * t) * 0.25) * env * 0.65
	)
	# 2. 宣纸轻拂/微风悬停 (35ms)
	_streams["ui_hover"] = _synth_tone(0.035, func(t: float, p: float) -> float:
		var env := sin(PI * p) * exp(-t * 30.0)
		return (sin(TAU * 1320.0 * t) * 0.35 + randf_range(-0.25, 0.25)) * env * 0.35
	)
	# 3. 剑气啸声 (140ms)
	_streams["sword_slash"] = _synth_tone(0.14, func(t: float, p: float) -> float:
		var freq := lerpf(1650.0, 420.0, p)
		var env := pow(1.0 - p, 1.4)
		return (sin(TAU * freq * t) * 0.5 + randf_range(-0.45, 0.45) * (1.0 - p)) * env * 0.55
	)
	# 4. 符箓燃爆 (180ms)
	_streams["talisman_cast"] = _synth_tone(0.18, func(t: float, p: float) -> float:
		var freq := lerpf(520.0, 140.0, p)
		var env := exp(-t * 14.0)
		return (sin(TAU * freq * t) * 0.6 + randf_range(-0.45, 0.45)) * env * 0.65
	)
	# 5. 轻击闷响 (70ms)
	_streams["hit_light"] = _synth_tone(0.07, func(t: float, p: float) -> float:
		var freq := lerpf(240.0, 90.0, p)
		var env := exp(-t * 42.0)
		return (sin(TAU * freq * t) * 0.75 + randf_range(-0.25, 0.25)) * env * 0.6
	)
	# 6. 金属铿锵暴击重响 (130ms)
	_streams["hit_crit"] = _synth_tone(0.13, func(t: float, p: float) -> float:
		var freq := lerpf(1180.0, 560.0, p)
		var env := exp(-t * 20.0)
		var clang := sin(TAU * freq * t) * 0.55 + sin(TAU * freq * 1.47 * t) * 0.35 + sin(TAU * 160.0 * t) * 0.35
		return clang * env * 0.7
	)
	# 7. 水墨消散低沉滑音 (200ms)
	_streams["unit_death"] = _synth_tone(0.20, func(t: float, p: float) -> float:
		var freq := lerpf(320.0, 75.0, p)
		var env := (1.0 - p) * exp(-t * 8.0)
		return (sin(TAU * freq * t) * 0.7 + randf_range(-0.2, 0.2) * (1.0 - p)) * env * 0.6
	)
	# 8. 万剑齐发清越剑鸣 (320ms)
	_streams["edict_rain"] = _synth_tone(0.32, func(t: float, p: float) -> float:
		var env := sin(PI * minf(1.0, p * 4.0)) * exp(-t * 5.0)
		var chord := sin(TAU * 880.0 * t) + sin(TAU * 1320.0 * t) * 0.7 + sin(TAU * 1760.0 * t) * 0.5
		return (chord * 0.35 + randf_range(-0.15, 0.15)) * env * 0.6
	)
	# 9. 玄龟固阵古钟共鸣 (380ms)
	_streams["edict_turtle"] = _synth_tone(0.38, func(t: float, _p: float) -> float:
		var env := exp(-t * 6.5)
		var bell := sin(TAU * 220.0 * t) * 0.65 + sin(TAU * 440.0 * t) * 0.35 + sin(TAU * 660.0 * t) * 0.2
		return bell * env * 0.7
	)
	# 10. 五行破阵雷火轰鸣 (400ms)
	_streams["edict_five"] = _synth_tone(0.40, func(t: float, p: float) -> float:
		var freq := lerpf(280.0, 58.0, p)
		var env := exp(-t * 5.5)
		return (sin(TAU * freq * t) * 0.6 + randf_range(-0.55, 0.55) * (1.0 - p * 0.5)) * env * 0.72
	)
	# 11. 妖兽嘶吼预警 (280ms)
	_streams["boss_warn"] = _synth_tone(0.28, func(t: float, p: float) -> float:
		var freq := lerpf(150.0, 95.0, sin(PI * p)) + sin(TAU * 28.0 * t) * 18.0
		var env := sin(PI * p) * 0.9
		return (sin(TAU * freq * t) * 0.65 + sin(TAU * freq * 2.02 * t) * 0.3 + randf_range(-0.2, 0.2)) * env * 0.7
	)
	# 12. 五声音阶上行突破/参悟 (320ms: 宮商角徵羽 523/587/659/784/880)
	_streams["level_up"] = _synth_arpeggio([523.25, 587.33, 659.25, 783.99, 880.0], 0.32, 0.65)
	# 13. 大获全胜 (450ms)
	_streams["victory"] = _synth_arpeggio([440.0, 523.25, 659.25, 880.0], 0.45, 0.7)
	# 14. 暂退重整 (450ms)
	_streams["defeat"] = _synth_arpeggio([392.0, 329.63, 293.66, 220.0], 0.45, 0.6)
	# 15. 天劫雷鸣轰响 (480ms)
	_streams["tribulation_thunder"] = _synth_tone(0.48, func(t: float, p: float) -> float:
		var freq := lerpf(320.0, 48.0, p)
		var crack := sin(TAU * 920.0 * t) * exp(-t * 28.0) * 0.45
		var rumble := (sin(TAU * freq * t) * 0.55 + randf_range(-0.65, 0.65)) * exp(-t * 4.2)
		return (crack + rumble) * 0.75
	)
	# 16. 丹炉成丹清越铃鸣 (300ms)
	_streams["alchemy_done"] = _synth_arpeggio([659.25, 783.99, 1046.5], 0.30, 0.62)
	# 17. 奇遇玉简清音 (280ms)
	_streams["event_chime"] = _synth_arpeggio([587.33, 880.0, 1174.66], 0.28, 0.58)
	# 18. 红颜同心援护琴音 (360ms)
	_streams["beauty_chime"] = _synth_arpeggio([659.25, 783.99, 987.77, 1318.51], 0.36, 0.65)
	# 19. 镇妖古塔开战古钟声 (440ms)
	_streams["tower_gong"] = _synth_tone(0.44, func(t: float, _p: float) -> float:
		var env := exp(-t * 4.8)
		var g := sin(TAU * 130.81 * t) * 0.65 + sin(TAU * 261.63 * t) * 0.35 + sin(TAU * 392.0 * t) * 0.22
		return g * env * 0.72
	)

func _synth_tone(duration: float, sample_fn: Callable) -> AudioStreamWAV:
	var n := maxi(1, int(duration * SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(n * 2)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var p := float(i) / float(n)
		var val := clampf(float(sample_fn.call(t, p)), -1.0, 1.0)
		buf.encode_s16(i * 2, int(val * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	return wav

func _synth_arpeggio(notes: Array, total_dur: float, amp: float) -> AudioStreamWAV:
	var n := maxi(1, int(total_dur * SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var step_len := total_dur / float(maxi(1, notes.size()))
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var idx := mini(notes.size() - 1, int(t / step_len))
		var local_t := t - float(idx) * step_len
		var freq: float = float(notes[idx])
		var env := exp(-local_t * 14.0) * (1.0 - float(i) / float(n) * 0.25)
		var s := (sin(TAU * freq * t) * 0.7 + sin(TAU * freq * 2.0 * t) * 0.22) * env * amp
		buf.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	return wav
