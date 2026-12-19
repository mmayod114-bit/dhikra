@tool
extends EditorPlugin
## جسر الجلسة الحيّة: يراقب /tmp/live/gd وينفّذ كل ملف .gd داخل المحرر ثم يكتب .out

const DIR := "/tmp/live/gd"
var _acc := 0.0
var _busy := false

func _enter_tree() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	set_process(true)

func _process(delta: float) -> void:
	_acc += delta
	if _acc < 0.03 or _busy:
		return
	_acc = 0.0
	var d := DirAccess.open(DIR)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			_run(f)
			return

func _run(f: String) -> void:
	_busy = true
	var path := DIR + "/" + f
	var src := FileAccess.get_file_as_string(path)
	DirAccess.remove_absolute(path)
	var out := ""
	var s := GDScript.new()
	s.source_code = src
	var err := s.reload()
	if err != OK:
		out = "ERR: فشل تحليل السكربت (رمز %d). راجع /tmp/live/redot.log" % err
	else:
		var o = s.new()
		if o == null or not o.has_method("run"):
			out = "ERR: عرّف func run(ed) في السكربت"
		else:
			var r = await o.call("run", self)
			out = str(r)
	var w := FileAccess.open(DIR + "/" + f.get_basename() + ".out", FileAccess.WRITE)
	if w != null:
		w.store_string(out)
		w.close()
	_busy = false
