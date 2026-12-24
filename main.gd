extends Node3D

const PORT = 24567
const SPAWN = [Vector3(-2, 1, 14), Vector3(2, 1, 14)]

var players = []
var me = 0
var online = false
var playing = false
var packages = []
var got = 0
var bridge_built = false
var raptor
var bait
var bait_time = 0.0
var cam
var ui
var menu
var info
var ip_box
var stick_id = -1
var stick_start = Vector2.ZERO
var stick = Vector2.ZERO
var buttons = {}
var breakables = []
var coins = {}
var stamps = 0
var flames = []
var sfx = {}
var music
var clock = 0.0
var won = false
var cooldown = 0.0

func _ready():
	_audio()
	_world()
	_menu()
	multiplayer.peer_connected.connect(func(_id):
		if multiplayer.is_server(): _start(0))
	multiplayer.connected_to_server.connect(func(): _start(1))
	multiplayer.connection_failed.connect(_quit_game)
	multiplayer.server_disconnected.connect(_quit_game)
	multiplayer.peer_disconnected.connect(func(_id): _quit_game())

func _quit_game():
	multiplayer.multiplayer_peer = null
	get_tree().reload_current_scene()

# ---------- dunia balok ----------
func _mat(color):
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.6
	return m

func _brick(parent, pos, size, color, studs = true):
	var mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _mat(color)
	mesh.position = pos
	parent.add_child(mesh)
	if studs:
		var stud = CylinderMesh.new()
		stud.top_radius = 0.18
		stud.bottom_radius = 0.18
		stud.height = 0.12
		for x in int(size.x):
			for z in int(size.z):
				var s = MeshInstance3D.new()
				s.mesh = stud
				s.material_override = mesh.material_override
				s.position = Vector3(x - size.x / 2 + 0.5, size.y / 2 + 0.06, z - size.z / 2 + 0.5)
				mesh.add_child(s)
	return mesh

func _solid(pos, size, color):
	var body = StaticBody3D.new()
	body.position = pos
	add_child(body)
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	_brick(body, Vector3.ZERO, size, color)

func _world():
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	var sky = Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = sky
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("9fb4d0")
	env.environment.ambient_light_energy = 0.3
	env.environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.environment.fog_enabled = true
	env.environment.fog_light_color = Color("b9d8c2")
	env.environment.fog_density = 0.0015
	add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.6
	sun.light_color = Color("fff1d6")
	sky.sky_material.sky_top_color = Color("3d7fd1")
	add_child(sun)
	_brick(self, Vector3(0, -2.5, 0), Vector3(120, 1, 120), Color("1e88e5"), false)
	_solid(Vector3(0, -0.5, 8), Vector3(24, 1, 18), Color("43a047"))
	_solid(Vector3(0, -0.5, -16), Vector3(24, 1, 18), Color("2e7d32"))
	for p in [Vector3(-10, 0, 14), Vector3(10, 0, 8), Vector3(-9, 0, 2), Vector3(9, 0, -9), Vector3(-10, 0, -18), Vector3(6, 0, -21)]:
		_solid(p + Vector3(0, 1, 0), Vector3(1, 2, 1), Color("6d4c41"))
		for i in 3:
			_brick(self, p + Vector3(0, 2.3 + i * 0.6, 0), Vector3(4 - i, 0.6, 4 - i), Color("66bb6a"))
	_brick(self, Vector3(0, 0.6, 16), Vector3(1, 1.2, 1), Color("e53935"))
	for p in [Vector3(7, 0.5, 6), Vector3(-7, 0.5, -12), Vector3(7, 0.5, -18)]:
		var box = _brick(self, p, Vector3(1, 1, 1), Color("ffb300"))
		packages.append(box)
	_forest()
	_temple()
	_breakables()
	raptor = _dino()
	raptor.position = Vector3(0, 0, -18)
	for i in 2:
		players.append(_person(i))
	cam = Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 13, 26)
	cam.rotation_degrees.x = -42

func _limb(parent, pivot, size, color):
	var joint = Node3D.new()
	joint.position = pivot
	parent.add_child(joint)
	_brick(joint, Vector3(0, -size.y / 2, 0), size, color, false)
	return joint

func _person(i):
	var p = CharacterBody3D.new()
	p.position = SPAWN[i]
	add_child(p)
	var col = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.8
	col.shape = shape
	p.add_child(col)
	var shirt = Color("1565c0") if i == 0 else Color("ef6c00")
	var skin = Color("f2b880") if i == 0 else Color("c68642")
	var body = Node3D.new()
	p.add_child(body)
	var limbs = []
	for x in [-0.22, 0.22]:
		limbs.append(_limb(body, Vector3(x, -0.3, 0), Vector3(0.36, 0.6, 0.4), Color("3e2723")))
	for x in [-0.57, 0.57]:
		limbs.append(_limb(body, Vector3(x, 0.35, 0), Vector3(0.22, 0.65, 0.28), shirt))
		_brick(limbs[-1], Vector3(0, -0.72, 0), Vector3(0.2, 0.16, 0.24), skin, false)
	_brick(body, Vector3(0, 0.05, 0), Vector3(0.9, 0.7, 0.5), shirt, false)
	_brick(body, Vector3(0, -0.25, 0), Vector3(0.92, 0.1, 0.52), Color("212121"), false)
	_brick(body, Vector3(0, 0.65, 0), Vector3(0.55, 0.5, 0.5), skin, false)
	for x in [-0.12, 0.12]:
		_brick(body, Vector3(x, 0.7, 0.26), Vector3(0.08, 0.1, 0.02), Color.BLACK, false)
	_brick(body, Vector3(0, 0.52, 0.26), Vector3(0.22, 0.05, 0.02), Color("5d4037"), false)
	if i == 0:
		# Pak Pos: topi dinas dan tas surat
		_brick(body, Vector3(0, 0.98, 0), Vector3(0.66, 0.2, 0.6), Color("0d47a1"), false)
		_brick(body, Vector3(0, 0.9, 0.36), Vector3(0.5, 0.06, 0.24), Color("212121"), false)
		_brick(body, Vector3(0, 0.99, 0.31), Vector3(0.14, 0.1, 0.04), Color("ffca28"), false)
		_brick(body, Vector3(0.45, -0.2, -0.2), Vector3(0.3, 0.45, 0.6), Color("8d6e63"), false)
		_brick(body, Vector3(0, 0.1, 0.27), Vector3(0.12, 0.7, 0.04), Color("8d6e63"), false).rotation.z = -0.8
	else:
		# Montir: helm proyek dan ransel alat
		_brick(body, Vector3(0, 0.98, 0), Vector3(0.62, 0.24, 0.58), Color("fdd835"), false)
		_brick(body, Vector3(0, 0.88, 0), Vector3(0.74, 0.06, 0.7), Color("fdd835"), false)
		_brick(body, Vector3(0, 0.08, -0.4), Vector3(0.6, 0.6, 0.3), Color("546e7a"), false)
	p.set_meta("body", body)
	p.set_meta("limbs", limbs)
	p.set_meta("last", p.position)
	p.set_meta("punch", 0.0)
	return p

# Animasi dihitung dari perpindahan, jadi pemain di HP lain ikut bergerak
func _animate(p, delta):
	var last = p.get_meta("last")
	var moved = p.position - last
	p.set_meta("last", p.position)
	var limbs = p.get_meta("limbs")
	var walk = clamp(Vector2(moved.x, moved.z).length() / max(delta, 0.001) / 6.0, 0.0, 1.0)
	var swing = sin(clock * 12.0) * 0.8 * walk
	var air = abs(moved.y) > 0.03
	limbs[0].rotation.x = 0.6 if air else swing
	limbs[1].rotation.x = -0.4 if air else -swing
	limbs[2].rotation.x = -2.6 if air else -swing
	limbs[3].rotation.x = -2.6 if air else swing
	var punch = max(p.get_meta("punch") - delta, 0.0)
	p.set_meta("punch", punch)
	if punch > 0:
		limbs[3].rotation.x = -1.7
	p.get_meta("body").position.y = abs(sin(clock * 12.0)) * 0.08 * walk

func _dino():
	var d = Node3D.new()
	add_child(d)
	var c = Color("6d8b3c")
	_brick(d, Vector3(0, 1.2, 0), Vector3(1, 1, 2), c)
	_brick(d, Vector3(0, 2.0, 1.2), Vector3(0.8, 0.8, 1), c)
	_brick(d, Vector3(0, 1.75, 1.85), Vector3(0.7, 0.2, 0.6), Color("c5e1a5"), false)
	for x in [-0.25, 0.0, 0.25]:
		_brick(d, Vector3(x, 1.92, 1.95), Vector3(0.1, 0.14, 0.1), Color.WHITE, false)
	_brick(d, Vector3(0, 1.3, -1.6), Vector3(0.4, 0.4, 1.4), c, false)
	for z in [-0.6, 0.0, 0.6]:
		_brick(d, Vector3(0, 1.95, z), Vector3(0.2, 0.3, 0.3), Color("ff7043"), false)
	var legs = []
	for x in [-0.35, 0.35]:
		legs.append(_limb(d, Vector3(x, 0.8, 0), Vector3(0.3, 0.8, 0.4), c))
		_brick(d, Vector3(x, 2.15, 1.72), Vector3(0.15, 0.15, 0.05), Color("ffee58"), false)
	d.set_meta("legs", legs)
	d.set_meta("last", Vector3.ZERO)
	return d

# ---------- hutan, kuil, benda yang bisa dipukul ----------
func _forest():
	var rng = RandomNumberGenerator.new()
	rng.seed = 7  # sama di kedua HP
	for side in [-1, 1]:
		for z in range(-23, 17, 4):
			if z > -9 and z < 1: continue
			var base = Vector3(side * rng.randf_range(13.0, 14.0), -1, z)
			_brick(self, base + Vector3(0, 0.5, 0), Vector3(4, 1, 4), Color("33691e"))
			var h = rng.randf_range(2.5, 4.5)
			_brick(self, base + Vector3(0, 1 + h / 2, 0), Vector3(0.7, h, 0.7), Color("5d4037"), false)
			for k in 3:
				_brick(self, base + Vector3(0, 1 + h + k * 0.5, 0), Vector3(4 - k, 0.5, 4 - k), Color("388e3c").lightened(k * 0.12))
	for i in 90:
		var x = rng.randf_range(-11.0, 11.0)
		var z = rng.randf_range(0.0, 16.0) if i % 2 == 0 else rng.randf_range(-24.0, -8.0)
		if i % 5 == 0:
			var color = [Color("f06292"), Color("fff176"), Color("ffffff")][rng.randi() % 3]
			_brick(self, Vector3(x, 0.15, z), Vector3(0.08, 0.3, 0.08), Color("2e7d32"), false)
			_brick(self, Vector3(x, 0.35, z), Vector3(0.24, 0.12, 0.24), color, false)
		else:
			_brick(self, Vector3(x, 0.1, z), Vector3(0.12, rng.randf_range(0.2, 0.4), 0.12), Color("7cb342"), false)
	for z in [0.0, 4.0, 8.0, 12.0, -10.0, -14.0, -18.0]:
		_brick(self, Vector3(rng.randf_range(-0.5, 0.5), 0.02, z), Vector3(2, 0.04, 2.6), Color("bcaaa4"), false)

func _temple():
	var stone = Color("9e9d89")
	for x in [-5.0, 5.0]:
		_solid(Vector3(x, 2.5, -23), Vector3(2, 5, 2), stone)
		_brick(self, Vector3(x, 5.3, -23), Vector3(3, 0.6, 3), stone.darkened(0.2))
		var torch = Vector3(x * 0.6, 0, -21.5)
		_brick(self, torch + Vector3(0, 0.7, 0), Vector3(0.25, 1.4, 0.25), Color("4e342e"), false)
		var flame = _brick(self, torch + Vector3(0, 1.6, 0), Vector3(0.4, 0.5, 0.4), Color("ff9800"), false)
		flame.material_override.emission_enabled = true
		flame.material_override.emission = Color("ff6d00")
		var light = OmniLight3D.new()
		light.light_color = Color("ffab40")
		light.omni_range = 7.0
		flame.add_child(light)
		flames.append(flame)
	_brick(self, Vector3(0, 6, -23), Vector3(12, 1, 2), stone)
	_brick(self, Vector3(0, 7, -23), Vector3(6, 1, 2), stone.darkened(0.1))
	_brick(self, Vector3(0, 2.5, -24), Vector3(8, 5, 0.5), Color("37474f"), false)

func _breakables():
	var spots = [Vector3(-5, 0, 11), Vector3(5, 0, 12), Vector3(-6, 0, 5), Vector3(4, 0, 3), Vector3(-3, 0, 2),
		Vector3(-4, 0, -10), Vector3(4, 0, -11), Vector3(-5, 0, -19), Vector3(4, 0, -20), Vector3(9, 0, -15)]
	for i in spots.size():
		var body = StaticBody3D.new()
		body.position = spots[i] + Vector3(0, 0.5, 0)
		add_child(body)
		var col = CollisionShape3D.new()
		var shape = BoxShape3D.new()
		shape.size = Vector3(1, 1, 1)
		col.shape = shape
		body.add_child(col)
		var color
		if i % 2 == 0:  # peti
			color = Color("a1662f")
			_brick(body, Vector3.ZERO, Vector3(1, 1, 1), color)
			for y in [-0.3, 0.3]:
				_brick(body, Vector3(0, y, 0), Vector3(1.04, 0.14, 1.04), Color("5d4037"), false)
		else:  # pot kuil
			color = Color("d2691e")
			_brick(body, Vector3(0, -0.15, 0), Vector3(0.9, 0.7, 0.9), color, false)
			_brick(body, Vector3(0, 0.3, 0), Vector3(0.5, 0.2, 0.5), color, false)
			_brick(body, Vector3(0, 0.45, 0), Vector3(0.7, 0.1, 0.7), color.darkened(0.2), false)
		body.set_meta("color", color)
		breakables.append(body)

@rpc("any_peer", "call_local", "reliable")
func _smash(i):
	var body = breakables[i]
	if body == null: return
	breakables[i] = null
	_play("pecah")
	var origin = body.position
	var color = body.get_meta("color")
	body.queue_free()
	for k in 10:
		var bit = _brick(self, origin, Vector3(0.25, 0.25, 0.25), color, false)
		var away = Vector3(cos(k * 0.63), 0, sin(k * 0.63)) * (1.0 + k % 3 * 0.4)
		var t = create_tween()
		t.tween_property(bit, "position", origin + away * 0.6 + Vector3(0, 1.2, 0), 0.2)
		t.tween_property(bit, "position", origin + away + Vector3(0, -0.4, 0), 0.3)
		t.tween_property(bit, "scale", Vector3.ZERO, 0.6)
		t.tween_callback(bit.queue_free)
	for k in 3:
		var coin = MeshInstance3D.new()
		var mesh = CylinderMesh.new()
		mesh.top_radius = 0.28
		mesh.bottom_radius = 0.28
		mesh.height = 0.1
		coin.mesh = mesh
		var m = _mat(Color("ffd54f"))
		m.metallic = 0.6
		m.emission_enabled = true
		m.emission = Color("8d6e00")
		coin.material_override = m
		coin.position = origin + Vector3(cos(k * 2.1), 0.1, sin(k * 2.1))
		coin.rotation.x = PI / 2
		add_child(coin)
		coins[i * 3 + k] = coin

@rpc("any_peer", "call_local", "reliable")
func _take_coin(id):
	if not coins.has(id): return
	coins[id].queue_free()
	coins.erase(id)
	stamps += 1
	_play("koin")

@rpc("any_peer", "call_local", "reliable")
func _swing(i):
	players[i].set_meta("punch", 0.25)
	_play("pukul")

func _punch():
	if cooldown > 0: return
	cooldown = 0.35
	_swing.rpc(me)
	for i in breakables.size():
		if breakables[i] != null and players[me].position.distance_to(breakables[i].position) < 2.0:
			_smash.rpc(i)

func _jump():
	if players[me].is_on_floor():
		players[me].velocity.y = 8.0
		_play("lompat")

# ---------- musik & suara buatan sendiri ----------
func _wave(data):
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = data
	return w

func _tone(data, start, length, from, to, volume, soft = false):
	var phase = 0.0
	var n = int(length * 22050)
	var first = int(start * 22050)
	for i in n:
		var at = (first + i) * 2
		if at + 1 >= data.size(): break
		phase += lerp(from, to, float(i) / n) / 22050.0
		var v = sin(phase * TAU) if soft else (1.0 if fmod(phase, 1.0) < 0.5 else -1.0)
		var env = min(1.0, i / 200.0) * (1.0 - float(i) / n)
		data.encode_s16(at, int(clamp(data.decode_s16(at) + v * env * volume * 32767, -32768, 32767)))

func _effect(name, notes):
	var length = 0.0
	for n in notes:
		length = max(length, n[0] + n[1])
	var data = PackedByteArray()
	data.resize(int(length * 22050) * 2)
	for n in notes:
		_tone(data, n[0], n[1], n[2], n[3], 0.25)
	var player = AudioStreamPlayer.new()
	player.stream = _wave(data)
	player.max_polyphony = 4
	add_child(player)
	sfx[name] = player

func _play(name):
	sfx[name].play()

func _audio():
	_effect("lompat", [[0.0, 0.18, 300, 700]])
	_effect("pukul", [[0.0, 0.08, 220, 90]])
	_effect("pecah", [[0.0, 0.1, 400, 60], [0.04, 0.14, 180, 50]])
	_effect("koin", [[0.0, 0.07, 988, 988], [0.07, 0.15, 1319, 1319]])
	_effect("aksi", [[0.0, 0.12, 330, 440], [0.12, 0.2, 440, 660]])
	_effect("kena", [[0.0, 0.4, 500, 100]])
	_effect("menang", [[0.0, 0.15, 523, 523], [0.15, 0.15, 659, 659], [0.3, 0.15, 784, 784], [0.45, 0.6, 1047, 1047]])
	# "Langkah Pak Pos": melodi petualangan 8 bar, diulang terus
	var beat = 0.25
	var melody = [62, 0, 65, 69, 67, 65, 64, 0, 62, 64, 65, 67, 69, 0, 69, 0,
		70, 0, 69, 67, 65, 67, 69, 0, 67, 65, 64, 61, 62, 0, 0, 0,
		74, 0, 72, 69, 70, 69, 67, 0, 65, 67, 69, 72, 69, 0, 64, 0,
		65, 0, 67, 69, 70, 74, 73, 0, 74, 0, 69, 65, 62, 0, 0, 0]
	var bass = [38, 45, 34, 33, 38, 43, 34, 38]
	var data = PackedByteArray()
	data.resize(int(melody.size() * beat * 22050) * 2)
	for i in melody.size():
		if melody[i] > 0:
			var f = 440.0 * pow(2.0, (melody[i] - 69) / 12.0)
			_tone(data, i * beat, beat * 1.6, f, f, 0.2, true)
		if i % 2 == 0:
			var note = bass[i / 8] + (7 if i % 4 == 2 else 0)
			var f = 440.0 * pow(2.0, (note - 69) / 12.0)
			_tone(data, i * beat, beat * 1.5, f, f, 0.1)
		_tone(data, i * beat, 0.05, 160 if i % 4 == 0 else 900, 60, 0.07 if i % 4 == 0 else 0.02)
	var stream = _wave(data)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = data.size() / 2
	music = AudioStreamPlayer.new()
	music.stream = stream
	music.volume_db = -6.0
	music.autoplay = true
	add_child(music)

# ---------- menu & tombol ----------
func _button(text, action):
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(460, 80)
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(action)
	menu.add_child(b)

func _menu():
	ui = CanvasLayer.new()
	add_child(ui)
	info = Label.new()
	info.position = Vector2(30, 20)
	info.add_theme_font_size_override("font_size", 30)
	info.add_theme_constant_override("outline_size", 8)
	info.add_theme_color_override("font_outline_color", Color.BLACK)
	ui.add_child(info)
	info.text = "LEGO POSTMAN"
	menu = VBoxContainer.new()
	menu.position = Vector2(410, 150)
	ui.add_child(menu)
	_button("Main Sendiri", func(): _start(0))
	_button("Buat Room (HP 1)", _host)
	ip_box = LineEdit.new()
	ip_box.placeholder_text = "IP HP 1, contoh 192.168.43.1"
	ip_box.custom_minimum_size.y = 70
	menu.add_child(ip_box)
	_button("Gabung (HP 2)", _join)

func _host():
	var peer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 1) != OK:
		info.text = "Gagal membuat room"
		return
	multiplayer.multiplayer_peer = peer
	online = true
	var ips = Array(IP.get_local_addresses()).filter(func(a): return a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."))
	info.text = "Menunggu HP 2... IP kamu: " + ", ".join(ips)
	menu.hide()

func _join():
	var peer = ENetMultiplayerPeer.new()
	if peer.create_client(ip_box.text.strip_edges(), PORT) != OK:
		info.text = "IP salah"
		return
	multiplayer.multiplayer_peer = peer
	online = true
	info.text = "Menghubungkan..."

func _start(index):
	me = index
	playing = true
	menu.hide()
	var names = ["LOMPAT", "PUKUL", "AKSI"]
	if not online: names.append("GANTI")
	var spots = [Vector2(190, 190), Vector2(380, 190), Vector2(190, 370), Vector2(380, 370)]
	for i in names.size():
		var l = Label.new()
		l.text = names[i]
		l.size = Vector2(160, 160)
		l.position = get_viewport().get_visible_rect().size - spots[i]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 30)
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0.45)
		style.set_corner_radius_all(80)
		l.add_theme_stylebox_override("normal", style)
		ui.add_child(l)
		buttons[names[i]] = l

func _input(event):
	if not playing: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE: _jump()
		elif event.keycode == KEY_X: _punch()
		elif event.keycode == KEY_Z: _action()
	if event is InputEventScreenTouch:
		if event.pressed:
			for n in buttons:
				if buttons[n].get_global_rect().has_point(event.position):
					if n == "AKSI": _action()
					elif n == "LOMPAT": _jump()
					elif n == "PUKUL": _punch()
					else: me = 1 - me
					return
			if event.position.x < get_viewport().get_visible_rect().size.x / 2:
				stick_id = event.index
				stick_start = event.position
		elif event.index == stick_id:
			stick_id = -1
			stick = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == stick_id:
		stick = ((event.position - stick_start) / 100.0).limit_length(1.0)

# ---------- aturan main ----------
func _action():
	var p = players[me].position
	if me == 0:
		_throw_bait.rpc(p + players[0].basis.z * 6)
	elif abs(p.x) < 4 and p.z < 2 and p.z > -10:
		_build.rpc()

@rpc("any_peer", "call_local", "reliable")
func _throw_bait(pos):
	if bait: bait.queue_free()
	bait = _brick(self, Vector3(pos.x, 0.3, pos.z), Vector3(1, 0.5, 1), Color("ec407a"))
	bait_time = 5.0
	_play("aksi")

@rpc("any_peer", "call_local", "reliable")
func _build():
	if bridge_built: return
	bridge_built = true
	_solid(Vector3(0, -0.5, -4), Vector3(4, 1, 6), Color("a1887f"))
	_play("aksi")

@rpc("any_peer", "call_local", "reliable")
func _collect(i):
	if packages[i].visible:
		packages[i].hide()
		got += 1
		_play("koin")

@rpc("authority", "call_local", "reliable")
func _respawn(i):
	players[i].position = SPAWN[i]
	_play("kena")

@rpc("any_peer", "unreliable_ordered")
func _sync_player(i, pos, angle):
	players[i].position = pos
	players[i].rotation.y = angle

@rpc("authority", "unreliable_ordered")
func _sync_dino(pos, angle):
	raptor.position = pos
	raptor.rotation.y = angle

func _physics_process(delta):
	clock += delta
	for f in flames:
		f.scale = Vector3.ONE * (1.0 + sin(clock * 13.0 + f.position.x) * 0.18)
	if not playing: return
	cooldown -= delta
	var p = players[me]
	var move = stick + Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var speed = 7.0 if me == 0 else 5.5
	p.velocity = Vector3(move.x * speed, p.velocity.y - 25 * delta, move.y * speed)
	p.move_and_slide()
	if move.length() > 0.1:
		p.rotation.y = atan2(move.x, move.y)
	if p.position.y < -3:
		p.position = SPAWN[me]
		p.velocity = Vector3.ZERO
	if online:
		_sync_player.rpc(me, p.position, p.rotation.y)
	if bait:
		bait_time -= delta
		if bait_time <= 0:
			bait.queue_free()
			bait = null
	if not online or multiplayer.is_server():
		_move_dino(delta)
	for i in packages.size():
		if packages[i].visible and p.position.distance_to(packages[i].position) < 1.5:
			_collect.rpc(i)
	for id in coins.keys():
		var c = coins[id]
		c.rotation.y += delta * 4.0
		if Vector2(p.position.x - c.position.x, p.position.z - c.position.z).length() < 1.0:
			_take_coin.rpc(id)
	for q in players:
		_animate(q, delta)
	var legs = raptor.get_meta("legs")
	var step = sin(clock * 10.0) * 0.6 if raptor.position.distance_to(raptor.get_meta("last")) > 0.01 else 0.0
	raptor.set_meta("last", raptor.position)
	legs[0].rotation.x = step
	legs[1].rotation.x = -step
	cam.position = cam.position.lerp(p.position + Vector3(0, 9, 9.5), 5 * delta)
	if got == 3 and p.position.distance_to(Vector3(0, 1, 16)) < 2:
		info.text = "MENANG! Semua paket terkirim!\nPerangko: %d/30" % stamps
		if not won:
			won = true
			music.stop()
			_play("menang")
	else:
		var role = "Pak Pos (AKSI: lempar umpan)" if me == 0 else "Montir (AKSI: rakit jembatan di tepi sungai)"
		info.text = "%s\nPaket %d/3   Perangko %d/30%s" % [role, got, stamps, " - bawa ke kotak pos merah!" if got == 3 else ""]

func _move_dino(delta):
	var target = Vector3(0, 0, -18)
	if bait and bait.position.z < -7:
		target = bait.position
	else:
		var best = 10.0
		for q in players:
			var d = raptor.position.distance_to(q.position)
			if q.position.z < -7 and d < best:
				best = d
				target = q.position
	target.y = 0
	var dir = target - raptor.position
	if dir.length() > 0.5:
		raptor.position += dir.normalized() * 4.0 * delta
		raptor.rotation.y = atan2(dir.x, dir.z)
	for i in 2:
		if raptor.position.distance_to(players[i].position) < 1.8:
			_respawn.rpc(i)
	if online:
		_sync_dino.rpc(raptor.position, raptor.rotation.y)
