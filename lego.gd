extends RefCounted
## Pembuat balok, stud, dan minifigure bergaya LEGO (prosedural, tanpa aset luar).

const STUD_R = 0.16
const STUD_H = 0.14

static var _mats = {}

static func mat(color: Color, glow := false) -> StandardMaterial3D:
	var key = color.to_html() + ("g" if glow else "")
	if _mats.has(key):
		return _mats[key]
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.2
	m.metallic = 0.08
	m.metallic_specular = 0.7
	if glow:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 0.8
	_mats[key] = m
	return m

static func brick(parent: Node3D, pos: Vector3, size: Vector3, color: Color, studs := true, glow := false) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat(color, glow)
	mi.position = pos
	parent.add_child(mi)
	if studs and size.x >= 0.5 and size.z >= 0.5:
		var nx = clampi(int(round(size.x)), 1, 12)
		var nz = clampi(int(round(size.z)), 1, 12)
		var cyl = CylinderMesh.new()
		cyl.top_radius = STUD_R
		cyl.bottom_radius = STUD_R
		cyl.height = STUD_H
		cyl.radial_segments = 10
		cyl.rings = 1
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cyl
		mm.instance_count = nx * nz
		var sx = size.x / nx
		var sz = size.z / nz
		var i = 0
		for ix in nx:
			for iz in nz:
				var p = Vector3(
					-size.x / 2 + sx * (ix + 0.5),
					size.y / 2 + STUD_H / 2,
					-size.z / 2 + sz * (iz + 0.5)
				)
				mm.set_instance_transform(i, Transform3D(Basis(), p))
				i += 1
		var mmi = MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mi.material_override
		mi.add_child(mmi)
	return mi

static func solid(parent: Node3D, pos: Vector3, size: Vector3, color: Color, studs := true, glow := false) -> StaticBody3D:
	var body = StaticBody3D.new()
	body.position = pos
	parent.add_child(body)
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	brick(body, Vector3.ZERO, size, color, studs, glow)
	return body

static func limb(parent: Node3D, pivot: Vector3, size: Vector3, color: Color) -> Node3D:
	var joint = Node3D.new()
	joint.position = pivot
	parent.add_child(joint)
	brick(joint, Vector3(0, -size.y / 2, 0), size, color, false)
	return joint

static func stud_object(color: Color, glow := true) -> Node3D:
	var root = Node3D.new()
	var m = mat(color, glow)
	var base = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 0.28
	cyl.bottom_radius = 0.28
	cyl.height = 0.1
	cyl.radial_segments = 14
	base.mesh = cyl
	base.material_override = m
	root.add_child(base)
	var top = MeshInstance3D.new()
	var c2 = CylinderMesh.new()
	c2.top_radius = 0.16
	c2.bottom_radius = 0.16
	c2.height = 0.1
	c2.radial_segments = 12
	top.mesh = c2
	top.material_override = m
	top.position.y = 0.1
	root.add_child(top)
	return root

## Minifigure LEGO. Front menghadap +Z.
## style: "explorer" (petualang topi fedora) atau "hero" (topeng & jubah kelelawar)
static func minifig(parent: Node3D, style := "explorer", colors := {}) -> Dictionary:
	var rig = Node3D.new()
	parent.add_child(rig)
	var legs_c: Color = colors.get("legs", Color("5d4037") if style == "explorer" else Color("455a64"))
	var torso_c: Color = colors.get("torso", Color("795548") if style == "explorer" else Color("616161"))
	var arms_c: Color = colors.get("arms", torso_c)
	var skin: Color = colors.get("skin", Color("f2c14e"))
	var legs = []
	for sx in [-0.19, 0.19]:
		var lg = limb(rig, Vector3(sx, 0.72, 0), Vector3(0.36, 0.72, 0.44), legs_c)
		legs.append(lg)
	brick(rig, Vector3(0, 0.8, 0), Vector3(0.88, 0.16, 0.46), legs_c.darkened(0.1), false)
	brick(rig, Vector3(0, 1.2, 0), Vector3(0.86, 0.66, 0.46), torso_c, false)
	if style == "hero":
		brick(rig, Vector3(0, 0.92, 0), Vector3(0.9, 0.12, 0.5), Color("fdd835"), false)
		brick(rig, Vector3(0, 1.28, 0.235), Vector3(0.32, 0.28, 0.03), Color("fdd835"), false)
		brick(rig, Vector3(0, 1.12, -0.29), Vector3(0.88, 1.15, 0.08), Color("212121"), false)
	elif style == "explorer":
		brick(rig, Vector3(0, 1.14, 0.235), Vector3(0.9, 0.1, 0.04), Color("4e342e"), false)
		brick(rig, Vector3(0.3, 0.95, -0.25), Vector3(0.34, 0.34, 0.2), Color("4e342e"), false)
	var arms = []
	for sx in [-0.5, 0.5]:
		var arm = limb(rig, Vector3(sx, 1.42, 0), Vector3(0.2, 0.52, 0.26), arms_c)
		arm.rotation.z = -0.18 if sx > 0 else 0.18
		brick(arm, Vector3(0, -0.62, 0), Vector3(0.24, 0.24, 0.28), skin, false)
		arms.append(arm)
	var head = MeshInstance3D.new()
	var hc = CylinderMesh.new()
	hc.top_radius = 0.3
	hc.bottom_radius = 0.3
	hc.height = 0.42
	hc.radial_segments = 16
	head.mesh = hc
	head.material_override = mat(skin)
	head.position.y = 1.76
	rig.add_child(head)
	if style == "explorer":
		brick(rig, Vector3(0, 2.0, 0), Vector3(0.16, 0.12, 0.16), skin, false)
	else:
		brick(rig, Vector3(0, 2.0, 0), Vector3(0.16, 0.12, 0.16), Color("212121"), false)
	for ex in [-0.1, 0.1]:
		brick(rig, Vector3(ex, 1.8, 0.295), Vector3(0.065, 0.085, 0.03), Color("212121"), false)
	brick(rig, Vector3(0, 1.66, 0.295), Vector3(0.2, 0.045, 0.03), Color("3e2723"), false)
	if style == "explorer":
		var brim = MeshInstance3D.new()
		var bc = CylinderMesh.new()
		bc.top_radius = 0.48
		bc.bottom_radius = 0.48
		bc.height = 0.07
		bc.radial_segments = 18
		brim.mesh = bc
		brim.material_override = mat(Color("5d4037"))
		brim.position.y = 2.02
		rig.add_child(brim)
		var crown = MeshInstance3D.new()
		var cc = CylinderMesh.new()
		cc.top_radius = 0.3
		cc.bottom_radius = 0.32
		cc.height = 0.28
		cc.radial_segments = 16
		crown.mesh = cc
		crown.material_override = mat(Color("5d4037"))
		crown.position.y = 2.18
		rig.add_child(crown)
		brick(rig, Vector3(0, 2.08, 0), Vector3(0.64, 0.08, 0.64), Color("4e342e"), false)
	elif style == "hero":
		brick(rig, Vector3(0, 2.02, 0), Vector3(0.66, 0.16, 0.66), Color("212121"), false)
		for ex in [-0.2, 0.2]:
			brick(rig, Vector3(ex, 2.26, 0), Vector3(0.16, 0.34, 0.16), Color("212121"), false)
		brick(rig, Vector3(0, 1.8, 0.3), Vector3(0.5, 0.14, 0.04), Color("212121"), false)
	elif style == "clown":
		brick(rig, Vector3(0, 2.02, 0), Vector3(0.68, 0.18, 0.68), Color("43a047"), false)
		for ex in [-0.42, 0.42]:
			brick(rig, Vector3(ex, 1.98, 0), Vector3(0.22, 0.3, 0.5), Color("43a047"), false)
		brick(rig, Vector3(0, 2.22, 0), Vector3(0.4, 0.24, 0.4), Color("6a1b9a"), false)
		brick(rig, Vector3(0, 1.66, 0.3), Vector3(0.26, 0.07, 0.04), Color("d32f2f"), false)
	elif style == "mummy":
		brick(rig, Vector3(0, 1.95, 0), Vector3(0.68, 0.16, 0.68), Color("f5f5f5"), false)
		brick(rig, Vector3(0, 1.55, 0), Vector3(0.92, 0.14, 0.5), Color("e0e0e0"), false)
		brick(rig, Vector3(0, 1.0, 0), Vector3(0.9, 0.14, 0.5), Color("e0e0e0"), false)
		brick(rig, Vector3(0, 0.45, 0), Vector3(0.92, 0.14, 0.48), Color("e0e0e0"), false)
	else:
		brick(rig, Vector3(0, 2.0, 0), Vector3(0.68, 0.22, 0.68), Color("212121"), false)
	return {"root": rig, "legs": legs, "arms": arms}

## Animasi jalan/lompat/pukul untuk minifigure.
static func animate(rig, legs, arms, phase: float, walk: float, air: bool, punch: float, hold: float = 0.0) -> void:
	var swing = sin(phase * 12.0) * 0.8 * walk
	legs[0].rotation.x = 0.55 if air else swing
	legs[1].rotation.x = -0.55 if air else -swing
	arms[0].rotation.x = -0.5 if air else -swing * 0.9
	arms[1].rotation.x = -2.6 if air else swing * 0.9
	if punch > 0.0:
		arms[1].rotation.x = -1.7
	if hold > 0.0:
		arms[1].rotation.x = -1.3
	rig.position.y = abs(sin(phase * 12.0)) * 0.08 * walk
