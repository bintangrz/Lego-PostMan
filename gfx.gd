extends RefCounted
## Setting grafik: Hemat / Sedang / Tinggi, disimpan di HP.

const FILE = "user://grafik.cfg"
const NAMES = ["HEMAT", "SEDANG", "HD"]

static func level() -> int:
	var c = ConfigFile.new()
	if c.load(FILE) != OK:
		return 1
	return clampi(int(c.get_value("grafik", "level", 1)), 0, 2)

static func label() -> String:
	return "GRAFIK: " + NAMES[level()]

static func cycle(scene: Node) -> String:
	var c = ConfigFile.new()
	c.set_value("grafik", "level", (level() + 1) % 3)
	c.save(FILE)
	apply(scene)
	return label()

static func apply(scene: Node) -> void:
	var q = level()
	var vp = scene.get_viewport()
	vp.scaling_3d_scale = [0.65, 1.0, 1.0][q]
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][q], true)
	Engine.max_fps = [30, 60, 60][q]
	var cam = vp.get_camera_3d()
	if cam:
		cam.far = [80.0, 130.0, 300.0][q]
	_walk(scene, q, scene.has_meta("keep_lights"))

# Nilai asli disimpan dulu supaya bisa dikembalikan saat pindah ke Tinggi
static func _set_if(obj: Object, prop: String, allow: bool) -> void:
	var key = "asli_" + prop
	if not obj.has_meta(key):
		obj.set_meta(key, obj.get(prop))
	obj.set(prop, obj.get_meta(key) and allow)

static func _walk(n: Node, q: int, keep_lights: bool) -> void:
	if n is DirectionalLight3D:
		_set_if(n, "shadow_enabled", q > 0)
		n.directional_shadow_max_distance = 35.0 if q == 1 else 80.0
	elif (n is OmniLight3D or n is SpotLight3D) and not keep_lights:
		_set_if(n, "visible", q == 2)
	elif n is MultiMeshInstance3D and n.name.begins_with("rumput"):
		n.visible = q > 0
	elif n is WorldEnvironment and n.environment:
		_set_if(n.environment, "adjustment_enabled", q > 0)
		for prop in ["glow_enabled", "ssao_enabled", "ssil_enabled", "ssr_enabled", "volumetric_fog_enabled"]:
			_set_if(n.environment, prop, q == 2)
	for child in n.get_children():
		_walk(child, q, keep_lights)
