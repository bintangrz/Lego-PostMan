extends Node3D
## Sirkuit balap: garis tengah dari titik kontrol, jalan, pagar, dan hiasan tema.

const Lego = preload("res://lego.gd")
const Batch = preload("res://batch.gd")

const FOREST = preload("res://assets/kenney/decoration-forest.glb")
const TENTS = preload("res://assets/kenney/decoration-tents.glb")
const LAMP = preload("res://assets/kaykit/streetlight.gltf")
const BUSH = preload("res://assets/kaykit/bush.gltf")
const TOWER = preload("res://assets/kaykit/watertower.gltf")
const BUILDINGS = [
	preload("res://assets/kaykit/building_A.gltf"), preload("res://assets/kaykit/building_B.gltf"),
	preload("res://assets/kaykit/building_C.gltf"), preload("res://assets/kaykit/building_D.gltf"),
	preload("res://assets/kaykit/building_E.gltf"), preload("res://assets/kaykit/building_F.gltf"),
	preload("res://assets/kaykit/building_G.gltf"), preload("res://assets/kaykit/building_H.gltf"),
]
const RAMPS_AT = [0.3, 0.76]

const HALF = 7.0    # setengah lebar aspal
const WALL = 11.0   # batas terluar (di luar aspal mobil melambat)
const STEP = 3.0

const LIST = [
	{"name": "Pantai & Pelabuhan", "ground": "d2b06a", "road": "5d6168", "curb": "e53935", "sky": "8fd3ff", "light": 1.0,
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
var index := 0

func build(idx: int) -> void:
	index = idx
	info = LIST[idx]
	_sample(info["points"])
	_environment()
	var deco = Node3D.new()
	add_child(deco)
	_ground(deco, index)
	_road(deco)
	_scenery(deco, index)
	_extras(deco)
	_landscape(deco)
	_ramps()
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

const LOOK = [
	{"top": "1e6fd9", "horizon": "bfe9ff", "sun": "fff0cf", "g2": "e6c98a"},
	{"top": "3b6fc4", "horizon": "ffc98a", "sun": "ffd9a0", "g2": "c08a45"},
	{"top": "2a7f9e", "horizon": "c9efd8", "sun": "fff6d8", "g2": "5a9a45"},
	{"top": "03061a", "horizon": "3a2a6e", "sun": "9fb4ff", "g2": "2b3040"},
]

func _environment() -> void:
	var look = LOOK[index]
	var env = WorldEnvironment.new()
	var e = Environment.new()
	var sky = Sky.new()
	var sm = ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(look["top"])
	sm.sky_horizon_color = Color(look["horizon"])
	sm.ground_horizon_color = Color(look["horizon"])
	sm.ground_bottom_color = Color(info["ground"]).darkened(0.5)
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("9db4e0")
	e.ambient_light_energy = 0.42 if info["light"] > 0.5 else 0.75
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.fog_enabled = true
	e.fog_light_color = Color(look["horizon"])
	e.fog_density = 0.0025
	e.fog_sky_affect = 0.0
	e.glow_enabled = true  # hanya dipakai di grafik Tinggi
	e.glow_intensity = 0.5
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.18
	e.adjustment_contrast = 1.06
	env.environment = e
	add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -35, 0)
	sun.light_color = Color(look["sun"])
	sun.light_energy = info["light"] * 0.75
	sun.shadow_enabled = true
	add_child(sun)

# Tekstur bintik halus supaya tanah dan aspal tidak polos
func _speckle(a: Color, b: Color, freq: float) -> StandardMaterial3D:
	var noise = FastNoiseLite.new()
	noise.frequency = freq
	noise.fractal_octaves = 3
	var img = noise.get_seamless_image(128, 128)
	img.convert(Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			img.set_pixel(x, y, a.lerp(b, clampf((img.get_pixel(x, y).r - 0.35) * 2.2, 0.0, 1.0)))
	img.generate_mipmaps()
	var m = StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.06
	m.roughness = 0.9
	return m

func _ground(deco: Node3D, idx: int) -> void:
	var g = Lego.brick(deco, Vector3(5, -0.55, -50), Vector3(280, 1, 230), Color(info["ground"]), false)
	g.material_override = _speckle(Color(info["ground"]), Color(LOOK[idx]["g2"]), 0.03)
	if idx == 0:  # laut di sisi utara, buih di tepi pantai
		var sea = Lego.brick(deco, Vector3(5, -0.02, -175), Vector3(280, 0.1, 160), Color("1e88e5"), false)
		sea.material_override = _speckle(Color("1976d2"), Color("4fc3f7"), 0.06)
		for k in 70:
			Lego.brick(deco, Vector3(-135 + k * 4.0, 0.06, -95.0 - sin(k * 0.7) * 1.2), Vector3(3.2, 0.05, 0.9), Color("ffffff"), false)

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
	m.roughness = 0.85
	if color == Color(info["road"]):
		m = _speckle(color.darkened(0.12), color.lightened(0.1), 0.25)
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
					var glass: Color = [Color("ffe082"), Color("80deea"), Color("f48fb1")][rng.randi() % 3]
					var y := 1.6 + floor_i * 2.5
					for face in [-2.55, 2.55]:
						for w in [-1.2, 0.0, 1.2]:
							Lego.brick(deco, at3 + Vector3(w, y, face), Vector3(0.7, 0.9, 0.1), glass, false, true)
							Lego.brick(deco, at3 + Vector3(face, y, w), Vector3(0.1, 0.9, 0.7), glass, false, true)

# ---------- hiasan pinggir lintasan ----------
func _flat(deco: Node3D, pos: Vector3, size: Vector3, color: String, glow := false) -> MeshInstance3D:
	return Lego.brick(deco, pos, size, Color(color), false, glow)

func _free_spot(p: Vector2, gap: float) -> bool:
	return points[nearest(p)].distance_to(p) > gap

func _extras(deco: Node3D) -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 500 + index
	var n := points.size()
	# tribun penonton dan bendera di dekat start
	var t := tangent(0)
	var yaw := atan2(t.x, t.y)
	for side in [-1.0, 1.0]:
		var base: Vector2 = points[3] + normals[3] * side * (WALL + 4.0)
		if not _free_spot(base, WALL + 2.0):
			continue
		for row in 4:
			var p: Vector2 = base + normals[3] * side * row * 1.3
			_flat(deco, Vector3(p.x, 0.5 + row * 0.5, p.y), Vector3(1.3, 1.0 + row, 12), "90a4ae").rotation.y = yaw
			for k in 9:
				var q: Vector2 = p + t * (k * 1.25 - 5.0)
				var y := 1.0 + row
				_flat(deco, Vector3(q.x, y + 0.35, q.y), Vector3(0.6, 0.7, 0.6), ["e53935", "1e88e5", "43a047", "fdd835", "8e24aa"][rng.randi() % 5])
				_flat(deco, Vector3(q.x, y + 0.9, q.y), Vector3(0.45, 0.4, 0.45), "f2c14e")
		var roof: Vector2 = base + normals[3] * side * 2.0
		_flat(deco, Vector3(roof.x, 7.0, roof.y), Vector3(6, 0.3, 13), "d32f2f").rotation.y = yaw
	for i in range(0, n, 7):
		var side := 1.0 if (i / 7) % 2 == 0 else -1.0
		var p: Vector2 = points[i] + normals[i] * side * (WALL + 2.2)
		if _free_spot(p, WALL + 1.0):
			if index == 3:  # lampu jalan dan lingkaran cahaya
				_flat(deco, Vector3(p.x, 3, p.y), Vector3(0.3, 6, 0.3), "546e7a")
				_flat(deco, Vector3(p.x, 6.1, p.y), Vector3(1.0, 0.4, 1.0), "fff59d", true)
				var q: Vector2 = points[i] + normals[i] * side * 3.5
				_light_pool(q)
			else:
				_flat(deco, Vector3(p.x, 2.2, p.y), Vector3(0.18, 4.4, 0.18), "eceff1")
				_flat(deco, Vector3(p.x, 4.0, p.y), Vector3(1.5, 0.9, 0.1), ["e53935", "1e88e5", "fdd835"][(i / 7) % 3]).rotation.y = atan2(tangent(i).x, tangent(i).y) + PI / 2
	# papan panah dan tumpukan ban di tikungan tajam
	for i in range(0, n, 4):
		var turn := tangent(i).angle_to(tangent((i + 4) % n))
		if absf(turn) < 0.4:
			continue
		var out := -signf(turn)
		var p: Vector2 = points[i] + normals[i] * out * (WALL + 1.8)
		if not _free_spot(p, WALL + 1.0):
			continue
		var a := atan2(tangent(i).x, tangent(i).y)
		_flat(deco, Vector3(p.x, 1.8, p.y), Vector3(0.2, 1.6, 2.6), "fdd835").rotation.y = a
		for k in [-0.55, 0.45]:
			var q: Vector2 = p - normals[i] * out * 0.15 + tangent(i) * k
			_flat(deco, Vector3(q.x, 1.8, q.y), Vector3(0.1, 1.2, 0.45), "212121").rotation.y = a
		for h in 3:
			Lego.cyl(deco, Vector3(p.x, 0.25 + h * 0.42, p.y) + Vector3(tangent(i).x, 0, tangent(i).y) * 2.0, 0.6, 0.4, Color("263238") if h != 1 else Color("fafafa"))
	# awan atau bintang
	for k in 26:
		var p := Vector3(rng.randf_range(-170, 180), rng.randf_range(34, 60), rng.randf_range(-210, 100))
		if index == 3:
			for j in 6:
				_flat(deco, p + Vector3(rng.randf_range(-20, 20), rng.randf_range(-6, 25), rng.randf_range(-20, 20)), Vector3.ONE * 0.45, "ffffff", true)
		else:
			for j in 4:
				_flat(deco, p + Vector3(j * 4.0 - 6.0, rng.randf_range(-0.8, 1.6), rng.randf_range(-2, 2)), Vector3(rng.randf_range(5, 8), rng.randf_range(2, 3.5), rng.randf_range(4, 6)), "ffffff", true)
	if index == 3:
		Lego.sph(deco, Vector3(-60, 55, -190), 9.0, Color("fff8e1"), true)
	# semak, batu, dan detail kecil
	var bits = [["ef5350", "ffffff", "43a047"], ["a1673f", "c99a5b", "7a8b3a"], ["2e7d32", "66bb6a", "ec407a"], ["455a64", "29b6f6", "ec407a"]][index]
	for k in 260:
		var p := Vector2(rng.randf_range(-100, 120), rng.randf_range(-130, 24))
		if not _free_spot(p, WALL + 1.6):
			continue
		var s := rng.randf_range(0.35, 1.1)
		_flat(deco, Vector3(p.x, s * 0.3, p.y), Vector3(s, s * 0.6, s), bits[rng.randi() % 3])
	# tengara tiap sirkuit
	match index:
		0:
			for k in 9:
				_flat(deco, Vector3(108, 1.5 + k * 3.0, -82), Vector3(6 - k * 0.3, 3, 6 - k * 0.3), "e53935" if k % 2 == 0 else "fafafa")
			_flat(deco, Vector3(108, 29, -82), Vector3(3, 2.4, 3), "fff59d", true)
			for k in 3:
				var x := -50.0 + k * 55.0
				_flat(deco, Vector3(x, 1, -115), Vector3(12, 2, 5), "6d4c41")
				_flat(deco, Vector3(x, 6, -115), Vector3(0.5, 9, 0.5), "8d6e63")
				_flat(deco, Vector3(x + 2.4, 6.5, -115), Vector3(4.4, 6, 0.2), "ffffff")
		1:
			for k in 9:
				_flat(deco, Vector3(150, k * 3.0 + 1.5, -120), Vector3(54 - k * 6, 3, 54 - k * 6), "d9a25a")
		2:
			_flat(deco, Vector3(100, 14, -120), Vector3(30, 28, 14), "6d7a5a")
			_flat(deco, Vector3(100, 14, -112.5), Vector3(8, 28, 1), "81d4fa", true)

func _light_pool(p: Vector2) -> void:
	var mi = MeshInstance3D.new()
	var q = PlaneMesh.new()
	q.size = Vector2(9, 9)
	mi.mesh = q
	if _pool == null:
		var g = GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		g.gradient = Gradient.new()
		g.gradient.colors = PackedColorArray([Color(1.0, 0.85, 0.5, 0.45), Color(1.0, 0.85, 0.5, 0.0)])
		_pool = StandardMaterial3D.new()
		_pool.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pool.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pool.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_pool.albedo_texture = g
	mi.material_override = _pool
	mi.position = Vector3(p.x, 0.08, p.y)
	add_child(mi)

var _pool: StandardMaterial3D

var ramps := []  # posisi papan lompat

func _model(scene: PackedScene, at: Vector2, scale_to: float, yaw: float, y := 0.0) -> void:
	var node: Node3D = scene.instantiate()
	node.position = Vector3(at.x, y, at.y)
	node.rotation.y = yaw
	node.scale = Vector3.ONE * scale_to
	add_child(node)

func _landscape(deco: Node3D) -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 900 + index
	var placed: Array = []
	var want: int = [14, 10, 46, 70][index]
	for k in 1500:
		if placed.size() >= want:
			break
		var p := Vector2(rng.randf_range(-110, 130), rng.randf_range(-138, 34))
		var size := rng.randf_range(1.0, 1.5)
		var radius: float = 5.5 * size if index != 3 else 6.0
		if index == 0 and p.y < -92.0:
			continue
		if not _free_spot(p, WALL + radius + 1.0):
			continue
		if placed.any(func(q): return q.distance_to(p) < radius * 1.5):
			continue
		placed.append(p)
		var turn := rng.randi() % 4 * PI / 2
		match index:
			0, 1:
				_model(TENTS if placed.size() % 4 == 0 else FOREST, p, size, turn, 0.02)
			2:
				_model(TENTS if placed.size() % 14 == 0 else FOREST, p, size * 1.15, turn, 0.02)
			3:
				_model(BUILDINGS[rng.randi() % BUILDINGS.size()], p, rng.randf_range(4.0, 6.5), turn)
	for i in range(0, points.size(), 5):
		for side in [-1.0, 1.0]:
			var p: Vector2 = points[i] + normals[i] * side * (WALL + 2.6 + rng.randf() * 2.0)
			if _free_spot(p, WALL + 1.6):
				if index == 3 and i % 10 == 0:
					_model(LAMP, p, 6.0, atan2(-normals[i].x * side, -normals[i].y * side))
				elif index != 1:
					_model(BUSH, p, rng.randf_range(2.5, 4.5), rng.randf() * TAU)
	for k in 3:
		var p := Vector2(-95.0 + k * 100.0, 34.0)
		if _free_spot(p, WALL + 5.0):
			_model(TOWER, p, 6.0, 0.0)
	# perbukitan jauh mengelilingi arena
	var tint: Color = [Color("6fae5a"), Color("b9813f"), Color("2f6b3a"), Color("151c3a")][index]
	for k in 26:
		var a := TAU * k / 26.0
		var at := Vector3(10 + cos(a) * 215.0, 0, -55 + sin(a) * 185.0)
		if index == 0 and at.z < -100.0:
			continue
		var h := rng.randf_range(18.0, 48.0)
		var hill = Lego.cyl(self, at + Vector3(0, h / 2 - 1, 0), 1.0, h, tint.lightened(rng.randf() * 0.12), false, Vector3.ZERO, h * (0.3 if index == 1 else 0.12), h * 1.25, 8)
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _ramps() -> void:
	ramps.clear()
	for k in RAMPS_AT:
		var i := int(points.size() * k)
		var t := tangent(i)
		var p: Vector2 = points[i]
		ramps.append(p)
		var holder = Node3D.new()
		holder.position = Vector3(p.x, 0, p.y)
		holder.rotation.y = atan2(t.x, t.y)
		add_child(holder)
		var plank = Lego.brick(holder, Vector3(0, 0.35, 0), Vector3(7.0, 0.3, 3.6), Color("8d5524"), false)
		plank.rotation.x = -0.2
		for x in [-2.4, 0.0, 2.4]:
			var stripe = Lego.brick(holder, Vector3(x, 0.53, 0), Vector3(0.6, 0.06, 3.2), Color("ffca28"), false, true)
			stripe.rotation.x = -0.2
