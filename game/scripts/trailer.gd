class_name Trailer extends Node3D
# A trailer: the kingpin is the origin, the body runs towards +z. Doors, wheels, cargo and livery.
static var SPEC: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veh/trailers.json"))
const IDS := ["tbox","tcont","treefer","tcars","ttank","tbuild","ttimber","tlow"]
var id := ""; var spec: Dictionary; var mat: ShaderMaterial; var lamp: ShaderMaterial; var wheels := []; var doors := []; var open := 0.0; var want := 0.0; var spin := 0.0; var yaw := 0.0; var load: Node3D; var legs := 1.0; var liv := []; var col := 0
func setup(tid: String, c: Color, rim := 0) -> Trailer:
	id = tid; spec = SPEC[tid]; mat = ShaderMaterial.new(); mat.shader = load_sh("paint"); mat.set_shader_parameter("car",0.0); mat.set_shader_parameter("env",CarVis.env()); mat.set_shader_parameter("paint",c); lamp = ShaderMaterial.new(); lamp.shader = load_sh("lamp"); lamp.set_shader_parameter("env",CarVis.env()); lamp.set_shader_parameter("lights",0.0)
	_part("tl_"+tid,self); for k in spec.bdr.size(): var p := Node3D.new(); p.position = Vector3(spec.bdr[k][0],0,spec.bdr[k][1]); add_child(p); _part("td_%s_%d"%[tid,k],p); doors.append(p)
	for z in spec.ax: for e in [-1,1]: var p := Node3D.new(); p.position = Vector3(e*(spec.W*0.5-0.17),spec.R,z); add_child(p); var w := _part("wd_%d"%(rim%4),p); w.scale = Vector3.ONE*float(spec.R); w.lod_bias = 0.5; if e < 0: p.rotation.y = PI
	for p in get_children(): if p is Node3D and p.position.y == spec.R and p.get_child_count() == 1 and not p in doors: wheels.append(p)
	var sh := MeshInstance3D.new(); var sq := PlaneMesh.new(); sq.size = Vector2(spec.W*1.16,spec.L*1.03); sh.mesh = sq; sh.material_override = CarVis.shadow_mat(); sh.position = Vector3(0,0.025,(spec.z0+spec.z1)*0.5); sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sh)
	load = Node3D.new(); add_child(load); set_process(false); return self
static func load_sh(n: String) -> Shader: return ResourceLoader.load("res://shaders/"+n+".gdshader")
func _part(n: String, par: Node3D) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = CarVis.res(n); par.add_child(i); i.lod_bias = 0.8
	for s in i.mesh.get_surface_count(): i.set_surface_override_material(s,[mat,CarVis.shmat("glass"),CarVis.shmat("trim"),lamp][int(i.mesh.surface_get_name(s))])
	return i
func paint(c: Color) -> void: mat.set_shader_parameter("paint",c)
const DES := [["سادة","Uni","Plain"],["شريط سفلي","Bande basse","Lower band"],["موجة","Vague","Wave"],["مائل","Diagonale","Diagonal"],["زليج","Zellige","Zellige tiles"],["جبال","Montagnes","Mountains"],["علم الطريق","Damier","Chequers"]]
func design(k: int, c: Color) -> void: mat.set_shader_parameter("tdes",k if id in ["tbox","treefer","tcont"] else 0); mat.set_shader_parameter("tcol",c)
func livery(txt: String, sub := "", c := Color.WHITE) -> void: # name of the company on both sides and at the rear
	for q in liv: q.queue_free()
	liv.clear(); if txt == "" or not id in ["tbox","treefer","tcont","ttank"]: return
	var y := 2.75 if id != "ttank" else 2.24; var x := 1.29 if id != "ttank" else 1.21
	for e in [-1,1]:
		for q in [[txt,y,0.95 if id != "ttank" else 0.34,5.2],[sub,y-0.85,0.40,5.2]]:
			if q[0] == "" or id == "ttank" and q[1] < 2: continue
			var l := Label3D.new(); l.text = q[0]; l.font = UI.font(); l.font_size = 96; l.pixel_size = q[2]/96.0; l.outline_size = 0; l.modulate = c if q[1] == y else UI.YEL; l.position = Vector3(e*x,q[1],q[3]); l.rotation.y = e*PI*0.5; l.visibility_range_end = 160; l.shaded = true; add_child(l); liv.append(l)
func logo(k: int) -> void: # the company's emblem, drawn once into a small texture
	if not id in ["tbox","treefer","tcont"]: return
	var sv := SubViewport.new(); sv.size = Vector2i(128,128); sv.transparent_bg = true; sv.disable_3d = true; sv.render_target_update_mode = SubViewport.UPDATE_ONCE; var i := UI.Ico.new(Company.LOGOS[k],128,UI.YEL); i.size = Vector2(128,128); sv.add_child(i); add_child(sv); liv.append(sv)
	for e in [-1,1]: var q := Sprite3D.new(); q.texture = sv.get_texture(); q.pixel_size = 0.0105; q.position = Vector3(e*1.295,2.45,10.4 if e < 0 else 0.9); q.rotation.y = e*PI*0.5; q.shaded = true; q.visibility_range_end = 160; add_child(q); liv.append(q)
func door(o: bool) -> void: want = 1.0 if o else 0.0; set_process(true)
func _process(dt: float) -> void:
	open = move_toward(open,want,dt*0.6); for k in doors.size(): doors[k].rotation.y = (-4.5 if k == 0 else 4.5)*smoothstep(0.0,1.0,open)
	if open == want: set_process(false)
func roll(dt: float, v: float) -> void: spin = fmod(spin-v*dt/float(spec.R),TAU); for w in wheels: w.get_child(0).rotation.x = -spin if w.position.x < 0 else spin
func at(z: float) -> Vector3: return global_transform*Vector3(0,0,z)
