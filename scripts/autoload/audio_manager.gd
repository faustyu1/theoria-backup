extends Node

const SAMPLE_RATE := 22050
const POOL_SIZE := 14

var _sounds: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _bgm_player: AudioStreamPlayer
var _bgm_mode: String = "normal"
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 0xBACC0DE
	_build_sfx_bank()
	_setup_players()
	if GameState:
		GameState.mute_changed.connect(_on_mute_changed)
		_on_mute_changed(GameState.muted)


func _exit_tree() -> void:
	if _bgm_player:
		_bgm_player.stop()
		_bgm_player.stream = null
	for p in _players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_sounds.clear()


func _setup_players() -> void:
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Master"
	_bgm_player.volume_db = -18.0
	_bgm_player.stream = _sounds["bgm_loop"]
	add_child(_bgm_player)


func start_bgm() -> void:
	if _bgm_player and not _is_muted():
		if _bgm_mode != "normal":
			_bgm_mode = "normal"
			_bgm_player.stream = _sounds["bgm_loop"]
		if not _bgm_player.playing:
			_bgm_player.play()


func set_boss_bgm(active: bool) -> void:
	if not _bgm_player:
		return
	var target_mode := "boss" if active else "normal"
	if target_mode == _bgm_mode:
		return
	_bgm_mode = target_mode
	var was_playing := _bgm_player.playing
	_bgm_player.stop()
	_bgm_player.stream = _sounds["bgm_boss"] if active else _sounds["bgm_loop"]
	if was_playing and not _is_muted():
		_bgm_player.play()


func stop_bgm() -> void:
	if _bgm_player and _bgm_player.playing:
		_bgm_player.stop()


func set_bgm_intensity(ratio: float) -> void:
	if not _bgm_player:
		return
	_bgm_player.pitch_scale = lerpf(0.96, 1.18, clampf(ratio, 0.0, 1.0))
	_bgm_player.volume_db = -80.0 if _is_muted() else lerpf(-19.0, -13.0, clampf(ratio, 0.0, 1.0))


func play(sfx_name: String, volume_db: float = -6.0, pitch_scale: float = 1.0) -> void:
	if _is_muted():
		return
	if not _sounds.has(sfx_name):
		return
	var p := _players[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % POOL_SIZE
	p.stream = _sounds[sfx_name]
	p.volume_db = volume_db
	p.pitch_scale = clampf(pitch_scale, 0.45, 2.2)
	p.play()


func _is_muted() -> bool:
	return GameState != null and GameState.muted


func _on_mute_changed(is_muted: bool) -> void:
	if _bgm_player:
		if is_muted:
			_bgm_player.stop()
		else:
			_bgm_player.volume_db = -17.0


func _build_sfx_bank() -> void:
	_sounds["backup"] = _gen_backup_sfx()
	_sounds["auto_fork"] = _gen_auto_fork_sfx()
	_sounds["compress"] = _gen_compress_sfx()
	_sounds["purge"] = _gen_purge_sfx()
	_sounds["restore"] = _gen_restore_sfx()
	_sounds["shoot"] = _gen_shoot_sfx()
	_sounds["enemy_hit"] = _gen_enemy_hit_sfx()
	_sounds["enemy_die"] = _gen_enemy_die_sfx()
	_sounds["oom_beep"] = _gen_oom_beep_sfx()
	_sounds["enospc"] = _gen_enospc_sfx()
	_sounds["format_siren"] = _gen_format_siren_sfx()
	_sounds["upgrade"] = _gen_upgrade_sfx()
	_sounds["game_over"] = _gen_game_over_sfx()
	_sounds["victory"] = _gen_victory_sfx()
	_sounds["boss_spawn"] = _gen_boss_spawn_sfx()
	_sounds["synergy"] = _gen_synergy_sfx()
	_sounds["shard"] = _gen_shard_sfx()
	_sounds["chat_blip"] = _gen_chat_blip_sfx()
	_sounds["bgm_loop"] = _gen_bgm_loop()
	_sounds["bgm_boss"] = _gen_bgm_boss_loop()


func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	var count := samples.size()
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var v := clampi(int(samples[i] * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, v)
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = count
	return wav


func _bitcrush(x: float, levels: float) -> float:
	return round(x * levels) / levels


func _gen_backup_sfx() -> AudioStreamWAV:
	# Crunchy floppy-click + rising glitch FM chirp
	var dur := 0.14
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var u := t / dur
		var freq := lerpf(320.0, 960.0, pow(u, 0.6))
		if u > 0.45 and u < 0.62:
			freq *= 1.45
		phase += TAU * freq / SAMPLE_RATE
		var fm := sin(phase + sin(phase * 2.5) * 1.6)
		var click := (_rng.randf_range(-1.0, 1.0)) * exp(-t * 95.0) * 0.7
		var env := exp(-u * 4.5) * (1.0 - exp(-t * 280.0))
		s[i] = _bitcrush((fm * 0.65 + click) * env, 12.0) * 0.85
	return _make_wav(s)


func _gen_auto_fork_sfx() -> AudioStreamWAV:
	var dur := 0.075
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var u := t / dur
		var freq := lerpf(720.0, 1420.0, u)
		phase += TAU * freq / SAMPLE_RATE
		var sq := 1.0 if sin(phase) >= 0.0 else -1.0
		var env := (1.0 - u) * exp(-u * 2.2)
		s[i] = sq * env * 0.35
	return _make_wav(s)


func _gen_compress_sfx() -> AudioStreamWAV:
	# Downward suction sweep + metallic zip lock clack
	var dur := 0.30
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var u := t / dur
		var val := 0.0
		if u < 0.65:
			var k := u / 0.65
			var freq := lerpf(1100.0, 130.0, k * k)
			phase += TAU * freq / SAMPLE_RATE
			val = sin(phase + sin(phase * 3.0) * 1.1) * (0.4 + 0.6 * k)
		else:
			var k := (u - 0.65) / 0.35
			var freq := 210.0 + 380.0 * exp(-k * 12.0)
			phase += TAU * freq / SAMPLE_RATE
			var thud := sin(phase) * exp(-k * 7.0)
			var clack := _rng.randf_range(-1.0, 1.0) * exp(-k * 28.0) * 0.8
			val = thud + clack
		s[i] = _bitcrush(val, 14.0) * 0.85
	return _make_wav(s)


func _gen_purge_sfx() -> AudioStreamWAV:
	# Heavy glitchcore bass drop + EMP static shatter
	var dur := 0.34
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var u := t / dur
		var freq := lerpf(190.0, 38.0, pow(u, 0.5))
		phase += TAU * freq / SAMPLE_RATE
		var sub := tanh(sin(phase) * 2.8) * exp(-u * 3.2)
		var noise := _rng.randf_range(-1.0, 1.0) * exp(-u * 5.5) * 0.65
		var stutter := 1.0 if int(t * 55.0) % 2 == 0 or u > 0.4 else 0.25
		s[i] = _bitcrush((sub * 0.75 + noise) * stutter, 9.0) * 0.9
	return _make_wav(s)


func _gen_restore_sfx() -> AudioStreamWAV:
	# Tape-rewind screech + modem handshake snap
	var dur := 0.26
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var u := t / dur
		var freq := 0.0
		if u < 0.55:
			freq = lerpf(240.0, 1850.0, pow(u / 0.55, 1.4))
		else:
			var step_idx := int((u - 0.55) * 18.0)
			var tones := [1200.0, 1680.0, 960.0, 1920.0]
			freq = tones[step_idx % tones.size()]
		phase += TAU * freq / SAMPLE_RATE
		var osc := sin(phase) * 0.6 + (1.0 if sin(phase * 2.0) > 0.0 else -1.0) * 0.3
		var env := (1.0 - u * 0.85)
		s[i] = _bitcrush(osc * env, 10.0) * 0.82
	return _make_wav(s)


func _gen_shoot_sfx() -> AudioStreamWAV:
	var dur := 0.055
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		var freq := lerpf(1350.0, 420.0, u)
		phase += TAU * freq / SAMPLE_RATE
		s[i] = (1.0 if sin(phase) > 0.0 else -1.0) * exp(-u * 5.0) * 0.28
	return _make_wav(s)


func _gen_enemy_hit_sfx() -> AudioStreamWAV:
	var dur := 0.06
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var u := float(i) / n
		var nse := _rng.randf_range(-1.0, 1.0)
		s[i] = _bitcrush(nse * exp(-u * 6.0), 6.0) * 0.45
	return _make_wav(s)


func _gen_enemy_die_sfx() -> AudioStreamWAV:
	var dur := 0.19
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		var freq := lerpf(460.0, 75.0, u)
		phase += TAU * freq / SAMPLE_RATE
		var crunch := sin(phase) * 0.55 + _rng.randf_range(-1.0, 1.0) * 0.55
		s[i] = _bitcrush(crunch * exp(-u * 4.2), 8.0) * 0.72
	return _make_wav(s)


func _gen_oom_beep_sfx() -> AudioStreamWAV:
	var dur := 0.12
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		var freq := 880.0 if u < 0.5 else 622.25
		phase += TAU * freq / SAMPLE_RATE
		var sq := 1.0 if sin(phase) > 0.0 else -1.0
		s[i] = sq * (1.0 - u * 0.4) * 0.55
	return _make_wav(s)


func _gen_enospc_sfx() -> AudioStreamWAV:
	var dur := 0.09
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		phase += TAU * 155.0 / SAMPLE_RATE
		var buzz := 1.0 if sin(phase) > 0.0 else -1.0
		s[i] = buzz * exp(-u * 3.5) * 0.55
	return _make_wav(s)


func _gen_format_siren_sfx() -> AudioStreamWAV:
	var dur := 0.65
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var u := t / dur
		var freq := 260.0 + 380.0 * absf(sin(t * 7.5))
		phase += TAU * freq / SAMPLE_RATE
		var saw := fmod(phase / TAU, 1.0) * 2.0 - 1.0
		var env := sin(u * PI)
		s[i] = _bitcrush(saw * env, 12.0) * 0.65
	return _make_wav(s)


func _gen_upgrade_sfx() -> AudioStreamWAV:
	var dur := 0.42
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var notes := [523.25, 659.25, 783.99, 1046.5, 1318.5]
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		var idx := mini(int(u * notes.size()), notes.size() - 1)
		var freq: float = notes[idx]
		phase += TAU * freq / SAMPLE_RATE
		var osc := sin(phase) * 0.6 + (1.0 if sin(phase) > 0.0 else -1.0) * 0.35
		var env := (1.0 - u * 0.55) * exp(-fmod(u * notes.size(), 1.0) * 1.5)
		s[i] = osc * env * 0.65
	return _make_wav(s)


func _gen_game_over_sfx() -> AudioStreamWAV:
	# Hard BSOD crash freeze tone + downward glitch death
	var dur := 0.72
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var u := t / dur
		var freq := 180.0 if u < 0.25 else lerpf(180.0, 32.0, (u - 0.25) / 0.75)
		phase += TAU * freq / SAMPLE_RATE
		var sq := 1.0 if sin(phase) > 0.0 else -1.0
		var noise := _rng.randf_range(-1.0, 1.0) * (0.4 if u < 0.3 else 0.15)
		s[i] = _bitcrush((sq * 0.65 + noise) * (1.0 - u * 0.7), 7.0) * 0.85
	return _make_wav(s)


func _gen_victory_sfx() -> AudioStreamWAV:
	var dur := 0.75
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var notes := [440.0, 554.37, 659.25, 880.0, 1108.73, 1318.5]
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		var idx := mini(int(u * notes.size()), notes.size() - 1)
		phase += TAU * float(notes[idx]) / SAMPLE_RATE
		var osc := sin(phase) * 0.65 + sin(phase * 2.0) * 0.25
		s[i] = osc * (1.0 - u * 0.45) * 0.72
	return _make_wav(s)


func _gen_bgm_loop() -> AudioStreamWAV:
	# 128 BPM dark cyber-glitchcore 2-bar loop (3.75 seconds)
	var bpm := 128.0
	var beat_dur := 60.0 / bpm
	var total_beats := 8
	var dur := beat_dur * total_beats
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var bass_notes := [55.0, 55.0, 65.41, 55.0, 73.42, 65.41, 49.0, 55.0]
	var arp_notes := [220.0, 261.63, 329.63, 440.0, 392.0, 329.63, 293.66, 329.63]
	var bass_phase := 0.0
	var arp_phase := 0.0
	var kick_phase := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var beat_f := t / beat_dur
		var beat_idx := int(beat_f) % total_beats
		var beat_pos := fmod(beat_f, 1.0)
		var sixteenth_idx := int(beat_f * 4.0)
		var sixteenth_pos := fmod(beat_f * 4.0, 1.0)

		# Kick on every beat
		var kick_freq := 135.0 * exp(-beat_pos * 18.0) + 42.0
		kick_phase += TAU * kick_freq / SAMPLE_RATE
		var kick := sin(kick_phase) * exp(-beat_pos * 11.0) * 0.55

		# Saw bass
		var bf: float = bass_notes[beat_idx]
		bass_phase += TAU * bf / SAMPLE_RATE
		var saw := (fmod(bass_phase / TAU, 1.0) * 2.0 - 1.0)
		var bass := tanh(saw * 1.6) * (0.35 if beat_pos > 0.12 else 0.12) * exp(-sixteenth_pos * 1.8)

		# Glitch hi-hat / arpeggio
		var hat := 0.0
		if sixteenth_idx % 2 == 1:
			hat = _rng.randf_range(-1.0, 1.0) * exp(-sixteenth_pos * 24.0) * 0.14

		var af: float = arp_notes[sixteenth_idx % arp_notes.size()]
		arp_phase += TAU * af / SAMPLE_RATE
		var arp_gate := 1.0 if (sixteenth_idx % 3 == 0 or sixteenth_idx % 5 == 0) else 0.0
		var arp := sin(arp_phase) * exp(-sixteenth_pos * 9.0) * 0.16 * arp_gate

		s[i] = clampf(kick + bass + hat + arp, -0.95, 0.95) * 0.72
	return _make_wav(s, true)


func _gen_boss_spawn_sfx() -> AudioStreamWAV:
	var dur := 0.78
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var u := t / dur
		var freq := lerpf(160.0, 42.0, u) + sin(t * 26.0) * 18.0
		phase += TAU * freq / SAMPLE_RATE
		var horn := tanh(sin(phase) * 3.4)
		var grit := _rng.randf_range(-1.0, 1.0) * 0.25
		s[i] = _bitcrush((horn * 0.78 + grit) * sin(u * PI), 10.0) * 0.9
	return _make_wav(s)


func _gen_synergy_sfx() -> AudioStreamWAV:
	var dur := 0.56
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var notes := [392.0, 523.25, 659.25, 783.99, 1046.5, 1567.98]
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		var idx := mini(int(u * notes.size()), notes.size() - 1)
		phase += TAU * float(notes[idx]) / SAMPLE_RATE
		var osc := sin(phase) * 0.55 + (1.0 if sin(phase * 2.0) > 0.0 else -1.0) * 0.35
		s[i] = osc * (1.0 - u * 0.35) * 0.75
	return _make_wav(s)


func _gen_shard_sfx() -> AudioStreamWAV:
	var dur := 0.28
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var notes := [659.25, 987.77, 1318.5]
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		var idx := mini(int(u * notes.size()), notes.size() - 1)
		phase += TAU * float(notes[idx]) / SAMPLE_RATE
		s[i] = sin(phase) * exp(-u * 2.5) * 0.65
	return _make_wav(s)


func _gen_chat_blip_sfx() -> AudioStreamWAV:
	var dur := 0.045
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		phase += TAU * 860.0 / SAMPLE_RATE
		s[i] = (1.0 if sin(phase) > 0.0 else -1.0) * (1.0 - u) * 0.25
	return _make_wav(s)


func _gen_bgm_boss_loop() -> AudioStreamWAV:
	# 152 BPM intense glitchcore/breakcore boss loop (3.15s)
	var bpm := 152.0
	var beat_dur := 60.0 / bpm
	var total_beats := 8
	var dur := beat_dur * total_beats
	var n := int(dur * SAMPLE_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var bass_notes := [55.0, 55.0, 61.74, 55.0, 73.42, 65.41, 61.74, 49.0]
	var lead_notes := [440.0, 523.25, 587.33, 659.25, 587.33, 523.25, 493.88, 392.0]
	var bass_p := 0.0
	var lead_p := 0.0
	var kick_p := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var beat_f := t / beat_dur
		var beat_idx := int(beat_f) % total_beats
		var beat_pos := fmod(beat_f, 1.0)
		var six_idx := int(beat_f * 4.0)
		var six_pos := fmod(beat_f * 4.0, 1.0)

		var k_freq := 160.0 * exp(-beat_pos * 22.0) + 46.0
		kick_p += TAU * k_freq / SAMPLE_RATE
		var kick := tanh(sin(kick_p) * 2.2) * exp(-beat_pos * 12.0) * 0.52

		var snare := 0.0
		if beat_idx % 2 == 1 and beat_pos < 0.28:
			snare = _rng.randf_range(-1.0, 1.0) * exp(-beat_pos * 14.0) * 0.36

		var bf: float = bass_notes[beat_idx]
		bass_p += TAU * bf / SAMPLE_RATE
		var bass := tanh((fmod(bass_p / TAU, 1.0) * 2.0 - 1.0) * 2.4) * 0.36

		var lf: float = lead_notes[six_idx % lead_notes.size()]
		lead_p += TAU * lf / SAMPLE_RATE
		var gate := 1.0 if (six_idx % 2 == 0 or six_idx % 7 == 0) else 0.0
		var lead := (1.0 if sin(lead_p) > 0.0 else -1.0) * exp(-six_pos * 7.0) * 0.16 * gate

		s[i] = _bitcrush(clampf(kick + snare + bass + lead, -0.95, 0.95), 16.0) * 0.74
	return _make_wav(s, true)
