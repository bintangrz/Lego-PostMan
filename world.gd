extends Node3D
## Dunia open world LEGO: Alun-Alun & Taman, Rimba-Kuil Kuno (ala Indiana Jones),
## Kota Malam (ala LEGO Batman), dan Dermaga. Semua dibangun prosedural dari "balok" LEGO.

const Lego = preload("res://lego.gd")
const Jungle = preload("res://jungle.gd")
const City = preload("res://city.gd")

var studs = {}
var breakables = []
var builds = []
var artifacts = []
var beams = []
var waves = []
var spinners = []
var enemy_spawns = []
var boss_spawn = Vector3(40, 0, -14)
var gate: StaticBody3D
var lever_pos = Vector3(-27.5, 0, -34.0)
var lever_handle: Node3D
var spawn_pos = Vector3(0, 0.2, 6)
var sky_mat: ProceduralSkyMaterial
var env_res: Environment
var sun: DirectionalLight3D

func build() -> void:
	_environment()
	_ocean()
	_ground()
	_plaza()
	_park()
	Jungle.build(self)
	City.build(self)

# =====================================================================
# LINGKUNGAN, LAUT, DAN DARATAN
# =====================================================================
func _environment() -> void:
	var env = WorldEnvironment.new()
	env_res = Environment.new()
	env_res.background_mode = Environment.BG_SKY
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("2f6fce")
	sky_mat.sky_horizon_color = Color("cfe8ff")
	sky_mat.ground_horizon_color = Color("cfe8ff")
	sky_mat.ground_bottom_color = Color("6d8fb5")
	var sky = Sky.new()
	sky.sky_material = sky_mat
	env_res.sky = sky
	env_res.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_res.ambient_light_color = Color("c6dcf5")
	env_res.ambient_light_energy = 0.45
	env_res.fog_enabled = true
	env_res.fog_light_color = Color("b9d8f2")
	env_res.fog_density = 0.0012
	env.environment = env_res
	add_child(env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -32, 0)
	sun.light_color = Color("fff3d6")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)

func _ocean() -> void:
	# Laut dalam + paparan dangkal di sekitar pulau
	Lego.brick(self, Vector3(0, -3.3, -24), Vector3(360, 1, 320), Color("0d47a1"), false)
	Lego.brick(self, Vector3(0, -2.55, -24), Vector3(160, 0.6, 140), Color("1976d2"), false)
	Lego.brick(self, Vector3(0, -2.3, -24), Vector3(144, 0.3, 124), Color("1e88e5"), false)
	# Ombak bergerak di laut lepas
	var rng = RandomNumberGenerator.new()
	rng.seed = 77
	var tries = 0
	while waves.size() < 64 and tries < 400:
		tries += 1
		var x = rng.randf_range(-104.0, 104.0)
		var z = rng.randf_range(-108.0, 62.0)
		if x > -80.0 and x < 72.0 and z > -86.0 and z < 44.0:
			continue
		add_wave(Vector3(x, -2.1, z), Vector3(rng.randf_range(1.8, 4.8), 0.07, rng.randf_range(0.3, 0.55)), rng.randf_range(-0.25, 0.25), Color("64b5f6") if tries % 3 != 0 else Color("90caf9"))
	# Riak di pesisir timur kota & selatan pantai
	for i in 15:
		var z2 = -72.0 + i * 7.0
		add_wave(Vector3(68.5 + (i % 3) * 1.6, -2.05, z2), Vector3(2.8, 0.07, 0.4), 0.08, Color("9be7ff"))
	for i in 10:
		var x2 = 16.0 + i * 3.0
		add_wave(Vector3(x2, -2.05, 32.5 + (i % 3) * 2.0), Vector3(2.4, 0.07, 0.38), -0.05, Color("9be7ff"))
	for i in 8:
		add_wave(Vector3(-64.0 + i * 4.0, -2.05, 31.5 + (i % 2) * 1.5), Vector3(2.2, 0.07, 0.36), 0.05, Color("9be7ff"))
	# Pulau-pulau kecil di kejauhan
	_island(Vector3(-88, 0, -46), 16, 10, 5.0)
	_island(Vector3(-84, 0, 24), 11, 9, 3.6)
	_island(Vector3(92, 0, -70), 13, 12, 6.0)
	_island(Vector3(88, 0, 4), 12, 14, 4.4)
	_island(Vector3(28, 0, -106), 18, 10, 5.5)
	_island(Vector3(-36, 0, 62), 15, 9, 4.2)
	_island(Vector3(64, 0, 58), 9, 8, 3.0)

func add_wave(pos: Vector3, size: Vector3, rot := 0.0, color := Color("64b5f6")) -> void:
	var m = Lego.brick(self, pos, size, color, false)
	m.rotation.y = rot
	m.set_meta("base", m.position)
	waves.append(m)

func _island(pos: Vector3, sx: float, sz: float, h: float) -> void:
	Lego.brick(self, Vector3(pos.x, -2.1, pos.z), Vector3(sx + 3.0, 2.2, sz + 3.0), Color("455a64"), false)
	Lego.brick(self, Vector3(pos.x, -0.7, pos.z), Vector3(sx, 0.8, sz), Color("546e7a"), false)
	Lego.brick(self, Vector3(pos.x, -0.2, pos.z), Vector3(sx - 1.2, 0.4, sz - 1.2), Color("fdd835"), false)
	Lego.brick(self, Vector3(pos.x, 0.3, pos.z), Vector3(sx - 3.4, 0.6, sz - 3.4), Color("2e7d32"), false)
	Lego.brick(self, Vector3(pos.x + sx * 0.1, 0.6 + h * 0.5, pos.z), Vector3(sx * 0.42, h, sz * 0.45), Color("1b5e20"), false)
	var top = 0.6 + h
	Lego.brick(self, Vector3(pos.x - sx * 0.16, top + 0.8, pos.z + sz * 0.05), Vector3(0.55, 1.6, 0.55), Color("5d4037"), false)
	for k in 2:
		Lego.brick(self, Vector3(pos.x - sx * 0.16, top + 1.9 + k * 0.65, pos.z + sz * 0.05), Vector3(3.6 - k * 1.0, 0.65, 3.6 - k * 1.0), Color("388e3c"), true)

## Satu bidang daratan: permukaan (collision, puncak di y=0) + tebing batu bertingkat.
func _land(c: Vector2, s: Vector2, top: Color, cliff: Color) -> void:
	Lego.solid(self, Vector3(c.x, -0.175, c.y), Vector3(s.x, 0.35, s.y), top, false)
	Lego.brick(self, Vector3(c.x, -0.6, c.y), Vector3(s.x + 1.2, 0.4, s.y + 1.2), cliff.lightened(0.12), false)
	Lego.brick(self, Vector3(c.x, -1.85, c.y), Vector3(s.x + 0.6, 2.9, s.y + 0.6), cliff, false)

func _ground() -> void:
	# Rimba utara (z 3..30) & rimba selatan (z -78..-3), dipisah sungai z -3..3
	_land(Vector2(-37, 16.5), Vector2(54, 27), Color("2e7d32"), Color("5d4037"))
	_land(Vector2(-37, -40.5), Vector2(54, 75), Color("2e7d32"), Color("5d4037"))
	# Tanjung barat (lookout) & pantai kecil selatan
	_land(Vector2(-68, 12), Vector2(8, 12), Color("2e7d32"), Color("5d4037"))
	_land(Vector2(-30, 33.5), Vector2(18, 7), Color("ffe082"), Color("d7ccc8"))
	# Alun-alun (z -12..18) + taman utara (z -44..-12) + boulevard utara (z -78..-44)
	_land(Vector2(0, 3), Vector2(20, 30), Color("90a4ae"), Color("546e7a"))
	_land(Vector2(0, -28), Vector2(20, 32), Color("388e3c"), Color("4e342e"))
	_land(Vector2(0, -61), Vector2(20, 34), Color("607d8b"), Color("37474f"))
	# Kota (x 10..64, z -78..30) + dermaga (z 30..40)
	_land(Vector2(37, -24), Vector2(54, 108), Color("37474f"), Color("212121"))
	_land(Vector2(54, 35), Vector2(16, 10), Color("6d4c41"), Color("4e342e"))

# =====================================================================
# ALUN-ALUN & TAMAN KOTA
# =====================================================================
func _plaza() -> void:
	# Paving bertingkat: bingkai, medali tengah, dan aksen warna
	Lego.brick(self, Vector3(0, 0.02, 3), Vector3(20, 0.04, 30), Color("90a4ae"), false)
	for sx in [-1, 1]:
		Lego.brick(self, Vector3(sx * 9.3, 0.03, 3), Vector3(0.7, 0.04, 29.2), Color("78909c"), false)
	Lego.brick(self, Vector3(0, 0.035, 1.0), Vector3(12, 0.04, 12), Color("b0bec5"), false)
	Lego.brick(self, Vector3(0, 0.045, 1.0), Vector3(7, 0.04, 7), Color("cfd8dc"), false)
	Lego.brick(self, Vector3(0, 0.055, 1.2), Vector3(2.4, 0.04, 2.4), Color("ffca28"), false)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var tile = Lego.brick(self, Vector3(sx * 4.2, 0.04, 1.0 + sz * 4.2), Vector3(1.2, 0.05, 1.2), Color("e53935") if sx > 0 else Color("1e88e5"), false)
			tile.rotation.y = PI / 4.0
	# Gerbang alun-alun: timur (ke kota) & barat (ke jalur rimba, di utara sungai)
	for gd in [[9.6, 0.0], [-9.6, 4.25]]:
		var gx: float = gd[0]
		var gz: float = gd[1]
		for sz in [-1, 1]:
			Lego.solid(self, Vector3(gx, 2.2, gz + sz * 1.5), Vector3(1.0, 4.4, 1.0), Color("c62828"))
			Lego.brick(self, Vector3(gx, 4.42, gz + sz * 1.5), Vector3(1.25, 0.24, 1.25), Color("8e0000"), false)
		Lego.brick(self, Vector3(gx, 4.62, gz), Vector3(1.3, 0.6, 4.2), Color("8e0000"))
		Lego.brick(self, Vector3(gx, 5.0, gz), Vector3(0.8, 0.2, 3.4), Color("fdd835"), false, true)
		Lego.brick(self, Vector3(gx, 5.28, gz), Vector3(1.7, 0.34, 4.7), Color("6d4c41"), false)
	# Teralis balkon selatan menghadap laut + ornamen emas
	Lego.solid(self, Vector3(0, 0.48, 17.55), Vector3(19.6, 0.96, 0.36), Color("b0bec5"), true)
	Lego.brick(self, Vector3(0, 1.04, 17.55), Vector3(19.9, 0.16, 0.5), Color("ffca28"), false)
	for px in [-5.0, 0.0, 5.0]:
		Lego.brick(self, Vector3(px, 0.75, 17.75), Vector3(0.5, 0.5, 0.2), Color("c62828") if px == 0.0 else Color("1e88e5"), false)
	# Lampu taman
	for p in [Vector3(-8.4, 0, -9.2), Vector3(8.4, 0, -9.2), Vector3(-8.4, 0, 15.2), Vector3(8.4, 0, 15.2)]:
		add_lamp(p)
	# Pepohonan & palem di tepi (jalur tengah tetap lapang)
	add_tree(Vector3(-7.0, 0, -10.3), 3.0, true)
	add_tree(Vector3(7.0, 0, -10.3), 3.0, true)
	add_palm(Vector3(-7.3, 0, 13.4), 3.4, true)
	add_palm(Vector3(7.3, 0, 13.4), 3.4, true)
	add_palm(Vector3(-4.1, 0, 16.2), 3.0, true)
	add_palm(Vector3(4.1, 0, 16.2), 3.0, true)
	# Bangku & properti bisa dipukul
	add_breakable(Vector3(-4.9, 0, 10.4), "bench", Color("8d6e63"), 2, 0)
	add_breakable(Vector3(4.9, 0, 10.4), "bench", Color("8d6e63"), 2, 0)
	add_breakable(Vector3(7.9, 0, -6.6), "crate", Color("a1662f"), 2, 0)
	add_breakable(Vector3(-7.9, 0, -6.6), "pot", Color("d2691e"), 1, 0)
	add_breakable(Vector3(-7.9, 0, 8.0), "crate", Color("8d6e63"), 2, 1)
	add_breakable(Vector3(7.9, 0, 8.0), "pot", Color("d2691e"), 1, 0)
	# Taman bunga di tepi utara
	for side in [-1, 1]:
		var x = 3.6 if side > 0 else -8.4
		while x < (8.4 if side > 0 else -3.6) + 0.01:
			_flower_bed(Vector3(x + 0.45, 0, -11.1), 1.4, 0.9, Color("e91e63") if int(abs(x) * 2.0) % 2 == 0 else Color("ffeb3b"))
			x += 1.7
	# Stud bertebaran
	for p in [Vector3(-2.5, 0.5, 4.5), Vector3(2.5, 0.5, 4.5), Vector3(0, 0.5, 0.0),
			Vector3(-6.5, 0.5, 12.3), Vector3(6.5, 0.5, 12.3), Vector3(0, 0.5, 15.0),
			Vector3(-8.2, 0.5, -3.5), Vector3(8.2, 0.5, -3.5), Vector3(-3.2, 0.5, -8.8), Vector3(3.2, 0.5, -8.8)]:
		add_stud(p, "gold" if int(abs(p.x + p.z) * 10.0) % 4 == 0 else "silver")
	add_build("monument", Vector3(0, 0, -5))

func _park() -> void:
	# ---------- Taman utara (z -44..-12) ----------
	Lego.brick(self, Vector3(0, 0.02, -28), Vector3(19.2, 0.04, 31.4), Color("43a047"), false)
	# Jalur setapak berkelok dari alun-alun ke utara
	var z = -13.6
	while z > -44.0:
		var px = sin((z + 12.0) * 0.3) * 1.9
		var seg = Lego.brick(self, Vector3(px, 0.045, z), Vector3(2.5, 0.05, 2.6), Color("a1887f") if int(abs(z) * 2.0) % 2 == 0 else Color("8d6e63"), false)
		seg.rotation.y = cos((z + 12.0) * 0.3) * 0.16
		z -= 2.05
	# Pepohonan rindang di kedua sisi
	add_tree(Vector3(-7.2, 0, -16.5), 3.2, true)
	add_tree(Vector3(7.1, 0, -18.5), 2.8, true)
	add_tree(Vector3(-7.4, 0, -26.5), 3.4, true)
	add_tree(Vector3(7.3, 0, -31.0), 3.0, true)
	add_tree(Vector3(-7.0, 0, -37.5), 3.1, true)
	add_tree(Vector3(7.2, 0, -41.0), 3.3, true)
	add_tree(Vector3(-5.0, 0, -43.0), 2.6, true)
	# Lampion taman
	for p in [Vector3(3.1, 0, -18.0), Vector3(-3.1, 0, -29.0), Vector3(3.1, 0, -40.0)]:
		add_lamp(p)
	# Bunga berkelompok
	for i in 12:
		var pz = -15.0 - i * 2.4
		var side = -1.0 if i % 2 == 0 else 1.0
		var col = [Color("f06292"), Color("ffeb3b"), Color("ba68c8"), Color("ffffff"), Color("ff7043")][i % 5]
		_flower_bed(Vector3(side * 6.8 + sin(i * 1.3) * 1.2, 0, pz), 2.6, 1.2, col)
	# Bangku & properti
	add_breakable(Vector3(-4.7, 0, -23.0), "bench", Color("8d6e63"), 2, 0, -1, PI / 2.0)
	add_breakable(Vector3(4.7, 0, -35.0), "bench", Color("8d6e63"), 2, 0, -1, -PI / 2.0)
	add_breakable(Vector3(5.6, 0, -14.0), "pot", Color("d2691e"), 1, 0)
	add_breakable(Vector3(-5.6, 0, -32.0), "crate", Color("8d6e63"), 2, 1)
	# Stud di sepanjang jalur
	var i2 = 0
	for sz in [-16.5, -21.0, -25.5, -30.0, -34.5, -39.0, -43.2]:
		var sx = sin((sz + 12.0) * 0.3) * 1.9 + (0.85 if i2 % 2 == 0 else -0.85)
		add_stud(Vector3(sx, 0.5, sz), "gold" if i2 % 3 == 1 else "silver")
		i2 += 1
	# ---------- Boulevard utara (z -78..-44) ----------
	Lego.brick(self, Vector3(0, 0.025, -61), Vector3(9.6, 0.05, 34.0), Color("37474f"), false)
	for sx in [-1, 1]:
		Lego.brick(self, Vector3(sx * 7.3, 0.03, -61), Vector3(5.4, 0.05, 34.0), Color("546e7a"), false)
		Lego.brick(self, Vector3(sx * 4.85, 0.04, -61), Vector3(0.25, 0.06, 34.0), Color("cfd8dc"), false)
	var dz = -46.5
	while dz > -76.0:
		Lego.brick(self, Vector3(0, 0.06, dz), Vector3(0.28, 0.05, 2.2), Color("ffca28"), false)
		dz -= 4.2
	# Deretan pohon & lampu di trotoar
	for tz in [-48.0, -56.5, -65.0, -73.5]:
		add_tree(Vector3(-7.6, 0, tz + 2.0), 2.8, true)
		add_tree(Vector3(7.6, 0, tz), 2.9, true)
		add_lamp(Vector3(5.9, 0, tz + 4.0))
	# Balkon utara menghadap laut
	Lego.solid(self, Vector3(0, 0.48, -77.45), Vector3(19.6, 0.96, 0.36), Color("b0bec5"), true)
	Lego.brick(self, Vector3(0, 1.04, -77.45), Vector3(19.9, 0.16, 0.5), Color("ffca28"), false)
	add_palm(Vector3(-8.9, 0, -75.6), 3.2, true)
	add_palm(Vector3(8.9, 0, -75.6), 3.2, true)
	# Properti kecil & stud
	add_breakable(Vector3(6.4, 0, -52.5), "crate", Color("a1662f"), 2, 0)
	add_breakable(Vector3(-6.4, 0, -61.0), "barrel", Color("6d4c41"), 2, 0)
	add_breakable(Vector3(3.9, 0, -70.0), "pot", Color("d2691e"), 1, 1)
	for j in 10:
		var pz2 = -47.0 - j * 3.1
		add_stud(Vector3(-2.6 if j % 2 == 0 else 2.6, 0.5, pz2), "gold" if j % 4 == 0 else "silver")

# =====================================================================
# HELPER DEKORASI & GAMEPLAY
# =====================================================================
func add_stud(pos: Vector3, kind := "silver", parent: Node3D = null) -> int:
	var color = Color("f5f5f5")
	var val = 10
	if kind == "gold":
		color = Color("ffc107")
		val = 100
	elif kind == "blue":
		color = Color("29b6f6")
		val = 1000
	var node = Lego.stud_object(color, true)
	node.position = pos
	(parent if parent else self).add_child(node)
	var id = studs.size()
	studs[id] = {"node": node, "pos": pos, "value": val, "taken": false}
	return id

func add_beam(pos: Vector3, color: Color, height := 7.0) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 0.5
	cyl.bottom_radius = 0.38
	cyl.height = height
	cyl.radial_segments = 14
	mi.mesh = cyl
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, 0.22)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 1.1
	mi.material_override = m
	mi.position = pos + Vector3(0, height / 2.0, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	beams.append(mi)
	return mi

func add_flower_bed(c: Vector3, width: float, depth: float, col: Color) -> void:
	Lego.brick(self, Vector3(c.x, 0.06, c.z), Vector3(width, 0.12, depth), Color("5d4037"), false)
	var n = max(1, int(width / 0.55))
	for i in n:
		var fx = c.x - width * 0.5 + (i + 0.5) * (width / n)
		var fz = c.z + sin(i * 2.3 + c.x * 1.7) * (depth * 0.24)
		Lego.brick(self, Vector3(fx, 0.22, fz), Vector3(0.08, 0.26, 0.08), Color("2e7d32"), false)
		Lego.brick(self, Vector3(fx, 0.4, fz), Vector3(0.32, 0.15, 0.32), col.lightened((i % 2) * 0.18), false)

func add_tree(pos: Vector3, h := 3.2, collide := false) -> void:
	if collide:
		Lego.solid(self, pos + Vector3(0, h * 0.5, 0), Vector3(0.7, h, 0.7), Color("5d4037"), false)
	else:
		Lego.brick(self, pos + Vector3(0, h * 0.5, 0), Vector3(0.7, h, 0.7), Color("5d4037"), false)
	for a in 4:
		var ang = a * PI * 0.5 + 0.45
		var root = Lego.brick(self, pos + Vector3(cos(ang) * 0.62, 0.2, sin(ang) * 0.62), Vector3(0.62, 0.4, 0.44), Color("4e342e"), false)
		root.rotation.y = -ang
	for k in 3:
		var s = 4.5 - k * 1.05
		var off = Vector3(sin(k * 1.7 + pos.x * 0.7) * 0.35, h + 0.3 + k * 0.72, cos(k * 1.3 + pos.z * 0.7) * 0.35)
		var leaf = Lego.brick(self, pos + off, Vector3(s, 0.68, s), Color("2e7d32").lightened(0.09 * k + (0.05 if collide else 0.0)), true)
		leaf.rotation.y = k * 0.24 + pos.x * 0.03

func add_palm(pos: Vector3, h := 3.2, collide := false) -> void:
	var bend = 0.9
	if collide:
		Lego.solid(self, pos + Vector3(0, h * 0.5, 0), Vector3(0.5, h, 0.5), Color("8d6e63"), false)
	var top_x = 0.0
	for k in 4:
		var t = (k + 0.5) / 4.0
		var ox = bend * t * t
		top_x = ox
		if not collide:
			var seg = Lego.brick(self, pos + Vector3(ox, h * t, 0), Vector3(0.5, h / 4.0 + 0.06, 0.5), Color("8d6e63") if k % 2 == 0 else Color("795548"), false)
			seg.rotation.z = -0.12 * t
		else:
			Lego.brick(self, pos + Vector3(ox, h * t, 0), Vector3(0.5, h / 4.0 + 0.06, 0.5), Color("8d6e63") if k % 2 == 0 else Color("795548"), false)
	var top = pos + Vector3(top_x, h + 0.1, 0)
	for a in 6:
		var ang = a * PI / 3.0 + pos.x * 0.2
		var leaf = Lego.brick(self, top + Vector3(cos(ang) * 1.25, 0.05, sin(ang) * 1.25), Vector3(2.7, 0.14, 0.72), Color("43a047").lightened((a % 2) * 0.12), false)
		leaf.rotation = Vector3(0, -ang, -0.38)
	for a in 3:
		var nut = MeshInstance3D.new()
		var sph = SphereMesh.new()
		sph.radius = 0.17
		sph.height = 0.3
		nut.mesh = sph
		nut.material_override = Lego.mat(Color("6d4c41"))
		nut.position = top + Vector3(cos(a * 2.1) * 0.28, -0.15, sin(a * 2.1) * 0.28)
		add_child(nut)

func add_rock(pos: Vector3, sx: float, sy: float, sz: float, collide := false, color := Color("78909c")) -> void:
	if collide:
		Lego.solid(self, pos + Vector3(0, sy * 0.42, 0), Vector3(sx * 0.86, sy * 0.84, sz * 0.86), color, false)
	Lego.brick(self, pos + Vector3(0, sy * 0.35, 0), Vector3(sx, sy * 0.7, sz), color.darkened(0.15), false)
	var b = Lego.brick(self, pos + Vector3(sx * 0.12, sy * 0.78, -sz * 0.08), Vector3(sx * 0.62, sy * 0.48, sz * 0.66), color, false)
	b.rotation.y = 0.35
	Lego.brick(self, pos + Vector3(-sx * 0.25, sy * 0.62, sz * 0.16), Vector3(sx * 0.4, sy * 0.36, sz * 0.42), color.lightened(0.12), false)

func add_light(pos: Vector3, color: Color, energy: float, light_range := 9.0) -> OmniLight3D:
	var l = OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.3
	l.shadow_enabled = false
	add_child(l)
	return l

func add_lamp(pos: Vector3, night_light := false) -> void:
	Lego.solid(self, pos + Vector3(0, 1.6, 0), Vector3(0.22, 3.2, 0.22), Color("263238"), false)
	Lego.brick(self, pos + Vector3(0, 0.15, 0), Vector3(0.5, 0.3, 0.5), Color("37474f"), false)
	Lego.brick(self, pos + Vector3(0, 3.45, 0), Vector3(0.8, 0.5, 0.8), Color("263238"), false)
	Lego.brick(self, pos + Vector3(0, 3.2, 0), Vector3(0.55, 0.4, 0.55), Color("fff59d"), false, true)
	if night_light:
		add_light(pos + Vector3(0, 3.1, 0), Color("ffb74d"), 1.5, 10.0)

func add_torch(pos: Vector3) -> void:
	Lego.solid(self, pos + Vector3(0, 0.9, 0), Vector3(0.25, 1.8, 0.25), Color("4e342e"), false)
	var flame = Lego.brick(self, pos + Vector3(0, 2.05, 0), Vector3(0.44, 0.55, 0.44), Color("ff9800"), false, true)
	flame.name = "flame"
	add_light(pos + Vector3(0, 2.3, 0), Color("ffab40"), 1.4, 8.0)
	beams.append(flame)

func add_brazier(pos: Vector3, size := 0.8) -> void:
	Lego.brick(self, pos + Vector3(0, 0.28, 0), Vector3(size, 0.56, size), Color("4e342e"), false)
	Lego.brick(self, pos + Vector3(0, 0.62, 0), Vector3(size * 1.15, 0.16, size * 1.15), Color("ffb300"), false, true)
	var flame = Lego.brick(self, pos + Vector3(0, 0.92, 0), Vector3(size * 0.6, 0.52, size * 0.6), Color("ff9800"), false, true)
	flame.name = "flame"
	add_light(pos + Vector3(0, 1.1, 0), Color("ffab40"), 1.2, 7.0)
	beams.append(flame)

func add_sign(text: String, pos: Vector3, height: float, color: Color, rot_y := 0.0, board := true) -> void:
	var holder = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	add_child(holder)
	if board:
		var wdt = height * (float(text.length()) * 0.72 + 0.9)
		var b = Lego.brick(holder, Vector3.ZERO, Vector3(wdt, height * 1.5, 0.16), Color("11151f"), false)
		b.name = "board"
		# lampu neon tepi papan
		Lego.brick(holder, Vector3(0, height * 0.78, -0.02), Vector3(wdt, 0.08, 0.2), color, false, true)
		Lego.brick(holder, Vector3(0, -height * 0.78, -0.02), Vector3(wdt, 0.08, 0.2), color, false, true)
	var l = Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = height / 96.0
	l.width = 2400
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.modulate = color
	l.outline_size = 14
	l.outline_modulate = Color(0.02, 0.02, 0.05, 0.9)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.shaded = false
	l.position = Vector3(0, 0, 0.12)
	holder.add_child(l)

func add_build(kind: String, pos: Vector3) -> void:
	var marker = Node3D.new()
	marker.position = pos
	add_child(marker)
	var cols = [Color("e53935"), Color("1e88e5"), Color("fdd835"), Color("43a047")]
	for i in 8:
		Lego.brick(marker, Vector3(cos(i * 0.8) * 1.05, 0.28 + (i % 2) * 0.28, sin(i * 0.8) * 1.05), Vector3(0.55, 0.52, 0.55), cols[i % 4], true)
	Lego.brick(marker, Vector3(0, 0.07, 0), Vector3(3.2, 0.14, 3.2), Color("ffffff"), true, true)
	var beam = add_beam(pos + Vector3(0, 0.1, 0), Color("ffd54f"), 3.0)
	builds.append({"id": builds.size(), "kind": kind, "pos": pos, "node": marker, "beam": beam, "done": false})

func add_artifact(id: int, name: String, kind: String, pos: Vector3, hidden := false) -> void:
	var node = _artifact_node(kind)
	node.position = pos
	node.visible = not hidden
	add_child(node)
	var beam = add_beam(pos + Vector3(0, -1.2, 0), Color("ffd54f"), 5.0)
	beam.visible = not hidden
	artifacts.append({"id": id, "name": name, "pos": pos, "node": node, "beam": beam, "taken": false, "hidden": hidden})

func _artifact_node(kind: String) -> Node3D:
	var root = Node3D.new()
	var gold = Color("ffb300")
	if kind == "idol":
		Lego.brick(root, Vector3(0, -0.45, 0), Vector3(1.1, 0.4, 0.9), gold, true, true)
		Lego.brick(root, Vector3(0, 0.05, 0), Vector3(0.8, 0.6, 0.55), Color("ffca28"), false, true)
		Lego.brick(root, Vector3(-0.55, 0.12, 0), Vector3(0.26, 0.62, 0.3), gold, false, true)
		Lego.brick(root, Vector3(0.55, 0.12, 0), Vector3(0.26, 0.62, 0.3), gold, false, true)
		Lego.brick(root, Vector3(-0.55, 0.48, 0), Vector3(0.4, 0.18, 0.44), Color("c62828"), false)
		Lego.brick(root, Vector3(0.55, 0.48, 0), Vector3(0.4, 0.18, 0.44), Color("c62828"), false)
		var hc = MeshInstance3D.new()
		var sph = SphereMesh.new()
		sph.radius = 0.34
		sph.height = 0.62
		hc.mesh = sph
		hc.material_override = Lego.mat(Color("ffd54f"), true)
		hc.position = Vector3(0, 0.7, 0)
		root.add_child(hc)
		for ex in [-0.12, 0.12]:
			Lego.brick(root, Vector3(ex, 0.74, 0.3), Vector3(0.1, 0.08, 0.05), Color("4e342e"), false)
	elif kind == "diamond":
		var pm = PrismMesh.new()
		pm.size = Vector3(0.95, 0.8, 0.95)
		var dm = MeshInstance3D.new()
		dm.mesh = pm
		dm.material_override = Lego.mat(Color("4dd0e1"), true)
		dm.rotation_degrees = Vector3(180, 0, 0)
		dm.position = Vector3(0, 0.12, 0)
		root.add_child(dm)
		var dm2 = MeshInstance3D.new()
		dm2.mesh = pm
		dm2.material_override = Lego.mat(Color("26c6da"), true)
		dm2.position = Vector3(0, 0.5, 0)
		root.add_child(dm2)
		Lego.brick(root, Vector3(0, -0.25, 0), Vector3(0.8, 0.2, 0.8), Color("b2ebf2"), false, true)
	else:
		Lego.brick(root, Vector3(0, 0.15, 0), Vector3(0.95, 0.6, 0.4), Color("ffb300"), false, true)
		Lego.brick(root, Vector3(0, 0.15, 0.2), Vector3(0.66, 0.34, 0.08), Color("6a1b9a"), false)
		for ex in [-0.26, 0.26]:
			Lego.brick(root, Vector3(ex, 0.2, 0.25), Vector3(0.14, 0.12, 0.08), Color("ffeb3b"), false, true)
		Lego.brick(root, Vector3(0, -0.16, 0.2), Vector3(0.3, 0.1, 0.08), Color("d32f2f"), false)
		for ex in [-0.5, 0.5]:
			Lego.brick(root, Vector3(ex, 0.22, 0), Vector3(0.15, 0.5, 0.5), Color("c62828"), false)
		Lego.brick(root, Vector3(0, -0.32, 0), Vector3(0.9, 0.24, 0.45), Color("e65100"), false, true)
	return root

# =====================================================================
# BENDA BISA DIPUKUL / DIHANCURKAN
# =====================================================================
func _flower_bed(c: Vector3, width: float, depth: float, col: Color) -> void:
	add_flower_bed(c, width, depth, col)

func add_breakable(pos: Vector3, kind: String, color: Color, n_studs := 2, n_gold := 0, artifact := -1, rot := 0.0) -> void:
	var root = StaticBody3D.new()
	root.position = pos
	root.rotation.y = rot
	add_child(root)
	var size := Vector3(1.3, 1.25, 1.3)
	var center := Vector3(0, 0.62, 0)
	match kind:
		"bench":
			_break_bench(root, color)
			size = Vector3(2.35, 0.95, 0.85)
			center = Vector3(0, 0.48, 0)
		"pot":
			_break_pot(root, color)
			size = Vector3(0.92, 0.95, 0.92)
			center = Vector3(0, 0.48, 0)
		"barrel":
			_break_barrel(root, color)
			size = Vector3(0.95, 1.2, 0.95)
			center = Vector3(0, 0.6, 0)
		"car":
			_break_car(root, color)
			size = Vector3(2.0, 1.5, 3.7)
			center = Vector3(0, 0.78, 0)
		"statue":
			_break_statue(root, color)
			size = Vector3(1.45, 2.8, 1.45)
			center = Vector3(0, 1.4, 0)
		"gold_crate":
			_break_gold_crate(root, color)
			size = Vector3(2.3, 2.15, 2.3)
			center = Vector3(0, 1.07, 0)
		_:
			_break_crate(root, color)
	var col_node = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	col_node.shape = shape
	col_node.position = center
	root.add_child(col_node)
	breakables.append({
		"node": root, "pos": pos, "kind": kind, "color": color,
		"studs": n_studs, "gold": n_gold, "artifact": artifact, "broken": false
	})

func _break_crate(root: Node3D, color: Color) -> void:
	Lego.brick(root, Vector3(0, 0.6, 0), Vector3(1.24, 1.12, 1.24), color, true)
	for sx in [-0.6, 0.6]:
		for sz in [-0.6, 0.6]:
			Lego.brick(root, Vector3(sx, 0.62, sz), Vector3(0.18, 1.24, 0.18), color.darkened(0.2), false)
	Lego.brick(root, Vector3(0, 1.24, 0), Vector3(1.38, 0.16, 1.38), color.lightened(0.12), true)
	Lego.brick(root, Vector3(0, 0.72, 0.64), Vector3(0.95, 0.14, 0.05), color.darkened(0.28), false)
	Lego.brick(root, Vector3(0, 0.72, -0.64), Vector3(0.95, 0.14, 0.05), color.darkened(0.28), false)
	Lego.brick(root, Vector3(0.64, 0.72, 0), Vector3(0.05, 0.14, 0.95), color.darkened(0.28), false)

func _break_bench(root: Node3D, color: Color) -> void:
	# Dudukan papan (depan-belakang), sandaran, dan kaki besi
	for i in 5:
		var x = -0.92 + i * 0.46
		Lego.brick(root, Vector3(x, 0.5, 0.06), Vector3(0.4, 0.14, 0.72), color.lightened(0.06 if i % 2 == 0 else 0.0), false)
		Lego.brick(root, Vector3(x, 0.83, -0.34), Vector3(0.4, 0.34, 0.13), color.lightened(0.1 if i % 2 == 0 else 0.02), false)
		Lego.brick(root, Vector3(x, 1.02, -0.34), Vector3(0.4, 0.1, 0.17), color.lightened(0.16), false)
	for sx in [-1.02, 1.02]:
		for sz in [-0.28, 0.3]:
			Lego.brick(root, Vector3(sx, 0.24, sz), Vector3(0.15, 0.48, 0.15), Color("37474f"), false)
		Lego.brick(root, Vector3(sx, 0.7, -0.34), Vector3(0.15, 0.78, 0.15), Color("37474f"), false)
		Lego.brick(root, Vector3(sx, 0.58, 0.02), Vector3(0.15, 0.12, 0.68), Color("455a64"), false)
	Lego.brick(root, Vector3(0, 0.34, 0), Vector3(2.05, 0.1, 0.14), Color("37474f"), false)

func _break_pot(root: Node3D, color: Color) -> void:
	Lego.brick(root, Vector3(0, 0.08, 0), Vector3(0.62, 0.16, 0.62), color.darkened(0.22), false)
	Lego.brick(root, Vector3(0, 0.36, 0), Vector3(0.8, 0.42, 0.8), color, true)
	Lego.brick(root, Vector3(0, 0.6, 0), Vector3(1.0, 0.16, 1.0), color.lightened(0.12), false)
	Lego.brick(root, Vector3(0, 0.78, 0), Vector3(0.86, 0.2, 0.86), color.darkened(0.08), false)
	Lego.brick(root, Vector3(0, 0.92, 0), Vector3(1.06, 0.14, 1.06), color.darkened(0.18), false)
	# Tanaman kecil di dalam pot
	Lego.brick(root, Vector3(0, 1.08, 0), Vector3(0.14, 0.3, 0.14), Color("2e7d32"), false)
	for a in 4:
		var ang = a * PI * 0.5 + 0.4
		var leaf = Lego.brick(root, Vector3(cos(ang) * 0.28, 1.22, sin(ang) * 0.28), Vector3(0.42, 0.1, 0.26), Color("43a047").lightened((a % 2) * 0.1), false)
		leaf.rotation.y = -ang
	Lego.brick(root, Vector3(0, 1.38, 0), Vector3(0.34, 0.18, 0.34), [Color("f06292"), Color("ffeb3b"), Color("ba68c8")][int(abs(root.position.x * 3.0)) % 3], false)

func _break_barrel(root: Node3D, color: Color) -> void:
	for i in 3:
		var w = [0.78, 0.92, 0.78][i]
		Lego.brick(root, Vector3(0, 0.27 + i * 0.32, 0), Vector3(w, 0.32, w), color.lightened(0.06 if i == 1 else 0.0), i == 2)
	for y in [0.3, 0.86]:
		Lego.brick(root, Vector3(0, y, 0), Vector3(0.98, 0.1, 0.98), Color("37474f"), false)
		for sx in [-0.5, 0.5]:
			Lego.brick(root, Vector3(sx, y, 0), Vector3(0.06, 0.12, 0.52), Color("546e7a"), false)
		for sz in [-0.5, 0.5]:
			Lego.brick(root, Vector3(0, y, sz), Vector3(0.52, 0.12, 0.06), Color("546e7a"), false)
	Lego.brick(root, Vector3(0, 1.0, 0), Vector3(0.4, 0.08, 0.16), Color("263238"), false)

func _break_car(root: Node3D, color: Color) -> void:
	# Mobil LEGO: sasis, kabin, kaca, lampu, dan roda
	Lego.brick(root, Vector3(0, 0.55, 0), Vector3(1.85, 0.42, 3.5), color, false)
	Lego.brick(root, Vector3(0, 0.8, 1.05), Vector3(1.72, 0.22, 1.25), color.lightened(0.05), false)
	Lego.brick(root, Vector3(0, 0.8, -1.25), Vector3(1.72, 0.22, 0.92), color.lightened(0.05), false)
	Lego.brick(root, Vector3(0, 1.2, -0.18), Vector3(1.56, 0.62, 1.65), color.darkened(0.08), true)
	Lego.brick(root, Vector3(0, 1.56, -0.18), Vector3(1.6, 0.14, 1.7), color.lightened(0.16), true)
	# Kaca depan, belakang, samping
	Lego.brick(root, Vector3(0, 1.25, 0.66), Vector3(1.28, 0.38, 0.06), Color("81d4fa"), false, true)
	Lego.brick(root, Vector3(0, 1.25, -1.02), Vector3(1.28, 0.38, 0.06), Color("4fc3f7"), false, true)
	for sx in [-0.8, 0.8]:
		Lego.brick(root, Vector3(sx, 1.26, -0.18), Vector3(0.06, 0.36, 1.28), Color("81d4fa"), false, true)
		Lego.brick(root, Vector3(sx, 0.95, 0.05), Vector3(0.08, 0.08, 0.3), color.lightened(0.25), false)
	# Lampu depan & belakang
	for sx in [-0.56, 0.56]:
		Lego.brick(root, Vector3(sx, 0.72, 1.77), Vector3(0.34, 0.2, 0.08), Color("fff9c4"), false, true)
		Lego.brick(root, Vector3(sx, 0.72, -1.77), Vector3(0.3, 0.18, 0.08), Color("ff5252"), false, true)
	Lego.brick(root, Vector3(0, 0.42, 1.79), Vector3(1.75, 0.16, 0.14), Color("cfd8dc"), false)
	Lego.brick(root, Vector3(0, 0.42, -1.79), Vector3(1.75, 0.16, 0.14), Color("90a4ae"), false)
	for sx in [-0.98, 0.98]:
		for sz in [-1.12, 1.12]:
			_car_wheel(root, Vector3(sx, 0.38, sz))

func _car_wheel(root: Node3D, pos: Vector3) -> void:
	var tire = MeshInstance3D.new()
	var tc = CylinderMesh.new()
	tc.top_radius = 0.38
	tc.bottom_radius = 0.38
	tc.height = 0.3
	tc.radial_segments = 16
	tire.mesh = tc
	tire.material_override = Lego.mat(Color("212121"))
	tire.position = pos
	tire.rotation.z = PI / 2.0
	root.add_child(tire)
	var hub = MeshInstance3D.new()
	var hc = CylinderMesh.new()
	hc.top_radius = 0.18
	hc.bottom_radius = 0.18
	hc.height = 0.335
	hc.radial_segments = 12
	hub.mesh = hc
	hub.material_override = Lego.mat(Color("b0bec5"))
	hub.position = pos
	hub.rotation.z = PI / 2.0
	root.add_child(hub)

func _break_statue(root: Node3D, color: Color) -> void:
	# Patung pahlawan LEGO di atas penyangga batu
	Lego.brick(root, Vector3(0, 0.16, 0), Vector3(1.5, 0.32, 1.5), color.darkened(0.28), false)
	Lego.brick(root, Vector3(0, 0.62, 0), Vector3(1.2, 0.62, 1.2), color.darkened(0.08), false)
	Lego.brick(root, Vector3(0, 0.98, 0), Vector3(1.38, 0.14, 1.38), color.lightened(0.16), false)
	Lego.brick(root, Vector3(0, 0.66, 0.615), Vector3(0.66, 0.24, 0.05), Color("ffb300"), false, true)
	for sx in [-0.22, 0.22]:
		Lego.brick(root, Vector3(sx, 1.26, 0), Vector3(0.32, 0.42, 0.4), color.darkened(0.05), false)
	Lego.brick(root, Vector3(0, 1.72, 0), Vector3(0.84, 0.62, 0.48), color.lightened(0.06), false)
	Lego.brick(root, Vector3(0, 2.08, 0), Vector3(1.18, 0.22, 0.52), color.lightened(0.1), false)
	for sx in [-0.62, 0.62]:
		Lego.brick(root, Vector3(sx, 1.76, 0), Vector3(0.24, 0.7, 0.28), color, false)
	Lego.brick(root, Vector3(0, 2.48, 0), Vector3(0.54, 0.5, 0.52), color.lightened(0.12), false)
	Lego.brick(root, Vector3(0, 2.8, 0), Vector3(0.72, 0.16, 0.62), color.darkened(0.18), false)
	for sx in [-0.22, 0.22]:
		Lego.brick(root, Vector3(sx, 2.98, 0), Vector3(0.14, 0.2, 0.3), color.darkened(0.18), false)
	# Jubah di punggung
	var cape = Lego.brick(root, Vector3(0, 1.55, -0.28), Vector3(0.92, 0.95, 0.1), color.darkened(0.16), false)
	cape.rotation.x = -0.08
	Lego.brick(root, Vector3(-0.16, 2.5, 0.27), Vector3(0.09, 0.06, 0.04), Color("263238"), false)
	Lego.brick(root, Vector3(0.16, 2.5, 0.27), Vector3(0.09, 0.06, 0.04), Color("263238"), false)

func _break_gold_crate(root: Node3D, color: Color) -> void:
	# Peti emas raksasa bertatah permata ungu; menyembunyikan Topeng Kuno.
	Lego.brick(root, Vector3(0, 1.05, 0), Vector3(2.08, 1.9, 2.08), color, false)
	Lego.brick(root, Vector3(0, 0.14, 0), Vector3(2.32, 0.28, 2.32), color.darkened(0.32), false)
	Lego.brick(root, Vector3(0, 2.08, 0), Vector3(2.32, 0.24, 2.32), color.lightened(0.15), true)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Lego.brick(root, Vector3(sx, 1.06, sz), Vector3(0.24, 2.0, 0.24), color.lightened(0.2), false)
			Lego.brick(root, Vector3(sx, 0.3, sz), Vector3(0.32, 0.22, 0.32), color.darkened(0.3), false)
	for sz in [-1.0, 1.0]:
		Lego.brick(root, Vector3(0, 1.98, sz), Vector3(2.16, 0.16, 0.14), color.lightened(0.22), false)
		Lego.brick(root, Vector3(0, 0.42, sz), Vector3(2.16, 0.14, 0.14), color.lightened(0.12), false)
	for sx in [-1.0, 1.0]:
		Lego.brick(root, Vector3(sx, 1.98, 0), Vector3(0.14, 0.16, 2.16), color.lightened(0.22), false)
		Lego.brick(root, Vector3(sx, 0.42, 0), Vector3(0.14, 0.14, 2.16), color.lightened(0.12), false)
	# Panel permata di keempat sisi
	for d in 4:
		var holder = Node3D.new()
		holder.rotation.y = d * PI * 0.5
		root.add_child(holder)
		Lego.brick(holder, Vector3(0, 1.22, 1.06), Vector3(0.86, 0.86, 0.08), Color("6a1b9a"), false, true)
		Lego.brick(holder, Vector3(0, 1.22, 1.11), Vector3(0.44, 0.44, 0.06), Color("ffd54f"), false, true)
		for ex in [-0.4, 0.4]:
			Lego.brick(holder, Vector3(ex, 1.22, 1.09), Vector3(0.18, 0.66, 0.08), color.lightened(0.26), false)
	# Kunci emas di depan
	Lego.brick(root, Vector3(0, 0.92, -1.06), Vector3(0.5, 0.5, 0.12), Color("fff176"), false, true)
	Lego.brick(root, Vector3(0, 0.92, -1.13), Vector3(0.14, 0.32, 0.06), Color("4e342e"), false)

# =====================================================================
# INFO ZONA UNTUK HUD
# =====================================================================
func zone_name(pos: Vector3) -> String:
	if pos.x < -10.0:
		return "Rimba & Kuil Kuno"
	if pos.x > 10.0:
		if pos.z > 26.0:
			return "Dermaga & Gudang"
		return "Kota Malam"
	if pos.z < -12.0:
		return "Taman & Boulevard"
	return "Alun-Alun LEGO"



