extends SceneTree
# Turns the CC0 Kenney street furniture into small vertex-coloured meshes: godot --headless -s scripts/bake_props.gd -- <folder with glb files>
var src := ""
func parts(n: Node, x: Transform3D, out: Array) -> void:
	var t: Transform3D = x*(n.transform if n is Node3D else Transform3D())
	if n is MeshInstance3D: for s in n.mesh.get_surface_count(): out.append([n.mesh.surface_get_arrays(s),n.mesh.surface_get_material(s),t])
	for c in n.get_children(): parts(c,t,out)
func add(st: Array, f: String, size: float, axis: int, at: Vector3, yaw := 0.0, tint := Color.WHITE, wide := 1.0) -> void:
	var d := GLTFDocument.new(); var g := GLTFState.new(); if d.append_from_file(src+"/"+f+".glb",g) != OK: push_error(f); return
	var out := []; parts(d.generate_scene(g),Transform3D(),out); var bb := AABB(); var first := true
	for p in out: for v in p[0][Mesh.ARRAY_VERTEX]: var w: Vector3 = p[2]*v; bb = AABB(w,Vector3.ZERO) if first else bb.expand(w); first = false
	var k: float = size/bb.size[axis]; var c: Vector3 = bb.get_center(); c.y = bb.position.y; var b := Basis(Vector3.UP,yaw)
	for p in out:
		var A: Array = p[0]; var m: BaseMaterial3D = p[1]; var im: Image = null; if m and m.albedo_texture: im = m.albedo_texture.get_image(); im.decompress()
		var idx = A[Mesh.ARRAY_INDEX]; if idx == null: idx = range(A[Mesh.ARRAY_VERTEX].size())
		for i in idx:
			var col: Color = m.albedo_color if m else Color.WHITE
			if im: var uv: Vector2 = A[Mesh.ARRAY_TEX_UV][i]; col = im.get_pixel(clampi(int(fposmod(uv.x,1.0)*im.get_width()),0,im.get_width()-1),clampi(int(fposmod(uv.y,1.0)*im.get_height()),0,im.get_height()-1))
			st[0].append(b*((p[2]*A[Mesh.ARRAY_VERTEX][i]-c)*k*Vector3(wide,1,1))+at); st[1].append((b*(p[2].basis*A[Mesh.ARRAY_NORMAL][i])).normalized()); st[2].append(col*tint)
func done(st: Array, n: String) -> void:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = PackedVector3Array(st[0]); a[Mesh.ARRAY_NORMAL] = PackedVector3Array(st[1]); a[Mesh.ARRAY_COLOR] = PackedColorArray(st[2]); var t := SurfaceTool.new(); var tmp := ArrayMesh.new(); tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); t.create_from(tmp,0); t.index(); var m := t.commit(); ResourceSaver.save(m,"res://props/%s.res"%n,ResourceSaver.FLAG_COMPRESS); print(n," tris ",st[0].size()/3," ",m.get_aabb().size)
func _init() -> void:
	src = OS.get_cmdline_user_args()[0]; var s := [[],[],[]]
	add(s,"city-kit-commercial/detail-parasol-a",2.5,1,Vector3.ZERO); add(s,"furniture-kit/tableRound",0.74,1,Vector3(0.12,0,0)); add(s,"furniture-kit/chair",0.88,1,Vector3(-0.95,0,0),PI*0.5); add(s,"furniture-kit/chair",0.88,1,Vector3(1.15,0,0),-PI*0.5); done(s,"cafe")
	for e in [["bin","city-kit-roads/dumpster",1.25,1],["planter","city-kit-suburban/planter",1.5,0]]: s = [[],[],[]]; add(s,e[1],e[2],e[3],Vector3.ZERO); done(s,e[0])
	s = [[],[],[]]; add(s,"furniture-kit/bench",0.92,1,Vector3.ZERO,0.0,Color(0.50,0.33,0.20),2.1); done(s,"bench"); s = [[],[],[]]; add(s,"furniture-kit/trashcan",0.9,1,Vector3.ZERO,0.0,Color(0.10,0.34,0.20)); done(s,"trash")
	s = [[],[],[]]; add(s,"city-kit-roads/construction-barrier",0.85,1,Vector3.ZERO,PI*0.5); for x in [-1.5,1.5]: add(s,"city-kit-roads/construction-cone",0.7,1,Vector3(x,0,0.1))
	done(s,"works"); quit()
