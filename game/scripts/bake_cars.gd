extends SceneTree
# dev only: raw vehicle meshes -> ArrayMesh resources with automatic levels of detail
func _init() -> void:
	var D := "/home/user/dz-tools/craw/"; var only := OS.get_environment("ONLY"); var tot := 0
	for f in DirAccess.get_files_at(D):
		if not f.ends_with(".raw") or (only != "" and not only in "," and not f.get_basename().trim_prefix("car_") in only.split(",")): continue
		var b := FileAccess.get_file_as_bytes(D+f); var o := 4; var im := ImporterMesh.new(); var log := ""
		for s in b.decode_u32(0):
			var nv := b.decode_u32(o); var nt := b.decode_u32(o+4); o += 8
			var x := b.slice(o,o+nv*48).to_float32_array(); o += nv*48; var ix := b.slice(o,o+nt*12).to_int32_array(); o += nt*12
			if nt == 0: continue
			var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedColorArray(); v.resize(nv); n.resize(nv); u.resize(nv); c.resize(nv)
			for k in nv:
				var i := k*12; v[k] = Vector3(x[i],x[i+1],x[i+2]); n[k] = Vector3(x[i+3],x[i+4],x[i+5]).normalized(); u[k] = Vector2(x[i+6],x[i+7]); c[k] = Color(x[i+8],x[i+9],x[i+10],x[i+11])
			for k in nt: var t := ix[k*3+1]; ix[k*3+1] = ix[k*3+2]; ix[k*3+2] = t
			var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix; im.add_surface(Mesh.PRIMITIVE_TRIANGLES,a,[],{},null,str(s),Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if OS.has_environment("CMP") else 0); log += " %d"%nt
		im.generate_lods(60,25,[])
		for s in im.get_surface_count(): log += " |"; for l in im.get_surface_lod_count(s): log += " %d"%(im.get_surface_lod_indices(s,l).size()/3)
		if f.contains("golf.") or f.contains("wh_0"): print(f,log)
		ResourceSaver.save(im.get_mesh(),"res://veh/"+f.get_basename()+".res",ResourceSaver.FLAG_COMPRESS)
	quit()
