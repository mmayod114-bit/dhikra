extends SceneTree
# يصغّر كل ملفات .exr تحت مجلد (وسيط بعد --) إلى حد أقصى 1024 بدقة عالية، لنسخة الـAPK الخفيفة فقط
func _walk(d: String, out: Array) -> void:
	for f in DirAccess.get_files_at(d):
		if f.to_lower().ends_with(".exr"):
			out.append(d.path_join(f))
	for s in DirAccess.get_directories_at(d):
		_walk(d.path_join(s), out)

func _init() -> void:
	var root: String = OS.get_cmdline_user_args()[0]
	var files: Array = []
	_walk(root, files)
	var n := 0
	for p in files:
		var im := Image.load_from_file(p)
		if im == null or im.is_empty():
			print("SKIP ", p)
			continue
		if maxi(im.get_width(), im.get_height()) > 1024:
			var k := 1024.0 / float(maxi(im.get_width(), im.get_height()))
			im.resize(int(im.get_width() * k), int(im.get_height() * k), Image.INTERPOLATE_LANCZOS)
			im.save_exr(p)
			n += 1
	print("EXR shrunk ", n, " of ", files.size())
	quit()
