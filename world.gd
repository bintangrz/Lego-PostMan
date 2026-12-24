extends Node3D
## Dunia open world LEGO yang diperluas: Lembah Kuno, Rimba & Kuil (Indiana Jones),
## Alun-Alun & Taman, Boulevard Utara, Kota Malam & Distrik Neon (Batman), Dermaga, dan Kapal Kargo.
## Semua dibangun prosedural dari balok LEGO, shader tanah/air/langit, dan material plastik.

const Lego = preload("res://lego.gd")
const Jungle = preload("res://jungle.gd")
const City = preload("res://city.gd")
const SKY_SHADER = preload("res://sky.gdshader")
const WATER_SHADER = preload("res://water.gdshader")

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
var sky_mat: ShaderMaterial
var env_res: Environment
var sun: DirectionalLight3D
var fill_light: DirectionalLight3D
var water_mat: ShaderMaterial
var pond_mat: StandardMaterial3D
var _light_count := 0

func build() -> void:
	_environment()
	_water()
	_ground()
	_plaza()
	_park()
	_boulevard()
	Jungle.build(self)
	City.build(self)

# =====================================================================
# LINGKUNGAN: LANGIT, CAHAYA, LAUT, DAN DARATAN
# =====================================================================
func _environment() -> void:
	var we = WorldEnvironment.new()
	env_res = Environment.new()
	env_res.background_mode = Environment.BG_SKY
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	sky_mat.set_shader_parameter("top_color", Color("2b63c4"))
	sky_mat.set_shader_parameter("horizon_color", Color("bfe3ff"))
	sky_mat.set_shader_parameter("ground_color", Color("6e8db3"))
	sky_mat.set_shader_parameter("sun_tint", Color("fff2cf"))
	sky_mat.set_shader_parameter("cloud_color", Color("ffffff"))
	sky_mat.set_shader_parameter("cloud_shadow_color", Color("9fb6d6"))
	sky_mat.set_shader_parameter("cloud_cover", 0.46)
	sky_mat.set_shader_parameter("cloud_speed", 0.008)
	sky_mat.set_shader_parameter("stars", 0.0)
	sky_mat.set_shader_parameter("sun_size", 0.045)
	var sky = Sky.new()
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env_res.sky = sky
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_res.ambient_light_color = Color("bcd8ff")
	env_res.ambient_light_energy = 0.55
	env_res.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_res.tonemap_exposure = 1.0
	env_res.tonemap_white = 4.0
	env_res.glow_enabled = true
	env_res.glow_intensity = 0.55
	env_res.glow_strength = 1.0
	env_res.glow_bloom = 0.1
	env_res.glow_hdr_threshold = 1.0
	env_res.glow_hdr_scale = 2.0
	env_res.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env_res.adjustment_enabled = true
	env_res.adjustment_brightness = 1.0
	env_res.adjustment_contrast = 1.08
	env_res.adjustment_saturation = 1.08
	env_res.fog_enabled = true
	env_res.fog_light_color = Color("b9d8f2")
	env_res.fog_density = 0.0013
	env_res.fog_sky_affect = 0.22
	env_res.fog_aerial_perspective = 0.35
	env_res.fog_sun_scatter = 0.12
	we.environment = env_res
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.light_color = Color("fff1d0")
	sun.light_energy = 1.6
	sun.light_angular_distance = 0.7
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_fade_start = 0.85
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.6
	sun.shadow_blur = 1.4
	add_child(sun)

	fill_light = DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-34, 142, 0)
	fill_light.light_color = Color("8fb8ff")
	fill_light.light_energy = 0.42
	fill_light.shadow_enabled = false
	fill_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(fill_light)

func _water_plane(pos: Vector3, size: Vector2, subdiv: int) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = size
	pm.subdivide_width = subdiv
	pm.subdivide_depth = subdiv
	mi.mesh = pm
	mi.material_override = water_mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _water() -> void:
	water_mat = ShaderMaterial.new()
	water_mat.shader = WATER_SHADER
	water_mat.set_shader_parameter("deep_color", Color("062a5e"))
	water_mat.set_shader_parameter("shallow_color", Color("0e88b4"))
	water_mat.set_shader_parameter("foam_color", Color("d6f4ff"))
	water_mat.set_shader_parameter("sky_tint", Color("7fb4e8"))
	water_mat.set_shader_parameter("wave_amp", 0.18)
	water_mat.set_shader_parameter("speed", 0.7)
	water_mat.set_shader_parameter("scale", 0.085)
	water_mat.set_shader_parameter("foam", 0.5)
	pond_mat = StandardMaterial3D.new()
	pond_mat.albedo_color = Color("1c9fc4")
	pond_mat.roughness = 0.06
	pond_mat.metallic = 0.25
	pond_mat.metallic_specular = 0.9
	pond_mat.emission_enabled = true
	pond_mat.emission = Color("0e5d7a")
	pond_mat.emission_energy_multiplier = 0.5
	var ocean = _water_plane(Vector3(0, -2.05, -30), Vector2(620, 560), 64)
	ocean.name = "Ocean"
	var river = _water_plane(Vector3(-58, -1.15, 0), Vector2(104, 7.6), 32)
	river.name = "River"
	# Beberapa riak putih bergerak di pesisir & sekitar dermaga
	for i in 16:
		add_wave(Vector3(68.0 + (i % 3) * 2.0, -1.98, -80.0 + i * 6.5), Vector3(2.8, 0.06, 0.42), 0.08, Color("c9f1ff"))
	for i in 12:
		add_wave(Vector3(20.0 + i * 4.0, -1.98, 42.5 + (i % 3) * 2.0), Vector3(2.6, 0.06, 0.4), -0.05, Color("c9f1ff"))
	for i in 10:
		add_wave(Vector3(-66.0 + i * 4.4, -1.98, 38.5 + (i % 2) * 1.6), Vector3(2.4, 0.06, 0.38), 0.05, Color("c9f1ff"))
	for i in 8:
		add_wave(Vector3(-54.0 + i * 9.0, -1.98, -89.0 - (i % 2) * 1.4), Vector3(3.0, 0.06, 0.42), 0.05, Color("c9f1ff"))
	# Pulau-pulau di kejauhan
	_island(Vector3(-128, 0, -56), 20, 13, 6.0)
	_island(Vector3(-112, 0, 34), 15, 11, 4.2)
	_island(Vector3(124, 0, -78), 18, 15, 7.0)
	_island(Vector3(118, 0, 12), 16, 18, 5.2)
	_island(Vector3(52, 0, -128), 24, 12, 6.2)
	_island(Vector3(-58, 0, 78), 18, 10, 4.8)
	_island(Vector3(96, 0, 78), 14, 10, 3.6)
	_island(Vector3(-122, 0, -116), 22, 14, 7.5)

func add_wave(pos: Vector3, size: Vector3, rot := 0.0, color := Color("c9f1ff")) -> void:
	var m = Lego.brick(self, pos, size, color, false)
	m.rotation.y = rot
	m.set_meta("base", m.position)
	waves.append(m)

func _island(pos: Vector3, sx: float, sz: float, h: float) -> void:
	# Pulau bertingkat: batu karang, pantai pasir, hutan, dan pohon palem kecil
	Lego.brick(self, Vector3(pos.x, -2.2, pos.z), Vector3(sx + 5.0, 1.6, sz + 5.0), Color("3b4a56"), false)
	Lego.brick(self, Vector3(pos.x + 1.0, -1.0, pos.z - 0.5), Vector3(sx + 1.5, 1.0, sz + 1.5), Color("60717c"), false)
	Lego.brick(self, Vector3(pos.x, -0.35, pos.z), Vector3(sx, 0.6, sz), Color("f1d27a"), false)
	Lego.brick(self, Vector3(pos.x - 0.6, 0.25, pos.z + 0.4), Vector3(sx - 3.0, 0.55, sz - 3.0), Color("3d8f3d"), false)
	Lego.brick(self, Vector3(pos.x + sx * 0.08, 0.65 + h * 0.35, pos.z), Vector3(sx * 0.46, h * 0.7, sz * 0.44), Color("6d4c41"), false)
	Lego.brick(self, Vector3(pos.x + sx * 0.06, 0.9 + h * 0.62, pos.z), Vector3(sx * 0.36, h * 0.5, sz * 0.4), Color("2f7d32"), false)
	Lego.brick(self, Vector3(pos.x - sx * 0.05, 1.25 + h * 0.72, pos.z), Vector3(sx * 0.24, h * 0.3, sz * 0.26), Color("43a047"), false)
	# Pinus / palem ramping di puncak
	for k in 3:
		var ox = (k - 1) * sx * 0.16
		var base_y = 0.9 + h * 0.55
		Lego.brick(self, Vector3(pos.x + ox, base_y + 1.1, pos.z + (k % 2) * sz * 0.1), Vector3(0.36, 2.2, 0.36), Color("5d4037"), false)
		Lego.brick(self, Vector3(pos.x + ox, base_y + 2.5, pos.z + (k % 2) * sz * 0.1), Vector3(2.6 - k * 0.3, 0.7, 2.6 - k * 0.3), Color("2e7d32"), true)
		Lego.brick(self, Vector3(pos.x + ox, base_y + 3.1, pos.z + (k % 2) * sz * 0.1), Vector3(1.7 - k * 0.2, 0.6, 1.7 - k * 0.2), Color("43a047"), true)

## Satu bidang daratan: collision + permukaan shader tanah + tebing batu bertingkat.
func _land(c: Vector2, s: Vector2, kind: int, base: Color, accent: Color, cliff_a: Color, cliff_b: Color, lift := 0.0, rough := 0.86) -> void:
	var top_y := lift
	var m = Lego.ground_mat(kind, base, accent, rough)
	Lego.ground_slab(self, Vector3(c.x, top_y - 0.175, c.y), Vector3(s.x, 0.35, s.y), m)
	# Bibir tebing & lapisan batu
	Lego.brick(self, Vector3(c.x, top_y - 0.47, c.y), Vector3(s.x + 0.8, 0.3, s.y + 0.8), cliff_a, false)
	Lego.brick(self, Vector3(c.x, top_y - 0.8, c.y), Vector3(s.x + 0.35, 0.36, s.y + 0.35), cliff_a.darkened(0.12), false)
	Lego.brick(self, Vector3(c.x, top_y - 2.15, c.y), Vector3(s.x + 0.05, 2.4, s.y + 0.05), cliff_b, false)

func _ground() -> void:
	# Rimba utara (x -106..-10, z 3..34) & rimba selatan (x -106..-10, z -88..-3)
	_land(Vector2(-58, 18.5), Vector2(96, 31), 0, Color("1f6b2a"), Color("3f9a3c"), Color("5d4037"), Color("3e2723"))
	_land(Vector2(-58, -45.5), Vector2(96, 85), 0, Color("1d6527"), Color("3b9339"), Color("5d4037"), Color("3e2723"))
	# Pantai berpasir di selatan rimba
	_land(Vector2(-36, 36.2), Vector2(52, 4.8), 4, Color("e6c274"), Color("f6dda0"), Color("d2ad63"), Color("a9854c"), 0.012)
	# Alun-alun (x -10..10, z -12..18)
	_land(Vector2(0, 3), Vector2(20, 30), 2, Color("b7c3cb"), Color("8fa1ad"), Color("607d8b"), Color("455a64"))
	# Taman kota (x -10..10, z -44..-12)
	_land(Vector2(0, -28), Vector2(20, 32), 1, Color("24722f"), Color("55a84b"), Color("4e342e"), Color("33241c"))
	# Boulevard utara (x -10..10, z -88..-44)
	_land(Vector2(0, -66), Vector2(20, 44), 3, Color("2a3441"), Color("3a495b"), Color("263238"), Color("1b252d"))
	# Kota Malam & Distrik Neon (x 10..98, z -88..30)
	_land(Vector2(54, -29), Vector2(88, 118), 3, Color("232d3a"), Color("323f51"), Color("263238"), Color("172026"))
	# Dermaga kayu (x 46..98, z 30..41)
	_land(Vector2(72, 35.5), Vector2(52, 11), 5, Color("7a5132"), Color("9a6b43"), Color("3e2a1b"), Color("2a1c12"), 0.02)

# =====================================================================
# ALUN-ALUN LEGO
# =====================================================================
func _plaza() -> void:
	# Karpet paving hangat di atas dasar batu
	Lego.ground_patch(self, Vector3(0, 0.04, 3), Vector2(18.6, 28.6), Lego.ground_mat(2, Color("c3b8a5"), Color("9c9282"), 0.8))
	# Pinggiran batu & garis emas
	for sx in [-1.0, 1.0]:
		Lego.brick(self, Vector3(sx * 9.15, 0.1, 3), Vector3(0.5, 0.16, 28.8), Color("6f7f8a"), false)
		Lego.brick(self, Vector3(sx * 8.75, 0.075, 3), Vector3(0.16, 0.05, 27.4), Color("ffca28"), false)
	for sz in [-1.0, 1.0]:
		Lego.brick(self, Vector3(0, 0.09, 3 + sz * 14.3), Vector3(17.4, 0.14, 0.4), Color("778792"), false)
	# Medali tengah: cincin batu, emas, dan ubin warna
	Lego.cyl(self, Vector3(0, 0.065, 2.2), 4.25, 0.07, Color("7d8b95"), false, Vector3.ZERO, -1.0, -1.0, 48)
	Lego.cyl(self, Vector3(0, 0.078, 2.2), 3.65, 0.07, Color("cfd6d9"), false, Vector3.ZERO, -1.0, -1.0, 48)
	Lego.cyl(self, Vector3(0, 0.09, 2.2), 2.55, 0.07, Color("f2b632"), false, Vector3.ZERO, -1.0, -1.0, 48)
	Lego.cyl(self, Vector3(0, 0.102, 2.2), 1.95, 0.07, Color("3e5c66"), false, Vector3.ZERO, -1.0, -1.0, 48)
	Lego.cyl(self, Vector3(0, 0.115, 2.2), 1.45, 0.07, Color("ffd24a"), false, Vector3.ZERO, -1.0, -1.0, 40)
	var top_stud = Lego.stud_object(Color("ffd54f"), true)
	top_stud.position = Vector3(0, 0.16, 2.2)
	top_stud.scale = Vector3(2.2, 2.2, 2.2)
	add_child(top_stud)
	for i in 8:
		var ang = i * PI / 4.0
		var col = [Color("e53935"), Color("1e88e5"), Color("ffca28"), Color("43a047")][i % 4]
		var tile = Lego.brick(self, Vector3(cos(ang) * 3.2, 0.12, 2.2 + sin(ang) * 3.2), Vector3(0.78, 0.05, 0.78), col, false)
		tile.rotation.y = ang

	# Gerbang alun-alun: timur (kota) & barat (rimba), dengan umbul-umbul & lampu
	for gd in [[9.6, 0.0, "KOTA MALAM"], [-9.6, 4.25, "RIMBA & KUIL"]]:
		var gx: float = gd[0]
		var gz: float = gd[1]
		for sz in [-1.0, 1.0]:
			Lego.solid(self, Vector3(gx, 2.3, gz + sz * 1.55), Vector3(1.05, 4.6, 1.05), Color("b71c1c"))
			Lego.brick(self, Vector3(gx, 0.35, gz + sz * 1.55), Vector3(1.3, 0.7, 1.3), Color("7f1010"), false)
			Lego.brick(self, Vector3(gx, 4.72, gz + sz * 1.55), Vector3(1.4, 0.34, 1.4), Color("7f1010"), false)
			# Umbul-umbul warna di pilar
			var flag = Lego.brick(self, Vector3(gx + (0.56 if gx > 0 else -0.56), 3.25, gz + sz * 1.55), Vector3(0.06, 1.25, 0.72), Color("ffca28") if sz > 0 else Color("1e88e5"), false)
			flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Lego.brick(self, Vector3(gx, 4.95, gz), Vector3(1.42, 0.62, 4.55), Color("8e0000"))
		Lego.brick(self, Vector3(gx, 5.32, gz), Vector3(0.86, 0.16, 3.6), Color("ffd54f"), false, true)
		Lego.brick(self, Vector3(gx, 5.62, gz), Vector3(1.85, 0.3, 5.0), Color("4e342e"), false)
		Lego.brick(self, Vector3(gx, 5.86, gz), Vector3(0.7, 0.18, 4.2), Color("ffb300"), false)
		for sz in [-1.35, 0.0, 1.35]:
			sph_globe(Vector3(gx, 6.15, gz + sz), 0.2, Color("ffe082"))
		add_sign(str(gd[2]), Vector3(gx - (0.0 if gx < 0 else 0.0), 6.55, gz), 0.62, Color("ffe082"), PI / 2.0 if true else 0.0, false)

	# Balkon selatan menghadap laut
	Lego.solid(self, Vector3(0, 0.5, 17.55), Vector3(19.6, 1.0, 0.4), Color("9aa9b2"), true)
	Lego.brick(self, Vector3(0, 1.05, 17.55), Vector3(19.9, 0.16, 0.58), Color("ffca28"), false)
	for i in 12:
		var bx = -8.8 + i * 1.6
		Lego.brick(self, Vector3(bx, 0.78, 17.55), Vector3(0.26, 1.3, 0.62), Color("cfd8dc"), false)
		Lego.brick(self, Vector3(bx, 1.48, 17.55), Vector3(0.42, 0.18, 0.72), Color("e0a92a"), false)
	for px in [-9.7, 9.7]:
		Lego.solid(self, Vector3(px, 1.0, 17.55), Vector3(0.9, 2.0, 0.9), Color("8e0000"))
		sph_globe(Vector3(px, 2.25, 17.55), 0.32, Color("ffe082"))

	# Air mancur di sisi selatan
	add_fountain(Vector3(-5.8, 0, 14.35), 1.32)
	add_fountain(Vector3(5.8, 0, 14.35), 1.32)

	# Lapak pasar warna-warni di tepi timur & barat
	add_stall(Vector3(-7.85, 0, -4.0), Color("e53935"), Color("fff8e1"), 0.0)
	add_stall(Vector3(7.85, 0, -4.0), Color("1e88e5"), Color("fff8e1"), PI)
	add_stall(Vector3(-7.85, 0, 10.6), Color("43a047"), Color("fff8e1"), 0.0)
	add_stall(Vector3(7.85, 0, 10.6), Color("f9a825"), Color("fff8e1"), PI)

	# Lampu taman (sebagian dengan cahaya hangat)
	for lp in [Vector3(-8.5, 0, -9.8), Vector3(8.5, 0, -9.8), Vector3(-8.6, 0, 8.0), Vector3(8.6, 0, 8.0)]:
		add_lamp(lp, true)

	# Pepohonan & palem di sudut (jalur tengah tetap lapang)
	add_tree(Vector3(-6.9, 0, -10.4), 3.3, true)
	add_tree(Vector3(6.9, 0, -10.4), 3.3, true)
	add_palm(Vector3(-8.9, 0, 16.4), 3.8, true)
	add_palm(Vector3(8.9, 0, 16.4), 3.8, true)
	add_palm(Vector3(-2.6, 0, 16.9), 3.2, true)
	add_palm(Vector3(2.6, 0, 16.9), 3.2, true)

	# Bangku & properti bisa dipukul
	add_breakable(Vector3(-4.6, 0, 9.7), "bench", Color("8d6e63"), 2, 0, -1, 0.0)
	add_breakable(Vector3(4.6, 0, 9.7), "bench", Color("8d6e63"), 2, 0, -1, 0.0)
	add_breakable(Vector3(8.2, 0, -7.4), "crate", Color("a1662f"), 2, 0)
	add_breakable(Vector3(-8.2, 0, -7.4), "crate", Color("8d6e63"), 2, 1)
	add_breakable(Vector3(-8.5, 0, -0.6), "pot", Color("d2691e"), 1, 0)
	add_breakable(Vector3(8.5, 0, 12.8), "pot", Color("d2691e"), 1, 0)

	# Taman bunga di tepi utara (kiri-kanan jalur ke taman)
	for side in [-1.0, 1.0]:
		var x = 3.4 if side > 0 else -8.6
		var x_end = 8.6 if side > 0 else -3.4
		var k = 0
		while x < x_end - 0.2:
			add_flower_bed(Vector3(x + 0.6, 0, -11.15), 1.35, 1.0, [Color("e91e63"), Color("ffeb3b"), Color("9c27b0"), Color("ff7043")][k % 4])
			x += 1.65
			k += 1
	# Pembatas bunga rendah di sepanjang sisi utara
	for side in [-1.0, 1.0]:
		Lego.brick(self, Vector3(side * 6.2, 0.14, -11.72), Vector3(4.6, 0.28, 0.35), Color("6d4c41"), false)

	# Stud bertebaran di alun-alun
	var stud_pts = [Vector3(-2.6, 0.5, 5.2), Vector3(2.6, 0.5, 5.2), Vector3(0, 0.5, -1.2),
		Vector3(-6.6, 0.5, 12.3), Vector3(6.6, 0.5, 12.3), Vector3(0, 0.5, 15.3),
		Vector3(-8.2, 0.5, -5.6), Vector3(8.2, 0.5, -5.6), Vector3(-3.2, 0.5, -9.0), Vector3(3.2, 0.5, -9.0),
		Vector3(-5.0, 0.5, -2.4), Vector3(5.0, 0.5, -2.4), Vector3(0, 0.5, -9.6), Vector3(-7.0, 0.5, 6.0), Vector3(7.0, 0.5, 6.0)]
	for i in stud_pts.size():
		add_stud(stud_pts[i], "gold" if i % 5 == 0 else "silver")
	add_stud(Vector3(0, 0.75, 2.2), "blue")
	add_build("monument", Vector3(0, 0, -5))

# =====================================================================
# TAMAN KOTA
# =====================================================================
func _park() -> void:
	# Jalur setapak berkelok dari alun-alun ke boulevard
	Lego.ground_patch(self, Vector3(0, 0.03, -28), Vector2(18.8, 31.0), Lego.ground_mat(1, Color("2a7c33"), Color("5cb150"), 0.9))
	var z = -13.0
	var seg_i = 0
	while z > -43.8:
		var px = sin((z + 12.0) * 0.3) * 2.0
		var seg = Lego.brick(self, Vector3(px, 0.05, z), Vector3(2.6, 0.06, 2.25), Color("b8a486") if seg_i % 2 == 0 else Color("a69074"), false)
		seg.rotation.y = cos((z + 12.0) * 0.3) * 0.17
		# Batu tepi jalur
		for side in [-1.0, 1.0]:
			var curb = Lego.brick(self, Vector3(px + side * 1.45, 0.06, z + 0.4), Vector3(0.26, 0.12, 1.5), Color("7f8c8d"), false)
			curb.rotation.y = seg.rotation.y
		z -= 2.05
		seg_i += 1

	# Pondok gazebo di sisi barat
	add_gazebo(Vector3(-5.9, 0, -35.4))
	# Kolam kecil di sisi timur
	add_pond(Vector3(5.7, 0, -23.2), 2.55)

	# Pepohonan rindang di kedua sisi (menjaga jalur tetap terbuka)
	for tp in [Vector3(-7.5, 0, -16.4), Vector3(7.7, 0, -16.8), Vector3(-7.8, 0, -24.8), Vector3(-8.0, 0, -31.4),
			Vector3(8.1, 0, -33.2), Vector3(8.3, 0, -40.8), Vector3(-7.9, 0, -42.4), Vector3(6.7, 0, -42.6),
			Vector3(3.6, 0, -41.7)]:
		add_tree(tp, 3.0 + fmod(absf(tp.x * 0.37 + tp.z * 0.11), 0.9), true)
	# Semak bunga di tepi luar
	for i in 10:
		var bz = -14.4 - i * 3.05
		var side = -1.0 if i % 2 == 0 else 1.0
		add_bush(Vector3(side * 8.7, 0, bz), [Color("2e7d32"), Color("388e3c"), Color("1b5e20")][i % 3])

	# Lampion taman
	for lp in [Vector3(2.9, 0, -16.2), Vector3(-2.9, 0, -25.3), Vector3(2.9, 0, -33.0), Vector3(-2.6, 0, -41.2)]:
		add_lamp(lp, true)
	# Bunga berkelompok warna-warni
	for i in 14:
		var pz = -14.7 - i * 2.1
		var side = -1.0 if i % 2 == 0 else 1.0
		var col = [Color("f06292"), Color("ffeb3b"), Color("ba68c8"), Color("ffffff"), Color("ff7043"), Color("e53935")][i % 6]
		add_flower_bed(Vector3(side * 5.3 + sin(i * 1.3) * 1.15, 0, pz), 2.2, 1.15, col)

	# Bangku & properti bisa dipukul
	add_breakable(Vector3(-4.5, 0, -21.0), "bench", Color("8d6e63"), 2, 0, -1, PI / 2.0)
	add_breakable(Vector3(4.6, 0, -30.8), "bench", Color("8d6e63"), 2, 0, -1, -PI / 2.0)
	add_breakable(Vector3(5.8, 0, -14.2), "pot", Color("d2691e"), 1, 0)
	add_breakable(Vector3(-5.8, 0, -17.8), "crate", Color("8d6e63"), 2, 1)
	add_breakable(Vector3(4.2, 0, -39.0), "pot", Color("d2691e"), 1, 0)

	# Stud di sepanjang jalur
	var i2 = 0
	for sz in [-16.5, -21.0, -25.5, -30.0, -34.5, -39.0, -43.3]:
		var sx = sin((sz + 12.0) * 0.3) * 2.0 + (0.9 if i2 % 2 == 0 else -0.9)
		add_stud(Vector3(sx, 0.5, sz), "gold" if i2 % 3 == 1 else "silver")
		i2 += 1
	add_stud(Vector3(-5.9, 1.4, -35.4), "gold")
	add_stud(Vector3(5.7, 1.0, -23.2), "blue")

# =====================================================================
# BOULEVARD UTARA & MERCUSUAR
# =====================================================================
func _boulevard() -> void:
	# Trotoar paving di kedua sisi jalan aspal
	for sx in [-1.0, 1.0]:
		Lego.ground_patch(self, Vector3(sx * 7.3, 0.035, -66), Vector2(5.2, 43.0), Lego.ground_mat(2, Color("8b98a4"), Color("6f7d89"), 0.8))
		Lego.brick(self, Vector3(sx * 4.78, 0.085, -66), Vector3(0.3, 0.17, 43.0), Color("cfd8dc"), false)
		Lego.brick(self, Vector3(sx * 9.72, 0.09, -66), Vector3(0.34, 0.18, 43.0), Color("607d8b"), false)
	# Marka tengah putus-putus & garis tepi
	var dz = -46.2
	while dz > -86.0:
		Lego.brick(self, Vector3(0, 0.065, dz), Vector3(0.24, 0.05, 2.1), Color("ffca28"), false)
		dz -= 4.2
	for sx in [-1.0, 1.0]:
		Lego.brick(self, Vector3(sx * 4.1, 0.06, -66), Vector3(0.14, 0.05, 42.0), Color("cfd8dc"), false)
	# Zebra cross di dua ujung
	for zc in [-47.0, -82.0]:
		for i in 7:
			Lego.brick(self, Vector3(-3.6 + i * 1.2, 0.07, zc), Vector3(0.6, 0.05, 2.7), Color("eceff1"), false)

	# Deretan pohon & lampu di trotoar
	for tz_idx in 4:
		var tz = -51.5 - tz_idx * 8.6
		add_tree(Vector3(-7.7, 0, tz + 1.6), 2.8 + (tz_idx % 2) * 0.35, true)
		add_tree(Vector3(7.7, 0, tz), 2.9 + ((tz_idx + 1) % 2) * 0.3, true)
	for lz_idx in 5:
		var lz = -49.5 - lz_idx * 8.0
		add_lamp(Vector3(-5.85, 0, lz), lz_idx == 0 or lz_idx == 2)
		add_lamp(Vector3(5.85, 0, lz + 1.2), lz_idx == 0 or lz_idx == 1 or lz_idx == 4)

	# Halte / kios kecil di trotoar barat
	add_bus_stop(Vector3(-7.8, 0, -60.5))

	# Mobil LEGO terparkir (bisa dihancurkan)
	add_breakable(Vector3(-3.45, 0, -55.2), "car", Color("c62828"), 6, 3)
	add_breakable(Vector3(3.4, 0, -68.2), "car", Color("1565c0"), 6, 3)
	add_breakable(Vector3(-3.45, 0, -75.8), "car", Color("f9a825"), 6, 3)

	# Balkon utara menghadap laut + mercusuar
	Lego.solid(self, Vector3(0, 0.5, -87.5), Vector3(19.6, 1.0, 0.4), Color("9aa9b2"), true)
	Lego.brick(self, Vector3(0, 1.05, -87.5), Vector3(19.9, 0.16, 0.58), Color("ffca28"), false)
	for i in 12:
		var bx = -8.8 + i * 1.6
		Lego.brick(self, Vector3(bx, 0.78, -87.5), Vector3(0.26, 1.3, 0.62), Color("cfd8dc"), false)
		Lego.brick(self, Vector3(bx, 1.48, -87.5), Vector3(0.42, 0.18, 0.72), Color("e0a92a"), false)
	add_palm(Vector3(-8.8, 0, -85.6), 3.3, true)
	add_palm(Vector3(-1.6, 0, -86.2), 3.0, true)
	add_lighthouse(Vector3(7.0, 0, -84.0))
	add_sign("BOULEVARD UTARA", Vector3(-6.2, 3.3, -45.4), 0.55, Color("ffd54f"), 0.0, true)
	Lego.solid(self, Vector3(-6.2, 1.35, -45.4), Vector3(0.3, 2.7, 0.3), Color("263238"))
	Lego.solid(self, Vector3(-9.4, 1.35, -45.4), Vector3(0.3, 2.7, 0.3), Color("263238"))

	# Properti kecil & stud
	add_breakable(Vector3(6.4, 0, -52.5), "crate", Color("a1662f"), 2, 0)
	add_breakable(Vector3(-6.4, 0, -72.8), "barrel", Color("6d4c41"), 2, 0)
	add_breakable(Vector3(3.9, 0, -61.0), "pot", Color("d2691e"), 1, 1)
	for j in 12:
		var pz2 = -47.6 - j * 3.25
		add_stud(Vector3(-2.6 if j % 2 == 0 else 2.6, 0.5, pz2), "gold" if j % 4 == 0 else "silver")
	for j in 8:
		add_stud(Vector3(-7.0 + j * 2.0, 0.5, -86.0), "blue" if j == 3 else ("gold" if j % 3 == 0 else "silver"))

# =====================================================================
# HELPER DEKORASI & GAMEPLAY
# =====================================================================
func sph_globe(pos: Vector3, radius: float, color: Color) -> void:
	Lego.sph(self, pos, radius, color, true)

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
	cyl.top_radius = 0.34
	cyl.bottom_radius = 0.62
	cyl.height = height
	cyl.radial_segments = 16
	mi.mesh = cyl
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, 0.2)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 1.4
	mi.material_override = m
	mi.position = pos + Vector3(0, height / 2.0, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	beams.append(mi)
	return mi

func add_flower_bed(c: Vector3, width: float, depth: float, col: Color) -> void:
	Lego.brick(self, Vector3(c.x, 0.11, c.z), Vector3(width, 0.2, depth), Color("7b5e57"), false)
	Lego.brick(self, Vector3(c.x, 0.22, c.z), Vector3(width - 0.18, 0.08, depth - 0.18), Color("4e342e"), false)
	var n = max(2, int(width / 0.52))
	for i in n:
		for row in 2:
			var fx = c.x - width * 0.5 + (i + 0.5) * (width / n)
			var fz = c.z + (row - 0.5) * depth * 0.44 + sin(i * 2.3 + c.x * 1.7 + row) * 0.06
			var fh = 0.28 + (i + row) % 3 * 0.07
			Lego.brick(self, Vector3(fx, 0.22 + fh * 0.5, fz), Vector3(0.075, fh, 0.075), Color("2e7d32"), false)
			Lego.brick(self, Vector3(fx + 0.1, 0.28 + fh * 0.35, fz), Vector3(0.2, 0.07, 0.12), Color("43a047"), false)
			var fcol = col.lightened((i + row) % 2 * 0.14)
			Lego.sph(self, Vector3(fx, 0.24 + fh, fz), 0.16, fcol, false, Vector3(1.0, 0.6, 1.0))
			Lego.sph(self, Vector3(fx, 0.3 + fh, fz), 0.055, Color("fff176") if col != Color("ffeb3b") else Color("ff7043"), false)

func add_bush(pos: Vector3, color: Color) -> void:
	Lego.sph(self, pos + Vector3(0, 0.36, 0), 0.46, color, false, Vector3(1.15, 0.78, 1.05))
	Lego.sph(self, pos + Vector3(0.32, 0.28, 0.12), 0.34, color.lightened(0.08), false, Vector3(1.0, 0.78, 0.95))
	Lego.sph(self, pos + Vector3(-0.28, 0.26, -0.1), 0.32, color.darkened(0.08), false, Vector3(1.0, 0.72, 1.0))

func add_tree(pos: Vector3, h := 3.2, collide := false) -> void:
	# Batang & akar
	if collide:
		Lego.solid(self, pos + Vector3(0, h * 0.5, 0), Vector3(0.72, h, 0.72), Color("5d4037"), false)
	else:
		Lego.brick(self, pos + Vector3(0, h * 0.5, 0), Vector3(0.7, h, 0.7), Color("5d4037"), false)
		Lego.brick(self, pos + Vector3(0, h * 0.28, 0), Vector3(0.82, h * 0.5, 0.82), Color("6d4c41"), false)
	for a in 4:
		var ang = a * PI * 0.5 + 0.45 + pos.x * 0.13
		var root = Lego.brick(self, pos + Vector3(cos(ang) * 0.56, 0.2, sin(ang) * 0.56), Vector3(0.68, 0.42, 0.4), Color("4e342e"), false)
		root.rotation.y = -ang
		root.rotation.z = 0.16
	# Rimbun: gugusan daun bertingkat dengan 4 warna hijau
	var greens = [Color("2e7d32"), Color("388e3c"), Color("43a047"), Color("1b5e20")]
	var clusters = [
		[0.0, h + 0.95, 0.0, 2.9, 0.8, 2.6, 1],
		[1.05, h + 0.35, 0.25, 2.2, 0.78, 2.0, 0],
		[-1.0, h + 0.45, -0.2, 2.3, 0.8, 2.1, 2],
		[0.2, h + 0.55, 1.0, 2.0, 0.76, 2.0, 2],
		[-0.25, h + 0.5, -1.05, 2.1, 0.78, 2.0, 0],
		[0.55, h + 1.55, -0.45, 2.0, 0.74, 1.9, 2],
		[-0.6, h + 1.35, 0.55, 1.9, 0.72, 1.8, 1],
		[0.1, h + 1.9, 0.15, 1.65, 0.66, 1.6, 1],
	]
	var idx = 0
	for c in clusters:
		var leaf = Lego.brick(self, pos + Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5]), greens[int(c[6])].lightened((idx % 2) * 0.04), true)
		leaf.rotation.y = idx * 0.42 + pos.x * 0.07
		leaf.rotation.z = sin(idx * 1.7) * 0.05
		idx += 1
	# Aksen daun muda
	for k in 3:
		var ang2 = k * 2.1 + pos.z * 0.2
		Lego.brick(self, pos + Vector3(cos(ang2) * 1.45, h + 1.25 + k * 0.22, sin(ang2) * 1.45), Vector3(1.1, 0.28, 1.0), Color("66bb6a"), true).rotation.y = ang2

func add_palm(pos: Vector3, h := 3.2, collide := false) -> void:
	# Batang melengkung dari balok bertingkat
	var bend = 1.25
	if collide:
		Lego.solid(self, pos + Vector3(0, h * 0.5, 0), Vector3(0.5, h, 0.5), Color("8d6e63"), false)
	var top_x := 0.0
	for k in 5:
		var t = (k + 0.5) / 5.0
		var ox = bend * t * t
		top_x = bend
		var seg = Lego.brick(self, pos + Vector3(ox, h * t, 0), Vector3(0.52 - k * 0.03, h / 5.0 + 0.07, 0.52 - k * 0.03), Color("8d6e63") if k % 2 == 0 else Color("795548"), false)
		seg.rotation.z = -0.16 * t
		# Cincin batang palem
		Lego.brick(self, pos + Vector3(ox, h * t - h * 0.045, 0), Vector3(0.58 - k * 0.03, 0.09, 0.58 - k * 0.03), Color("6d4c41"), false).rotation.z = -0.16 * t
	var top = pos + Vector3(top_x, h + 0.12, 0)
	for a in 8:
		var ang = a * PI / 4.0 + pos.x * 0.2
		var col = Color("43a047") if a % 2 == 0 else Color("2e7d32")
		var inner = Lego.brick(self, top + Vector3(cos(ang) * 0.85, 0.12, sin(ang) * 0.85), Vector3(1.9, 0.13, 0.56), col, false)
		inner.rotation = Vector3(0, -ang, -0.26)
		var outer = Lego.brick(self, top + Vector3(cos(ang) * 2.1, -0.28, sin(ang) * 2.1), Vector3(1.9, 0.11, 0.44), col.lightened(0.12), false)
		outer.rotation = Vector3(0, -ang, -0.58)
	# Kelapa
	for a in 3:
		Lego.sph(self, top + Vector3(cos(a * 2.1) * 0.32, -0.2, sin(a * 2.1) * 0.32), 0.19, Color("6d4c41"), false, Vector3(1.0, 1.0, 1.0))

func add_rock(pos: Vector3, sx: float, sy: float, sz: float, collide := false, color := Color("78909c")) -> void:
	if collide:
		Lego.solid(self, pos + Vector3(0, sy * 0.42, 0), Vector3(sx * 0.86, sy * 0.86, sz * 0.86), color.darkened(0.06), false)
	Lego.brick(self, pos + Vector3(0, sy * 0.34, 0), Vector3(sx, sy * 0.68, sz), color.darkened(0.12), false)
	var b = Lego.brick(self, pos + Vector3(sx * 0.14, sy * 0.76, -sz * 0.08), Vector3(sx * 0.66, sy * 0.5, sz * 0.68), color, false)
	b.rotation.y = 0.35
	b.rotation.z = 0.06
	var c = Lego.brick(self, pos + Vector3(-sx * 0.28, sy * 0.6, sz * 0.18), Vector3(sx * 0.44, sy * 0.4, sz * 0.46), color.lightened(0.12), false)
	c.rotation.y = -0.28
	Lego.brick(self, pos + Vector3(-sx * 0.1, sy * 0.95, 0), Vector3(sx * 0.36, sy * 0.16, sz * 0.34), color.lightened(0.2), false).rotation.y = 0.2

# =====================================================================
# LAMPU, DEKORASI, DAN SET-PIECE KOTA
# =====================================================================
func add_light(pos: Vector3, color: Color, energy: float, light_range := 9.0) -> OmniLight3D:
	if _light_count >= 32:
		return null
	_light_count += 1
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
	# Tiang lampu taman klasik dengan lentera kaca menyala
	Lego.solid(self, pos + Vector3(0, 0.28, 0), Vector3(0.62, 0.56, 0.62), Color("37474f"), false)
	Lego.solid(self, pos + Vector3(0, 1.9, 0), Vector3(0.2, 3.0, 0.2), Color("263238"), false)
	Lego.brick(self, pos + Vector3(0, 0.62, 0), Vector3(0.4, 0.16, 0.4), Color("546e7a"), false)
	Lego.brick(self, pos + Vector3(0, 3.42, 0), Vector3(0.56, 0.14, 0.56), Color("37474f"), false)
	Lego.brick(self, pos + Vector3(0, 3.86, 0), Vector3(0.46, 0.74, 0.46), Color("fff3b0"), false, true)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Lego.brick(self, pos + Vector3(sx * 0.19, 3.86, sz * 0.19), Vector3(0.06, 0.78, 0.06), Color("263238"), false)
	Lego.brick(self, pos + Vector3(0, 4.32, 0), Vector3(0.66, 0.14, 0.66), Color("263238"), false, true)
	Lego.brick(self, pos + Vector3(0, 4.46, 0), Vector3(0.34, 0.16, 0.34), Color("37474f"), false)
	Lego.brick(self, pos + Vector3(0, 4.58, 0), Vector3(0.14, 0.14, 0.14), Color("ffca28"), false, true)
	if night_light:
		add_light(pos + Vector3(0, 3.86, 0), Color("ffb74d"), 1.6, 10.5)

func add_torch(pos: Vector3) -> void:
	Lego.solid(self, pos + Vector3(0, 0.9, 0), Vector3(0.25, 1.8, 0.25), Color("4e342e"), false)
	Lego.brick(self, pos + Vector3(0, 1.82, 0), Vector3(0.46, 0.16, 0.46), Color("263238"), false)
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

func add_fountain(pos: Vector3, radius := 1.4) -> void:
	# Air mancur bertingkat: kolam batu, air biru, pilar, dan cipratan
	Lego.cyl(self, pos + Vector3(0, 0.16, 0), radius * 1.12, 0.32, Color("7f8c8d"), false, Vector3.ZERO, -1.0, -1.0, 28)
	Lego.cyl(self, pos + Vector3(0, 0.36, 0), radius, 0.2, Color("9aa9b2"), false, Vector3.ZERO, -1.0, -1.0, 28)
	Lego.cyl(self, pos + Vector3(0, 0.47, 0), radius * 0.88, 0.05, Color("26c6da"), false, Vector3.ZERO, -1.0, -1.0, 28)
	var water = Lego.cyl(self, pos + Vector3(0, 0.5, 0), radius * 0.86, 0.04, Color("29b6f6"), false, Vector3.ZERO, -1.0, -1.0, 24)
	water.material_override = pond_mat
	Lego.cyl(self, pos + Vector3(0, 0.9, 0), 0.24, 1.0, Color("cfd8dc"), false, Vector3.ZERO, 0.2, 0.26, 16)
	Lego.cyl(self, pos + Vector3(0, 1.42, 0), 0.62, 0.12, Color("b0bec5"), false, Vector3.ZERO, 0.62, 0.5, 20)
	Lego.cyl(self, pos + Vector3(0, 1.5, 0), 0.52, 0.04, Color("4dd0e1"), false, Vector3.ZERO, 0.52, 0.52, 20).material_override = pond_mat
	Lego.cyl(self, pos + Vector3(0, 1.78, 0), 0.12, 0.5, Color("cfd8dc"), false, Vector3.ZERO, 0.07, 0.12, 12)
	Lego.sph(self, pos + Vector3(0, 2.08, 0), 0.17, Color("ffd54f"), true, Vector3(1, 1.25, 1))
	# Empat pancuran melengkung dari pilar tengah
	for a in 4:
		var ang = a * PI * 0.5 + 0.4
		var spout = Lego.brick(self, pos + Vector3(cos(ang) * 0.34, 1.52, sin(ang) * 0.34), Vector3(0.06, 0.06, 0.42), Color("e1f5fe"), false, true)
		spout.rotation.y = -ang
		spout.rotation.x = 0.25
		add_light(pos + Vector3(0, 1.2, 0), Color("4fc3f7"), 0.35, 4.0)
	var col = CollisionShape3D.new()
	var cs = CylinderShape3D.new()
	cs.radius = radius * 1.1
	cs.height = 0.5
	col.shape = cs
	col.position = pos + Vector3(0, 0.25, 0)
	add_child(col)

func add_stall(pos: Vector3, color: Color, stripe: Color, rot := 0.0) -> void:
	# Lapak pasar LEGO dengan tenda belang, meja, dan dagangan
	var root = Node3D.new()
	root.position = pos
	root.rotation.y = rot
	add_child(root)
	for sx in [-1.15, 1.15]:
		for sz in [-0.72, 0.72]:
			Lego.solid(root, Vector3(sx, 1.25, sz), Vector3(0.14, 2.5, 0.14), Color("5d4037"), false)
	Lego.brick(root, Vector3(0, 0.98, 0.62), Vector3(2.5, 0.78, 0.5), Color("8d6e63"), false)
	Lego.brick(root, Vector3(0, 1.36, 0.62), Vector3(2.7, 0.12, 0.62), Color("a1887f"), false)
	Lego.brick(root, Vector3(0, 0.6, 0.36), Vector3(2.3, 0.5, 0.1), color.darkened(0.15), false)
	for i in 7:
		var x = -1.2 + i * 0.4
		var aw = Lego.brick(root, Vector3(x, 2.62, 0.0), Vector3(0.4, 0.14, 2.1), color if i % 2 == 0 else stripe, false)
		aw.rotation.x = 0.16
		var val = Lego.brick(root, Vector3(x, 2.3, 0.95), Vector3(0.4, 0.38, 0.06), color if i % 2 == 0 else stripe, false)
		val.rotation.x = 0.16
	# Barang dagangan: buah & balok warna di atas meja
	var goods = [Color("e53935"), Color("43a047"), Color("ffb300"), Color("8e24aa"), Color("29b6f6"), Color("ff7043")]
	for k in 6:
		var gx = -0.95 + (k % 3) * 0.62
		var gz = 0.48 + (k / 3) * 0.32
		Lego.brick(root, Vector3(gx, 1.5, gz), Vector3(0.36, 0.2, 0.3), goods[k], false)
		Lego.sph(root, Vector3(gx, 1.68, gz), 0.13, goods[(k + 2) % 6].lightened(0.1), false, Vector3(1, 0.85, 1))
	var lantern = Lego.brick(root, Vector3(0.9, 2.1, -0.8), Vector3(0.22, 0.34, 0.22), Color("ffe082"), false, true)
	lantern.name = "flame"
	add_light(pos + Vector3(0, 2.0, 0.3), Color("ffcc80"), 0.7, 5.5)

func add_gazebo(pos: Vector3) -> void:
	# Gazebo taman: lantai batu, enam pilar putih, atap kerucut hijau beraksen emas
	Lego.cyl(self, pos + Vector3(0, 0.12, 0), 2.45, 0.24, Color("b0a28c"), false, Vector3.ZERO, -1.0, -1.0, 24)
	Lego.cyl(self, pos + Vector3(0, 0.3, 0), 2.2, 0.12, Color("c9b99f"), false, Vector3.ZERO, -1.0, -1.0, 24)
	for a in 6:
		var ang = a * TAU / 6.0
		Lego.solid(self, pos + Vector3(cos(ang) * 2.02, 1.75, sin(ang) * 2.02), Vector3(0.26, 2.9, 0.26), Color("eceff1"), false)
		Lego.brick(self, pos + Vector3(cos(ang) * 2.02, 0.46, sin(ang) * 2.02), Vector3(0.4, 0.24, 0.4), Color("90a4ae"), false)
	Lego.cyl(self, pos + Vector3(0, 3.25, 0), 2.52, 0.22, Color("eceff1"), false, Vector3.ZERO, -1.0, -1.0, 24)
	Lego.cyl(self, pos + Vector3(0, 3.78, 0), 2.78, 0.86, Color("2e7d32"), false, Vector3.ZERO, 0.18, 2.78, 24)
	Lego.cyl(self, pos + Vector3(0, 4.26, 0), 0.62, 0.14, Color("ffca28"), false, Vector3.ZERO, 0.5, 0.62, 16)
	Lego.sph(self, pos + Vector3(0, 4.56, 0), 0.26, Color("ffd54f"), true)
	Lego.brick(self, pos + Vector3(0, 4.78, 0), Vector3(0.12, 0.3, 0.12), Color("ffca28"), false)
	# Bangku dalam gazebo
	for a in 3:
		var ang2 = a * TAU / 3.0 + 0.5
		var bench = Lego.brick(self, pos + Vector3(cos(ang2) * 1.35, 0.66, sin(ang2) * 1.35), Vector3(1.5, 0.16, 0.48), Color("8d6e63"), false)
		bench.rotation.y = -ang2 + PI * 0.5
	var lan = Lego.brick(self, pos + Vector3(0, 3.68, 0), Vector3(0.6, 0.34, 0.6), Color("fff3b0"), false, true)
	lan.name = "flame"
	add_light(pos + Vector3(0, 3.4, 0), Color("ffd180"), 0.9, 7.0)

func add_pond(pos: Vector3, radius := 2.6) -> void:
	# Kolam taman: bibir batu, air tenang, teratai, dan batu hias
	for a in 14:
		var ang = a * TAU / 14.0
		var r = radius + 0.12
		var rock = Lego.brick(self, pos + Vector3(cos(ang) * r, 0.16, sin(ang) * r), Vector3(0.86, 0.38, 0.6), Color("90a4ae") if a % 2 == 0 else Color("78909c"), false)
		rock.rotation.y = -ang
		rock.rotation.z = sin(a * 1.7) * 0.08
	Lego.cyl(self, pos + Vector3(0, 0.2, 0), radius, 0.16, Color("546e7a"), false, Vector3.ZERO, -1.0, -1.0, 28)
	Lego.cyl(self, pos + Vector3(0, 0.26, 0), radius - 0.35, 0.1, Color("26c6da"), false, Vector3.ZERO, -1.0, -1.0, 28)
	var water = Lego.cyl(self, pos + Vector3(0, 0.33, 0), radius - 0.36, 0.04, Color("29b6f6"), false, Vector3.ZERO, -1.0, -1.0, 24)
	water.material_override = pond_mat
	for k in 5:
		var ang2 = k * 1.33 + pos.x
		var lr = radius * (0.35 + 0.09 * (k % 3))
		Lego.cyl(self, pos + Vector3(cos(ang2) * lr, 0.37, sin(ang2) * lr), 0.3, 0.025, Color("43a047") if k % 2 == 0 else Color("2e7d32"), false, Vector3.ZERO, -1.0, -1.0, 12)
		if k % 2 == 0:
			Lego.sph(self, pos + Vector3(cos(ang2) * lr + 0.06, 0.44, sin(ang2) * lr), 0.12, Color("f8bbd0"), false, Vector3(1, 0.8, 1))

func add_bus_stop(pos: Vector3) -> void:
	# Halte LEGO: atap datar, panel kaca, papan rute, dan bangku
	for sx in [-1.6, 1.6]:
		for sz in [-0.8, 0.8]:
			Lego.solid(self, pos + Vector3(sx, 1.4, sz), Vector3(0.16, 2.8, 0.16), Color("37474f"), false)
	Lego.brick(self, pos + Vector3(0, 2.9, 0), Vector3(4.1, 0.2, 2.3), Color("263238"), false)
	Lego.brick(self, pos + Vector3(0, 3.06, 0), Vector3(3.6, 0.12, 1.8), Color("ffca28"), false, true)
	Lego.brick(self, pos + Vector3(0, 1.5, -0.84), Vector3(3.2, 2.1, 0.08), Color("81d4fa"), false, true).name = "glass"
	Lego.brick(self, pos + Vector3(-1.64, 1.5, 0), Vector3(0.08, 2.1, 1.5), Color("81d4fa"), false, true)
	Lego.brick(self, pos + Vector3(0, 0.62, -0.42), Vector3(2.8, 0.14, 0.62), Color("8d6e63"), false)
	for sx in [-1.2, 1.2]:
		Lego.brick(self, pos + Vector3(sx, 0.32, -0.42), Vector3(0.18, 0.6, 0.5), Color("263238"), false)
	# Papan rute menyala
	Lego.brick(self, pos + Vector3(-1.95, 1.9, 0.84), Vector3(0.14, 2.0, 0.14), Color("263238"), false)
	Lego.brick(self, pos + Vector3(-1.95, 2.55, 0.84), Vector3(0.7, 0.86, 0.12), Color("fdd835"), false, true)
	Lego.brick(self, pos + Vector3(-1.95, 2.55, 0.77), Vector3(0.5, 0.62, 0.05), Color("263238"), false)
	add_light(pos + Vector3(0, 2.5, 0), Color("ffe082"), 0.6, 5.0)

func add_lighthouse(pos: Vector3) -> void:
	# Mercusuar LEGO bergaris merah-putih dengan lampu berputar
	var body = CylinderShape3D.new()
	body.radius = 1.5
	body.height = 11.0
	var col = CollisionShape3D.new()
	col.shape = body
	col.position = pos + Vector3(0, 5.5, 0)
	add_child(col)
	Lego.cyl(self, pos + Vector3(0, 0.35, 0), 2.3, 0.7, Color("78909c"), false, Vector3.ZERO, -1.0, -1.0, 20)
	for k in 6:
		var r0 = 1.72 - k * 0.1
		var r1 = 1.6 - k * 0.1
		var seg = Lego.cyl(self, pos + Vector3(0, 1.0 + k * 1.5, 0), r0, 1.5, Color("f5f5f5") if k % 2 == 0 else Color("c62828"), false, Vector3.ZERO, r1, r0, 20)
		if k == 2:
			for a in 4:
				var ang = a * PI * 0.5 + 0.3
				Lego.brick(self, pos + Vector3(cos(ang) * (r0 - 0.06), 4.6, sin(ang) * (r0 - 0.06)), Vector3(0.3, 0.5, 0.12), Color("263238"), false).rotation.y = -ang + PI * 0.5
	Lego.cyl(self, pos + Vector3(0, 10.3, 0), 2.0, 0.34, Color("263238"), false, Vector3.ZERO, -1.0, -1.0, 20)
	for a in 8:
		var ang2 = a * TAU / 8.0
		Lego.brick(self, pos + Vector3(cos(ang2) * 1.72, 10.8, sin(ang2) * 1.72), Vector3(0.1, 0.8, 0.1), Color("263238"), false)
	Lego.cyl(self, pos + Vector3(0, 11.3, 0), 1.35, 1.3, Color("fff59d"), false, Vector3.ZERO, -1.0, -1.0, 16).name = "lantern"
	Lego.cyl(self, pos + Vector3(0, 12.85, 0), 1.7, 1.5, Color("c62828"), false, Vector3.ZERO, 0.15, 1.7, 16)
	Lego.sph(self, pos + Vector3(0, 13.75, 0), 0.32, Color("ffd54f"), true)
	var beam_a = Lego.brick(self, pos + Vector3(0, 11.3, 0), Vector3(0.34, 0.34, 9.0), Color("fff59d"), false, true)
	beam_a.set_meta("speed", 0.6)
	spinners.append(beam_a)
	add_light(pos + Vector3(0, 11.3, 0), Color("fff59d"), 2.2, 16.0)

func add_sign(text: String, pos: Vector3, height: float, color: Color, rot_y := 0.0, board := true) -> void:
	var holder = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	add_child(holder)
	if board:
		var wdt = height * (float(text.length()) * 0.72 + 0.9)
		var b = Lego.brick(holder, Vector3.ZERO, Vector3(wdt, height * 1.5, 0.16), Color("11151f"), false)
		b.name = "board"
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
		var ang = i * PI / 4.0
		Lego.brick(marker, Vector3(cos(ang) * 1.15, 0.3 + (i % 2) * 0.3, sin(ang) * 1.15), Vector3(0.58, 0.56, 0.58), cols[i % 4], true)
	Lego.brick(marker, Vector3(0, 0.07, 0), Vector3(3.2, 0.14, 3.2), Color("ffffff"), true, true)
	for k in 3:
		var ang2 = k * TAU / 3.0 + 0.3
		var ar = Lego.brick(marker, Vector3(cos(ang2) * 0.6, 1.5, sin(ang2) * 0.6), Vector3(0.24, 0.24, 0.24), Color("ffd54f"), false, true)
		ar.set_meta("speed", 1.8 + k * 0.4)
		spinners.append(ar)
	var beam = add_beam(pos + Vector3(0, 0.1, 0), Color("ffd54f"), 3.6)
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
		Lego.cyl(root, Vector3(0, -0.6, 0), 0.7, 0.24, Color("8d6e63"), false, Vector3.ZERO, -1.0, -1.0, 16)
		Lego.cyl(root, Vector3(0, -0.4, 0), 0.56, 0.2, gold, false, Vector3.ZERO, -1.0, -1.0, 16)
		Lego.brick(root, Vector3(0, 0.02, 0), Vector3(0.76, 0.62, 0.5), Color("ffca28"), false, true)
		Lego.brick(root, Vector3(0, 0.02, 0.26), Vector3(0.42, 0.3, 0.1), Color("ffb300"), false, true)
		for side in [-1.0, 1.0]:
			Lego.brick(root, Vector3(side * 0.5, 0.16, 0), Vector3(0.24, 0.48, 0.3), gold, false, true)
			Lego.brick(root, Vector3(side * 0.5, 0.46, 0), Vector3(0.36, 0.14, 0.4), Color("c62828"), false, true)
			Lego.cyl(root, Vector3(side * 0.5, 0.72, 0), 0.14, 0.24, gold, false, Vector3.ZERO, 0.04, 0.16, 10)
			Lego.brick(root, Vector3(side * 0.15, 0.72, 0.2), Vector3(0.13, 0.1, 0.1), Color("4e342e"), false)
			Lego.brick(root, Vector3(side * 0.15, 0.72, 0.25), Vector3(0.05, 0.05, 0.04), Color("fff176"), false, true)
		Lego.sph(root, Vector3(0, 0.68, 0), 0.36, Color("ffd54f"), true, Vector3(0.95, 1.0, 0.8))
		Lego.brick(root, Vector3(0, 0.6, 0.27), Vector3(0.3, 0.08, 0.14), gold, false, true)
		Lego.brick(root, Vector3(0, 0.19, 0.27), Vector3(0.2, 0.06, 0.06), Color("6d4c41"), false)
		Lego.sph(root, Vector3(0, 1.08, 0), 0.18, Color("c62828"), false, Vector3(1.1, 0.8, 1.1))
	elif kind == "diamond":
		for k in 3:
			var shard = Lego.prism(root, Vector3((k - 1) * 0.42, 0.15 - absf(k - 1) * 0.1, (k % 2) * 0.18 - 0.08), Vector3(0.6, 1.0 - absf(k - 1) * 0.25, 0.6), Color("4dd0e1") if k == 1 else Color("26c6da"), true, Vector3(PI, k * 0.6, 0))
			shard.name = "gem"
		Lego.cyl(root, Vector3(0, -0.55, 0), 0.72, 0.26, Color("b0bec5"), false, Vector3.ZERO, -1.0, -1.0, 16)
		Lego.cyl(root, Vector3(0, -0.58, 0), 0.42, 0.35, Color("ffd54f"), false, Vector3.ZERO, -1.0, -1.0, 14)
		for k in 5:
			var a = k * TAU / 5.0
			Lego.cyl(root, Vector3(cos(a) * 0.52, -0.42, sin(a) * 0.52), 0.1, 0.1, Color("e0f7fa"), true, Vector3.ZERO, 0.05, 0.1, 8)
	else:
		# Topeng Kuno: wajah emas, mata ungu menyala, hiasan bulu merah
		Lego.brick(root, Vector3(0, 0.12, 0), Vector3(0.96, 0.68, 0.42), Color("ffb300"), false, true)
		Lego.brick(root, Vector3(0, 0.16, 0.24), Vector3(0.64, 0.42, 0.1), Color("ffd54f"), false, true)
		for side in [-1.0, 1.0]:
			Lego.brick(root, Vector3(side * 0.19, 0.26, 0.3), Vector3(0.2, 0.13, 0.06), Color("6a1b9a"), false, true)
			Lego.brick(root, Vector3(side * 0.19, 0.26, 0.335), Vector3(0.09, 0.09, 0.03), Color("e1bee7"), false, true)
			var brow = Lego.brick(root, Vector3(side * 0.2, 0.4, 0.31), Vector3(0.3, 0.09, 0.06), Color("e65100"), false, true)
			brow.rotation.z = side * 0.28
			Lego.brick(root, Vector3(side * 0.5, 0.2, 0), Vector3(0.16, 0.56, 0.46), Color("c62828"), false)
			Lego.brick(root, Vector3(side * 0.6, 0.48, 0), Vector3(0.14, 0.4, 0.3), Color("43a047"), false)
			Lego.cyl(root, Vector3(side * 0.56, 0.82, 0), 0.1, 0.46, Color("e53935"), false, Vector3(0, 0, side * 0.35), 0.02, 0.14, 8)
		Lego.brick(root, Vector3(0, -0.02, 0.32), Vector3(0.17, 0.3, 0.08), Color("e65100"), false, true)
		Lego.brick(root, Vector3(0, -0.24, 0.28), Vector3(0.38, 0.12, 0.08), Color("d32f2f"), false, true)
		Lego.brick(root, Vector3(0, -0.4, 0.1), Vector3(0.66, 0.18, 0.34), Color("e65100"), false, true)
		Lego.cyl(root, Vector3(0, 0.58, 0), 0.36, 0.16, Color("6a1b9a"), false, Vector3.ZERO, -1.0, -1.0, 14)
		for k in 3:
			Lego.sph(root, Vector3((k - 1) * 0.26, 0.7, 0.08), 0.09, Color("4dd0e1"), true)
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
	Lego.brick(root, Vector3(0, 0.74, -0.66), Vector3(0.42, 0.3, 0.05), Color("ffd54f"), false, true)

func _break_bench(root: Node3D, color: Color) -> void:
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
	Lego.cyl(root, Vector3(0, 0.12, 0), 0.36, 0.24, color.darkened(0.22), false, Vector3.ZERO, 0.3, 0.36, 14)
	Lego.cyl(root, Vector3(0, 0.42, 0), 0.44, 0.46, color, false, Vector3.ZERO, 0.46, 0.36, 14)
	Lego.cyl(root, Vector3(0, 0.68, 0), 0.52, 0.14, color.lightened(0.14), false, Vector3.ZERO, 0.5, 0.52, 14)
	Lego.cyl(root, Vector3(0, 0.76, 0), 0.42, 0.06, Color("4e342e"), false, Vector3.ZERO, -1.0, -1.0, 14)
	Lego.brick(root, Vector3(0, 1.06, 0), Vector3(0.12, 0.36, 0.12), Color("2e7d32"), false)
	for a in 4:
		var ang = a * PI * 0.5 + 0.4
		var leaf = Lego.brick(root, Vector3(cos(ang) * 0.28, 1.2, sin(ang) * 0.28), Vector3(0.44, 0.1, 0.26), Color("43a047").lightened((a % 2) * 0.1), false)
		leaf.rotation.y = -ang
		leaf.rotation.z = -0.2
	Lego.sph(root, Vector3(0, 1.42, 0), 0.2, [Color("f06292"), Color("ffeb3b"), Color("ba68c8")][int(abs(root.position.x * 3.0)) % 3], false)

func _break_barrel(root: Node3D, color: Color) -> void:
	for i in 3:
		var w = [0.78, 0.92, 0.78][i]
		Lego.brick(root, Vector3(0, 0.27 + i * 0.32, 0), Vector3(w, 0.32, w), color.lightened(0.06 if i == 1 else 0.0), i == 2)
	for y in [0.3, 0.86]:
		Lego.brick(root, Vector3(0, y, 0), Vector3(0.98, 0.1, 0.98), Color("37474f"), false)
		for sx in [-0.46, 0.46]:
			Lego.brick(root, Vector3(sx, y, 0), Vector3(0.06, 0.12, 0.52), Color("546e7a"), false)
		for sz in [-0.46, 0.46]:
			Lego.brick(root, Vector3(0, y, sz), Vector3(0.52, 0.12, 0.06), Color("546e7a"), false)
	Lego.cyl(root, Vector3(0, 1.0, 0), 0.36, 0.08, Color("4e342e"), false, Vector3.ZERO, -1.0, -1.0, 12)
	Lego.brick(root, Vector3(0, 1.06, 0), Vector3(0.16, 0.08, 0.34), Color("263238"), false)

func _break_car(root: Node3D, color: Color) -> void:
	Lego.brick(root, Vector3(0, 0.55, 0), Vector3(1.85, 0.42, 3.5), color, false)
	Lego.brick(root, Vector3(0, 0.8, 1.05), Vector3(1.72, 0.22, 1.25), color.lightened(0.05), false)
	Lego.brick(root, Vector3(0, 0.8, -1.25), Vector3(1.72, 0.22, 0.92), color.lightened(0.05), false)
	Lego.brick(root, Vector3(0, 1.2, -0.18), Vector3(1.56, 0.62, 1.65), color.darkened(0.08), true)
	Lego.brick(root, Vector3(0, 1.56, -0.18), Vector3(1.6, 0.14, 1.7), color.lightened(0.16), true)
	Lego.brick(root, Vector3(0, 1.25, 0.66), Vector3(1.28, 0.38, 0.06), Color("81d4fa"), false, true)
	Lego.brick(root, Vector3(0, 1.25, -1.02), Vector3(1.28, 0.38, 0.06), Color("4fc3f7"), false, true)
	for sx in [-0.8, 0.8]:
		Lego.brick(root, Vector3(sx, 1.26, -0.18), Vector3(0.06, 0.36, 1.28), Color("81d4fa"), false, true)
		Lego.brick(root, Vector3(sx, 0.95, 0.05), Vector3(0.08, 0.08, 0.3), color.lightened(0.25), false)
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
	tc.radial_segments = 18
	tire.mesh = tc
	tire.material_override = Lego.mat(Color("212121"))
	tire.position = pos
	tire.rotation.z = PI / 2.0
	root.add_child(tire)
	var hub = MeshInstance3D.new()
	var hc = CylinderMesh.new()
	hc.top_radius = 0.2
	hc.bottom_radius = 0.2
	hc.height = 0.335
	hc.radial_segments = 12
	hub.mesh = hc
	hub.material_override = Lego.metal(Color("b0bec5"))
	hub.position = pos
	hub.rotation.z = PI / 2.0
	root.add_child(hub)

func _break_statue(root: Node3D, color: Color) -> void:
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
	for d in 4:
		var holder = Node3D.new()
		holder.rotation.y = d * PI * 0.5
		root.add_child(holder)
		Lego.brick(holder, Vector3(0, 1.22, 1.06), Vector3(0.86, 0.86, 0.08), Color("6a1b9a"), false, true)
		Lego.brick(holder, Vector3(0, 1.22, 1.11), Vector3(0.44, 0.44, 0.06), Color("ffd54f"), false, true)
		for ex in [-0.4, 0.4]:
			Lego.brick(holder, Vector3(ex, 1.22, 1.09), Vector3(0.18, 0.66, 0.08), color.lightened(0.26), false)
	Lego.brick(root, Vector3(0, 0.92, -1.06), Vector3(0.5, 0.5, 0.12), Color("fff176"), false, true)
	Lego.brick(root, Vector3(0, 0.92, -1.13), Vector3(0.14, 0.32, 0.06), Color("4e342e"), false)

# =====================================================================
# INFO ZONA UNTUK HUD / STAGE
# =====================================================================
func zone_name(pos: Vector3) -> String:
	if pos.x < -10.0:
		if pos.x < -48.0:
			return "Lembah Kuno"
		if pos.z < -3.0:
			return "Kuil Kuno di Rimba"
		return "Rimba Tropis"
	if pos.x > 10.0:
		if pos.z > 26.0:
			return "Dermaga & Kapal Kargo"
		if pos.z > -8.0:
			return "Distrik Neon"
		if pos.z < -58.0:
			return "Boulevard Kota"
		return "Kota Malam"
	if pos.z < -12.0:
		if pos.z < -44.0:
			return "Boulevard Utara"
		return "Taman Kota"
	return "Alun-Alun LEGO"
