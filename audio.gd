extends RefCounted
## Efek suara & musik petualangan (disintesis, tanpa aset luar).

const RATE = 22050

static func build(parent: Node) -> Dictionary:
	var sfx = {}
	_effect(parent, sfx, "lompat", [[0.0, 0.16, 320, 720]])
	_effect(parent, sfx, "pukul", [[0.0, 0.08, 200, 80]])
	_effect(parent, sfx, "tendang", [[0.0, 0.1, 170, 70], [0.07, 0.12, 120, 45]])
	_effect(parent, sfx, "pecah", [[0.0, 0.1, 420, 60], [0.04, 0.14, 190, 50]])
	_effect(parent, sfx, "koin", [[0.0, 0.06, 988, 988], [0.06, 0.12, 1319, 1319]])
	_effect(parent, sfx, "aksi", [[0.0, 0.12, 330, 440], [0.12, 0.2, 440, 660]])
	_effect(parent, sfx, "cambuk", [[0.0, 0.05, 900, 1800], [0.05, 0.15, 1800, 400]])
	_effect(parent, sfx, "batarang", [[0.0, 0.2, 600, 1400]])
	_effect(parent, sfx, "bangun", [[0.0, 0.12, 330, 330], [0.12, 0.12, 440, 440], [0.24, 0.12, 554, 554], [0.36, 0.25, 660, 660]])
	_effect(parent, sfx, "batu", [[0.0, 0.5, 120, 60], [0.1, 0.4, 90, 50]])
	_effect(parent, sfx, "kena", [[0.0, 0.35, 500, 100]])
	_effect(parent, sfx, "ganti", [[0.0, 0.25, 700, 900]])
	_effect(parent, sfx, "bab", [[0.0, 0.12, 523, 523], [0.12, 0.12, 659, 659], [0.24, 0.3, 784, 784]])
	_effect(parent, sfx, "artifact", [[0.0, 0.12, 523, 523], [0.12, 0.12, 659, 659], [0.24, 0.12, 784, 784], [0.36, 0.4, 1047, 1047]])
	_effect(parent, sfx, "menang", [[0.0, 0.15, 523, 523], [0.15, 0.15, 659, 659], [0.3, 0.15, 784, 784], [0.45, 0.6, 1047, 1047]])
	return {"sfx": sfx, "music": _music(parent)}

static func _wave(data: PackedByteArray) -> AudioStreamWAV:
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

static func _tone(data: PackedByteArray, start: float, length: float, from_f: float, to_f: float, volume: float, soft := false) -> void:
	var phase = 0.0
	var n = int(length * RATE)
	var first = int(start * RATE)
	for i in n:
		var at = (first + i) * 2
		if at + 1 >= data.size():
			break
		phase += lerp(from_f, to_f, float(i) / n) / float(RATE)
		var v = sin(phase * TAU) if soft else (1.0 if fmod(phase, 1.0) < 0.5 else -1.0)
		var env = min(1.0, i / 200.0) * (1.0 - float(i) / n)
		data.encode_s16(at, int(clamp(data.decode_s16(at) + v * env * volume * 32767.0, -32768, 32767)))

static func _effect(parent: Node, sfx: Dictionary, name: String, notes: Array) -> void:
	var length = 0.0
	for n in notes:
		length = max(length, n[0] + n[1])
	var data = PackedByteArray()
	data.resize(int(length * RATE) * 2)
	for n in notes:
		_tone(data, n[0], n[1], n[2], n[3], 0.25)
	var player = AudioStreamPlayer.new()
	player.stream = _wave(data)
	player.max_polyphony = 4
	parent.add_child(player)
	sfx[name] = player

static func _music(parent: Node) -> AudioStreamPlayer:
	var beat = 0.24
	var melody = [
		62, 0, 65, 69, 72, 69, 65, 0, 64, 0, 67, 71, 74, 71, 67, 0,
		62, 65, 69, 74, 73, 72, 69, 0, 67, 69, 71, 74, 72, 0, 69, 0,
		70, 0, 74, 77, 76, 74, 70, 0, 69, 0, 72, 76, 74, 72, 69, 0,
		67, 69, 72, 74, 76, 74, 72, 0, 69, 0, 67, 64, 62, 0, 0, 0]
	var bass = [38, 40, 38, 43, 40, 45, 43, 38]
	var data = PackedByteArray()
	data.resize(int(melody.size() * beat * RATE) * 2)
	for i in melody.size():
		if melody[i] > 0:
			var f = 440.0 * pow(2.0, (melody[i] - 69) / 12.0)
			_tone(data, i * beat, beat * 1.6, f, f, 0.2, true)
		if i % 2 == 0:
			var note = bass[i / 8] + (7 if i % 4 == 2 else 0)
			var f2 = 440.0 * pow(2.0, (note - 69) / 12.0)
			_tone(data, i * beat, beat * 1.5, f2, f2, 0.1)
		_tone(data, i * beat, 0.05, 160 if i % 4 == 0 else 900, 60, 0.07 if i % 4 == 0 else 0.02)
	var stream = _wave(data)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = data.size() / 2
	var music = AudioStreamPlayer.new()
	music.stream = stream
	music.volume_db = -8.0
	music.autoplay = true
	parent.add_child(music)
	return music
