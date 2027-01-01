class_name CarOpen extends Node3D
# Doors, bonnet and boot that really open. Built the first time something opens, gone from the picture when all is shut.
var car: CarVis; var amt := PackedFloat32Array([0,0,0,0,0,0,0]); var want := PackedFloat32Array([0,0,0,0,0,0,0]); var tm := PackedFloat32Array([0,0,0,0,0,0,0]); var pan := []; var shell := []; var keep := []; var bay: Node3D; var built := false; var on := false; var main: MeshInstance3D
static var SH := {}
const PICK := ["sahra","hilux","ranger","pkpick"]; const MID := ["f8","hura","p911","c911","pksport","concept"] # pickups have a bed instead of a boot; these carry the engine behind the seats
static func variant(s: Shader) -> Shader: # the same look, plus the panel cut and dark inner faces
	if SH.has(s): return SH[s]
	var c := s.code; var i := c.find("shader_type spatial;")+20; if not "cull_disabled" in c: c = c.insert(i,"\nrender_mode cull_disabled;")
	i = c.find("#include"); c = c.insert(i,"#include \"res://shaders/open.gdshaderinc\"\nuniform float op_inner = 0.0;\n")
	if "void vertex(){" in c: c = c.replace("void vertex(){","void vertex(){ oq = VERTEX; ")
	else: c = c.replace("void fragment(){","void vertex(){ oq = VERTEX; }\nvoid fragment(){")
	c = c.replace("void fragment(){","void fragment(){ panel_cut(oq); "); var e := c.find("void light()"); e = c.rfind("}",e if e > 0 else c.length()); c = c.insert(e," if (op_inner > 0.5 && FRONT_FACING && oq.z > oa.w+0.02 && oq.z < oa.x+0.60 && oq.y > ob.w-0.22 && oq.y < oc.x-0.2 && abs(oq.x) < ob.z-0.12) discard; if (!FRONT_FACING) { ALBEDO = vec3(0.24,0.24,0.25); EMISSION = vec3(0.085); } else if (op_inner > 0.5 && oq.z > oa.w+0.005 && oq.z < 1.7 && abs(oq.x) < ob.z-0.04 && oq.y < oc.x-0.25) { ALBEDO = vec3(0.05); EMISSION = vec3(0.012); METALLIC = 0.0; ROUGHNESS = 1.0; SPECULAR = 0.0; } ")
	var n := Shader.new(); n.code = c; SH[s] = n; return n
func has(k: int) -> bool:
	if car == null or car.bike: return false
	return not (k in [3,4] and car.spec.d3 > 8.0) and not (k == 6 and car.id in PICK)
func _hinge(k: int) -> Vector3:
	var s := car.spec; var hw: float = s.W*0.5; var hl: float = s.L*0.5
	match k:
		1,2: return Vector3((-1.0 if k == 1 else 1.0)*(hw-0.06),0,s.d1)
		3,4: return Vector3((-1.0 if k == 3 else 1.0)*(hw-0.06),0,s.d2)
		5: return Vector3(0,s.belt-0.02,s.hood)
	return Vector3(0,s.H-0.07,hl-0.16-(s.H-0.05-s.pr[0]-0.07)*_slope()) if hatch() else Vector3(0,s.belt,s.boot-0.20)
func hatch() -> bool: return car.spec.L*0.5-car.spec.boot < 0.2
func _slope() -> float: return 0.62/maxf(0.3,car.spec.H-0.12-car.spec.pr[0])
func _mat(m: ShaderMaterial, part: int) -> ShaderMaterial:
	var s := car.spec; var n := ShaderMaterial.new(); n.shader = variant(m.shader)
	for u in m.shader.get_shader_uniform_list(): var v = m.get_shader_parameter(u.name); if v != null: n.set_shader_parameter(u.name,v)
	n.set_shader_parameter("op_part",part); n.set_shader_parameter("oa",Vector4(s.d1,s.d2,s.d3,s.hood)); n.set_shader_parameter("ob",Vector4(s.boot,s.L*0.5,s.W*0.5,s.belt)); n.set_shader_parameter("oc",Vector4(s.H,s.pr[0]+0.07,_slope(),0.0 if car.id in PICK else 1.0)); n.set_shader_parameter("ow",Vector4(s.zf,s.zr,s.R,0)); n.set_shader_parameter("ohatch",1.0 if hatch() else 0.0); return n
func _src(i: int) -> ShaderMaterial: return keep[i]
func _build() -> void:
	built = true; pan = [null,null,null,null,null,null,null]
	for m in car.body.get_children(): if m is MeshInstance3D and m.mesh == CarVis.res("car_"+car.id): main = m
	for i in main.mesh.get_surface_count(): keep.append(main.get_surface_override_material(i)); shell.append(_mat(keep[i],0))
	bay = Node3D.new(); add_child(bay); var s := car.spec; var hl: float = s.L*0.5; var w: float = s.W*0.5; var b := ML.MB.new(); var z0 := -hl+0.42; var z1: float = s.hood-0.02; var zm := (z0+z1)*0.5; var d := z1-z0; var k := Color(0.03,0.03,0.035); var g := Color(0.16,0.165,0.17)
	b.bx(Vector3(0,0.34,zm),Vector3(w*1.5,0.05,d),k); b.bx(Vector3(-0.02,0.50,zm+0.03),Vector3(0.52,0.28,d*0.62),g); b.bx(Vector3(-0.02,0.655,zm+0.03),Vector3(0.46,0.05,d*0.50),Color(0.05,0.05,0.055)); for q in 4: b.bx(Vector3(-0.17+q*0.10,0.685,zm+0.03),Vector3(0.05,0.02,d*0.34),Color(0.35,0.05,0.04))
	b.bx(Vector3(w*0.52,0.56,zm+d*0.18),Vector3(0.22,0.20,0.17),Color(0.02,0.06,0.16)); b.bx(Vector3(w*0.52+0.05,0.67,zm+d*0.18),Vector3(0.03,0.03,0.03),Color(0.6,0.05,0.04)); b.bx(Vector3(-w*0.52,0.56,zm-d*0.15),Vector3(0.20,0.18,0.22),Color(0.55,0.56,0.52)); b.bx(Vector3(-w*0.52,0.665,zm-d*0.15),Vector3(0.08,0.03,0.08),Color(0.10,0.25,0.55)); b.bx(Vector3(0,0.52,z0+0.05),Vector3(w*1.2,0.26,0.05),k*0.6)
	b.bx(Vector3(0,0.50,hl-0.62),Vector3(w*1.30,0.05,0.95),Color(0.05,0.05,0.052)); b.bx(Vector3(0.22,0.60,hl-0.55),Vector3(0.42,0.17,0.26),Color(0.20,0.05,0.04))
	if car.id in MID: # luggage tub in the nose, engine in the back
		b = ML.MB.new(); var e0: float = s.boot-0.10; var em := (e0+hl-0.35)*0.5; b.bx(Vector3(0,0.36,zm),Vector3(w*1.2,0.05,d),k*2.0); for q in [-1,1]: b.bx(Vector3(q*w*0.60,0.46,zm),Vector3(0.04,0.22,d),k*2.0)
		b.bx(Vector3(0,0.46,z0+0.03),Vector3(w*1.2,0.22,0.04),k*2.0); b.bx(Vector3(0,0.46,z1),Vector3(w*1.2,0.22,0.04),k*2.0); b.bx(Vector3(0,0.42,em),Vector3(w*1.3,0.05,hl-0.35-e0),k); b.bx(Vector3(0,0.54,em),Vector3(0.50,0.20,0.44),g)
		for q in [-1,1]: b.box(Transform3D(Basis(Vector3.BACK,q*-0.6),Vector3(q*0.17,0.64,em)),Vector3(0.18,0.08,0.42),Color(0.45,0.04,0.03))
		b.bx(Vector3(0,0.66,em),Vector3(0.12,0.06,0.36),Color(0.35,0.36,0.38))
	var n := MeshInstance3D.new(); n.mesh = b.commit(ArrayMesh.new(),ML.std("cabin",Color.WHITE,0.9)); bay.add_child(n)
var inn := false
func inner(v: bool) -> void: # seen from the seats: roof, pillars and doors get their inner side
	if inn == v or car == null or car.bike: return
	inn = v; if not built: _build(); bay.visible = false
	for m in shell: m.set_shader_parameter("op_inner",1.0 if v else 0.0)
	if not on: for i in keep.size(): main.set_surface_override_material(i,shell[i] if v and int(main.mesh.surface_get_name(i)) != 1 else keep[i])
func _panel(k: int) -> void:
	var p := Node3D.new(); p.position = _hinge(k); add_child(p); var m := MeshInstance3D.new(); m.mesh = main.mesh; m.position = -p.position; m.lod_bias = 0.6; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(m); pan[k] = p
	for i in main.mesh.get_surface_count(): m.set_surface_override_material(i,_mat(keep[i],k))
func swing(k: int, secs := 0.0) -> bool: # open; with secs it closes by itself
	if not has(k): return false
	if not built: _build()
	if pan[k] == null: _panel(k)
	want[k] = 1.0; tm[k] = secs; set_process(true); return true
func shut(k: int) -> void: want[k] = 0.0; tm[k] = 0.0
func shut_all() -> void: for k in range(1,7): shut(k)
func is_open(k: int) -> bool: return want[k] > 0.5
func _process(dt: float) -> void:
	if not built or main == null or not is_instance_valid(main): set_process(false); return
	var mask := 0
	for k in range(1,7):
		if pan[k] == null: continue
		if tm[k] > 0.0:
			tm[k] -= dt; if tm[k] <= 0.0: want[k] = 0.0
		amt[k] = move_toward(amt[k],want[k],dt*(3.4 if k < 5 else 1.8)); var a := smoothstep(0.0,1.0,amt[k]); pan[k].visible = amt[k] > 0.0
		if amt[k] > 0.0: mask |= 1 << (k-1)
		match k:
			1,3: pan[k].rotation.y = -1.12*a
			2,4: pan[k].rotation.y = 1.12*a
			5: pan[k].rotation.x = 0.95*a
			6: pan[k].rotation.x = -(1.25 if hatch() else 1.05)*a
	if on != (mask > 0):
		on = mask > 0; bay.visible = on; for i in keep.size(): main.set_surface_override_material(i,shell[i] if on or inn and int(main.mesh.surface_get_name(i)) != 1 else keep[i])
		if car.has_meta("sides"): var sd = car.get_meta("sides"); if is_instance_valid(sd): sd.visible = not on
	for m in shell: m.set_shader_parameter("op_mask",mask)
	if on: for i in keep.size(): if keep[i] == car.lamp: for u in ["lights","brake"]: shell[i].set_shader_parameter(u,car.lamp.get_shader_parameter(u))
	if mask == 0: set_process(false)
