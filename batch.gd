extends RefCounted
## Gabungkan ribuan balok diam menjadi sedikit mesh besar supaya FPS naik.

const CHUNK = 28.0

static func merge(world: Node3D) -> void:
	# Node yang dipegang variabel dunia (bergerak / bisa hilang) tidak disentuh
	var keep = {}
	for prop in world.get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			_collect(world.get(prop.name), keep)
	var tools = {}
	var old = []
	_walk(world, world, keep, tools, old)
	for key in tools:
		var mi = MeshInstance3D.new()
		mi.mesh = tools[key].commit()
		mi.material_override = key[0]
		mi.cast_shadow = key[2]
		if key[3]:  # tonjolan balok tidak perlu digambar dari jauh
			mi.visibility_range_end = 60.0
		world.add_child(mi)
	for n in old:
		if n is MeshInstance3D and n.get_child_count() > 0:
			n.mesh = null  # masih punya anak: simpan node-nya saja
		else:
			n.free()

static func _collect(v, keep: Dictionary) -> void:
	if v is Node:
		keep[v] = true
	elif v is Array:
		for x in v: _collect(x, keep)
	elif v is Dictionary:
		for x in v.values(): _collect(x, keep)

static func _walk(n: Node, world: Node3D, keep: Dictionary, tools: Dictionary, old: Array) -> void:
	if keep.has(n) or n.has_meta("base") or n.has_meta("speed"):
		return
	if n is Node3D and not n.visible:
		return
	for c in n.get_children():
		_walk(c, world, keep, tools, old)
	if n is MeshInstance3D and n.mesh and n.material_override:
		_add(tools, n.material_override, _relative(n, world), n.mesh, n.cast_shadow, false)
		old.append(n)
	elif n is MultiMeshInstance3D and n.material_override and n.get_child_count() == 0:
		var base = _relative(n, world)
		for i in n.multimesh.instance_count:
			_add(tools, n.material_override, base * n.multimesh.get_instance_transform(i), n.multimesh.mesh, n.cast_shadow, true)
		old.append(n)

static func _relative(n: Node3D, world: Node3D) -> Transform3D:
	var t = n.transform
	var p = n.get_parent()
	while p != world:
		if p is Node3D:
			t = p.transform * t
		p = p.get_parent()
	return t

static func _add(tools: Dictionary, material: Material, t: Transform3D, mesh: Mesh, shadow: int, stud: bool) -> void:
	var key = [material, Vector2i(floori(t.origin.x / CHUNK), floori(t.origin.z / CHUNK)), shadow, stud]
	if not tools.has(key):
		tools[key] = SurfaceTool.new()
	for s in mesh.get_surface_count():
		tools[key].append_from(mesh, s, t)
