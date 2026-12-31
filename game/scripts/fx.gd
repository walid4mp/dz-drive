class_name Fx extends Node3D
# tyre smoke, skid marks and paint splashes (pooled, drawn with three MultiMeshes)
var P: Play; var sm: MultiMesh; var sk: MultiMesh; var pm: MultiMesh; var S := []; var si := 0; var ki := 0; var pi := 0; var ct := 0.0; var last := {}; var mb: Material; var qb: QuadMesh
const NS := 90; const NK := 420; const NP := 40
func _mm(n: int, m: Mesh, mat: Material) -> MultiMesh:
	var i := MultiMeshInstance3D.new(); var q := MultiMesh.new(); q.transform_format = MultiMesh.TRANSFORM_3D; q.use_colors = true; q.mesh = m; q.instance_count = n; i.multimesh = q; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-1e5,-1e3,-1e5),Vector3(2e5,3e3,2e5)); add_child(i)
	for k in n: q.set_instance_transform(k,Transform3D(Basis().scaled(Vector3.ONE*0.0001),Vector3(0,-900,0)))
	return q
func setup(p: Play) -> void:
	P = p; var g := GradientTexture2D.new(); g.width = 64; g.height = 64; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5,0.5); g.fill_to = Vector2(0.5,0.0); var r := Gradient.new(); r.colors = PackedColorArray([Color(1,1,1,0.9),Color(1,1,1,0.45),Color(1,1,1,0)]); r.offsets = PackedFloat32Array([0,0.5,1]); g.gradient = r
	var m := StandardMaterial3D.new(); m.albedo_texture = g; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; var sh := ShaderMaterial.new(); sh.shader = load("res://shaders/smoke.gdshader"); sh.set_shader_parameter("tex",load("res://tex/smoke.png")); mb = sh; qb = QuadMesh.new(); sm = _mm(NS,qb,sh); for k in NS: S.append([Vector3.ZERO,Vector3.ZERO,9.0,1.0])
	var k2 := StandardMaterial3D.new(); k2.vertex_color_use_as_albedo = true; k2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; k2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k2.cull_mode = BaseMaterial3D.CULL_DISABLED; k2.render_priority = 1; var pl := PlaneMesh.new(); pl.size = Vector2(1,1); sk = _mm(NK,pl,k2)
	var k3 := StandardMaterial3D.new(); k3.albedo_texture = g; k3.vertex_color_use_as_albedo = true; k3.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; k3.alpha_scissor_threshold = 0.3; k3.cull_mode = BaseMaterial3D.CULL_DISABLED; pm = _mm(NP,pl,k3)
func cloud(n: int) -> MultiMeshInstance3D:
	var i := MultiMeshInstance3D.new(); var q := MultiMesh.new(); q.transform_format = MultiMesh.TRANSFORM_3D; q.use_colors = true; q.mesh = qb; q.instance_count = n; i.multimesh = q; i.material_override = mb; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-8,-2,-8),Vector3(16,10,16))
	for k in n: q.set_instance_transform(k,Transform3D(Basis().scaled(Vector3.ONE*0.0001),Vector3.ZERO))
	return i
func puff(p: Vector3, a := 1.0) -> void: S[si] = [p+Vector3(randf_range(-0.2,0.2),0.25,randf_range(-0.2,0.2)),Vector3(randf_range(-0.7,0.7),randf_range(0.7,1.5),randf_range(-0.7,0.7)),0.0,a]; si = (si+1)%NS
func tick(dt: float) -> void:
	var night: float = P.sky.night if P.sky else 0.0; var g := lerpf(0.92,0.30,night)
	for k in NS:
		var s: Array = S[k]; if s[2] > 2.6: continue
		s[2] += dt; s[0] += s[1]*dt; s[1] *= 1.0-dt*1.1; var z: float = 0.9+sqrt(s[2])*2.5; var a: float = clampf(1.0-s[2]/2.5,0,1)*minf(1.0,s[2]*7.0)*0.70*s[3]; sm.set_instance_transform(k,Transform3D(Basis().scaled(Vector3.ONE*(z if a > 0 else 0.0001)),s[0])); sm.set_instance_color(k,Color(g,g,g*1.02,a))
	ct -= dt; if not P.driving or P.seat >= 0: last.clear(); return
	var f := P.fwd(P.yaw); var r := Vector3(-f.z,0,f.x); var sl: bool = absf(P.slip) > 0.20 and P.vel.length() > 5 or P.burn or P.hud.inp.hand > 0.5 and P.vel.length() > 5; var air := P.pos.y > P.W.ground(P.pos.x,P.pos.z,P.pos.y)+0.2
	if not sl or air: last.clear(); return
	var zr: float = P.car.spec.zr; var hw: float = 0.0 if P.car.bike else P.car.spec.W*0.5-0.14; var smoke := ct <= 0; if smoke: ct = 0.040
	for sd in ([0.0] if P.car.bike else [-1.0,1.0]):
		var w: Vector3 = P.pos-f*zr+r*hw*sd; w.y = P.W.ground(w.x,w.z,P.pos.y)+0.045; if smoke: puff(w,1.0 if P.burn or absf(P.slip) > 0.35 else 0.5)
		if last.has(sd):
			var d: Vector3 = w-last[sd]; var l := d.length(); if l < 0.35: continue
			if l < 5:
				var x := d/l; var b := Basis(Vector3(-x.z,0,x.x).normalized()*0.20,Vector3.UP,x*(l+0.06)); sk.set_instance_transform(ki,Transform3D(b,(w+last[sd])*0.5)); sk.set_instance_color(ki,Color(0.02,0.02,0.02,0.55)); ki = (ki+1)%NK
		last[sd] = w
func paint(from: Vector3, dir: Vector3, hit: Dictionary) -> void:
	var c := Color.from_hsv(randf(),0.85,1.0); var p := from; if not hit.is_empty(): p = hit.p+Vector3(0,1.2,0)
	else:
		for k in 90: p += dir*0.5; if P.W.resolve(p.x,p.z,0.05).length() > 0.0001 or p.y < P.W.ground(p.x,p.z)+0.05: break
	var gy := P.W.ground(p.x,p.z)+0.05; var wall := p.y > gy+0.2 and hit.is_empty(); var b := Basis(Vector3.UP,randf()*TAU).scaled(Vector3.ONE*0.7); if wall: b = Basis(Vector3(0,1,0).cross(dir).normalized(),PI/2).scaled(Vector3.ONE*0.6)*b
	else: p.y = gy
	pm.set_instance_transform(pi,Transform3D(b,p-(dir*0.12 if wall else Vector3.ZERO))); pm.set_instance_color(pi,c); pi = (pi+1)%NP
