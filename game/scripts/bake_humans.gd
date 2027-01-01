extends SceneTree
# dev only: raw skinned meshes -> ArrayMesh resources with automatic levels of detail
func _init() -> void:
	var D := "/home/user/dz-tools/hraw/"
	# PART=i/n bakes every n-th file only, so several processes can share the work
	var pt := OS.get_environment("PART").split("/"); var num := 0
	for f in DirAccess.get_files_at(D):
		if not f.ends_with(".raw") or (OS.get_environment("ONLY") != "" and not f.get_basename().substr(2) in OS.get_environment("ONLY").split(",")): continue
		num += 1; if pt.size() == 2 and num%int(pt[1]) != int(pt[0]): continue
		var b := FileAccess.get_file_as_bytes(D+f); var nv := b.decode_u32(0); var nt := b.decode_u32(4); var o := 8; var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v3(_fl(b,o,nv*3)); o += nv*12; a[Mesh.ARRAY_NORMAL] = _v3(_fl(b,o,nv*3)); o += nv*12
		var u: PackedFloat32Array = _fl(b,o,nv*2); var uv := PackedVector2Array()
		for k in nv: uv.append(Vector2(u[k*2],u[k*2+1]))
		a[Mesh.ARRAY_TEX_UV] = uv; o += nv*8
		a[Mesh.ARRAY_BONES] = b.slice(o,o+nv*16).to_int32_array(); o += nv*16; a[Mesh.ARRAY_WEIGHTS] = _fl(b,o,nv*4); o += nv*16; a[Mesh.ARRAY_INDEX] = b.slice(o,o+nt*12).to_int32_array()
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES,a); if not f.contains("hair") and not f.contains("beard") and not f.contains("goatee") and not f.contains("moust"): im.generate_lods(60,25,[])
		var m := im.get_mesh(); ResourceSaver.save(m,"res://human/"+f.get_basename()+".res",ResourceSaver.FLAG_COMPRESS)
		var pick := -1; for k in im.get_surface_lod_count(0): if im.get_surface_lod_indices(0,k).size()/3 >= (1500 if f.contains("trunk") else (1400 if f.contains("head_") else 700)): pick = k
		ResourceSaver.save(_low(a,im.get_surface_lod_indices(0,pick)) if pick >= 0 else m,"res://human/lo_"+f.get_basename()+".res",ResourceSaver.FLAG_COMPRESS)
		var l := []; for k in im.get_surface_lod_count(0): l.append(im.get_surface_lod_indices(0,k).size()/3)
		if f.contains("body") or f.contains("hoodie"): print(f," ",nt," lods ",l)
	quit()
static func _fl(b: PackedByteArray, o: int, n: int) -> PackedFloat32Array: return b.slice(o,o+n*4).to_float32_array()
static func _v3(x: PackedFloat32Array) -> PackedVector3Array:
	var r := PackedVector3Array(); r.resize(x.size()/3)
	for k in r.size(): r[k] = Vector3(x[k*3],x[k*3+1],x[k*3+2])
	return r
static func _low(a: Array, ix: PackedInt32Array) -> ArrayMesh:
	var mp := {}; var src := []; var ni := PackedInt32Array()
	for i in ix:
		if not mp.has(i): mp[i] = src.size(); src.append(i)
		ni.append(mp[i])
	var o := []; o.resize(Mesh.ARRAY_MAX); var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var b := PackedInt32Array(); var w := PackedFloat32Array()
	for i in src:
		v.append(a[Mesh.ARRAY_VERTEX][i]); n.append(a[Mesh.ARRAY_NORMAL][i]); u.append(a[Mesh.ARRAY_TEX_UV][i])
		for q in 4: b.append(a[Mesh.ARRAY_BONES][i*4+q]); w.append(a[Mesh.ARRAY_WEIGHTS][i*4+q])
	o[Mesh.ARRAY_VERTEX] = v; o[Mesh.ARRAY_NORMAL] = n; o[Mesh.ARRAY_TEX_UV] = u; o[Mesh.ARRAY_BONES] = b; o[Mesh.ARRAY_WEIGHTS] = w; o[Mesh.ARRAY_INDEX] = ni; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,o); return m
