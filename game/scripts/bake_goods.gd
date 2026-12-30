extends SceneTree
# Poly Haven models (CC0) -> light meshes with one 512 px colour texture: godot --headless -s scripts/bake_goods.gd -- <folder>
func parts(n: Node, x: Transform3D, out: Array) -> void:
	var t: Transform3D = x*(n.transform if n is Node3D else Transform3D())
	if n is MeshInstance3D: for s in n.mesh.get_surface_count(): out.append([n.mesh.surface_get_arrays(s),n.mesh.surface_get_material(s),t])
	for c in n.get_children(): parts(c,t,out)
func _init() -> void:
	var src: String = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute("res://goods")
	for q in [["cardboard_box_01",500,-1],["wooden_crate_02",700,0],["cement_bag",500,-1],["barrel_03",600,-1],["plastic_crate_02",900,-1],["old_tyre",500,-1],["sofa_02",900,0],["hand_truck",1500,-1],["worn_metal_rack",1200,-1],["modern_wooden_cabinet",700,-1]]:
		var d := GLTFDocument.new(); var g := GLTFState.new(); if d.append_from_file("%s/%s/%s.gltf"%[src,q[0],q[0]],g) != OK: push_error(q[0]); continue
		var out := []; parts(d.generate_scene(g),Transform3D(),out); if q[2] >= 0: out = [out[q[2]]]
		var V := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var I := PackedInt32Array(); var bb := AABB(); var first := true
		for p in out:
			var o := V.size(); for v in p[0][Mesh.ARRAY_VERTEX]: var w: Vector3 = p[2]*v; V.append(w); bb = AABB(w,Vector3.ZERO) if first else bb.expand(w); first = false
			for v in p[0][Mesh.ARRAY_NORMAL]: N.append((p[2].basis*v).normalized())
			U.append_array(p[0][Mesh.ARRAY_TEX_UV]); for i in p[0][Mesh.ARRAY_INDEX]: I.append(i+o)
		var c := bb.get_center(); c.y = bb.position.y; for i in V.size(): V[i] -= c
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_INDEX] = I; var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES,a); im.generate_lods(60,25,[])
		var best := I; for k in im.get_surface_lod_count(0): var l := im.get_surface_lod_indices(0,k); if best.size()/3 > int(q[1])*1.3 and l.size()/3 > 60: best = l
		a[Mesh.ARRAY_INDEX] = best; var im2 := ImporterMesh.new(); im2.add_surface(Mesh.PRIMITIVE_TRIANGLES,a); im2.generate_lods(60,25,[]); var m: ArrayMesh = im2.get_mesh(); var tx: Image = (out[0][1] as BaseMaterial3D).albedo_texture.get_image(); tx.decompress() if tx.is_compressed() else null; tx.resize(512,512,Image.INTERPOLATE_LANCZOS); tx.convert(Image.FORMAT_RGB8); tx.save_jpg("res://goods/%s.jpg"%q[0],0.86); ResourceSaver.save(m,"res://goods/%s.res"%q[0],ResourceSaver.FLAG_COMPRESS); print(q[0]," ",I.size()/3," -> ",best.size()/3," size ",bb.size)
	quit()
