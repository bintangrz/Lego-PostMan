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
const RAMPS_AT = [0.12, 0.31, 0.55, 0.78]

const HALF = 7.0    # setengah lebar aspal
const WALL = 11.0   # batas terluar (di luar aspal mobil melambat)
const STEP = 3.0

const LIST = [
	{"name": "Pantai & Pelabuhan", "ground": "d2b06a", "road": "5d6168", "curb": "e53935", "sky": "8fd3ff", "light": 1.0,
		"points": [[0,0],[70,0],[125,-8],[150,-45],[132,-82],[92,-78],[70,-48],[36,-42],[24,-76],[48,-108],[96,-118],[140,-130],[146,-175],[108,-200],[62,-176],[24,-154],[-14,-176],[-30,-208],[-76,-204],[-98,-168],[-70,-138],[-42,-112],[-58,-80],[-104,-88],[-134,-62],[-122,-22],[-84,-2],[-44,0]]},
	{"name": "Gurun Piramida", "ground": "d9a55b", "road": "8d6e4f", "curb": "fff3e0", "sky": "ffd9a0", "light": 1.05,
		"points": [[0,0],[80,0],[140,-4],[172,-34],[164,-74],[122,-80],[76,-66],[54,-92],[80,-118],[134,-118],[176,-134],[178,-184],[140,-206],[108,-178],[70,-160],[42,-184],[50,-226],[18,-252],[-28,-238],[-30,-196],[-4,-160],[-12,-122],[-50,-114],[-72,-148],[-72,-200],[-108,-222],[-144,-194],[-134,-150],[-108,-114],[-134,-82],[-142,-34],[-108,-4],[-54,0]]},
	{"name": "Hutan Kuil", "ground": "3f7d3a", "road": "8d8168", "curb": "ffca28", "sky": "a5d6c8", "light": 0.85,
		"points": [[0,0],[52,0],[88,-18],[84,-56],[48,-62],[32,-92],[58,-116],[102,-106],[136,-126],[128,-166],[88,-174],[70,-208],[30,-222],[6,-194],[20,-160],[-6,-132],[-42,-146],[-44,-188],[-76,-216],[-118,-202],[-118,-162],[-88,-134],[-96,-100],[-136,-90],[-148,-48],[-118,-20],[-86,-44],[-54,-62],[-34,-36],[-30,-6]]},
	{"name": "Kota Malam", "ground": "20242e", "road": "3a3f4b", "curb": "29b6f6", "sky": "0b1030", "light": 0.35,
		"points": [[0,0],[70,0],[130,0],[154,-24],[154,-70],[130,-90],[86,-90],[70,-112],[86,-136],[140,-136],[164,-160],[158,-204],[126,-216],[52,-216],[30,-196],[30,-150],[8,-130],[-24,-140],[-30,-196],[-52,-216],[-104,-216],[-124,-194],[-118,-158],[-84,-140],[-70,-112],[-84,-90],[-130,-84],[-148,-60],[-146,-22],[-120,0],[-60,0]]},
	{"name": "Gunung Salju", "ground": "dfe9f5", "road": "6b7788", "curb": "1e88e5", "sky": "cfe6ff", "light": 0.8,
		"points": [[0,0],[64,0],[112,-12],[120,-54],[88,-74],[92,-106],[136,-118],[150,-158],[126,-194],[84,-188],[70,-150],[40,-134],[8,-150],[4,-196],[-32,-220],[-72,-204],[-72,-164],[-44,-136],[-52,-100],[-94,-96],[-130,-118],[-164,-98],[-164,-54],[-130,-30],[-96,-46],[-62,-38],[-40,-6]]},
	{"name": "Gunung Api", "ground": "4a302c", "road": "4b444c", "curb": "ff6f00", "sky": "5a1f18", "light": 0.7,
		"points": [[0,0],[76,0],[132,-6],[156,-42],[136,-76],[96,-66],[62,-44],[30,-58],[34,-96],[74,-108],[118,-120],[150,-150],[140,-192],[100,-200],[72,-170],[34,-160],[6,-188],[-10,-226],[-54,-232],[-80,-202],[-62,-168],[-28,-146],[-30,-108],[-68,-92],[-100,-116],[-138,-128],[-166,-100],[-154,-62],[-118,-52],[-108,-20],[-64,0]]},
	{"name": "Sawah Desa", "ground": "6aa84f", "road": "8d7b62", "curb": "d84315", "sky": "bfe3ff", "light": 0.95,
		"points": [[0,0],[60,0],[104,0],[132,-28],[118,-62],[78,-66],[58,-92],[76,-122],[122,-120],[156,-136],[160,-176],[128,-198],[90,-184],[66,-156],[28,-152],[-2,-180],[-40,-194],[-74,-172],[-70,-134],[-36,-112],[-30,-78],[-58,-56],[-98,-68],[-132,-60],[-140,-26],[-116,-2],[-64,0]]},
	{"name": "Negeri Permen", "ground": "ffc4dd", "road": "8e6ab0", "curb": "ff4081", "sky": "d9c4ff", "light": 0.9,
		"points": [[0,0],[56,0],[96,-20],[88,-58],[50,-68],[42,-102],[76,-124],[116,-114],[150,-132],[146,-174],[108,-190],[82,-164],[44,-156],[20,-186],[-18,-200],[-46,-174],[-30,-138],[-8,-108],[-28,-78],[-68,-82],[-86,-116],[-124,-126],[-150,-98],[-136,-62],[-104,-52],[-88,-20],[-50,0]]},
]

var points := PackedVector2Array()
var normals := PackedVector2Array()
var info := {}
var index := 0
var area := Rect2()     # batas lintasan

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
	Batch.merge(deco, Batch.CHUNK, 240.0)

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
	area = Rect2(points[0], Vector2.ZERO)
	for p in points:
		area = area.expand(p)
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
	if around < 0:  # cari kasar dulu, lalu teliti
		for i in range(0, n, 4):
			var d := pos.distance_squared_to(points[i])
			if d < dist:
				dist = d
				best = i
		around = best
	for k in range(around - 6, around + 7):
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
	{"top": "4a7fc8", "horizon": "e3f2ff", "sun": "f2f6ff", "g2": "c3d6ee"},
	{"top": "1a0808", "horizon": "a8442a", "sun": "ffb38a", "g2": "2a1a1a"},
	{"top": "2179d6", "horizon": "d6f0ff", "sun": "fff3d0", "g2": "88c05a"},
	{"top": "8f7bea", "horizon": "ffd9ec", "sun": "fff0f6", "g2": "ffaed0"},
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
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("9db4e0")
	e.ambient_light_energy = 0.42 if info["light"] > 0.5 else 0.75
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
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
	var img = noise.get_seamless_image(256, 256)
	img.convert(Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			img.set_pixel(x, y, a.lerp(b, clampf((img.get_pixel(x, y).r - 0.35) * 2.2, 0.0, 1.0)))
	img.generate_mipmaps()
	var m = StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.06
	m.roughness = 0.9
	return m

func _ground(deco: Node3D, idx: int) -> void:
	var c := area.get_center()
	var g = Lego.brick(deco, Vector3(c.x, -0.55, c.y), Vector3(area.size.x + 240, 1, area.size.y + 240), Color(info["ground"]), false)
	g.material_override = _speckle(Color(info["ground"]), Color(LOOK[idx]["g2"]), 0.03)
	g.set_meta("base", true)
	if idx == 0:  # laut di sisi utara, buih di tepi pantai
		var shore := area.position.y - 34.0
		var sea = Lego.brick(deco, Vector3(c.x, -0.02, shore - 100.0), Vector3(area.size.x + 260, 0.1, 200), Color("1e88e5"), false)
		sea.material_override = _speckle(Color("1976d2"), Color("4fc3f7"), 0.06)
		sea.set_meta("base", true)
		for k in int((area.size.x + 200) / 4.0):
			Lego.brick(deco, Vector3(area.position.x - 100 + k * 4.0, 0.06, shore - sin(k * 0.7) * 1.2), Vector3(3.2, 0.05, 0.9), Color("ffffff"), false)

func _random_spot(rng: RandomNumberGenerator, margin: float) -> Vector2:
	var r := area.grow(margin)
	var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
	if index == 0:  # jangan di laut
		p.y = maxf(p.y, area.position.y - 28.0)
	return p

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
	_rails(deco)
	# garis start kotak-kotak dan gerbang
	var t := tangent(0)
	var yaw := atan2(t.x, t.y)
	for k in range(-7, 7):
		for row in 2:
			var p: Vector2 = points[0] + normals[0] * (k + 0.5) + t * (row - 0.5)
			var b = Lego.brick(deco, Vector3(p.x, 0.06, p.y), Vector3(1, 0.04, 1), Color.BLACK if (k + row) % 2 == 0 else Color.WHITE, false)
			b.rotation.y = yaw
	_gate(deco)

func _scenery(deco: Node3D, index: int) -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 100 + index
	var placed := 0
	var tries := 0
	while placed < 220 and tries < 2500:
		tries += 1
		var p := _random_spot(rng, 40.0)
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
					_palm(deco, at3, h + 1.5, rng)
			1:
				if placed % 12 == 0:
					for k in 5:
						Lego.brick(deco, at3 + Vector3(0, k * 1.4 + 0.7, 0), Vector3(10 - k * 2, 1.4, 10 - k * 2), Color("e0b36a").darkened(k * 0.05), false)
				elif placed % 2 == 0:
					_cactus(deco, at3, h)
				else:
					_rock(deco, at3, h, Color("b5764a"), rng)
			2:
				if placed % 10 == 0:
					Lego.brick(deco, at3 + Vector3(0, 1.5, 0), Vector3(7, 3, 5), Color("8a8f78"), false)
					Lego.brick(deco, at3 + Vector3(0, 3.6, 0), Vector3(5, 1.2, 3.5), Color("737963"), false)
					Lego.brick(deco, at3 + Vector3(0, 5.0, 0), Vector3(1, 1.6, 1), Color("ffca28"), false, true)
				else:
					Lego.brick(deco, at3 + Vector3(0, h / 2, 0), Vector3(0.9, h, 0.9), Color("5d4037"), false)
					for k in 3:
						Lego.brick(deco, at3 + Vector3(0, h + k * 0.7, 0), Vector3(4.5 - k * 1.2, 0.7, 4.5 - k * 1.2), Color("2e7d32").lightened(k * 0.12), false)
			4:
				if placed % 9 == 0:
					_snowman(deco, at3)
				elif placed % 4 == 0:
					_rock(deco, at3, h, Color("b3e5fc"), rng)
				else:
					_pine(deco, at3, h + 1.5)
			5:
				if placed % 7 == 0:
					_pool_disc(deco, at3, rng.randf_range(4.0, 8.0), Color("ff6d00"), true)
				elif placed % 3 == 0:
					_dead_tree(deco, at3, h, rng)
				else:
					_spike(deco, at3, h, rng)
			6:
				if placed % 11 == 0:
					_house(deco, at3, rng)
				elif placed % 3 == 0:
					_paddy(deco, at3, rng)
				elif placed % 3 == 1:
					_palm(deco, at3, h + 1.5, rng)
				else:
					_bamboo(deco, at3, h + 1.0, rng)
			7:
				if placed % 4 == 0:
					_cupcake(deco, at3, rng)
				elif placed % 2 == 0:
					_cane(deco, at3, h + 1.0)
				else:
					_lollipop(deco, at3, h + 1.0, rng)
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
		_stand(deco, base, normals[3] * side, t, rng)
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
	for k in 50:
		var spot := _random_spot(rng, 140.0)
		var p := Vector3(spot.x, rng.randf_range(34, 60), spot.y)
		if index == 3:
			for j in 6:
				_flat(deco, p + Vector3(rng.randf_range(-20, 20), rng.randf_range(-6, 25), rng.randf_range(-20, 20)), Vector3.ONE * 0.45, "ffffff", true)
		else:
			var white := Model.mat(Color("ffffff"), 0.0, 1.0, true)
			for j in 4:
				Model.ball(deco, p + Vector3(j * 3.6 - 5.4, rng.randf_range(-0.6, 1.2), rng.randf_range(-2, 2)), Vector3(7.0, rng.randf_range(2.8, 4.6), 5.5), white)
	if index == 3:
		Lego.sph(self, Vector3(area.position.x, 55, area.position.y - 80), 9.0, Color("fff8e1"), true)
	# semak, batu, dan detail kecil
	var bits = [["ef5350", "ffffff", "43a047"], ["a1673f", "c99a5b", "7a8b3a"], ["2e7d32", "66bb6a", "ec407a"], ["455a64", "29b6f6", "ec407a"],
		["ffffff", "cfe8ff", "b0bec5"], ["2b1d1d", "4e342e", "bf360c"], ["558b2f", "8d6e63", "fbc02d"], ["ff80ab", "80deea", "fff176"]][index]
	for k in 650:
		var p := _random_spot(rng, 35.0)
		if not _free_spot(p, WALL + 1.6):
			continue
		var s := rng.randf_range(0.5, 1.4)
		_rock(deco, Vector3(p.x, 0, p.y), s, Color(bits[rng.randi() % 3]), rng)
	_grass(deco)
	# tengara tiap sirkuit
	var mid := area.get_center()
	var east := area.end.x + 45.0
	match index:
		0:
			for k in 9:
				Lego.cyl(self, Vector3(east, 1.5 + k * 3.0, mid.y), 3.0 - k * 0.15, 3.0, Color("e53935") if k % 2 == 0 else Color("fafafa"))
			_flat(self, Vector3(east, 29, mid.y), Vector3(3, 2.4, 3), "fff59d", true)
			for k in 4:
				var x := area.position.x + 40.0 + k * 85.0
				var z := area.position.y - 60.0
				_flat(self, Vector3(x, 1, z), Vector3(12, 2, 5), "6d4c41")
				_flat(self, Vector3(x, 6, z), Vector3(0.5, 9, 0.5), "8d6e63")
				_flat(self, Vector3(x + 2.4, 6.5, z), Vector3(4.4, 6, 0.2), "ffffff")
		1:
			for k in 9:
				_flat(self, Vector3(east + 30, k * 3.0 + 1.5, mid.y - 30), Vector3(54 - k * 6, 3, 54 - k * 6), "d9a25a")
		2:
			_flat(self, Vector3(east + 15, 14, mid.y), Vector3(30, 28, 14), "6d7a5a")
			_flat(self, Vector3(east + 15, 14, mid.y + 7.5), Vector3(8, 28, 1), "81d4fa", true)
		4:
			_peak(Vector3(east + 40, 0, mid.y), 55.0, 62.0, Color("8fa9c4"), Color("ffffff"))
		5:
			_peak(Vector3(east + 40, 0, mid.y), 60.0, 55.0, Color("3a2622"), Color("ff6d00"))
			var smoke := Model.mat(Color("6d5f5c"), 0.0, 1.0)
			for k in 7:
				Model.ball(self, Vector3(east + 40 + k * 4.0, 60.0 + k * 7.0, mid.y), Vector3.ONE * (10.0 + k * 3.0), smoke)
		6:
			_peak(Vector3(east + 50, 0, mid.y - 45), 60.0, 55.0, Color("4a7f5a"), Color("7fae8a"))
			_peak(Vector3(east + 60, 0, mid.y + 55), 55.0, 45.0, Color("3f6f62"), Color("77a493"))
		7:
			_lollipop(self, Vector3(east + 10, 0, mid.y), 30.0, rng)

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
	var want: int = [36, 26, 110, 160, 0, 0, 0, 0][index]
	for k in 4000:
		if placed.size() >= want:
			break
		var p := _random_spot(rng, 45.0)
		var size := rng.randf_range(1.0, 1.5)
		var radius: float = 5.5 * size if index != 3 else 6.0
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
				elif index in [0, 2]:
					_model(BUSH, p, rng.randf_range(2.5, 4.5), rng.randf() * TAU)
	for k in 3:
		var p := Vector2(area.position.x + k * area.size.x / 2.0, area.end.y + 26.0)
		if _free_spot(p, WALL + 5.0):
			_model(TOWER, p, 6.0, 0.0)
	# perbukitan jauh mengelilingi arena
	var tint: Color = [Color("6fae5a"), Color("b9813f"), Color("2f6b3a"), Color("151c3a"),
		Color("e8f1fb"), Color("2a1614"), Color("4f8f52"), Color("d59bd8")][index]
	for k in 26:
		var a := TAU * k / 26.0
		var at := Vector3(area.get_center().x + cos(a) * (area.size.x / 2 + 110.0), 0, area.get_center().y + sin(a) * (area.size.y / 2 + 110.0))
		if index == 0 and at.z < area.position.y - 30.0:
			continue
		var h := rng.randf_range(18.0, 48.0)
		var hill = Lego.cyl(self, at + Vector3(0, h / 2 - 1, 0), 1.0, h, tint.lightened(rng.randf() * 0.12), false, Vector3.ZERO, h * (0.3 if index == 1 else 0.05 if index == 4 else 0.12), h * 1.25, 8)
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

# ---------- benda halus pinggir lintasan ----------
const Model = preload("res://carmodel.gd")

func _rails(deco: Node3D) -> void:
	var red := Model.mat(Color(info["curb"]), 0.3, 0.35)
	var white := Model.mat(Color("eceff1"), 0.6, 0.3)
	var post := Model.mat(Color("78909c"), 0.7, 0.35)
	for i in points.size():
		var j := (i + 1) % points.size()
		for side in [-WALL - 0.7, WALL + 0.7]:
			var a: Vector2 = points[i] + normals[i] * side
			var b: Vector2 = points[j] + normals[j] * side
			if points[nearest(a)].distance_to(a) < WALL - 0.4:
				continue
			var m := red if (i / 2) % 2 == 0 else white
			Model.tube(deco, Vector3(a.x, 0.75, a.y), Vector3(b.x, 0.75, b.y), 0.16, m)
			Model.tube(deco, Vector3(a.x, 0.4, a.y), Vector3(b.x, 0.4, b.y), 0.09, white)
			Model.tube(deco, Vector3(a.x, 0, a.y), Vector3(a.x, 0.85, a.y), 0.11, post)

func _palm(deco: Node3D, at3: Vector3, h: float, rng: RandomNumberGenerator) -> void:
	var trunk := Model.mat(Color("9c6b43"), 0.0, 0.9)
	var bend := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1))
	var last := at3
	for k in 6:
		var t := (k + 1) / 6.0
		var next: Vector3 = at3 + bend * t * t + Vector3(0, h * t, 0)
		Model.tube(deco, last, next, 0.36 - k * 0.035, trunk)
		last = next
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 8:
		var a := TAU * k / 8.0 + rng.randf() * 0.3
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var prev := last
		var width := 0.15
		for j in 6:
			var t := (j + 1) / 6.0
			var mid := last + out * t * 3.4 + Vector3(0, sin(t * PI) * 1.0 - t * t * 1.4, 0)
			var w := sin(t * PI) * 0.6 + 0.02
			for v in [prev - side * width, mid - side * w, mid + side * w, prev - side * width, mid + side * w, prev + side * width]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
			prev = mid
			width = w
	var leaf := Model.mat(Color("2e9e4a"), 0.0, 0.7)
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = leaf
	deco.add_child(mi)
	for k in 3:
		Model.ball(deco, last + Vector3(cos(k * 2.1) * 0.35, -0.3, sin(k * 2.1) * 0.35), Vector3.ONE * 0.5, Model.mat(Color("6d4c2f"), 0.0, 0.6))

func _cactus(deco: Node3D, at3: Vector3, h: float) -> void:
	var green := Model.mat(Color("4f8a3c"), 0.0, 0.75)
	Model.tube(deco, at3, at3 + Vector3(0, h, 0), 0.45, green)
	Model.ball(deco, at3 + Vector3(0, h, 0), Vector3.ONE * 0.9, green)
	for side in [-1.0, 1.0]:
		var y: float = h * (0.45 if side < 0 else 0.62)
		var elbow := at3 + Vector3(side * 1.1, y, 0)
		Model.tube(deco, at3 + Vector3(0, y, 0), elbow, 0.25, green)
		Model.tube(deco, elbow, elbow + Vector3(0, h * 0.3, 0), 0.25, green)
		for p in [elbow, elbow + Vector3(0, h * 0.3, 0)]:
			Model.ball(deco, p, Vector3.ONE * 0.5, green)

func _rock(deco: Node3D, at3: Vector3, size: float, color: Color, rng: RandomNumberGenerator) -> void:
	var s = SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 9
	s.rings = 5
	for k in 2:
		var mi = MeshInstance3D.new()
		mi.mesh = s
		mi.material_override = Model.mat(color.darkened(0.08 * k), 0.0, 0.85)
		var sc := size * (1.0 - k * 0.4)
		mi.position = at3 + Vector3(k * size * 0.45, sc * 0.2, k * size * 0.2)
		mi.scale = Vector3(sc * rng.randf_range(0.9, 1.4), sc * rng.randf_range(0.6, 0.9), sc)
		mi.rotation.y = rng.randf() * TAU
		deco.add_child(mi)

# rumput ribuan helai, satu panggilan gambar per petak
func _grass(deco: Node3D) -> void:
	if index in [3, 4, 5, 7]:
		return
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var a := TAU * k / 5.0
		var side := Vector3(cos(a), 0, sin(a)) * 0.07
		var lean := Vector3(-side.z, 0, side.x) * 2.5
		for v in [-side + lean * 0.3, side + lean * 0.3, lean + Vector3(0, 0.55 + 0.12 * (k % 3), 0)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var blade := st.commit()
	var color: Color = {0: Color("8a9a4a"), 1: Color("a88a42"), 2: Color("5fae45"), 6: Color("58a63c")}[index]
	var m := Model.mat(color, 0.0, 0.9)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rng = RandomNumberGenerator.new()
	rng.seed = 77
	var cells := {}
	for i in points.size():
		for k in {0: 14, 1: 10, 2: 26, 6: 20}[index]:
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			var p: Vector2 = points[i] + normals[i] * side * rng.randf_range(HALF + 1.2, WALL + 9.0) + tangent(i) * rng.randf_range(-1.5, 1.5)
			if points[nearest(p)].distance_to(p) < HALF + 1.0:
				continue
			var key := Vector2i(floori(p.x / 40.0), floori(p.y / 40.0))
			if not cells.has(key):
				cells[key] = []
			cells[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.5)), Vector3(p.x, 0, p.y)))
	for key in cells:
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = blade
		mm.instance_count = cells[key].size()
		for k in cells[key].size():
			mm.set_instance_transform(k, cells[key][k])
		var mmi = MultiMeshInstance3D.new()
		mmi.name = "rumput"
		mmi.multimesh = mm
		mmi.material_override = m
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 90.0
		add_child(mmi)

func _gate(deco: Node3D) -> void:
	var t := tangent(0)
	var red := Model.mat(Color("d32f2f"), 0.5, 0.25)
	var gold := Model.mat(Color("ffca28"), 0.6, 0.25)
	var steel := Model.mat(Color("cfd8dc"), 0.9, 0.25)
	var feet := []
	for side in [-HALF - 1.5, HALF + 1.5]:
		var p: Vector2 = points[0] + normals[0] * side
		var base := Vector3(p.x, 0, p.y)
		Model.tube(deco, base, base + Vector3(0, 6.4, 0), 0.5, red)
		Model.tube(deco, base, base + Vector3(0, 0.7, 0), 0.8, steel)
		Model.ball(deco, base + Vector3(0, 7.0, 0), Vector3.ONE * 1.3, gold)
		feet.append(base)
	# lengkungan ganda di atas lintasan
	for offset in [0.0, 0.9]:
		var last: Vector3 = feet[0] + Vector3(0, 5.4 + offset, 0)
		for k in range(1, 17):
			var f := k / 16.0
			var next: Vector3 = feet[0].lerp(feet[1], f) + Vector3(0, 5.4 + offset + sin(f * PI) * 1.8, 0)
			Model.tube(deco, last, next, 0.3, gold if offset > 0.0 else red)
			Model.ball(deco, next, Vector3.ONE * 0.6, gold if offset > 0.0 else red)
			last = next
	var title := Label3D.new()
	title.text = "POSTMAN RACING"
	title.font_size = 150
	title.outline_size = 40
	title.pixel_size = 0.008
	title.modulate = Color("ffffff")
	title.outline_modulate = Color("0d2a55")
	title.position = Vector3(points[0].x, 8.9, points[0].y) - Vector3(t.x, 0, t.y) * 0.4
	title.rotation.y = atan2(t.x, t.y) + PI
	add_child(title)

# tribun bertingkat dengan penonton bulat dan atap lengkung
func _stand(deco: Node3D, base: Vector2, out: Vector2, t: Vector2, rng: RandomNumberGenerator) -> void:
	var yaw := atan2(t.x, t.y)
	var shirts := ["e53935", "1e88e5", "43a047", "fdd835", "8e24aa", "fafafa"]
	var skin := Model.mat(Color("f2b98a"), 0.0, 0.8)
	for row in 4:
		var p: Vector2 = base + out * row * 1.3
		_flat(deco, Vector3(p.x, 0.5 + row * 0.5, p.y), Vector3(1.3, 1.0 + row, 12), "b0bec5").rotation.y = yaw
		var edge: Vector2 = p - out * 0.65
		var ends := Vector3(t.x, 0, t.y) * 6.0
		var mid := Vector3(edge.x, 1.0 + row, edge.y)
		Model.tube(deco, mid - ends, mid + ends, 0.1, Model.mat(Color("1565c0"), 0.5, 0.3))
		for k in 9:
			var q: Vector2 = p + t * (k * 1.25 - 5.0 + rng.randf_range(-0.2, 0.2))
			var at3 := Vector3(q.x, 1.0 + row, q.y)
			Model.ball(deco, at3 + Vector3(0, 0.4, 0), Vector3(0.65, 0.95, 0.65), Model.mat(Color(shirts[rng.randi() % shirts.size()]), 0.0, 0.7))
			Model.ball(deco, at3 + Vector3(0, 1.08, 0), Vector3.ONE * 0.48, skin)
	var red := Model.mat(Color("d32f2f"), 0.4, 0.3)
	var white := Model.mat(Color("fafafa"), 0.3, 0.35)
	var along := Vector3(t.x, 0, t.y)
	var back := Vector3(out.x, 0, out.y)
	var centre := Vector3(base.x, 0, base.y)
	for e in [-6.4, 0.0, 6.4]:
		var foot: Vector3 = centre + along * e + back * 5.0
		Model.tube(deco, foot, foot + Vector3(0, 7.2, 0), 0.22, white)
	for k in 11:  # atap bergaris
		var last: Vector3 = centre + along * (k * 1.2 - 6.0) + back * 5.2 + Vector3(0, 7.2, 0)
		for j in range(1, 5):
			var f := j / 4.0
			var next: Vector3 = centre + along * (k * 1.2 - 6.0) + back * (5.2 - f * 6.0) + Vector3(0, 7.2 + sin(f * PI) * 0.8 - f * 0.6, 0)
			Model.tube(deco, last, next, 0.62, red if k % 2 == 0 else white)
			last = next

# ---------- benda sirkuit tambahan ----------
func _pine(deco: Node3D, at3: Vector3, h: float) -> void:
	Model.tube(deco, at3, at3 + Vector3(0, h * 0.35, 0), 0.3, Model.mat(Color("6d4c41"), 0.0, 0.9))
	var green := Model.mat(Color("2f6f55"), 0.0, 0.8)
	var snow := Model.mat(Color("ffffff"), 0.0, 0.6)
	for k in 3:
		var base := at3 + Vector3(0, h * (0.25 + k * 0.25), 0)
		var r := 2.0 - k * 0.45
		Model.tube(deco, base, base + Vector3(0, h * 0.4, 0), r, green, 0.05)
		Model.tube(deco, base + Vector3(0, h * 0.22, 0), base + Vector3(0, h * 0.41, 0), r * 0.48, snow, 0.05)

func _snowman(deco: Node3D, at3: Vector3) -> void:
	var snow := Model.mat(Color("ffffff"), 0.0, 0.6)
	var coal := Model.mat(Color("212121"), 0.0, 0.8)
	Model.ball(deco, at3 + Vector3(0, 1.0, 0), Vector3.ONE * 2.4, snow)
	Model.ball(deco, at3 + Vector3(0, 2.7, 0), Vector3.ONE * 1.6, snow)
	Model.ball(deco, at3 + Vector3(0, 3.9, 0), Vector3.ONE * 1.1, snow)
	Model.tube(deco, at3 + Vector3(0, 4.3, 0), at3 + Vector3(0, 5.2, 0), 0.4, coal)
	Model.tube(deco, at3 + Vector3(0, 3.3, 0), at3 + Vector3(0, 3.5, 0), 0.65, Model.mat(Color("e53935"), 0.0, 0.7))
	Model.tube(deco, at3 + Vector3(0, 3.9, 0.5), at3 + Vector3(0, 3.85, 1.2), 0.14, Model.mat(Color("ff8f00"), 0.0, 0.6), 0.01)

func _pool_disc(deco: Node3D, at3: Vector3, r: float, color: Color, glow: bool) -> void:
	Model.tube(deco, at3 + Vector3(0, -0.1, 0), at3 + Vector3(0, 0.12, 0), r * 0.6, Model.mat(color, 0.0, 0.2, glow))
	var rim := Model.mat(Color("241714"), 0.0, 0.9)
	for k in 9:
		var a := TAU * k / 9.0
		Model.ball(deco, at3 + Vector3(cos(a), 0, sin(a)) * r * 0.62, Vector3(r * 0.34, r * 0.2, r * 0.34), rim)

func _spike(deco: Node3D, at3: Vector3, h: float, rng: RandomNumberGenerator) -> void:
	var rock := Model.mat(Color("2b1d1d"), 0.1, 0.8)
	for k in 3:
		var foot := at3 + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
		Model.tube(deco, foot, foot + Vector3(rng.randf_range(-0.6, 0.6), h * (1.0 - k * 0.25), rng.randf_range(-0.6, 0.6)), 1.0 - k * 0.2, rock, 0.05)

func _dead_tree(deco: Node3D, at3: Vector3, h: float, rng: RandomNumberGenerator) -> void:
	var wood := Model.mat(Color("1b1210"), 0.0, 0.9)
	Model.tube(deco, at3, at3 + Vector3(0, h, 0), 0.3, wood, 0.12)
	for k in 4:
		var from := at3 + Vector3(0, h * (0.45 + k * 0.14), 0)
		Model.tube(deco, from, from + Vector3(cos(k * 1.9), rng.randf_range(0.5, 1.1), sin(k * 1.9)) * 1.3, 0.13, wood, 0.03)

func _house(deco: Node3D, at3: Vector3, rng: RandomNumberGenerator) -> void:
	_flat(deco, at3 + Vector3(0, 1.3, 0), Vector3(5, 2.6, 4), ["f5deb3", "b0855a", "e8c9a0"][rng.randi() % 3])
	_flat(deco, at3 + Vector3(0, 0.9, 2.02), Vector3(1.1, 1.8, 0.1), "5d4037")
	for x in [-1.6, 1.6]:
		_flat(deco, at3 + Vector3(x, 1.5, 2.02), Vector3(0.9, 0.9, 0.1), "4fc3f7")
	var roof := Model.mat(Color("b23b2a"), 0.1, 0.6)
	for k in 12:  # atap pelana
		var x := -2.9 + k * 0.53
		for side in [-1.0, 1.0]:
			Model.tube(deco, at3 + Vector3(x, 4.3, 0), at3 + Vector3(x, 2.5, side * 2.7), 0.28, roof)

func _paddy(deco: Node3D, at3: Vector3, rng: RandomNumberGenerator) -> void:
	_flat(deco, at3 + Vector3(0, 0.03, 0), Vector3(7, 0.08, 7), "4f8f8a")
	for x in [-3.6, 3.6]:
		_flat(deco, at3 + Vector3(x, 0.15, 0), Vector3(0.4, 0.3, 7.6), "8d6e4f")
		_flat(deco, at3 + Vector3(0, 0.15, x), Vector3(7.6, 0.3, 0.4), "8d6e4f")
	var rice := Model.mat(Color("9ccc3c") if rng.randf() < 0.6 else Color("e6c34a"), 0.0, 0.8)
	for i in 5:
		for j in 5:
			var foot := at3 + Vector3(-2.6 + i * 1.3, 0, -2.6 + j * 1.3)
			Model.tube(deco, foot, foot + Vector3(0, 0.8, 0), 0.22, rice, 0.02)

func _bamboo(deco: Node3D, at3: Vector3, h: float, rng: RandomNumberGenerator) -> void:
	var stem := Model.mat(Color("7cb342"), 0.2, 0.5)
	for k in 5:
		var foot := at3 + Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-0.9, 0.9))
		var top := foot + Vector3(rng.randf_range(-0.8, 0.8), h * rng.randf_range(0.8, 1.2), rng.randf_range(-0.8, 0.8))
		Model.tube(deco, foot, top, 0.12, stem)
		Model.ball(deco, top, Vector3(1.4, 0.6, 1.4), Model.mat(Color("558b2f"), 0.0, 0.8))

const CANDY = ["ff4081", "7c4dff", "00bcd4", "ffca28", "66bb6a", "ff7043"]

func _lollipop(deco: Node3D, at3: Vector3, h: float, rng: RandomNumberGenerator) -> void:
	Model.tube(deco, at3, at3 + Vector3(0, h, 0), h * 0.04, Model.mat(Color("ffffff"), 0.2, 0.4))
	var top := at3 + Vector3(0, h + h * 0.3, 0)
	var first := rng.randi() % CANDY.size()
	for k in 3:
		var d := h * (0.65 - k * 0.2)
		Model.ball(deco, top, Vector3(d, d, h * (0.14 + k * 0.04)), Model.mat(Color(CANDY[(first + k * 2) % CANDY.size()]), 0.2, 0.25))

func _cane(deco: Node3D, at3: Vector3, h: float) -> void:
	var colors := [Model.mat(Color("e53935"), 0.3, 0.25), Model.mat(Color("ffffff"), 0.3, 0.25)]
	var path: Array = []
	for k in 7:
		path.append(at3 + Vector3(0, h * k / 6.0, 0))
	for k in range(1, 8):
		var a := PI - k * PI / 7.0
		path.append(at3 + Vector3(1.0 + cos(a), h + sin(a), 0))
	for k in path.size() - 1:
		Model.tube(deco, path[k], path[k + 1], 0.35, colors[k % 2])

func _cupcake(deco: Node3D, at3: Vector3, rng: RandomNumberGenerator) -> void:
	Model.tube(deco, at3, at3 + Vector3(0, 2.0, 0), 1.3, Model.mat(Color("a1663f"), 0.0, 0.8), 1.9)
	var cream := Model.mat(Color(CANDY[rng.randi() % CANDY.size()]).lightened(0.35), 0.1, 0.35)
	for k in 3:
		var d := 4.0 - k * 1.1
		Model.ball(deco, at3 + Vector3(0, 2.2 + k * 0.8, 0), Vector3(d, d * 0.45, d), cream)
	Model.ball(deco, at3 + Vector3(0, 4.6, 0), Vector3.ONE * 0.9, Model.mat(Color("d50000"), 0.4, 0.15))

# gunung kerucut dengan puncak beda warna
func _peak(at3: Vector3, h: float, r: float, color: Color, cap: Color) -> void:
	Model.tube(self, at3, at3 + Vector3(0, h, 0), r, Model.mat(color, 0.0, 0.95), r * 0.18)
	Model.tube(self, at3 + Vector3(0, h * 0.72, 0), at3 + Vector3(0, h + 0.3, 0), r * 0.42, Model.mat(cap, 0.0, 0.6, cap.r > 0.9 and cap.g < 0.6), r * 0.19)
