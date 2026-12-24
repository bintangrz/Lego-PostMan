extends Node3D
## Satu mobil: model balok, data balapan, dan fisika arkade sederhana.

const Lego = preload("res://lego.gd")

const LIST = [
	{"name": "Banteng", "color": "d32f2f", "trim": "ffca28", "speed": 27.0, "accel": 14.0, "turn": 1.9, "skill": "SERUDUK", "desc": "Melesat dan menabrak lawan sampai terpelanting"},
	{"name": "Kancil", "color": "43a047", "trim": "fafafa", "speed": 26.0, "accel": 19.0, "turn": 2.3, "skill": "LOMPAT", "desc": "Melompati oli dan roket sambil ngebut"},
	{"name": "Badak", "color": "546e7a", "trim": "ff7043", "speed": 28.5, "accel": 11.0, "turn": 1.75, "skill": "BENTENG", "desc": "Kebal semua serangan selama beberapa detik"},
	{"name": "Elang", "color": "1e88e5", "trim": "fafafa", "speed": 27.5, "accel": 14.0, "turn": 2.05, "skill": "PETIR", "desc": "Menyambar pembalap di depanmu"},
]
const SKILL_WAIT = 14.0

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
var body: Node3D
var wheels := []
var bubble: MeshInstance3D
var flame: Node3D
var smoke: CPUParticles3D
var sparks: CPUParticles3D
var fancy := true

func setup(k: int) -> void:
	kind = k
	var d = LIST[k]
	var c := Color(d["color"])
	var t := Color(d["trim"])
	body = Node3D.new()
	add_child(body)
	var paint := Lego.metal(c, false, 0.28)
	paint.metallic = 0.25
	Lego.brick_m(body, Vector3(0, 0.6, 0), Vector3(1.7, 0.45, 3.0), paint, true)
	for x in [-0.95, 0.95]:
		Lego.brick_m(body, Vector3(x, 0.62, 0), Vector3(0.3, 0.3, 1.1), paint)
		for z in [-0.95, 0.95]:  # spatbor
			Lego.brick_m(body, Vector3(x, 0.98, z), Vector3(0.5, 0.14, 0.95), paint)
	Lego.brick(body, Vector3(0, 0.34, 0), Vector3(1.5, 0.14, 3.1), Color("263238"), false)
	Lego.brick(body, Vector3(0, 1.3, 0.25), Vector3(1.1, 0.4, 0.06), Color("b3e5fc"), false).rotation.x = -0.4
	Lego.brick(body, Vector3(0, 0.88, 0.95), Vector3(0.28, 0.05, 1.3), t, false)
	for x in [-0.55, 0.55]:
		Lego.cyl(body, Vector3(x * 0.8, 0.55, -1.62), 0.16, 0.35, Color("b0bec5"), false, Vector3(PI / 2, 0, 0))
		Lego.brick(body, Vector3(x, 0.72, -1.52), Vector3(0.35, 0.18, 0.05), Color("ff1744"), false, true)
	Lego.brick(body, Vector3(0, 0.95, 0.95), Vector3(1.3, 0.3, 0.9), c.lightened(0.1), false)
	Lego.brick(body, Vector3(0, 0.62, 1.65), Vector3(1.9, 0.2, 0.4), t, false)
	Lego.brick(body, Vector3(0, 1.45, -1.35), Vector3(1.9, 0.15, 0.55), t, false)
	for x in [-0.6, 0.6]:
		Lego.brick(body, Vector3(x, 1.1, -1.35), Vector3(0.15, 0.6, 0.3), c, false)
		Lego.brick(body, Vector3(x * 0.9, 0.7, 1.52), Vector3(0.3, 0.2, 0.05), Color("fff59d"), false, true)
	# pengemudi balok
	Lego.brick(body, Vector3(0, 1.2, -0.35), Vector3(0.7, 0.7, 0.45), t.darkened(0.2), false)
	Lego.cyl(body, Vector3(0, 1.82, -0.35), 0.3, 0.45, Color("f2c14e"))
	Lego.cyl(body, Vector3(0, 2.1, -0.35), 0.34, 0.2, c)
	for x in [-0.11, 0.11]:
		Lego.brick(body, Vector3(x, 1.86, -0.05), Vector3(0.08, 0.1, 0.03), Color.BLACK, false)
	for x in [-0.95, 0.95]:
		for z in [-0.95, 0.95]:
			var w = Node3D.new()
			w.position = Vector3(x, 0.45, z)
			body.add_child(w)
			Lego.cyl(w, Vector3.ZERO, 0.45, 0.4, Color("212121"), false, Vector3(0, 0, PI / 2))
			Lego.brick(w, Vector3(signf(x) * 0.21, 0, 0), Vector3(0.05, 0.5, 0.14), t, false)
			wheels.append(w)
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

func _particles(color: Color, size: float, amount: int, rise: float) -> CPUParticles3D:
	var p = CPUParticles3D.new()
	var mesh = BoxMesh.new()
	mesh.size = Vector3.ONE * size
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

func forward() -> Vector2:
	return Vector2(sin(yaw), cos(yaw))

## steer: -1 (kiri) .. 1 (kanan)
func drive(delta: float, track, steer: float, brake: bool, drift: bool, scale: float = 1.0) -> void:
	var d = LIST[kind]
	var top: float = d["speed"] * scale
	var off: float = pos.distance_to(track.points[seg])
	if off > track.HALF + 0.8 and jump <= 0.0 and boost <= 0.0:
		top *= 0.55
	if boost > 0.0:
		top *= 1.45
	if spin > 0.0:
		top = 0.0
	elif brake:
		top *= 0.35
	var rate: float = d["accel"] * (3.0 if boost > 0.0 else 1.0)
	if top < speed:
		rate = 34.0 if (spin > 0.0 or brake) else 18.0
	speed = move_toward(speed, top, rate * delta)
	var grip := clampf(speed / 8.0, 0.0, 1.0)
	lean = steer * grip
	if spin <= 0.0:
		yaw -= clampf(steer, -1.0, 1.0) * d["turn"] * (1.35 if drift else 1.0) * grip * delta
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
		w.rotate_x(speed * delta / 0.45)
	bubble.visible = shield > 0.0
	flame.visible = boost > 0.0 or ram > 0.0
	flame.scale.z = 1.0 + randf() * 0.5
	smoke.emitting = fancy and speed > 10.0 and (drift_charge > 0.1 or spin > 0.0)
	sparks.emitting = fancy and (boost > 0.0 or drift_charge > 0.8)
	body.rotation.z = lerpf(body.rotation.z, -lean * 0.09, 1.0 - exp(-8.0 * delta))
