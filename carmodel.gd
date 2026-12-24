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

static func tube(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
	var c = CylinderMesh.new()
	c.top_radius = radius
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
	Batch.merge(w)
	return w

## Mengisi "body" dan mengembalikan daftar roda
static func build(body: Node3D, kind: int, color: Color) -> Array:
	var shell = Node3D.new()
	body.add_child(shell)
	var paint := mat(color, 0.45, 0.2)
	var dark := mat(Color("20242b"), 0.3, 0.5)
	var chrome := mat(Color("cfd8dc"), 0.95, 0.18)
	var nose: float = [0.62, 0.45, 0.78, 0.52][kind]   # tiap mobil beda bentuk
	var tail: float = [0.82, 0.66, 0.92, 0.72][kind]
	loft(shell, [[-1.65, tail * 0.7, 0.55, 0.92], [-1.4, tail, 0.45, 1.12], [-0.7, 0.72, 0.42, 1.0], [0.1, 0.7, 0.42, 0.9],
		[0.8, 0.68, 0.45, 1.02], [1.35, nose, 0.48, 0.9], [1.72, nose * 0.6, 0.55, 0.74]], paint)
	loft(shell, [[-1.5, 0.6, 0.3, 0.5], [1.5, 0.55, 0.3, 0.5]], dark)
	for x in [-1.0, 1.0]:
		for z in [-1.05, 1.05]:  # spatbor melengkung dan lengan suspensi
			for k in 5:
				var a := -1.1 + k * 0.55
				var b := a + 0.55
				tube(shell, Vector3(x, 0.55 + cos(a) * 0.68, z + sin(a) * 0.68), Vector3(x, 0.55 + cos(b) * 0.68, z + sin(b) * 0.68), 0.13, paint)
			tube(shell, Vector3(x * 0.4, 0.55, z * 0.85), Vector3(x * 0.95, 0.55, z), 0.07, chrome)
		var s: float = x * 0.62
		tube(shell, Vector3(s, 0.9, 0.45), Vector3(s * 0.85, 1.85, 0.05), 0.065, dark)
		tube(shell, Vector3(s * 0.85, 1.85, 0.05), Vector3(s * 0.85, 1.85, -0.75), 0.065, dark)
		tube(shell, Vector3(s * 0.85, 1.85, -0.75), Vector3(s, 0.95, -1.35), 0.065, dark)
		tube(shell, Vector3(x * 0.42, 0.7, -1.55), Vector3(x * 0.42, 0.85, -1.95), 0.11, chrome)
		ball(shell, Vector3(x * nose * 0.55, 0.74, 1.66), Vector3(0.26, 0.2, 0.14), mat(Color("fff8c4"), 0.0, 0.2, true))
		ball(shell, Vector3(x * tail * 0.6, 0.86, -1.6), Vector3(0.26, 0.14, 0.12), mat(Color("ff1744"), 0.0, 0.2, true))
		tube(shell, Vector3(x * 0.55, 1.0, -1.45), Vector3(x * 0.55, 1.45, -1.62), 0.05, dark)
	for z in [0.05, -0.75]:
		tube(shell, Vector3(-0.53, 1.85, z), Vector3(0.53, 1.85, z), 0.065, dark)
	loft(shell, [[-1.85, tail * 1.05, 1.44, 1.52], [-1.45, tail * 1.1, 1.47, 1.56]], paint)  # sayap
	tube(shell, Vector3(-0.8, 0.55, 1.82), Vector3(0.8, 0.55, 1.82), 0.09, chrome)
	# pengemudi
	var suit := mat(color.lightened(0.55), 0.0, 0.6)
	ball(shell, Vector3(0, 1.12, -0.35), Vector3(0.6, 0.75, 0.45), suit, 18)
	ball(shell, Vector3(0, 1.62, -0.3), Vector3(0.54, 0.52, 0.56), mat(Color("fafafa") if kind != 3 else Color("212121"), 0.3, 0.15), 20)
	ball(shell, Vector3(0, 1.62, -0.08), Vector3(0.42, 0.2, 0.2), mat(Color("102a43"), 0.9, 0.08))
	for x in [-0.3, 0.3]:
		tube(shell, Vector3(x, 1.25, -0.3), Vector3(x * 0.6, 1.05, 0.25), 0.09, suit)
	var ring = TorusMesh.new()
	ring.inner_radius = 0.17
	ring.outer_radius = 0.23
	_put(shell, ring, dark, Vector3(0, 1.06, 0.3), Vector3(1.0, 0, 0))
	Batch.merge(shell)
	var wheels := []
	for x in [-1.0, 1.0]:
		for z in [-1.05, 1.05]:
			var w := wheel(color.darkened(0.15))
			w.position = Vector3(x, 0.55, z)
			body.add_child(w)
			wheels.append(w)
	# bayangan cukup dari ban dan cat, supaya ringan di HP
	var casters := [mat(Color("17181c"), 0.0, 0.85), paint]
	for part in body.find_children("*", "MeshInstance3D", true, false):
		if not part.material_override in casters:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return wheels
