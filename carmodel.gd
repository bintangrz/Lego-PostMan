extends RefCounted
## Model mobil buggy halus (bodi melengkung, ban bulat, rangka pipa, pengemudi berhelm).

const Batch = preload("res://batch.gd")
static var cache := {}

static func mat(color: Color, metallic := 0.0, rough := 0.6, glow := false) -> StandardMaterial3D:
	var key = [color, metallic, rough, glow]
	if not cache.has(key):
		var m = StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = metallic
		m.roughness = rough
		if glow:
			m.emission_enabled = true
			m.emission = color
		cache[key] = m
	return cache[key]

static func _put(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func ball(parent: Node3D, pos: Vector3, scl: Vector3, material: Material, seg := 10) -> void:
	var s = SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = seg
	s.rings = seg / 2
	_put(parent, s, material, pos, Vector3.ZERO, scl)

static func tube(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material, end := -1.0) -> void:
	var c = CylinderMesh.new()
	c.top_radius = radius if end < 0.0 else end
	c.bottom_radius = radius
	c.height = a.distance_to(b)
	c.radial_segments = 12 if radius >= 0.2 else 7
	c.rings = 1
	var mi = _put(parent, c, material, (a + b) / 2)
	var up := (b - a).normalized()
	var axis := Vector3.UP.cross(up)
	if axis.length() > 0.001:
		mi.basis = Basis(axis.normalized(), Vector3.UP.angle_to(up))

# Bodi: irisan-irisan membulat (z, setengah lebar, bawah, atas) yang disambung halus
static func loft(parent: Node3D, sections: Array, material: Material) -> void:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	const N := 24
	var rings := []
	for s in sections:
		var ring := []
		for k in N:
			var a := TAU * k / N
			var cx := signf(cos(a)) * pow(absf(cos(a)), 0.55)
			var cy := signf(sin(a)) * pow(absf(sin(a)), 0.55)
			ring.append(Vector3(cx * s[1], (s[2] + s[3]) / 2 + cy * (s[3] - s[2]) / 2, s[0]))
		rings.append(ring)
	for i in rings.size() - 1:
		for k in N:
			var j := (k + 1) % N
			for v in [rings[i][k], rings[i + 1][k], rings[i + 1][j], rings[i][k], rings[i + 1][j], rings[i][j]]:
				st.add_vertex(v)
	for end in [0, rings.size() - 1]:
		var centre := Vector3(0, (sections[end][2] + sections[end][3]) / 2, sections[end][0])
		for k in N:
			var j := (k + 1) % N
			var tri = [centre, rings[end][k], rings[end][j]] if end == 0 else [centre, rings[end][j], rings[end][k]]
			st.set_smooth_group(1)
			for v in tri:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	_put(parent, st.commit(), material, Vector3.ZERO)

static func wheel(rim: Color) -> Node3D:
	var w = Node3D.new()
	var tire = TorusMesh.new()
	tire.inner_radius = 0.26
	tire.outer_radius = 0.54
	tire.rings = 32
	tire.ring_segments = 14
	var side := Vector3(0, 0, PI / 2)
	_put(w, tire, mat(Color("17181c"), 0.0, 0.85), Vector3.ZERO, side, Vector3(1, 1.5, 1))
	var disc = CylinderMesh.new()
	disc.top_radius = 0.29
	disc.bottom_radius = 0.29
	disc.height = 0.3
	disc.radial_segments = 24
	_put(w, disc, mat(rim, 0.8, 0.25), Vector3.ZERO, side)
	for k in 5:
		var a := TAU * k / 5.0
		for x in [-0.17, 0.17]:
			tube(w, Vector3(x, 0, 0), Vector3(x, cos(a) * 0.27, sin(a) * 0.27), 0.04, mat(Color("eceff1"), 0.9, 0.2))
	for k in 16:  # kembang ban
		var a := TAU * k / 16.0
		tube(w, Vector3(-0.16, cos(a) * 0.53, sin(a) * 0.53), Vector3(0.16, cos(a) * 0.53, sin(a) * 0.53), 0.035, mat(Color("101114"), 0.0, 0.9))
	Batch.merge(w, 0.0)
	return w

static func arch(p: Node3D, x: float, z: float, y: float, r: float, thick: float, material: Material) -> void:
	for k in 6:  # spatbor melengkung di atas roda
		var a := -1.25 + k * 0.417
		var b := a + 0.417
		tube(p, Vector3(x, y + cos(a) * r, z + sin(a) * r), Vector3(x, y + cos(b) * r, z + sin(b) * r), thick, material)

static func driver(p: Node3D, at: Vector3, suit: Material, helmet: Color) -> void:
	ball(p, at + Vector3(0, 0, -0.05), Vector3(0.58, 0.7, 0.42), suit, 14)
	ball(p, at + Vector3(0, 0.48, 0), Vector3(0.52, 0.5, 0.54), mat(helmet, 0.3, 0.15), 18)
	ball(p, at + Vector3(0, 0.48, 0.21), Vector3(0.4, 0.18, 0.18), mat(Color("102a43"), 0.9, 0.08))

static func lamps(p: Vector3, parent: Node3D, color := Color("fff8c4")) -> void:
	for x in [-1.0, 1.0]:
		ball(parent, Vector3(x * p.x, p.y, p.z), Vector3(0.26, 0.2, 0.14), mat(color, 0.0, 0.2, true))

static func loft_side(p: Node3D, x: float, back: float, front: float, material: Material) -> void:
	var door := Node3D.new()
	door.position.x = x
	p.add_child(door)
	loft(door, [[back, 0.04, 0.5, 0.98], [front, 0.04, 0.5, 0.98]], material)

static func maf(k: int) -> float:  # duri makin turun ke arah ekor
	return maxf(0.0, k - 3) * 0.12

## Mengisi "body" dan mengembalikan daftar roda
static func build(body: Node3D, kind: int, color: Color) -> Array:
	var shell = Node3D.new()
	body.add_child(shell)
	var paint := mat(color, 0.45, 0.2)
	var dark := mat(Color("20242b"), 0.3, 0.5)
	var chrome := mat(Color("cfd8dc"), 0.95, 0.18)
	var glass := mat(Color("17324d"), 0.9, 0.06)
	var white := mat(Color("fafafa"), 0.3, 0.25)
	var red := mat(Color("ff1744"), 0.0, 0.2, true)
	var suit := mat(color.lightened(0.55), 0.0, 0.6)
	# [x, z, besar roda, lebar roda]
	var spec := []
	match kind:
		0:  # Banteng: mobil otot, kap panjang dengan mesin menonjol
			loft(shell, [[-1.8, 0.72, 0.5, 1.02], [-1.5, 0.86, 0.38, 1.1], [0.0, 0.82, 0.36, 1.02], [1.5, 0.84, 0.38, 0.96], [1.9, 0.72, 0.45, 0.82]], paint)
			loft(shell, [[-1.15, 0.6, 0.95, 1.2], [-0.85, 0.66, 0.95, 1.55], [-0.15, 0.62, 0.95, 1.55], [0.25, 0.56, 0.95, 1.05]], glass)
			loft(shell, [[-0.95, 0.58, 1.48, 1.62], [-0.15, 0.55, 1.48, 1.62]], paint)
			loft(shell, [[0.55, 0.34, 0.95, 1.25], [1.15, 0.34, 0.95, 1.25]], chrome)  # blower
			for z in [0.65, 0.85, 1.05]:
				tube(shell, Vector3(-0.22, 1.33, z), Vector3(0.22, 1.33, z), 0.09, dark)
			for x in [-0.22, 0.22]:  # garis balap
				tube(shell, Vector3(x, 1.0, 1.2), Vector3(x, 0.9, 1.82), 0.07, white)
				tube(shell, Vector3(x, 1.61, -0.9), Vector3(x, 1.61, -0.2), 0.07, white)
			for x in [-0.9, 0.9]:
				tube(shell, Vector3(x, 0.45, -0.7), Vector3(x, 0.45, 0.7), 0.11, chrome)
				arch(shell, x, 1.25, 0.55, 0.66, 0.11, paint)
				arch(shell, x, -1.15, 0.7, 0.8, 0.14, paint)
			loft(shell, [[-1.85, 0.86, 1.12, 1.26], [-1.55, 0.86, 1.12, 1.2]], paint)
			lamps(Vector3(0.45, 0.7, 1.9), shell)
			lamps(Vector3(0.5, 0.85, -1.8), shell, Color("ff1744"))
			spec = [[0.98, 1.25, 0.95, 1.0], [1.04, -1.15, 1.25, 1.35]]
		1:  # Kancil: buggy rangka pipa
			loft(shell, [[-1.5, 0.5, 0.55, 0.9], [-0.7, 0.66, 0.42, 1.0], [0.6, 0.62, 0.42, 0.92], [1.65, 0.3, 0.55, 0.75]], paint)
			for x in [-1.0, 1.0]:
				var side: float = x * 0.62
				tube(shell, Vector3(side, 0.9, 0.55), Vector3(side * 0.85, 1.95, 0.05), 0.08, dark)
				tube(shell, Vector3(side * 0.85, 1.95, 0.05), Vector3(side * 0.85, 1.95, -0.75), 0.08, dark)
				tube(shell, Vector3(side * 0.85, 1.95, -0.75), Vector3(side, 0.9, -1.45), 0.08, dark)
				for z in [1.15, -1.1]:
					arch(shell, x * 1.0, z, 0.6, 0.72, 0.11, paint)
					tube(shell, Vector3(x * 0.4, 0.6, z * 0.85), Vector3(x * 0.95, 0.6, z), 0.08, chrome)
				ball(shell, Vector3(x * 0.3, 2.08, 0.05), Vector3.ONE * 0.24, mat(Color("fff8c4"), 0.0, 0.2, true))
			for z in [0.05, -0.75]:
				tube(shell, Vector3(-0.53, 1.95, z), Vector3(0.53, 1.95, z), 0.08, dark)
			driver(shell, Vector3(0, 1.15, -0.3), suit, Color("fafafa"))
			ball(shell, Vector3(0, 1.0, -1.65), Vector3(0.9, 0.9, 0.35), dark)  # ban serep
			lamps(Vector3(0.25, 0.72, 1.66), shell)
			spec = [[1.05, 1.15, 1.05, 1.0], [1.05, -1.1, 1.15, 1.2]]
		2:  # Badak: truk monster, roda raksasa
			loft(shell, [[-1.75, 0.82, 1.35, 1.95], [-0.5, 0.82, 1.35, 1.95]], paint)  # bak
			loft(shell, [[-0.5, 0.86, 1.35, 2.05], [0.8, 0.86, 1.35, 2.05], [1.7, 0.8, 1.4, 1.9]], paint)
			loft(shell, [[-0.45, 0.72, 2.0, 2.75], [0.45, 0.72, 2.0, 2.75], [0.85, 0.66, 2.0, 2.15]], glass)
			loft(shell, [[-0.55, 0.76, 2.68, 2.88], [0.5, 0.76, 2.68, 2.88]], paint)
			loft(shell, [[-1.5, 0.4, 0.85, 1.4], [1.5, 0.4, 0.85, 1.4]], dark)
			for x in [-0.6, -0.2, 0.2, 0.6]:
				ball(shell, Vector3(x, 2.97, 0.3), Vector3.ONE * 0.24, mat(Color("fff8c4"), 0.0, 0.2, true))
			for x in [-0.75, 0.75]:
				tube(shell, Vector3(x, 1.2, 1.9), Vector3(x, 1.95, 1.95), 0.09, chrome)
				tube(shell, Vector3(x, 1.9, -0.55), Vector3(x, 2.8, -0.55), 0.1, chrome)  # knalpot tegak
				for z in [1.2, -1.2]:
					tube(shell, Vector3(x * 0.45, 1.3, z * 0.6), Vector3(x * 1.4, 0.82, z), 0.1, red)  # per
			for y in [1.25, 1.55, 1.85]:
				tube(shell, Vector3(-0.8, y, 1.93), Vector3(0.8, y, 1.93), 0.08, chrome)
			lamps(Vector3(0.6, 1.72, 1.72), shell)
			lamps(Vector3(0.6, 1.6, -1.77), shell, Color("ff1744"))
			spec = [[1.2, 1.25, 1.5, 1.4], [1.2, -1.2, 1.5, 1.4]]
		3:  # Elang: formula, roda terbuka dan sayap depan belakang
			loft(shell, [[-1.6, 0.3, 0.4, 0.9], [-0.9, 0.42, 0.34, 1.0], [0.0, 0.4, 0.34, 0.8], [1.2, 0.22, 0.38, 0.65], [2.15, 0.08, 0.4, 0.52]], paint)
			for x in [-0.6, 0.6]:  # ponton samping
				var sec := [[-1.0, 0.18, 0.34, 0.7], [-0.4, 0.26, 0.34, 0.82], [0.55, 0.2, 0.34, 0.7]]
				var pod := Node3D.new()
				pod.position.x = x
				shell.add_child(pod)
				loft(pod, sec, paint)
			loft(shell, [[1.85, 1.15, 0.28, 0.38], [2.25, 1.1, 0.28, 0.38]], white)
			loft(shell, [[-1.95, 0.95, 1.4, 1.52], [-1.5, 0.95, 1.5, 1.6]], white)
			for x in [-0.95, 0.95]:
				tube(shell, Vector3(x, 1.2, -1.75), Vector3(x, 1.75, -1.75), 0.09, paint)
				tube(shell, Vector3(x * 1.2, 0.25, 2.05), Vector3(x * 1.2, 0.65, 2.05), 0.07, paint)
				for z in [1.25, -1.2]:
					tube(shell, Vector3(0, 0.55, z * 0.85), Vector3(x * 1.1, 0.55, z), 0.05, dark)
			tube(shell, Vector3(0, 0.8, -1.5), Vector3(0, 1.5, -1.7), 0.08, dark)
			ball(shell, Vector3(0, 1.2, -0.75), Vector3(0.45, 0.6, 0.9), paint, 16)
			driver(shell, Vector3(0, 0.85, -0.15), suit, Color("212121"))
			spec = [[1.1, 1.25, 0.92, 1.25], [1.1, -1.2, 1.08, 1.6]]
		4:  # Hiu: supercar pipih bersirip
			loft(shell, [[-1.85, 0.95, 0.42, 1.0], [-1.0, 1.0, 0.3, 1.02], [0.2, 0.92, 0.28, 0.86], [1.3, 0.9, 0.3, 0.7], [2.15, 0.55, 0.32, 0.45]], paint)
			loft(shell, [[-1.0, 0.45, 0.9, 1.1], [-0.45, 0.58, 0.85, 1.38], [0.15, 0.55, 0.8, 1.35], [0.95, 0.42, 0.7, 0.8]], glass)
			loft(shell, [[-1.7, 0.05, 0.95, 1.15], [-1.35, 0.06, 0.95, 1.95], [-1.15, 0.05, 0.95, 1.65], [-0.55, 0.04, 0.95, 1.3]], paint)  # sirip hiu
			for x in [-1.0, 1.0]:
				arch(shell, x * 0.92, 1.25, 0.5, 0.62, 0.13, paint)
				arch(shell, x * 0.95, -1.2, 0.55, 0.68, 0.15, paint)
				tube(shell, Vector3(x * 0.98, 0.34, -0.6), Vector3(x * 0.95, 0.34, 0.65), 0.1, dark)
				for k in 3:  # insang
					tube(shell, Vector3(x * 0.96, 0.55, -0.35 - k * 0.2), Vector3(x * 0.92, 0.85, -0.45 - k * 0.2), 0.045, dark)
				tube(shell, Vector3(x * 0.35, 0.6, -1.7), Vector3(x * 0.35, 0.6, -2.0), 0.14, chrome)
				for k in 4:  # gigi
					tube(shell, Vector3(x * (0.06 + k * 0.13), 0.46, 2.12 - k * 0.04), Vector3(x * (0.06 + k * 0.13), 0.28, 2.17 - k * 0.04), 0.06, white, 0.001)
			lamps(Vector3(0.55, 0.62, 1.65), shell)
			lamps(Vector3(0.65, 0.82, -1.84), shell, Color("ff1744"))
			spec = [[1.0, 1.25, 0.92, 1.2], [1.04, -1.2, 1.02, 1.4]]
		5:  # Naga: hot rod, mesin terbuka dan roda belakang raksasa
			loft(shell, [[-1.75, 0.6, 0.6, 1.25], [-0.9, 0.7, 0.45, 1.3], [-0.1, 0.62, 0.45, 1.15]], paint)
			loft(shell, [[-1.45, 0.55, 1.2, 1.9], [-0.75, 0.57, 1.2, 1.9], [-0.5, 0.52, 1.15, 1.3]], glass)
			loft(shell, [[-1.6, 0.62, 1.82, 2.0], [-0.65, 0.62, 1.82, 2.0]], paint)
			loft(shell, [[-0.15, 0.4, 0.5, 1.05], [1.15, 0.38, 0.5, 1.0]], chrome)  # mesin
			loft(shell, [[1.15, 0.36, 0.45, 1.1], [1.55, 0.3, 0.45, 1.05]], paint)  # moncong
			for z in [0.05, 0.4, 0.75]:
				tube(shell, Vector3(-0.3, 1.05, z), Vector3(-0.3, 1.45, z), 0.13, chrome, 0.17)
				tube(shell, Vector3(0.3, 1.05, z), Vector3(0.3, 1.45, z), 0.13, chrome, 0.17)
				for x in [-1.0, 1.0]:
					tube(shell, Vector3(x * 0.4, 0.9, z), Vector3(x * 0.72, 0.55, z - 0.15), 0.07, chrome)
			for x in [-1.0, 1.0]:
				tube(shell, Vector3(x * 0.72, 0.55, 0.65), Vector3(x * 0.72, 0.55, -0.7), 0.13, chrome)
				arch(shell, x * 0.82, -1.15, 0.8, 0.95, 0.16, paint)
				tube(shell, Vector3(x * 0.3, 0.55, 1.7), Vector3(x * 0.95, 0.5, 1.65), 0.07, dark)
				# lidah api di badan samping
				for k in 3:
					tube(shell, Vector3(x * 0.68, 0.65 + k * 0.2, -0.15), Vector3(x * 0.72, 0.75 + k * 0.2, -1.1 - k * 0.15), 0.09, mat(Color("ffca28"), 0.2, 0.3, true), 0.001)
			lamps(Vector3(0.45, 0.95, 1.55), shell)
			lamps(Vector3(0.45, 0.95, -1.76), shell, Color("ff1744"))
			spec = [[1.02, 1.65, 0.8, 0.7], [1.1, -1.15, 1.45, 1.7]]
		6:  # Komet: mobil jet, badan tabung dan hidung lancip
			tube(shell, Vector3(0, 0.85, -1.5), Vector3(0, 0.85, 0.9), 0.55, paint)
			tube(shell, Vector3(0, 0.85, 0.9), Vector3(0, 0.75, 2.4), 0.55, paint, 0.02)
			tube(shell, Vector3(0, 0.85, -2.0), Vector3(0, 0.85, -1.5), 0.45, dark, 0.55)
			tube(shell, Vector3(0, 0.85, -2.06), Vector3(0, 0.85, -1.98), 0.34, mat(Color("40c4ff"), 0.0, 0.2, true))
			tube(shell, Vector3(0, 0.85, 0.75), Vector3(0, 0.85, 0.95), 0.58, red)
			ball(shell, Vector3(0, 1.32, -0.15), Vector3(0.62, 0.55, 1.3), glass, 20)
			for x in [-1.0, 1.0]:
				tube(shell, Vector3(x * 0.78, 0.6, -1.5), Vector3(x * 0.78, 0.6, 0.2), 0.24, red)
				tube(shell, Vector3(x * 0.78, 0.6, 0.2), Vector3(x * 0.78, 0.6, 0.75), 0.24, white, 0.02)
				tube(shell, Vector3(x * 0.4, 1.15, -1.35), Vector3(x * 1.05, 1.9, -1.85), 0.12, red, 0.03)  # sirip
				tube(shell, Vector3(0, 0.6, 1.3), Vector3(x * 0.85, 0.5, 1.45), 0.07, chrome)
				tube(shell, Vector3(x * 0.4, 0.75, -1.1), Vector3(x * 0.95, 0.6, -1.15), 0.08, chrome)
			tube(shell, Vector3(0, 1.3, -1.35), Vector3(0, 2.15, -1.9), 0.12, red, 0.03)
			spec = [[0.95, 1.45, 0.85, 0.8], [1.1, -1.15, 1.05, 1.1]]
		7:  # Kumbang: mobil mini bulat
			ball(shell, Vector3(0, 0.85, 0.05), Vector3(1.55, 0.9, 3.0), paint, 24)
			ball(shell, Vector3(0, 1.3, -0.25), Vector3(1.35, 1.2, 1.75), paint, 24)
			ball(shell, Vector3(0, 1.45, 0.3), Vector3(1.05, 0.65, 0.8), glass, 20)
			for x in [-1.0, 1.0]:
				ball(shell, Vector3(x * 0.62, 1.45, -0.25), Vector3(0.2, 0.6, 0.85), glass, 16)
				for z in [1.0, -1.0]:
					arch(shell, x * 0.82, z, 0.52, 0.62, 0.17, paint)
				tube(shell, Vector3(x * 0.9, 0.42, -0.4), Vector3(x * 0.9, 0.42, 0.4), 0.12, chrome)
				ball(shell, Vector3(x * 0.45, 1.08, 1.35), Vector3.ONE * 0.36, white)
				ball(shell, Vector3(x * 0.45, 1.1, 1.5), Vector3.ONE * 0.17, dark)
				tube(shell, Vector3(x * 0.3, 1.8, -0.2), Vector3(x * 0.55, 2.3, -0.05), 0.04, dark)  # antena
				ball(shell, Vector3(x * 0.55, 2.3, -0.05), Vector3.ONE * 0.18, red)
			tube(shell, Vector3(-0.6, 0.6, 1.5), Vector3(0.6, 0.6, 1.5), 0.09, chrome)
			lamps(Vector3(0.5, 0.82, 1.38), shell)
			lamps(Vector3(0.45, 0.9, -1.4), shell, Color("ff1744"))
			spec = [[0.92, 1.0, 0.85, 1.1], [0.92, -1.0, 0.85, 1.1]]
		8:  # Merpati: mobil pos PostMan dengan kotak surat di atap
			loft(shell, [[-1.8, 0.86, 0.5, 2.15], [0.35, 0.86, 0.5, 2.15]], paint)
			loft(shell, [[0.35, 0.84, 0.5, 1.6], [1.25, 0.82, 0.5, 1.5], [1.85, 0.7, 0.55, 1.05]], paint)
			loft(shell, [[0.38, 0.74, 1.45, 2.05], [1.0, 0.72, 1.3, 1.6]], glass)
			for x in [-0.88, 0.88]:  # amplop di dinding
				tube(shell, Vector3(x, 1.0, -1.35), Vector3(x, 1.0, -0.15), 0.05, white)
				tube(shell, Vector3(x, 1.65, -1.35), Vector3(x, 1.65, -0.15), 0.05, white)
				tube(shell, Vector3(x, 1.0, -1.35), Vector3(x, 1.65, -1.35), 0.05, white)
				tube(shell, Vector3(x, 1.0, -0.15), Vector3(x, 1.65, -0.15), 0.05, white)
				tube(shell, Vector3(x, 1.65, -1.35), Vector3(x, 1.25, -0.75), 0.05, white)
				tube(shell, Vector3(x, 1.25, -0.75), Vector3(x, 1.65, -0.15), 0.05, white)
				for z in [1.15, -1.15]:
					arch(shell, x * 1.0, z, 0.52, 0.64, 0.11, dark)
			loft(shell, [[-1.3, 0.55, 2.2, 2.65], [-0.5, 0.55, 2.2, 2.65]], white)
			loft(shell, [[-0.3, 0.3, 2.2, 2.5], [0.15, 0.3, 2.2, 2.5]], mat(Color("8d6e63"), 0.0, 0.8))
			tube(shell, Vector3(-0.85, 0.62, 1.9), Vector3(0.85, 0.62, 1.9), 0.1, chrome)
			lamps(Vector3(0.45, 0.9, 1.85), shell)
			lamps(Vector3(0.6, 0.85, -1.82), shell, Color("ff1744"))
			spec = [[0.98, 1.15, 0.9, 1.0], [0.98, -1.15, 0.9, 1.0]]
		9:  # Bajaj: roda tiga beratap
			loft(shell, [[-1.4, 0.82, 0.45, 1.15], [0.3, 0.8, 0.45, 1.05], [1.0, 0.45, 0.5, 1.25], [1.45, 0.25, 0.6, 1.0]], paint)
			for x in [-0.78, 0.78]:
				tube(shell, Vector3(x, 1.0, -1.35), Vector3(x, 2.1, -1.3), 0.08, dark)
				tube(shell, Vector3(x * 0.6, 1.2, 0.85), Vector3(x * 0.75, 2.1, 0.45), 0.08, dark)
				arch(shell, x * 1.05, -1.0, 0.52, 0.64, 0.13, paint)
			loft(shell, [[-1.5, 0.86, 2.05, 2.28], [0.6, 0.78, 2.05, 2.25]], mat(Color("ffca28"), 0.1, 0.5))
			loft(shell, [[-1.45, 0.78, 1.1, 2.05], [-1.3, 0.78, 1.1, 2.05]], paint)
			driver(shell, Vector3(0, 1.25, 0.0), suit, Color("fafafa"))
			tube(shell, Vector3(-0.4, 1.3, 0.8), Vector3(0.4, 1.3, 0.8), 0.05, chrome)
			lamps(Vector3(0.0, 1.05, 1.45), shell)
			lamps(Vector3(0.65, 0.8, -1.42), shell, Color("ff1744"))
			spec = [[0.0, 1.35, 0.85, 1.1], [1.0, -1.0, 0.9, 1.1]]
		10:  # Angkot: minibus dengan rak atap
			loft(shell, [[-1.9, 0.86, 0.45, 1.25], [1.4, 0.86, 0.45, 1.25], [1.9, 0.76, 0.55, 1.0]], paint)
			loft(shell, [[-1.85, 0.8, 1.2, 1.95], [0.9, 0.8, 1.2, 1.95], [1.55, 0.74, 1.15, 1.25]], glass)
			loft(shell, [[-1.9, 0.86, 1.9, 2.15], [0.95, 0.86, 1.9, 2.12]], paint)
			for x in [-0.82, 0.82]:
				for z in [-1.8, -0.9, 0.0, 0.9]:
					tube(shell, Vector3(x, 1.2, z), Vector3(x, 1.95, z), 0.07, paint)
				tube(shell, Vector3(x * 1.06, 0.95, -1.8), Vector3(x * 1.06, 0.95, 1.4), 0.07, mat(Color("ffca28"), 0.2, 0.4))
				tube(shell, Vector3(x * 0.8, 2.35, -1.6), Vector3(x * 0.8, 2.35, 0.6), 0.05, chrome)
				for z in [1.2, -1.2]:
					arch(shell, x * 1.05, z, 0.52, 0.64, 0.11, dark)
			loft(shell, [[-1.2, 0.5, 2.2, 2.55], [-0.4, 0.5, 2.2, 2.55]], mat(Color("8d6e63"), 0.0, 0.8))
			loft(shell, [[0.6, 0.45, 2.15, 2.45], [0.85, 0.45, 2.15, 2.45]], mat(Color("ffca28"), 0.0, 0.3, true))
			lamps(Vector3(0.5, 0.8, 1.9), shell)
			lamps(Vector3(0.6, 0.85, -1.92), shell, Color("ff1744"))
			spec = [[0.98, 1.2, 0.9, 1.0], [0.98, -1.2, 0.9, 1.0]]
		11:  # Patroli: sedan polisi dengan lampu rotator
			loft(shell, [[-1.95, 0.8, 0.5, 1.02], [-1.3, 0.9, 0.36, 1.08], [0.9, 0.9, 0.36, 1.0], [1.95, 0.7, 0.45, 0.8]], paint)
			loft(shell, [[-1.05, 0.66, 1.0, 1.1], [-0.65, 0.7, 1.0, 1.62], [0.25, 0.68, 1.0, 1.62], [0.8, 0.6, 0.95, 1.05]], glass)
			loft(shell, [[-0.7, 0.64, 1.56, 1.72], [0.3, 0.62, 1.56, 1.72]], paint)
			for x in [-0.91, 0.91]:
				loft_side(shell, x * 0.98, -0.75, 0.65, mat(Color("151a24"), 0.3, 0.3))
				for z in [1.25, -1.25]:
					arch(shell, x * 1.0, z, 0.52, 0.64, 0.11, dark)
			ball(shell, Vector3(-0.3, 1.84, -0.2), Vector3(0.45, 0.28, 0.45), red)
			ball(shell, Vector3(0.3, 1.84, -0.2), Vector3(0.45, 0.28, 0.45), mat(Color("2979ff"), 0.0, 0.2, true))
			tube(shell, Vector3(-0.7, 0.55, 2.02), Vector3(0.7, 0.55, 2.02), 0.1, dark)
			lamps(Vector3(0.48, 0.68, 1.93), shell)
			lamps(Vector3(0.55, 0.85, -1.95), shell, Color("ff1744"))
			spec = [[1.0, 1.25, 0.92, 1.1], [1.0, -1.25, 0.92, 1.1]]
		12:  # Damkar: truk pemadam dengan tangga
			loft(shell, [[0.55, 0.9, 0.55, 2.0], [1.75, 0.9, 0.55, 2.0], [2.05, 0.8, 0.6, 1.5]], paint)
			loft(shell, [[1.0, 0.84, 1.35, 1.9], [1.82, 0.82, 1.3, 1.85], [2.07, 0.72, 1.3, 1.4]], glass)
			loft(shell, [[-2.1, 0.9, 0.6, 1.55], [0.45, 0.9, 0.6, 1.55]], paint)
			for x in [-0.45, 0.45]:
				tube(shell, Vector3(x, 1.75, -2.3), Vector3(x, 2.35, 0.9), 0.08, chrome)
			for k in 10:
				var f := k / 9.0
				tube(shell, Vector3(-0.45, 1.75 + f * 0.6, -2.3 + f * 3.2), Vector3(0.45, 1.75 + f * 0.6, -2.3 + f * 3.2), 0.05, chrome)
			for x in [-0.93, 0.93]:
				tube(shell, Vector3(x, 1.15, -2.0), Vector3(x, 1.15, 0.4), 0.06, white)
				for z in [-1.5, -0.7, 0.1]:
					ball(shell, Vector3(x, 0.95, z), Vector3(0.1, 0.4, 0.55), chrome)
				for z in [1.35, -1.35]:
					arch(shell, x * 1.06, z, 0.62, 0.75, 0.12, dark)
			ball(shell, Vector3(-0.35, 2.1, 1.3), Vector3.ONE * 0.3, red)
			ball(shell, Vector3(0.35, 2.1, 1.3), Vector3.ONE * 0.3, red)
			tube(shell, Vector3(-0.85, 0.65, 2.12), Vector3(0.85, 0.65, 2.12), 0.13, chrome)
			lamps(Vector3(0.55, 0.95, 2.08), shell)
			lamps(Vector3(0.6, 0.9, -2.12), shell, Color("ff1744"))
			spec = [[1.02, 1.35, 1.1, 1.2], [1.02, -1.35, 1.1, 1.2]]
		13:  # Juragan: traktor sawah
			loft(shell, [[0.0, 0.42, 0.7, 1.35], [1.5, 0.4, 0.7, 1.3], [1.75, 0.34, 0.75, 1.15]], paint)
			loft(shell, [[-1.5, 0.62, 0.7, 1.15], [0.0, 0.6, 0.7, 1.15]], paint)
			for y in [0.85, 1.02, 1.19]:
				tube(shell, Vector3(-0.3, y, 1.77), Vector3(0.3, y, 1.77), 0.045, dark)
			tube(shell, Vector3(0.28, 1.2, 0.9), Vector3(0.28, 2.3, 0.9), 0.09, dark)
			tube(shell, Vector3(0.28, 2.3, 0.9), Vector3(0.28, 2.45, 0.9), 0.14, chrome)
			for x in [-0.65, 0.65]:
				tube(shell, Vector3(x, 1.1, -1.3), Vector3(x, 2.5, -1.2), 0.07, dark)
				tube(shell, Vector3(x, 1.1, -0.1), Vector3(x, 2.5, -0.2), 0.07, dark)
				arch(shell, x * 1.6, -0.95, 0.85, 1.0, 0.18, paint)
				tube(shell, Vector3(x * 0.6, 0.55, 1.35), Vector3(x * 1.3, 0.45, 1.35), 0.1, dark)
			loft(shell, [[-1.35, 0.75, 2.45, 2.65], [-0.05, 0.75, 2.45, 2.65]], mat(Color("fdd835"), 0.2, 0.4))
			driver(shell, Vector3(0, 1.4, -0.75), suit, Color("c9a15a"))
			lamps(Vector3(0.25, 1.22, 1.76), shell)
			spec = [[0.92, 1.35, 0.8, 0.9], [1.1, -0.95, 1.55, 1.6]]
		14:  # Alien: piring terbang melayang
			ball(shell, Vector3(0, 0.95, 0), Vector3(3.0, 0.7, 3.4), paint, 28)
			ball(shell, Vector3(0, 0.8, 0), Vector3(2.0, 0.65, 2.3), chrome, 24)
			ball(shell, Vector3(0, 1.3, 0), Vector3(1.45, 1.35, 1.55), mat(Color("80d8ff"), 0.9, 0.05), 24)
			ball(shell, Vector3(0, 1.98, 0.1), Vector3(0.5, 0.42, 0.5), mat(Color("76ff03"), 0.0, 0.3, true), 16)
			for x in [-0.14, 0.14]:
				ball(shell, Vector3(x, 2.02, 0.34), Vector3(0.14, 0.2, 0.08), dark)
			for k in 10:
				var a := TAU * k / 10.0
				ball(shell, Vector3(cos(a) * 1.38, 0.98, sin(a) * 1.57), Vector3.ONE * 0.22, mat(Color("fff176") if k % 2 == 0 else Color("ff4081"), 0.0, 0.2, true))
			for k in 3:
				var a := TAU * k / 3.0
				ball(shell, Vector3(cos(a) * 0.7, 0.42, sin(a) * 0.8), Vector3(0.55, 0.2, 0.55), mat(Color("40c4ff"), 0.0, 0.2, true))
		_:  # Rex: mobil kepala dinosaurus
			loft(shell, [[-1.7, 0.6, 0.55, 1.2], [-0.8, 0.82, 0.45, 1.45], [0.5, 0.78, 0.45, 1.3], [1.0, 0.6, 0.5, 1.2]], paint)
			loft(shell, [[0.8, 0.55, 1.2, 2.05], [1.6, 0.56, 1.3, 2.0], [2.35, 0.4, 1.35, 1.72]], paint)  # kepala
			loft(shell, [[0.8, 0.48, 0.6, 0.95], [2.15, 0.34, 0.8, 1.0]], paint)  # rahang
			for x in [-1.0, 1.0]:
				ball(shell, Vector3(x * 0.45, 2.0, 1.5), Vector3.ONE * 0.34, white)
				ball(shell, Vector3(x * 0.52, 2.04, 1.62), Vector3.ONE * 0.16, dark)
				for k in 4:  # gigi atas dan bawah
					var z := 1.35 + k * 0.25
					var wide := 0.46 - k * 0.04
					tube(shell, Vector3(x * wide, 1.36, z), Vector3(x * wide, 1.12, z), 0.08, white, 0.001)
					tube(shell, Vector3(x * wide * 0.85, 0.95, z - 0.1), Vector3(x * wide * 0.85, 1.17, z - 0.1), 0.07, white, 0.001)
				for z in [1.15, -1.1]:
					arch(shell, x * 1.05, z, 0.58, 0.72, 0.14, paint)
			var spikes := mat(Color("ff8f00"), 0.2, 0.4)
			for k in 6:
				var z := 1.0 - k * 0.5
				var y := 1.9 if k == 0 else 1.4 - maf(k)
				tube(shell, Vector3(0, y - 0.1, z), Vector3(0, y + 0.55, z - 0.2), 0.2, spikes, 0.01)
			tube(shell, Vector3(0, 0.95, -1.6), Vector3(0, 1.5, -2.6), 0.42, paint, 0.03)  # ekor
			spec = [[1.05, 1.15, 1.0, 1.2], [1.08, -1.1, 1.25, 1.35]]
	Batch.merge(shell, 0.0)
	var wheels := []
	for d in spec:
		for x in ([0.0] if d[0] == 0.0 else [-1.0, 1.0]):
			var w := wheel(color.darkened(0.15) if kind != 6 else Color("d32f2f"))
			w.position = Vector3(x * d[0], 0.55 * d[2], d[1])
			w.scale = Vector3(d[3], d[2], d[2])
			body.add_child(w)
			wheels.append(w)
	# bayangan cukup dari ban dan cat, supaya ringan di HP
	var casters := [mat(Color("17181c"), 0.0, 0.85), paint]
	for part in body.find_children("*", "MeshInstance3D", true, false):
		if not part.material_override in casters:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return wheels
