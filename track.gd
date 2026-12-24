extends Node3D
## Sirkuit balap: garis tengah dari titik kontrol, jalan, pagar, dan hiasan tema.

const Lego = preload("res://lego.gd")
const Batch = preload("res://batch.gd")

const HALF = 7.0    # setengah lebar aspal
const WALL = 11.0   # batas terluar (di luar aspal mobil melambat)
const STEP = 3.0

const LIST = [
	{"name": "Pantai & Pelabuhan", "ground": "e9d29a", "road": "5d6168", "curb": "e53935", "sky": "8fd3ff", "light": 1.0,
		"points": [[0, 0], [60, 0], [92, -22], [88, -62], [52, -72], [30, -48], [0, -60], [-42, -78], [-72, -50], [-60, -10]]},
	{"name": "Gurun Piramida", "ground": "d9a55b", "road": "8d6e4f", "curb": "fff3e0", "sky": "ffd9a0", "light": 1.05,
		"points": [[0, 0], [70, 0], [100, -30], [78, -58], [40, -40], [8, -64], [30, -98], [-10, -112], [-58, -90], [-70, -40], [-46, -6]]},
	{"name": "Hutan Kuil", "ground": "3f7d3a", "road": "8d8168", "curb": "ffca28", "sky": "a5d6c8", "light": 0.85,
		"points": [[0, 0], [44, 0], [62, -30], [36, -52], [64, -82], [34, -106], [-6, -80], [-46, -104], [-76, -70], [-46, -42], [-70, -12]]},
	{"name": "Kota Malam", "ground": "20242e", "road": "3a3f4b", "curb": "29b6f6", "sky": "0b1030", "light": 0.35,
		"points": [[0, 0], [80, 0], [96, -18], [96, -70], [76, -86], [36, -86], [28, -60], [-6, -56], [-20, -96], [-64, -96], [-76, -74], [-72, -16], [-52, 0]]},
]

var points := PackedVector2Array()
var normals := PackedVector2Array()
var info := {}

func build(index: int) -> void:
	info = LIST[index]
	_sample(info["points"])
	_environment()
	var deco = Node3D.new()
	add_child(deco)
	_ground(deco, index)
	_road(deco)
	_scenery(deco, index)
	Batch.merge(deco)

func _sample(raw: Array) -> void:
	var c := []
	for p in raw:
		c.append(Vector2(p[0], p[1]))
	var dense := PackedVector2Array()
	for i in c.size():
		var a: Vector2 = c[(i - 1 + c.size()) % c.size()]
		var b: Vector2 = c[i]
		var d: Vector2 = c[(i + 1) % c.size()]
		var e: Vector2 = c[(i + 2) % c.size()]
		for k in 24:
			dense.append(b.cubic_interpolate(d, a, e, k / 24.0))
	# titik berjarak sama supaya hitungan posisi adil
	points = PackedVector2Array([dense[0]])
	for p in dense:
		if p.distance_to(points[-1]) >= STEP:
			points.append(p)
	normals.clear()
	for i in points.size():
		var t := tangent(i)
		normals.append(Vector2(-t.y, t.x))

func size() -> int:
	return points.size()

func tangent(i: int) -> Vector2:
	var n := points.size()
	return (points[(i + 1) % n] - points[(i - 1 + n) % n]).normalized()

func nearest(pos: Vector2, around: int = -1) -> int:
	var best := 0
	var dist := INF
	var n := points.size()
	var span := range(n) if around < 0 else range(around - 6, around + 7)
	for k in span:
		var i := posmod(k, n)
		var d := pos.distance_squared_to(points[i])
		if d < dist:
			dist = d
			best = i
	return best

## Posisi di dunia pada jarak "s" (satuan titik) dan geser samping "side"
func at(s: float, side: float = 0.0) -> Vector2:
	var i := posmod(int(floor(s)), points.size())
	var j := (i + 1) % points.size()
	var f := s - floorf(s)
	return points[i].lerp(points[j], f) + normals[i].lerp(normals[j], f) * side

func _environment() -> void:
	var env = WorldEnvironment.new()
	var e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(info["sky"])
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("aebbd6")
	e.ambient_light_energy = 0.4 if info["light"] > 0.5 else 0.8
	e.fog_enabled = true
	e.fog_light_color = Color(info["sky"])
	e.fog_density = 0.004
	env.environment = e
	add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = info["light"] * 0.65
	sun.shadow_enabled = true
	add_child(sun)

func _ground(deco: Node3D, index: int) -> void:
	Lego.brick(deco, Vector3(5, -0.55, -50), Vector3(280, 1, 230), Color(info["ground"]), false)
	if index == 0:  # laut di sisi utara
		Lego.brick(deco, Vector3(5, -0.02, -175), Vector3(280, 0.1, 160), Color("1e88e5"), false)

func _strip(st: SurfaceTool, i: int, from_side: float, to_side: float, y: float) -> void:
	var j := (i + 1) % points.size()
	var a := points[i] + normals[i] * from_side
	var b := points[i] + normals[i] * to_side
	var c := points[j] + normals[j] * to_side
	var d := points[j] + normals[j] * from_side
	for p in [a, b, c, a, c, d]:
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(p.x, y, p.y))

func _ribbon(deco: Node3D, st: SurfaceTool, color: Color) -> void:
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)

func _road(deco: Node3D) -> void:
	var road = SurfaceTool.new()
	var curb_a = SurfaceTool.new()
	var curb_b = SurfaceTool.new()
	var line = SurfaceTool.new()
	for st in [road, curb_a, curb_b, line]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		_strip(road, i, -HALF, HALF, 0.02)
		var curb = curb_a if (i / 2) % 2 == 0 else curb_b
		_strip(curb, i, -HALF - 0.8, -HALF, 0.04)
		_strip(curb, i, HALF, HALF + 0.8, 0.04)
		if i % 3 == 0:
			_strip(line, i, -0.15, 0.15, 0.05)
	_ribbon(deco, road, Color(info["road"]))
	_ribbon(deco, curb_a, Color(info["curb"]))
	_ribbon(deco, curb_b, Color("fafafa"))
	_ribbon(deco, line, Color("fafafa"))
	for i in points.size():  # pagar balok di batas luar
		if i % 2 == 0:
			for side in [-WALL - 0.6, WALL + 0.6]:
				var p: Vector2 = points[i] + normals[i] * side
				if points[nearest(p)].distance_to(p) > WALL - 0.5:
					Lego.brick(deco, Vector3(p.x, 0.35, p.y), Vector3(0.9, 0.7, 0.9), Color(info["curb"]) if (i / 2) % 2 == 0 else Color("fafafa"), false)
	# garis start kotak-kotak dan gerbang
	var t := tangent(0)
	var yaw := atan2(t.x, t.y)
	for k in range(-7, 7):
		for row in 2:
			var p: Vector2 = points[0] + normals[0] * (k + 0.5) + t * (row - 0.5)
			var b = Lego.brick(deco, Vector3(p.x, 0.06, p.y), Vector3(1, 0.04, 1), Color.BLACK if (k + row) % 2 == 0 else Color.WHITE, false)
			b.rotation.y = yaw
	for side in [-HALF - 1.5, HALF + 1.5]:
		var p: Vector2 = points[0] + normals[0] * side
		Lego.brick(deco, Vector3(p.x, 3, p.y), Vector3(1.2, 6, 1.2), Color("d32f2f"), false)
	var bar = Lego.brick(deco, Vector3(points[0].x, 6.4, points[0].y), Vector3(HALF * 2 + 4.2, 1.1, 0.8), Color("ffca28"), false)
	bar.rotation.y = yaw

func _scenery(deco: Node3D, index: int) -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 100 + index
	var placed := 0
	var tries := 0
	while placed < 90 and tries < 900:
		tries += 1
		var p := Vector2(rng.randf_range(-105, 125), rng.randf_range(-135, 28))
		if points[nearest(p)].distance_to(p) < WALL + 4.5:
			continue
		placed += 1
		var at3 := Vector3(p.x, 0, p.y)
		var h := rng.randf_range(2.5, 5.0)
		match index:
			0:
				if placed % 4 == 0:
					Lego.brick(deco, at3 + Vector3(0, 1, 0), Vector3(4, 2, 2.4), [Color("1565c0"), Color("c62828"), Color("2e7d32")][rng.randi() % 3], false)
					Lego.brick(deco, at3 + Vector3(0, 2.3, 0), Vector3(4.2, 0.3, 2.6), Color("eceff1"), false)
				else:
					Lego.brick(deco, at3 + Vector3(0, h / 2, 0), Vector3(0.6, h, 0.6), Color("8d6e63"), false)
					for a in 4:
						var leaf = Lego.brick(deco, at3 + Vector3(cos(a * PI / 2) * 1.3, h, sin(a * PI / 2) * 1.3), Vector3(2.6, 0.3, 0.9), Color("43a047"), false)
						leaf.rotation.y = -a * PI / 2
			1:
				if placed % 12 == 0:
					for k in 5:
						Lego.brick(deco, at3 + Vector3(0, k * 1.4 + 0.7, 0), Vector3(10 - k * 2, 1.4, 10 - k * 2), Color("e0b36a").darkened(k * 0.05), false)
				elif placed % 2 == 0:
					Lego.brick(deco, at3 + Vector3(0, h / 2, 0), Vector3(0.8, h, 0.8), Color("558b2f"), false)
					Lego.brick(deco, at3 + Vector3(0.9, h * 0.6, 0), Vector3(1.2, 0.5, 0.5), Color("558b2f"), false)
					Lego.brick(deco, at3 + Vector3(1.4, h * 0.6 + 0.7, 0), Vector3(0.5, 1.2, 0.5), Color("558b2f"), false)
				else:
					Lego.brick(deco, at3 + Vector3(0, h / 4, 0), Vector3(h, h / 2, h * 0.8), Color("a1673f"), false)
			2:
				if placed % 10 == 0:
					Lego.brick(deco, at3 + Vector3(0, 1.5, 0), Vector3(7, 3, 5), Color("8a8f78"), false)
					Lego.brick(deco, at3 + Vector3(0, 3.6, 0), Vector3(5, 1.2, 3.5), Color("737963"), false)
					Lego.brick(deco, at3 + Vector3(0, 5.0, 0), Vector3(1, 1.6, 1), Color("ffca28"), false, true)
				else:
					Lego.brick(deco, at3 + Vector3(0, h / 2, 0), Vector3(0.9, h, 0.9), Color("5d4037"), false)
					for k in 3:
						Lego.brick(deco, at3 + Vector3(0, h + k * 0.7, 0), Vector3(4.5 - k * 1.2, 0.7, 4.5 - k * 1.2), Color("2e7d32").lightened(k * 0.12), false)
			3:
				var tall := rng.randf_range(5.0, 16.0)
				Lego.brick(deco, at3 + Vector3(0, tall / 2, 0), Vector3(5, tall, 5), [Color("263252"), Color("37364f"), Color("1f3a4d")][rng.randi() % 3], false)
				for floor_i in int(tall / 2.5):
					Lego.brick(deco, at3 + Vector3(0, 1.6 + floor_i * 2.5, 2.55), Vector3(3.6, 0.7, 0.1), [Color("ffe082"), Color("80deea"), Color("f48fb1")][rng.randi() % 3], false, true)
