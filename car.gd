extends Node3D
## Satu mobil: model balok, data balapan, dan fisika arkade sederhana.

const Lego = preload("res://lego.gd")

const LIST = [
	{"name": "Banteng", "type": "Otot", "color": "d32f2f", "speed": 27.0, "accel": 14.0, "turn": 1.9, "skill": "SERUDUK", "desc": "Melesat dan menabrak lawan sampai terpelanting"},
	{"name": "Kancil", "type": "Buggy", "color": "43a047", "speed": 26.0, "accel": 19.0, "turn": 2.3, "skill": "LOMPAT", "desc": "Melompati oli dan roket sambil ngebut"},
	{"name": "Badak", "type": "Truk monster", "color": "f9a825", "speed": 28.0, "accel": 11.0, "turn": 1.8, "skill": "BENTENG", "desc": "Kebal semua serangan selama beberapa detik"},
	{"name": "Elang", "type": "Formula", "color": "8e24aa", "speed": 28.5, "accel": 15.0, "turn": 2.1, "skill": "PETIR", "desc": "Menyambar pembalap di depanmu"},
	{"name": "Hiu", "type": "Supercar", "color": "1e88e5", "speed": 29.0, "accel": 12.5, "turn": 1.9, "skill": "PETIR", "desc": "Menyambar pembalap di depanmu"},
	{"name": "Naga", "type": "Hot rod", "color": "ff6f00", "speed": 28.5, "accel": 16.0, "turn": 1.65, "skill": "SERUDUK", "desc": "Melesat dan menabrak lawan sampai terpelanting"},
	{"name": "Komet", "type": "Mobil jet", "color": "cfd8dc", "speed": 29.5, "accel": 10.0, "turn": 1.7, "skill": "LOMPAT", "desc": "Melompati oli dan roket sambil ngebut"},
	{"name": "Kumbang", "type": "Mini bulat", "color": "ec407a", "speed": 25.5, "accel": 18.0, "turn": 2.4, "skill": "BENTENG", "desc": "Kebal semua serangan selama beberapa detik"},
	{"name": "Merpati", "type": "Mobil pos", "color": "ef6c00", "speed": 27.5, "accel": 15.0, "turn": 2.1, "skill": "LOMPAT", "desc": "Melompati oli dan roket sambil ngebut"},
	{"name": "Bajaj", "type": "Bajaj roda tiga", "color": "1565c0", "speed": 25.5, "accel": 19.5, "turn": 2.5, "skill": "LOMPAT", "desc": "Melompati oli dan roket sambil ngebut"},
	{"name": "Angkot", "type": "Angkot", "color": "00acc1", "speed": 27.0, "accel": 14.0, "turn": 2.0, "skill": "BENTENG", "desc": "Kebal semua serangan selama beberapa detik"},
	{"name": "Patroli", "type": "Mobil polisi", "color": "eceff1", "speed": 29.0, "accel": 14.0, "turn": 2.0, "skill": "PETIR", "desc": "Menyambar pembalap di depanmu"},
	{"name": "Damkar", "type": "Pemadam kebakaran", "color": "c62828", "speed": 27.0, "accel": 11.5, "turn": 1.75, "skill": "SERUDUK", "desc": "Melesat dan menabrak lawan sampai terpelanting"},
	{"name": "Juragan", "type": "Traktor", "color": "2e7d32", "speed": 26.5, "accel": 13.0, "turn": 2.0, "skill": "BENTENG", "desc": "Kebal semua serangan selama beberapa detik"},
	{"name": "Alien", "type": "Piring terbang", "color": "4db6ac", "speed": 28.0, "accel": 17.0, "turn": 2.2, "skill": "PETIR", "desc": "Menyambar pembalap di depanmu"},
	{"name": "Rex", "type": "Mobil dino", "color": "7cb342", "speed": 28.5, "accel": 12.5, "turn": 1.85, "skill": "SERUDUK", "desc": "Melesat dan menabrak lawan sampai terpelanting"},
]
const SKILL_WAIT = 14.0
const Model = preload("res://carmodel.gd")
const PAINTS = ["", "d32f2f", "ff6f00", "fdd835", "43a047", "00acc1", "1e88e5", "8e24aa", "ec407a", "eceff1", "212121"]

var index := 0       # urutan di balapan
var kind := 0
var label := ""
var owner_id := 0    # 0 = komputer
var pos := Vector2.ZERO
var yaw := 0.0
var speed := 0.0
var seg := 0         # titik sirkuit terdekat
var progress := 0.0  # total titik yang sudah ditempuh
var finish_time := 0.0
var item := ""
var skill_cd := 6.0
var boost := 0.0
var spin := 0.0
var shield := 0.0
var jump := 0.0
var ram := 0.0
var drift_charge := 0.0
var lane := 0.0      # untuk komputer
var lean := 0.0
var bonus := [0, 0, 0]   # upgrade mesin, gas, ban
var body: Node3D
var wheels := []
var bubble: MeshInstance3D
var flame: Node3D
var smoke: CPUParticles3D
var sparks: CPUParticles3D
var fancy := true
var dust: CPUParticles3D
var dusty := false

func setup(k: int, paint_id: int = 0) -> void:
	kind = k
	var d = LIST[k]
	body = Node3D.new()
	add_child(body)
	var color: Color = Color(LIST[k]["color"]) if paint_id <= 0 else Color(PAINTS[paint_id])
	wheels = Model.build(body, k, color)
	bubble = Lego.sph(self, Vector3(0, 1.0, 0), 2.2, Color(0.4, 0.8, 1.0))
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(0.4, 0.8, 1.0, 0.3)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bubble.material_override = m
	bubble.visible = false
	flame = Node3D.new()
	body.add_child(flame)
	for x in [-0.45, 0.45]:
		Lego.brick(flame, Vector3(x, 0.6, -1.9), Vector3(0.35, 0.3, 0.8), Color("ff9800"), false, true)
	flame.visible = false
	smoke = _particles(Color(0.92, 0.92, 0.92, 0.7), 0.45, 20, 2.0)
	sparks = _particles(Color("ffb300"), 0.22, 18, 5.0)
	dust = _particles(Color(0.8, 0.65, 0.45, 0.55), 0.35, 14, 1.6)

func _particles(color: Color, size: float, amount: int, rise: float) -> CPUParticles3D:
	var p = CPUParticles3D.new()
	var mesh = SphereMesh.new()
	mesh.radius = size / 2.0
	mesh.height = size
	mesh.radial_segments = 8
	mesh.rings = 4
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	mesh.material = m
	p.mesh = mesh
	p.amount = amount
	p.lifetime = 0.45
	p.local_coords = false
	p.direction = Vector3(0, 1, 0)
	p.spread = 50.0
	p.initial_velocity_min = rise * 0.5
	p.initial_velocity_max = rise
	p.gravity = Vector3(0, -3, 0)
	var curve = Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = curve
	p.position = Vector3(0, 0.3, -1.5)
	p.emitting = false
	add_child(p)
	return p

func place(track, s: float, side: float) -> void:
	pos = track.at(s, side)
	var t: Vector2 = track.tangent(posmod(int(s), track.size()))
	yaw = atan2(t.x, t.y)
	seg = track.nearest(pos)
	progress = s - track.size() if s > track.size() * 0.5 else s
	speed = 0.0
	show_now()
	reset_physics_interpolation()

func forward() -> Vector2:
	return Vector2(sin(yaw), cos(yaw))

## steer: -1 (kiri) .. 1 (kanan)
func drive(delta: float, track, steer: float, brake: bool, drift: bool, scale: float = 1.0, gas: bool = true, back: bool = false) -> void:
	var d = LIST[kind]
	var top: float = d["speed"] * (1.0 + bonus[0] * 0.025) * scale
	var off: float = pos.distance_to(track.points[seg])
	if off > track.HALF + 0.8 and jump <= 0.0 and boost <= 0.0:
		top *= 0.55
	if boost > 0.0:
		top *= 1.45
	var rate: float = d["accel"] * (1.0 + bonus[1] * 0.08) * (3.0 if boost > 0.0 else 1.0)
	var target := top
	if spin > 0.0:
		target = 0.0
		rate = 34.0
	elif brake:
		target = 0.0
		rate = 34.0
	elif back:  # mundur: rem dulu kalau masih melaju
		if speed > 0.5:
			target = 0.0
			rate = 30.0
		else:
			target = -10.0
			rate = 14.0
	elif not gas and boost <= 0.0:  # gas dilepas: meluncur pelan-pelan berhenti
		target = 0.0
		rate = 8.0
	elif target < speed:
		rate = 18.0
	speed = move_toward(speed, target, rate * delta)
	var grip := clampf(speed / 8.0, -1.0, 1.0)   # mundur: arah belok terbalik seperti mobil asli
	lean = steer * grip
	if spin <= 0.0:
		yaw -= clampf(steer, -1.0, 1.0) * d["turn"] * (1.0 + bonus[2] * 0.04) * (1.35 if drift else 1.0) * grip * delta
	# drift lama = dorongan kecil saat dilepas
	if drift and absf(steer) > 0.4 and speed > 14.0:
		drift_charge += delta
	elif drift_charge > 0.0:
		if drift_charge > 0.8:
			boost = maxf(boost, 0.8)
		drift_charge = 0.0
	pos += forward() * speed * delta
	seg = track.nearest(pos, seg)
	var centre: Vector2 = track.points[seg]
	var away: Vector2 = pos - centre
	if away.length() > track.WALL:  # pantul pagar
		pos = centre + away.limit_length(track.WALL)
		speed *= pow(0.25, delta)
		var t: Vector2 = track.tangent(seg)
		if forward().dot(t) < 0.0:
			t = -t
		if speed > 0.0:
			yaw = lerp_angle(yaw, atan2(t.x, t.y), 4.0 * delta)

func track_progress(track) -> void:
	var n: int = track.size()
	var here: int = track.nearest(pos, seg)
	seg = here
	var rel: Vector2 = pos - track.points[here]
	var fine: float = here + clampf(rel.dot(track.tangent(here)) / track.STEP, -0.5, 0.5)
	var diff := fposmod(fine - progress + n * 0.5, n) - n * 0.5
	if absf(diff) < n * 0.25:  # tolak potong jalur
		progress += diff

func tick(delta: float) -> void:
	for p in ["boost", "spin", "shield", "jump", "ram", "skill_cd"]:
		set(p, maxf(get(p) - delta, 0.0))

func show_now() -> void:
	position = Vector3(pos.x, 0, pos.y)
	rotation.y = yaw

func animate(delta: float) -> void:
	show_now()
	body.position.y = sin(clampf(jump / 1.2, 0.0, 1.0) * PI) * 3.0
	body.rotation.y = spin * TAU * 1.4
	for w in wheels:
		w.rotate_x(speed * delta / 0.55)
	bubble.visible = shield > 0.0
	flame.visible = boost > 0.0 or ram > 0.0
	flame.scale.z = 1.0 + randf() * 0.5
	smoke.emitting = fancy and speed > 10.0 and (drift_charge > 0.1 or spin > 0.0)
	sparks.emitting = fancy and (boost > 0.0 or drift_charge > 0.8)
	dust.emitting = fancy and dusty and speed > 14.0 and jump <= 0.0
	body.rotation.x = -cos(clampf(jump / 1.2, 0.0, 1.0) * PI) * 0.25 if jump > 0.0 else 0.0
	body.rotation.z = lerpf(body.rotation.z, -lean * 0.09, 1.0 - exp(-8.0 * delta))
