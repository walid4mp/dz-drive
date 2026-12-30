class_name Heavy extends CarOpen
# Trucks and buses: several axles, twin wheels, real doors and a full interior. Meshes come from dz-tools/trucks.py
var dr := []; var cargo := []; var dw := []; var da := []; var dt := []
static func wheels(c: CarVis, style: int) -> void:
	var s := c.spec; var t := style%4
	for ax in s.ax:
		for e in [-1,1]:
			var p := Node3D.new(); p.position = Vector3(e*(s.W*0.5-0.17),s.R,ax[0]); c.add_child(p); var w: MeshInstance3D = c._part(("wd_%d" if int(ax[2]) == 1 else "wt_%d")%t,p); w.scale = Vector3.ONE*float(s.R)
			p.set_meta("st",float(ax[1])); p.set_meta("l",e < 0); if e < 0: p.rotation.y = PI
			c.wheels.append(p)
static func spin(c: CarVis, steer: float) -> void:
	for w in c.wheels: var l: bool = w.get_meta("l"); w.rotation = Vector3(0,(PI if l else 0.0)+steer*float(w.get_meta("st")),0); w.get_child(0).rotation.x = -c.spin if l else c.spin
static func clear_glass(c: CarVis) -> ShaderMaterial:
	var g := ShaderMaterial.new(); g.shader = load("res://shaders/glass_clear.gdshader"); g.set_shader_parameter("env",CarVis.env()); g.set_shader_parameter("belt",-9.0); return g
static func cabin(c: CarVis) -> void:
	c.set_meta("cab",1); var g := clear_glass(c); for m in c.body.get_children(): if m is MeshInstance3D and m.has_meta("main"): m.free()
	var fix := func(m: MeshInstance3D): for s in m.mesh.get_surface_count(): if int(m.mesh.surface_get_name(s)) == 1: m.set_surface_override_material(s,g)
	fix.call(c._part("op_"+c.id,c.body)); var i := c._part("in_"+c.id,c.body); _tint(c,i); i.visibility_range_end = 60; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var o := Heavy.new(); o.car = c; c.body.add_child(o); c.op = o
	for k in c.spec.drs.size():
		var d: Array = c.spec.drs[k]; var p := Node3D.new(); p.position = Vector3(d[0],0,d[1]); c.body.add_child(p); fix.call(c._part("dr_%s_%s"%[c.id,("%d"%k) if c.spec.kind != "bus" else Heavy.busdoor(c.spec,k)],p)); o.dr.append(p); o.dw.append(0.0); o.da.append(0.0); o.dt.append(0.0)
	for k in c.spec.get("bdr",[]).size(): var d: Array = c.spec.bdr[k]; var p := Node3D.new(); p.position = Vector3(d[0],0,d[1]); c.body.add_child(p); c._part("bd_%s_%d"%[c.id,k],p); o.cargo.append(p)
	var z: Array = c.spec.sw; c.swheel = Node3D.new(); c.swheel.transform = Transform3D(Basis(Vector3.RIGHT,z[3]),Vector3(z[0],z[1],z[2])); c.body.add_child(c.swheel); c.swheel.set_meta("r",z[4]); c.swheel.add_child(Heavy.rim(z[4]))
	for q in c.spec.gq.size():
		var a: Array = c.spec.gq[q]; var dm := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(a[3],a[4]); dm.mesh = qm; var mt := StandardMaterial3D.new(); mt.albedo_texture = load("res://tex/dash.png"); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.uv1_scale = Vector3(0.5,1,1); mt.uv1_offset = Vector3(0.5*q,0,0); dm.material_override = mt; dm.position = Vector3(a[0],a[1],a[2]); dm.basis = Basis(Vector3.UP,a[6])*Basis(Vector3.RIGHT,a[5]); dm.visibility_range_end = 10; c.body.add_child(dm); c.dials.append(dm)
	o.set_process(false)
static func _tint(c: CarVis, i: MeshInstance3D) -> void: # seats and dashboard in the colours of the owner
	if c.tn.size() < 7 or int(c.tn[5])+int(c.tn[6]) == 0: return
	var m: ShaderMaterial = CarVis.shmat("trim").duplicate(); m.set_shader_parameter("env",CarVis.env()); m.set_shader_parameter("seat_on",1.0 if int(c.tn[5]) > 0 else 0.0); m.set_shader_parameter("seat",c.tint(5,Color.BLACK)); m.set_shader_parameter("dash_on",1.0 if int(c.tn[6]) > 0 else 0.0); m.set_shader_parameter("dash",c.tint(6,Color.BLACK))
	for s in i.mesh.get_surface_count(): if int(i.mesh.surface_get_name(s)) == 2: i.set_surface_override_material(s,m)
static func busdoor(s: Dictionary, k: int) -> String: # doors are stored front to rear, one or two leaves each
	var g := int(s.drs[k][4]); var n := 0; for q in k: if int(s.drs[q][4]) == g: n += 1
	return "%d%d"%[g,n]
static func rim(r: float) -> MeshInstance3D: # a big steering wheel with two spokes
	var b := ML.MB.new(); var ring := []; var t := 0.016
	for k in 33: var a := TAU*k/32; var row := PackedVector3Array(); for e in 9: var v := TAU*e/8; row.append(Vector3(cos(a)*(r+t*cos(v)),sin(a)*(r+t*cos(v)),t*sin(v))); if e == 8: ring.append(row)
	b.grid(ring,1.0,Color(0.03,0.03,0.032)); for a in [0.12,PI-0.12]: b.box(Transform3D(Basis(Vector3.BACK,a),Vector3(cos(a)*r*0.6,sin(a)*r*0.6,-0.010)),Vector3(r*0.82,0.045,0.014),Color(0.10,0.10,0.11))
	b.box(Transform3D(Basis(Vector3.BACK,PI*0.5),Vector3(0,-r*0.6,-0.010)),Vector3(r*0.8,0.05,0.014),Color(0.10,0.10,0.11)); b.loft(Transform3D(Basis(Vector3.RIGHT,PI*0.5),Vector3(0,0,-0.035)),[[0,0.001,0.001],[0,0.085,0.07],[0.03,0.085,0.07],[0.045,0.060,0.05],[0.047,0.001,0.001]],20,Color(0.05,0.05,0.055)); var m := MeshInstance3D.new(); m.mesh = b.commit(ArrayMesh.new(),ML.std("cabin",Color.WHITE,0.8)); m.visibility_range_end = 25; return m
# same calls as for a car: 1 driver's door, 2 passenger door, 6 cargo doors
func has(k: int) -> bool: return k == 6 and cargo.size() > 0 or k in [1,2] and dr.size() > 0
func _ids(k: int) -> Array: # which leaves belong to door k
	if car.spec.kind != "bus": return [mini(k-1,dr.size()-1)]
	var r := []; for q in dr.size(): if int(car.spec.drs[q][4]) == 0: r.append(q)
	return r
func group(g: int, open: bool) -> void: # bus: g = -1 all doors
	for q in dr.size(): if g < 0 or int(car.spec.drs[q][4]) == g: dw[q] = 1.0 if open else 0.0; dt[q] = 0.0
	on = true; set_process(true)
func swing(k: int, secs := 0.0) -> bool:
	if not has(k): return false
	if k == 6: want[6] = 1.0; tm[6] = secs
	else: for q in _ids(k): dw[q] = 1.0; dt[q] = secs
	on = true; set_process(true); return true
func shut(k: int) -> void:
	if k == 6: want[6] = 0.0
	elif k in [1,2]: for q in _ids(k): dw[q] = 0.0
	set_process(true)
func shut_all() -> void: shut(6); for q in dw.size(): dw[q] = 0.0; if q == 0: set_process(true)
func is_open(k: int) -> bool: return want[6] > 0.5 if k == 6 else dr.size() > 0 and k in [1,2] and dw[_ids(k)[0]] > 0.5
func any_open() -> bool: return dw.any(func(x): return x > 0.5) or want[6] > 0.5
func inner(v: bool) -> void: inn = v
func hatch() -> bool: return false
func _process(d: float) -> void:
	var mv := false
	for q in dr.size():
		if dt[q] > 0: dt[q] -= d; mv = true; if dt[q] <= 0: dw[q] = 0.0
		da[q] = move_toward(da[q],dw[q],d*(1.9 if car.spec.kind != "bus" else 1.1)); dr[q].rotation.y = float(car.spec.drs[q][2])*float(car.spec.drs[q][3])*smoothstep(0.0,1.0,da[q]); if da[q] > 0 or dw[q] > 0: mv = true
	if tm[6] > 0: tm[6] -= d; if tm[6] <= 0: want[6] = 0.0
	amt[6] = move_toward(amt[6],want[6],d*0.7); if amt[6] > 0 or want[6] > 0: mv = true
	for q in cargo.size(): cargo[q].rotation.y = (-4.5 if q == 0 else 4.5)*smoothstep(0.0,1.0,amt[6])
	on = mv; if not mv: set_process(false)
