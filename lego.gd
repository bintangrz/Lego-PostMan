extends RefCounted
## Pembuat balok, stud, minifigure, material plastik, animasi, dan permukaan LEGO (prosedural).

const STUD_R = 0.16
const STUD_H = 0.14
const GROUND_SHADER = preload("res://ground.gdshader")

static var _mats = {}
static var _ground_mats = {}
static var _grain_albedo: ImageTexture
static var _grain_normal: ImageTexture
static var _grain_rough: ImageTexture
static var _boxes = {}
static var _stud_mesh: CylinderMesh

static func _init_textures() -> void:
	if _grain_albedo != null:
		return
	var n = 64
	var img_a = Image.create(n, n, false, Image.FORMAT_RGB8)
	var img_n = Image.create(n, n, false, Image.FORMAT_RGB8)
	var img_r = Image.create(n, n, false, Image.FORMAT_L8)
	var noise = FastNoiseLite.new()
	noise.seed = 1337
	noise.frequency = 0.08
	noise.fractal_octaves = 2
	var rng = RandomNumberGenerator.new()
	rng.seed = 4242
	for y in n:
		for x in n:
			var v = 0.94 + rng.randf() * 0.06
			v *= 0.97 + 0.03 * sin(float(x) * 0.7 + sin(float(y) * 0.4) * 2.0)
			img_a.set_pixel(x, y, Color(v, v, v))
			var nx = noise.get_noise_2d(float(x), float(y)) * 0.2
			var ny = noise.get_noise_2d(float(x + 31), float(y + 17)) * 0.2
			img_n.set_pixel(x, y, Color(clampf(0.5 + nx, 0.0, 1.0), clampf(0.5 + ny, 0.0, 1.0), 1.0))
			var rv = clampf(0.86 + noise.get_noise_2d(float(x + 7), float(y + 9)) * 0.08, 0.0, 1.0)
			img_r.set_pixel(x, y, Color(rv, rv, rv))
	_grain_albedo = ImageTexture.create_from_image(img_a)
	_grain_normal = ImageTexture.create_from_image(img_n)
	_grain_rough = ImageTexture.create_from_image(img_r)

## Material plastik LEGO dengan efek kilap, grain, dan rim light.
static func mat(color: Color, glow := false) -> StandardMaterial3D:
	var key = color.to_html() + ("g" if glow else "")
	if _mats.has(key):
		return _mats[key]
	_init_textures()
	var m = StandardMaterial3D.new()
	m.resource_name = "lego_" + key
	m.albedo_color = color
	if glow:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 2.2
		m.roughness = 0.16
		m.metallic_specular = 0.7
		m.rim_enabled = true
		m.rim = 0.28
		m.rim_tint = 0.4
	else:
		m.albedo_texture = _grain_albedo
		m.normal_enabled = true
		m.normal_texture = _grain_normal
		m.normal_scale = 0.32
		m.roughness = 0.23
		m.roughness_texture = _grain_rough
		m.metallic = 0.07
		m.metallic_specular = 0.78
		m.rim_enabled = true
		m.rim = 0.17
		m.rim_tint = 0.35
	_mats[key] = m
	return m

## Material logam (emas, perak, baja, kaca) untuk aksen mewah.
static func metal(color: Color, glow := false, rough := 0.14) -> StandardMaterial3D:
	var key = "m" + color.to_html() + ("g" if glow else "") + str(rough)
	if _mats.has(key):
		return _mats[key]
	var m = StandardMaterial3D.new()
	m.resource_name = "metal_" + key
	m.albedo_color = color
	m.metallic = 0.85
	m.roughness = rough
	m.metallic_specular = 0.95
	m.rim_enabled = true
	m.rim = 0.3
	m.rim_tint = 0.5
	if glow:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 1.8
	_mats[key] = m
	return m

static func _box(size: Vector3) -> BoxMesh:
	var key = "%.3f_%.3f_%.3f" % [size.x, size.y, size.z]
	if _boxes.has(key):
		return _boxes[key]
	var box = BoxMesh.new()
	box.size = size
	_boxes[key] = box
	return box

static func _stud_cyl() -> CylinderMesh:
	if _stud_mesh == null:
		_stud_mesh = CylinderMesh.new()
		_stud_mesh.top_radius = STUD_R
		_stud_mesh.bottom_radius = STUD_R
		_stud_mesh.height = STUD_H
		_stud_mesh.radial_segments = 10
		_stud_mesh.rings = 1
	return _stud_mesh

static func brick_m(parent: Node3D, pos: Vector3, size: Vector3, material: Material, studs := false) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = _box(size)
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	if studs and size.x >= 0.5 and size.z >= 0.5:
		_add_studs(mi, size, material)
	return mi

static func brick(parent: Node3D, pos: Vector3, size: Vector3, color: Color, studs := true, glow := false) -> MeshInstance3D:
	return brick_m(parent, pos, size, mat(color, glow), studs)

static func _add_studs(mi: MeshInstance3D, size: Vector3, material: Material) -> void:
	var nx = clampi(int(round(size.x)), 1, 12)
	var nz = clampi(int(round(size.z)), 1, 12)
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _stud_cyl()
	mm.instance_count = nx * nz
	var sx = size.x / float(nx)
	var sz = size.z / float(nz)
	var i = 0
	for ix in nx:
		for iz in nz:
			var p = Vector3(-size.x / 2.0 + sx * (ix + 0.5), size.y / 2.0 + STUD_H / 2.0, -size.z / 2.0 + sz * (iz + 0.5))
			mm.set_instance_transform(i, Transform3D(Basis(), p))
			i += 1
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(mmi)

static func solid(parent: Node3D, pos: Vector3, size: Vector3, color: Color, studs := true, glow := false) -> StaticBody3D:
	var body = StaticBody3D.new()
	body.position = pos
	parent.add_child(body)
	_add_box_collider(body, size, Vector3.ZERO)
	brick(body, Vector3.ZERO, size, color, studs, glow)
	return body

static func _add_box_collider(body: Node3D, size: Vector3, center: Vector3) -> CollisionShape3D:
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position = center
	body.add_child(col)
	return col

static func cyl(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, glow := false, rot := Vector3.ZERO, top_radius := -1.0, bottom_radius := -1.0, seg := 16) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = radius if top_radius < 0.0 else top_radius
	cm.bottom_radius = radius if bottom_radius < 0.0 else bottom_radius
	cm.height = height
	cm.radial_segments = seg
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat(color, glow)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func cyl_m(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material, rot := Vector3.ZERO, top_radius := -1.0, bottom_radius := -1.0, seg := 16) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = radius if top_radius < 0.0 else top_radius
	cm.bottom_radius = radius if bottom_radius < 0.0 else bottom_radius
	cm.height = height
	cm.radial_segments = seg
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func sph(parent: Node3D, pos: Vector3, radius: float, color: Color, glow := false, scl := Vector3.ONE) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var sm = SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = mat(color, glow)
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func torus(parent: Node3D, pos: Vector3, inner: float, outer: float, color: Color, glow := false, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var tm = TorusMesh.new()
	tm.inner_radius = inner
	tm.outer_radius = outer
	tm.rings = 20
	tm.ring_segments = 10
	mi.mesh = tm
	mi.material_override = mat(color, glow)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func prism(parent: Node3D, pos: Vector3, size: Vector3, color: Color, glow := false, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var pm = PrismMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = mat(color, glow)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func scatter(parent: Node3D, mesh: Mesh, transforms: Array, material: Material, cast_shadow := false) -> MultiMeshInstance3D:
	if transforms.is_empty():
		return null
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mmi

## Material tanah prosedural (kind: 0 rumput rimba, 1 rumput taman, 2 paving, 3 aspal, 4 pasir, 5 kayu, 6 ubin kuil).
static func ground_mat(kind: int, base: Color, accent: Color, rough := 0.86) -> ShaderMaterial:
	var key = "%d_%s_%s_%s" % [kind, base.to_html(), accent.to_html(), str(rough)]
	if _ground_mats.has(key):
		return _ground_mats[key]
	var m = ShaderMaterial.new()
	m.shader = GROUND_SHADER
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("base_color", base)
	m.set_shader_parameter("accent_color", accent)
	m.set_shader_parameter("roughness_value", rough)
	_ground_mats[key] = m
	return m

## Lempengan tanah dengan collision (puncak di pos.y + size.y/2) memakai shader tanah.
static func ground_slab(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> StaticBody3D:
	var body = StaticBody3D.new()
	body.position = pos
	parent.add_child(body)
	_add_box_collider(body, size, Vector3.ZERO)
	brick_m(body, Vector3.ZERO, size, material, false)
	return body

## Tambalan permukaan tanah tanpa collision (PlaneMesh world-space shader).
static func ground_patch(parent: Node3D, pos: Vector3, size: Vector2, material: Material) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = size
	pm.subdivide_width = 0
	pm.subdivide_depth = 0
	mi.mesh = pm
	mi.material_override = material
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func limb(parent: Node3D, pivot: Vector3, size: Vector3, color: Color) -> Node3D:
	var joint = Node3D.new()
	joint.position = pivot
	parent.add_child(joint)
	brick(joint, Vector3(0, -size.y / 2.0, 0), size, color, false)
	return joint

static func stud_object(color: Color, glow := true) -> Node3D:
	var root = Node3D.new()
	var m = mat(color, glow)
	cyl_m(root, Vector3(0, 0.045, 0), 0.3, 0.09, m, Vector3.ZERO, 0.3, 0.34, 16)
	cyl_m(root, Vector3(0, 0.14, 0), 0.19, 0.12, m, Vector3.ZERO, 0.19, 0.19, 14)
	torus(root, Vector3(0, 0.095, 0), 0.2, 0.28, color, glow)
	return root

# =====================================================================
# MINIFIGURE DETAIL: Rojali (petualang), Kelelawar (pahlawan), preman, badut, mumi
# =====================================================================
static func _pick(colors: Dictionary, key: String, fallback: Color) -> Color:
	if colors.has(key):
		return colors[key]
	return fallback

static func minifig(parent: Node3D, style := "explorer", colors := {}) -> Dictionary:
	var rig = Node3D.new()
	parent.add_child(rig)
	var legs_c := _pick(colors, "legs", Color("5d4037"))
	var torso_c := _pick(colors, "torso", Color("c8a97e"))
	var arms_c := _pick(colors, "arms", torso_c)
	var skin := _pick(colors, "skin", Color("f2c14e"))
	var boot_c := Color("3e2723")
	var jacket_c := Color("7b4b2a")
	var belt_c := Color("4e342e")
	var hand_c := skin
	var hat_c := Color("4e342e")
	var cape_c := Color("161616")

	if style == "hero":
		legs_c = _pick(colors, "legs", Color("263238"))
		torso_c = _pick(colors, "torso", Color("37474f"))
		arms_c = _pick(colors, "arms", torso_c)
		skin = _pick(colors, "skin", Color("f2c14e"))
		boot_c = Color("111111")
		belt_c = Color("fdd835")
		hand_c = Color("1b1b1b")
		hat_c = Color("1b1b1b")
	elif style == "clown":
		legs_c = _pick(colors, "legs", Color("6a1b9a"))
		torso_c = _pick(colors, "torso", Color("7b1fa2"))
		arms_c = _pick(colors, "arms", torso_c)
		skin = _pick(colors, "skin", Color("f5f5f5"))
		boot_c = Color("43a047")
		belt_c = Color("fdd835")
		hand_c = Color("ffffff")
		hat_c = Color("43a047")
	elif style == "mummy":
		legs_c = _pick(colors, "legs", Color("bdbdbd"))
		torso_c = _pick(colors, "torso", Color("eeeeee"))
		arms_c = _pick(colors, "arms", torso_c)
		skin = _pick(colors, "skin", Color("aed581"))
		boot_c = Color("9e9e9e")
		belt_c = Color("e0e0e0")
		hand_c = Color("c5e1a5")
		hat_c = Color("eeeeee")
	elif style == "thug":
		legs_c = _pick(colors, "legs", Color("263238"))
		torso_c = _pick(colors, "torso", Color("5c6bc0"))
		arms_c = _pick(colors, "arms", torso_c)
		skin = _pick(colors, "skin", Color("f2c14e"))
		boot_c = Color("1b1b1b")
		belt_c = Color("212121")
		hat_c = Color("b71c1c")

	# ---------- Kaki ----------
	var legs = []
	for side in [-1.0, 1.0]:
		var leg = Node3D.new()
		leg.position = Vector3(side * 0.2, 0.74, 0)
		rig.add_child(leg)
		brick(leg, Vector3(0, -0.34, 0), Vector3(0.38, 0.68, 0.46), legs_c, false)
		brick(leg, Vector3(0, -0.63, 0.07), Vector3(0.4, 0.18, 0.56), boot_c, false)
		brick(leg, Vector3(0, -0.70, 0.16), Vector3(0.42, 0.08, 0.4), boot_c.darkened(0.25), false)
		if style == "explorer":
			brick(leg, Vector3(0, -0.32, 0.236), Vector3(0.22, 0.22, 0.02), legs_c.lightened(0.16), false)
			brick(leg, Vector3(side * 0.17, -0.3, 0.1), Vector3(0.04, 0.3, 0.24), legs_c.darkened(0.2), false)
		elif style == "hero":
			brick(leg, Vector3(0, -0.5, 0.238), Vector3(0.26, 0.06, 0.025), Color("ffd54f"), false)
			brick(leg, Vector3(0, -0.24, 0.236), Vector3(0.3, 0.12, 0.02), Color("1b1b1b"), false)
		elif style == "mummy":
			for w in 3:
				var wrap = brick(leg, Vector3(0.03 * (w % 2 * 2 - 1), -0.16 - w * 0.17, 0), Vector3(0.41, 0.07, 0.49), Color("f5f5f5") if w % 2 == 0 else Color("e0e0e0"), false)
				wrap.rotation.z = 0.12 if w % 2 == 0 else -0.1
		legs.append(leg)
	brick(rig, Vector3(0, 0.77, 0), Vector3(0.92, 0.14, 0.5), legs_c.darkened(0.18), false)

	# ---------- Badan ----------
	var body = Node3D.new()
	body.position = Vector3(0, 0.82, 0)
	rig.add_child(body)
	brick(body, Vector3(0, 0.38, 0), Vector3(0.88, 0.7, 0.48), torso_c, false)

	if style == "explorer":
		# Kemeja tan, jaket cokelat terbuka, selempang & tas, cambuk di pinggang
		var shirt := Color("d7b98e")
		brick(body, Vector3(0, 0.42, 0.243), Vector3(0.3, 0.6, 0.035), shirt, false)
		for side in [-1.0, 1.0]:
			brick(body, Vector3(side * 0.31, 0.4, 0.248), Vector3(0.24, 0.66, 0.045), jacket_c, false)
			brick(body, Vector3(side * 0.31, 0.11, 0.252), Vector3(0.26, 0.1, 0.05), jacket_c.darkened(0.2), false)
			var lapel = brick(body, Vector3(side * 0.17, 0.65, 0.285), Vector3(0.11, 0.25, 0.04), jacket_c.lightened(0.12), false)
			lapel.rotation.z = side * 0.42
			brick(body, Vector3(side * 0.31, 0.5, 0.276), Vector3(0.16, 0.08, 0.025), jacket_c.darkened(0.1), false)
		for by in [0.5, 0.36, 0.24]:
			brick(body, Vector3(0, by, 0.267), Vector3(0.05, 0.05, 0.03), Color("6d4c41"), false)
		brick(body, Vector3(0, 0.11, 0.252), Vector3(0.88, 0.1, 0.05), belt_c, false)
		brick(body, Vector3(0, 0.11, 0.282), Vector3(0.18, 0.13, 0.04), Color("ffd54f"), false, true)
		# Selempang tas
		var strap = brick(body, Vector3(0.02, 0.4, 0.278), Vector3(0.095, 1.02, 0.035), Color("3e2723"), false)
		strap.rotation.z = -0.72
		var strap_b = brick(body, Vector3(0.02, 0.4, -0.246), Vector3(0.095, 1.02, 0.035), Color("3e2723"), false)
		strap_b.rotation.z = 0.72
		# Tas di sisi kiri badan + gesper kuningan menyala
		brick(body, Vector3(-0.55, 0.18, -0.02), Vector3(0.24, 0.38, 0.48), Color("6d4c41"), false)
		brick(body, Vector3(-0.56, 0.33, -0.02), Vector3(0.26, 0.15, 0.5), Color("8d6e63"), false)
		brick(body, Vector3(-0.68, 0.2, -0.02), Vector3(0.04, 0.11, 0.14), Color("ffd54f"), false, true)
		# Cambuk tergulung khas Indiana Jones (lebih tegas & ikonik)
		torus(body, Vector3(0.55, 0.16, 0.04), 0.12, 0.22, Color("5d3a1a"), false, Vector3(PI * 0.5, 0, 0.1))
		cyl(body, Vector3(0.55, 0.36, 0.05), 0.052, 0.3, Color("3e2723"), false, Vector3(0, 0, 0.2), -1.0, -1.0, 8)
		cyl(body, Vector3(0.52, 0.48, 0.05), 0.06, 0.06, Color("ffd54f"), true, Vector3(0, 0, 0.2), -1.0, -1.0, 8)
	elif style == "hero":
		# Batsuit: dada hitam, emblem kelelawar emas, sabuk utilitas
		brick(body, Vector3(0, 0.45, 0.244), Vector3(0.66, 0.42, 0.04), Color("212121"), false)
		for side in [-1.0, 1.0]:
			brick(body, Vector3(side * 0.35, 0.4, 0.248), Vector3(0.16, 0.62, 0.045), Color("2b333a"), false)
			brick(body, Vector3(side * 0.14, 0.25, 0.267), Vector3(0.24, 0.035, 0.025), Color("546e7a"), false)
			brick(body, Vector3(side * 0.3, 0.24, -0.246), Vector3(0.2, 0.5, 0.03), Color("455a64"), false)
		# Emblem oval emas + siluet kelelawar
		sph(body, Vector3(0, 0.47, 0.255), 1.0, Color("ffd54f"), true, Vector3(0.145, 0.092, 0.035))
		brick(body, Vector3(0, 0.47, 0.295), Vector3(0.038, 0.1, 0.025), Color("111111"), false)
		for side in [-1.0, 1.0]:
			var wing = brick(body, Vector3(side * 0.07, 0.472, 0.295), Vector3(0.12, 0.045, 0.025), Color("111111"), false)
			wing.rotation.z = side * 0.35
			brick(body, Vector3(side * 0.125, 0.455, 0.295), Vector3(0.06, 0.03, 0.025), Color("111111"), false)
			brick(body, Vector3(side * 0.02, 0.52, 0.295), Vector3(0.02, 0.04, 0.025), Color("111111"), false)
		# Sabuk utilitas
		brick(body, Vector3(0, 0.11, 0.252), Vector3(0.9, 0.11, 0.055), Color("fdd835"), false)
		for bx in [-0.34, -0.18, 0.0, 0.18, 0.34]:
			brick(body, Vector3(bx, 0.1, 0.282), Vector3(0.12, 0.13, 0.04), Color("c8a415") if bx != 0.0 else Color("fff176"), false)
			brick(body, Vector3(bx, 0.1, 0.305), Vector3(0.05, 0.05, 0.02), Color("5d4037"), false)
		# Batarang terselip di pinggang
		brick(body, Vector3(0.46, 0.22, 0.1), Vector3(0.06, 0.3, 0.22), Color("ffd54f"), false, false)
	elif style == "clown":
		# Jas ungu, kerah ruffle, dasi kupu-kupu, kancing emas
		brick(body, Vector3(0, 0.44, 0.244), Vector3(0.34, 0.56, 0.035), Color("e1bee7"), false)
		for by in [0.52, 0.36, 0.2]:
			brick(body, Vector3(0, by, 0.268), Vector3(0.09, 0.09, 0.03), Color("ffd54f"), false, true)
		brick(body, Vector3(0, 0.11, 0.25), Vector3(0.88, 0.1, 0.05), Color("fdd835"), false)
		for side in [-1.0, 1.0]:
			brick(body, Vector3(side * 0.3, 0.4, 0.248), Vector3(0.2, 0.6, 0.04), Color("8e24aa"), false)
			var bow = brick(body, Vector3(side * 0.1, 0.66, 0.285), Vector3(0.16, 0.11, 0.05), Color("d32f2f"), false)
			bow.rotation.z = side * 0.35
			brick(body, Vector3(side * 0.26, 0.7, 0.22), Vector3(0.2, 0.09, 0.14), Color("ba68c8"), false)
		sph(body, Vector3(0, 0.37, 0.3), 0.06, Color("ffeb3b"), false)
	elif style == "mummy":
		for side in [-1.0, 1.0]:
			for w in 3:
				var band = brick(body, Vector3(side * 0.03 * (w % 2 * 2 - 1), 0.14 + w * 0.2, 0.246), Vector3(0.86, 0.08, 0.5), Color("f5f5f5") if w % 2 == 0 else Color("e0e0e0"), false)
				band.rotation.z = 0.1 if w % 2 == 0 else -0.08
		brick(body, Vector3(0.25, 0.46, 0.27), Vector3(0.3, 0.13, 0.03), Color("bdbdbd"), false)
	else:
		# Preman: jaket biru, rantai emas, saku
		for side in [-1.0, 1.0]:
			brick(body, Vector3(side * 0.3, 0.4, 0.246), Vector3(0.18, 0.64, 0.04), torso_c.darkened(0.16), false)
			brick(body, Vector3(side * 0.2, 0.62, 0.272), Vector3(0.15, 0.22, 0.035), torso_c.lightened(0.16), false)
		brick(body, Vector3(0, 0.5, 0.243), Vector3(0.2, 0.4, 0.035), Color("eceff1"), false)
		torus(body, Vector3(0, 0.58, 0.275), 0.1, 0.15, Color("ffd54f"), false, Vector3(PI * 0.5, 0, 0))
		brick(body, Vector3(0, 0.11, 0.25), Vector3(0.88, 0.1, 0.05), belt_c, false)
		brick(body, Vector3(0, 0.11, 0.28), Vector3(0.14, 0.11, 0.03), Color("bdbdbd"), false)

	# ---------- Lengan ----------
	var arms = []
	for side in [-1.0, 1.0]:
		var arm = Node3D.new()
		arm.position = Vector3(side * 0.53, 0.6, 0)
		body.add_child(arm)
		sph(arm, Vector3(0, 0.0, 0), 0.145, arms_c)
		brick(arm, Vector3(0, -0.2, 0), Vector3(0.23, 0.42, 0.29), arms_c, false)
		brick(arm, Vector3(0, -0.41, 0), Vector3(0.25, 0.075, 0.31), arms_c.darkened(0.25), false)
		brick(arm, Vector3(0, -0.5, 0.02), Vector3(0.2, 0.18, 0.25), hand_c, false)
		brick(arm, Vector3(0, -0.56, 0.15), Vector3(0.16, 0.09, 0.12), hand_c.darkened(0.15), false)
		if style == "explorer":
			brick(arm, Vector3(0, -0.12, 0.147), Vector3(0.23, 0.16, 0.02), jacket_c, false)
		elif style == "hero":
			for g in 2:
				cyl(arm, Vector3(0, -0.46 - g * 0.06, 0), 0.02, 0.02, Color("cfd8dc"), false, Vector3(0, 0, PI * 0.5), -1.0, -1.0, 6)
		elif style == "mummy":
			for w in 3:
				var arm_wrap = brick(arm, Vector3(0, -0.12 - w * 0.13, 0), Vector3(0.25, 0.06, 0.31), Color("f5f5f5") if w % 2 == 0 else Color("e0e0e0"), false)
				arm_wrap.rotation.z = 0.14 if w % 2 == 0 else -0.12
		arms.append(arm)

	# ---------- Jubah Kelelawar ----------
	var cape = null
	if style == "hero":
		cape = Node3D.new()
		cape.position = Vector3(0, 0.66, -0.26)
		body.add_child(cape)
		brick(cape, Vector3(0, -0.62, -0.06), Vector3(0.94, 1.26, 0.07), cape_c, false)
		brick(cape, Vector3(0, 0.0, 0.02), Vector3(0.86, 0.16, 0.26), cape_c.lightened(0.05), false)
		# Ujung jubah bergerigi ala kelelawar
		for i in 5:
			var cx = -0.4 + i * 0.2
			brick(cape, Vector3(cx, -1.3 - (0.07 if i % 2 == 0 else 0.0), -0.06), Vector3(0.2, 0.18, 0.07), cape_c, false)
		for side in [-1.0, 1.0]:
			var flare = brick(cape, Vector3(side * 0.5, -0.86, -0.06), Vector3(0.14, 0.62, 0.07), cape_c, false)
			flare.rotation.z = side * -0.16
		# Lapisan dalam jubah
		brick(cape, Vector3(0, -0.66, -0.1), Vector3(0.78, 1.1, 0.03), Color("263238"), false)

	# ---------- Kepala ----------
	var head = Node3D.new()
	head.position = Vector3(0, 0.72, 0)
	body.add_child(head)
	_head(head, style, skin, hat_c, torso_c, jacket_c)

	return {
		"root": rig, "body": body, "head": head, "legs": legs, "arms": arms, "cape": cape,
		"style": style, "base_scale": Vector3.ONE, "phase": 0.0, "walk": 0.0, "air": 0.0,
		"punch": 0.0, "kick": 0.0, "hit": 0.0, "hold": 0.0, "guard": 0.0, "was_air": false, "land": 0.0
	}

static func _head(h: Node3D, style: String, skin: Color, hat_c: Color, torso_c: Color, jacket_c: Color) -> void:
	# Leher + kepala silinder khas minifigure
	brick(h, Vector3(0, 0.02, 0), Vector3(0.34, 0.1, 0.34), skin, false)
	cyl(h, Vector3(0, 0.28, 0), 0.3, 0.42, skin, false, Vector3.ZERO, -1.0, -1.0, 24)
	var dark := Color("1b1b1b")

	if style == "explorer":
		# Rambut & cambang di bawah topi fedora
		brick(h, Vector3(0, 0.25, -0.245), Vector3(0.56, 0.26, 0.13), Color("4e342e"), false)
		for side in [-1.0, 1.0]:
			brick(h, Vector3(side * 0.288, 0.26, 0.1), Vector3(0.05, 0.22, 0.2), Color("4e342e"), false)
			brick(h, Vector3(side * 0.105, 0.335, 0.292), Vector3(0.085, 0.075, 0.035), dark, false)
			brick(h, Vector3(side * 0.088, 0.352, 0.312), Vector3(0.026, 0.026, 0.015), Color("ffffff"), false)
			var brow = brick(h, Vector3(side * 0.105, 0.405, 0.292), Vector3(0.125, 0.035, 0.03), Color("4e342e"), false)
			brow.rotation.z = side * -0.1
		brick(h, Vector3(0, 0.105, 0.282), Vector3(0.34, 0.065, 0.03), Color("a1887f"), false)
		brick(h, Vector3(0, 0.27, 0.304), Vector3(0.07, 0.1, 0.06), skin.darkened(0.08), false)
		var mouth = brick(h, Vector3(0.035, 0.175, 0.292), Vector3(0.16, 0.035, 0.035), Color("5d4037"), false)
		mouth.rotation.z = 0.09
		# Topi fedora: brim lebar, mahkota, pita, dan cekungan
		cyl(h, Vector3(0, 0.535, 0.02), 0.5, 0.06, hat_c, false, Vector3.ZERO, 0.5, 0.5, 24)
		cyl(h, Vector3(0, 0.66, 0), 0.3, 0.27, hat_c, false, Vector3.ZERO, 0.25, 0.325, 24)
		cyl(h, Vector3(0, 0.585, 0), 0.325, 0.075, Color("2e1b12"), false, Vector3.ZERO, 0.327, 0.332, 24)
		brick(h, Vector3(0, 0.8, 0), Vector3(0.3, 0.045, 0.07), hat_c.darkened(0.22), false)
		brick(h, Vector3(0, 0.785, 0.17), Vector3(0.2, 0.07, 0.1), hat_c.lightened(0.08), false)
		brick(h, Vector3(0.24, 0.59, 0.2), Vector3(0.07, 0.07, 0.04), Color("ffca28"), false, false)
	elif style == "hero":
		# Topeng kelelawar: tudung, pelindung samping, mata putih, telinga runcing
		brick(h, Vector3(0, 0.2, 0.265), Vector3(0.4, 0.18, 0.075), skin, false)
		cyl(h, Vector3(0, 0.5, 0), 0.315, 0.16, dark, false, Vector3.ZERO, 0.29, 0.325, 24)
		brick(h, Vector3(0, 0.31, -0.16), Vector3(0.61, 0.42, 0.29), dark, false)
		for side in [-1.0, 1.0]:
			brick(h, Vector3(side * 0.282, 0.3, 0.01), Vector3(0.085, 0.4, 0.36), dark, false)
			# Telinga runcing cowl
			cyl(h, Vector3(side * 0.19, 0.665, -0.03), 0.09, 0.3, dark, false, Vector3(0, 0, side * -0.14), 0.018, 0.1, 10)
		brick(h, Vector3(0, 0.36, 0.292), Vector3(0.5, 0.15, 0.08), dark, false)
		brick(h, Vector3(0, 0.36, 0.327), Vector3(0.075, 0.13, 0.03), Color("37474f"), false)
		for side in [-1.0, 1.0]:
			brick(h, Vector3(side * 0.1, 0.35, 0.342), Vector3(0.095, 0.045, 0.03), Color("e3f2fd"), true)
			var hbrow = brick(h, Vector3(side * 0.105, 0.408, 0.344), Vector3(0.15, 0.038, 0.032), dark, false)
			hbrow.rotation.z = side * -0.2
		brick(h, Vector3(0, 0.19, 0.293), Vector3(0.17, 0.032, 0.035), Color("4e342e"), false)
		brick(h, Vector3(0, 0.11, 0.24), Vector3(0.44, 0.1, 0.2), dark, false)
		# Sirip tengah cowl
		prism(h, Vector3(0, 0.62, -0.12), Vector3(0.12, 0.2, 0.36), dark, false, Vector3(0, 0, 0))
	elif style == "clown":
		# Rambut hijau, topi ungu kecil, wajah putih, hidung merah menyala
		cyl(h, Vector3(0, 0.56, 0.02), 0.25, 0.045, Color("6a1b9a"), false, Vector3.ZERO, 0.25, 0.25, 20)
		cyl(h, Vector3(0, 0.69, 0.02), 0.185, 0.25, Color("7b1fa2"), false, Vector3.ZERO, 0.2, 0.18, 20)
		cyl(h, Vector3(0, 0.59, 0.02), 0.19, 0.055, Color("ffeb3b"), false, Vector3.ZERO, 0.19, 0.19, 20)
		for side in [-1.0, 1.0]:
			cyl(h, Vector3(side * 0.36, 0.34, -0.03), 0.155, 0.34, Color("43a047"), false, Vector3(0, 0, side * 0.25), 0.12, 0.16, 14)
			brick(h, Vector3(side * 0.29, 0.4, 0.1), Vector3(0.1, 0.28, 0.22), Color("2e7d32"), false)
			brick(h, Vector3(side * 0.105, 0.35, 0.292), Vector3(0.09, 0.09, 0.035), dark, false)
			brick(h, Vector3(side * 0.09, 0.37, 0.312), Vector3(0.028, 0.028, 0.02), Color("ffffff"), false)
			var cbrow = brick(h, Vector3(side * 0.11, 0.44, 0.292), Vector3(0.16, 0.045, 0.035), Color("2e7d32"), false)
			cbrow.rotation.z = side * 0.35
			sph(h, Vector3(side * 0.2, 0.23, 0.265), 0.07, Color("ef5350"), false, Vector3(1.0, 0.7, 0.35))
		brick(h, Vector3(0, 0.52, -0.02), Vector3(0.6, 0.15, 0.58), Color("43a047"), false)
		sph(h, Vector3(0, 0.275, 0.34), 0.085, Color("e53935"), true)
		brick(h, Vector3(0, 0.155, 0.292), Vector3(0.3, 0.075, 0.035), Color("c62828"), false)
		for side in [-1.0, 1.0]:
			var grin = brick(h, Vector3(side * 0.17, 0.185, 0.292), Vector3(0.1, 0.055, 0.035), Color("c62828"), false)
			grin.rotation.z = side * 0.55
	elif style == "mummy":
		# Perban melingkar & mata hijau bercahaya
		var wraps = [
			[0.45, 0.09, 0.1, Color("f5f5f5")],
			[0.36, 0.08, -0.14, Color("e0e0e0")],
			[0.2, 0.07, 0.12, Color("f5f5f5")],
			[0.11, 0.07, -0.08, Color("e0e0e0")],
		]
		for w in wraps:
			cyl(h, Vector3(0, w[0], 0), 0.312, w[1], w[3], false, Vector3(0, 0, w[2]), -1.0, -1.0, 20)
		for side in [-1.0, 1.0]:
			brick(h, Vector3(side * 0.105, 0.325, 0.305), Vector3(0.09, 0.055, 0.035), Color("76ff03"), true)
			var mbrow = brick(h, Vector3(side * 0.11, 0.385, 0.305), Vector3(0.14, 0.035, 0.035), Color("bdbdbd"), false)
			mbrow.rotation.z = side * -0.2
			# Ekor perban menggantung
			var tail = brick(h, Vector3(side * 0.33, 0.15, 0.05), Vector3(0.06, 0.32, 0.1), Color("e0e0e0"), false)
			tail.rotation.z = side * 0.16
		brick(h, Vector3(0, 0.23, 0.29), Vector3(0.48, 0.06, 0.05), Color("eeeeee"), false)
		brick(h, Vector3(0, 0.13, 0.292), Vector3(0.14, 0.035, 0.035), dark, false)
		# Ikat kepala emas Firaun + permata zamrud untuk Mumi
		cyl(h, Vector3(0, 0.47, 0), 0.318, 0.055, Color("ffb300"), true, Vector3.ZERO, -1.0, -1.0, 20)
		brick(h, Vector3(0, 0.48, 0.315), Vector3(0.08, 0.08, 0.04), Color("00e676"), true)
		# Topi/ikat kepala longgar
		var wrap_top = brick(h, Vector3(0.06, 0.54, 0.0), Vector3(0.72, 0.07, 0.66), Color("e0e0e0"), false)
		wrap_top.rotation.z = 0.08
	else:
		# Preman: topi kupluk, bandana menutup mulut, alis tajam
		cyl(h, Vector3(0, 0.49, 0), 0.315, 0.2, hat_c, false, Vector3.ZERO, 0.26, 0.325, 24)
		cyl(h, Vector3(0, 0.4, 0), 0.33, 0.075, hat_c.darkened(0.28), false, Vector3.ZERO, 0.33, 0.33, 24)
		brick(h, Vector3(0, 0.16, 0.285), Vector3(0.5, 0.18, 0.06), Color("37474f"), false)
		var knot = brick(h, Vector3(0.29, 0.17, 0.05), Vector3(0.14, 0.12, 0.26), Color("37474f"), false)
		knot.rotation.z = 0.25
		for side in [-1.0, 1.0]:
			brick(h, Vector3(side * 0.105, 0.32, 0.292), Vector3(0.09, 0.06, 0.035), dark, false)
			brick(h, Vector3(side * 0.085, 0.335, 0.312), Vector3(0.025, 0.025, 0.015), Color("ffffff"), false)
			var tbrow = brick(h, Vector3(side * 0.11, 0.39, 0.292), Vector3(0.15, 0.04, 0.035), Color("263238"), false)
			tbrow.rotation.z = side * 0.3
		brick(h, Vector3(0, 0.26, 0.3), Vector3(0.08, 0.1, 0.05), skin.darkened(0.08), false)

# =====================================================================
# ANIMASI PROSEDURAL HALUS (idle, jalan, lompat, pukul, tendang, kena, jubah)
# =====================================================================
const PUNCH_DUR := 0.28
const KICK_DUR := 0.46

static func _damp(current: float, target: float, speed: float, delta: float) -> float:
	return lerpf(current, target, clampf(1.0 - exp(-speed * delta), 0.0, 1.0))

static func animate(fig: Dictionary, delta: float, state: Dictionary) -> void:
	if fig.is_empty():
		return
	var rig: Node3D = fig["root"]
	var body: Node3D = fig["body"]
	var head: Node3D = fig["head"]
	var legs: Array = fig["legs"]
	var arms: Array = fig["arms"]
	var cape = fig.get("cape")
	var base_scale: Vector3 = fig["base_scale"]
	var style: String = str(fig.get("style", "explorer"))

	var walk_t := clampf(float(state.get("walk", 0.0)), 0.0, 1.0)
	var air_t := 1.0 if bool(state.get("air", false)) else 0.0
	var guard_t := clampf(float(state.get("guard", 0.0)), 0.0, 1.0)
	var hold_t := clampf(float(state.get("hold", 0.0)), 0.0, 1.0)
	var was_air: bool = fig["was_air"]
	if was_air and air_t < 0.5:
		fig["land"] = 0.24
	fig["was_air"] = air_t > 0.5
	fig["land"] = maxf(float(fig["land"]) - delta, 0.0)
	var land_t := clampf(float(fig["land"]) / 0.24, 0.0, 1.0)

	# --- Aksi pukul: tarik singkat lalu dorong lurus, tarik kembali ---
	var punch_dur := maxf(float(state.get("punch_dur", PUNCH_DUR)), 0.05)
	var punch_rem := clampf(float(state.get("punch", 0.0)), 0.0, punch_dur)
	var pp := 1.0 - punch_rem / punch_dur
	var strike := 0.0
	var wind := 0.0
	if punch_rem > 0.0:
		strike = smoothstep(0.0, 0.24, pp) * (1.0 - smoothstep(0.5, 1.0, pp))
		wind = smoothstep(0.0, 0.08, pp) * (1.0 - smoothstep(0.08, 0.24, pp))
	var double_arm := style == "mummy"
	var side_p := 1.0 if float(state.get("side", 1.0)) >= 0.0 else -1.0
	if double_arm:
		side_p = 0.0

	# --- Aksi tendang: angkat kaki lalu hentakkan ke depan ---
	var kick_dur := maxf(float(state.get("kick_dur", KICK_DUR)), 0.05)
	var kick_rem := clampf(float(state.get("kick", 0.0)), 0.0, kick_dur)
	var kp := 1.0 - kick_rem / kick_dur
	var chamber := 0.0
	var extend := 0.0
	if kick_rem > 0.0:
		chamber = smoothstep(0.0, 0.16, kp) * (1.0 - smoothstep(0.64, 1.0, kp))
		extend = smoothstep(0.09, 0.28, kp) * (1.0 - smoothstep(0.5, 1.0, kp))
	var side_k := 1.0 if float(state.get("kick_side", state.get("side", 1.0))) >= 0.0 else -1.0

	# --- Reaksi kena pukul ---
	var hit_dur := 0.3
	var hit_rem := clampf(float(state.get("hit", 0.0)), 0.0, hit_dur)
	var hit_e := 0.0
	if hit_rem > 0.0:
		hit_e = sin((hit_rem / hit_dur) * PI * 0.5)

	var walk := _damp(float(fig["walk"]), walk_t, 14.0, delta)
	var air := _damp(float(fig["air"]), air_t, 10.0, delta)
	var guard := _damp(float(fig.get("guard", 0.0)), guard_t, 12.0, delta)
	var hold := _damp(float(fig["hold"]), hold_t, 14.0, delta)
	fig["walk"] = walk
	fig["air"] = air
	fig["guard"] = guard
	fig["hold"] = hold
	fig["punch"] = strike
	fig["kick"] = extend
	fig["hit"] = hit_e

	var speed := 7.0 + 3.0 * walk
	fig["phase"] = float(fig["phase"]) + delta * speed * (0.18 + 0.82 * walk)
	var ph: float = fig["phase"]
	var t := float(state.get("time", 0.0))
	var swing := sin(ph) * walk
	var idle := 1.0 - walk
	var calm := idle * (1.0 - guard)
	var breathe := sin(t * 2.1) * calm + 0.2 * (1.0 - guard)
	var bounce := sin(t * 8.5) * guard * 0.028
	var vy := float(state.get("vy", 0.0))

	# Badan: condong saat lari & menyerang, melengkung saat kena, memutar saat pukul/tendang
	body.position = Vector3(
		0.0,
		0.82 + absf(sin(ph)) * 0.06 * walk * (1.0 - air) + breathe * 0.012 - guard * 0.045 + bounce - land_t * 0.08 - extend * 0.04,
		strike * 0.17 - hit_e * 0.16 - extend * 0.16 + guard * 0.02
	)
	var body_rx := 0.12 * walk * (1.0 - air) + hold * 0.05 + guard * 0.07 + strike * 0.15 - hit_e * 0.36 - extend * 0.26 + chamber * 0.07 + air * (0.12 if vy > 0.0 else -0.08) - land_t * 0.2
	var body_ry := -sin(ph) * 0.1 * walk - side_p * 0.44 * strike - side_k * 0.52 * extend + hit_e * 0.24
	var body_rz := sin(ph) * 0.035 * walk + sin(t * 1.3) * 0.015 * calm - side_p * 0.07 * strike - side_k * 0.08 * extend
	var body_spd := 40.0 if (strike > 0.02 or extend > 0.02 or hit_e > 0.02) else 16.0
	body.rotation.x = _damp(body.rotation.x, body_rx, body_spd, delta)
	body.rotation.y = _damp(body.rotation.y, body_ry, body_spd, delta)
	body.rotation.z = _damp(body.rotation.z, body_rz, 16.0, delta)

	# Kaki: langkah berlawanan, tuck lompat, kuda-kuda bertarung, tendangan tinggi
	var leg_amp := 0.95 * walk
	var guard_gait := 1.0 - 0.35 * guard
	var ll_x := (swing * leg_amp) * guard_gait - air * 0.62 + land_t * 0.25 - guard * 0.2 - strike * 0.05
	var lr_x := (-swing * leg_amp) * guard_gait + air * 0.48 + land_t * 0.25 + guard * 0.16 + strike * 0.07
	if extend > 0.001 or chamber > 0.001:
		var kick_dx := -0.55 * chamber - 1.4 * extend
		if side_k > 0.0:
			lr_x = lr_x * (1.0 - extend) + kick_dx
		else:
			ll_x = ll_x * (1.0 - extend) + kick_dx
	var leg_spd := 42.0 if (extend > 0.02 or chamber > 0.02) else 20.0
	legs[0].rotation.x = _damp(legs[0].rotation.x, ll_x, leg_spd, delta)
	legs[1].rotation.x = _damp(legs[1].rotation.x, lr_x, leg_spd, delta)
	var lz0 := 0.03 * walk
	var lz1 := -0.03 * walk
	if side_k > 0.0:
		lz1 += 0.1 * extend
		lz0 -= 0.07 * extend
	else:
		lz0 -= 0.1 * extend
		lz1 += 0.07 * extend
	legs[0].rotation.z = _damp(legs[0].rotation.z, lz0, 16.0, delta)
	legs[1].rotation.z = _damp(legs[1].rotation.z, lz1, 16.0, delta)

	# Lengan: ayun lari, kuda-kuda tinju, pukulan lurus menyilang, tendangan berimbang
	var idle_sway := sin(t * 1.9) * 0.035 * calm
	var arm_spd := 42.0 if (strike > 0.02 or extend > 0.02 or hit_e > 0.02) else 18.0
	for i in 2:
		var sg := -1.0 if i == 0 else 1.0
		var ax := 0.0
		var az := sg * 0.16
		if i == 0:
			ax = swing * 0.85 + idle_sway - air * 2.15 + land_t * 0.35
		else:
			ax = -swing * 0.85 - idle_sway - air * 2.45 + land_t * 0.35
		ax = ax * (1.0 - 0.4 * guard) - 0.95 * guard + bounce * 1.4
		az += sg * 0.1 * guard
		ax += -0.7 * hit_e
		az += sg * 0.85 * hit_e
		if double_arm:
			ax += 0.38 * wind - 0.82 * strike
			az = sg * 0.12
		elif sg == side_p and (strike > 0.0 or wind > 0.0):
			var blend := 1.0 - clampf(maxf(strike, wind), 0.0, 1.0)
			ax = ax * blend + 0.42 * wind - 1.68 * strike
			az = az * (1.0 - strike) + sg * (0.16 - 0.35 * strike)
		else:
			ax += -0.55 * strike
			az += sg * 0.05 * strike
		if extend > 0.0 or chamber > 0.0:
			if sg == side_k:
				ax = ax * (1.0 - extend) + 0.6 * extend
				az += sg * 0.72 * extend
			else:
				ax = ax * (1.0 - extend) - 1.25 * extend
				az += sg * (0.05 - 0.12 * extend)
		arms[i].rotation.x = _damp(arms[i].rotation.x, ax, arm_spd, delta)
		arms[i].rotation.y = _damp(arms[i].rotation.y, 0.0, 18.0, delta)
		arms[i].rotation.z = _damp(arms[i].rotation.z, az, arm_spd, delta)

	# Kepala: menoleh santai, fokus saat bertarung, terhentak saat kena
	head.rotation.x = _damp(head.rotation.x, 0.05 * walk + 0.07 * sin(t * 1.7) * calm + strike * 0.12 - hit_e * 0.34 - extend * 0.14 + guard * 0.04, 14.0, delta)
	head.rotation.y = _damp(head.rotation.y, sin(t * 0.7 + 0.5) * 0.24 * calm + sin(ph * 0.5) * 0.06 * walk - side_p * 0.28 * strike + hit_e * 0.3 + side_p * 0.1 * extend, 12.0, delta)
	head.rotation.z = _damp(head.rotation.z, sin(t * 1.1 + 1.0) * 0.04 * calm - hit_e * 0.14 + side_p * 0.06 * strike, 12.0, delta)

	# Jubah: berkibar mengikuti gerakan, lompatan, dan serangan
	if cape != null:
		var cape_t := 0.14 + walk * 0.24 + air * 0.58 + clampf(vy * 0.025, -0.25, 0.3) + sin(ph * 2.0 + t * 3.0) * 0.07 * walk + sin(t * 1.6) * 0.03 * calm + strike * 0.28 + extend * 0.5 + hit_e * 0.38
		cape.rotation.x = _damp(cape.rotation.x, cape_t, 10.0, delta)
		cape.rotation.z = _damp(cape.rotation.z, sin(ph + 0.7) * 0.12 * walk + sin(t * 1.2) * 0.05 * calm + sin(t * 8.5) * 0.07 * guard + hit_e * 0.3, 9.0, delta)

	# Squash & stretch halus mengikuti kecepatan vertikal, pendaratan, dan hentakan aksi
	var stretch := clampf(vy * 0.011, -0.045, 0.075) * air - land_t * 0.11 + strike * 0.02 + extend * 0.035 - hit_e * 0.03
	var s := Vector3(1.0 - stretch * 0.5, 1.0 + stretch, 1.0 - stretch * 0.5)
	rig.scale = Vector3(base_scale.x * s.x, base_scale.y * s.y, base_scale.z * s.z)
