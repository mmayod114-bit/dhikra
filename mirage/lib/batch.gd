extends RefCounted
class_name Batch
# دمج المجسمات الثابتة حسب الخامة لتقليل أوامر الرسم (سبب اللاق الرئيسي على الهاتف).
# لا تُحذف العقد الأصلية (قد تحمل تصادمًا أو يشير إليها الكود)، بل يُزال شكلها المرسوم فقط.

const CELL := 32.0

static func _add(groups: Dictionary, cell: Variant, mi: MeshInstance3D, xf: Transform3D) -> void:
	for i in mi.mesh.get_surface_count():
		var mat := mi.get_active_material(i)
		var fmt := (mi.mesh as ArrayMesh).surface_get_format(i) if mi.mesh is ArrayMesh else -1
		var key := [cell, mat, fmt, mi.cast_shadow, mi.material_overlay]
		if not groups.has(key):
			groups[key] = []
		groups[key].append([mi.mesh, i, xf])

static func _ok(n: Node) -> bool:
	var mi := n as MeshInstance3D
	return mi != null and mi.mesh != null and mi.visible and mi.get_script() == null and mi.skin == null \
		and mi.mesh.get_blend_shape_count() == 0 if mi != null and mi.mesh is ArrayMesh else \
		mi != null and mi.mesh is PrimitiveMesh and mi.visible

static func _emit(parent: Node3D, groups: Dictionary) -> int:
	var made := {} # خلية → ArrayMesh واحد بأسطح متعددة
	for key in groups:
		var st := SurfaceTool.new()
		for e in groups[key]:
			st.append_from(e[0], e[1], e[2])
		var id := [key[0], key[3], key[4]]
		var am: ArrayMesh = made.get(id, ArrayMesh.new())
		made[id] = am
		st.commit(am)
		am.surface_set_material(am.get_surface_count() - 1, key[1])
	for id in made:
		var out := MeshInstance3D.new()
		out.mesh = made[id]
		out.cast_shadow = id[1]
		out.material_overlay = id[2]
		if id[0] is Vector3i:
			out.position = Vector3(id[0]) * CELL
		parent.add_child(out)
	return made.size()

# بلا أبناء مرئيين (أجسام التصادم فقط مسموحة)
static func _solid(n: Node) -> bool:
	for k in n.get_children():
		if not k is CollisionObject3D:
			return false
	return true

# أبناء مباشرون بلا أبناء تحت كل عقدة: يُدمجون في مجسم واحد يتحرك مع العقدة نفسها
static func leaves(root: Node3D, keep: Array = []) -> void:
	var parents: Array = root.find_children("*", "Node3D", true, false)
	parents.append(root)
	for p in parents:
		var list: Array = []
		for c in p.get_children():
			if _solid(c) and _ok(c) and not (String(c.name) in keep) and not String(c.name).begins_with("P_") \
					and (c as Node3D).transform.basis.determinant() > 0.0:
				list.append(c)
		if list.size() < 2:
			continue
		var groups := {}
		for mi in list:
			_add(groups, 0, mi, mi.transform)
		_emit(p, groups)
		for mi in list:
			mi.mesh = null

# عالم ثابت: دمج حسب خلايا المكان ليبقى إخفاء البعيد فعالًا
static func cells(host: Node3D, meshes: Array) -> int:
	var groups := {}
	var done: Array = []
	var inv := host.global_transform.affine_inverse()
	for n in meshes:
		if not _ok(n) or not (n as MeshInstance3D).is_visible_in_tree():
			continue
		var mi := n as MeshInstance3D
		var xf := inv * mi.global_transform
		if xf.basis.determinant() <= 0.0:
			continue
		var box := xf * mi.mesh.get_aabb()
		var cell := Vector3i((box.get_center() / CELL).round())
		cell.y = 0
		_add(groups, cell, mi, Transform3D(xf.basis, xf.origin - Vector3(cell) * CELL))
		done.append(mi)
	var n_out := _emit(host, groups)
	for mi in done:
		mi.mesh = null
	return n_out
