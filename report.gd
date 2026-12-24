extends RefCounted
## Laporan untuk melacak force close: jejak terakhir dari sesi sebelumnya + info HP.

const DIR = "user://logs"

static func mark(text: String) -> void:
	print("[jejak %.1f dtk] %s" % [Time.get_ticks_msec() / 1000.0, text])

static func text() -> String:
	var lines = ["HP: %s | %s %s | GPU: %s" % [OS.get_model_name(), OS.get_name(), OS.get_version(), RenderingServer.get_video_adapter_name()]]
	var files = Array(DirAccess.get_files_at(DIR)).filter(func(f): return f != "godot.log" and f.ends_with(".log"))
	files.sort()
	if files.is_empty():
		lines.append("Belum ada log sesi sebelumnya.")
	else:
		var old = FileAccess.get_file_as_string(DIR + "/" + files[-1]).split("\n")
		lines.append_array(old.slice(maxi(0, old.size() - 60)))
	return "\n".join(lines)
