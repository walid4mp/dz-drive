class_name Human extends Node3D
# Realistic skinned people (CC0 MakeHuman bodies and clothes, see CREDITS). look: {f,skin,hair,hc,top,tc,pants,shoe,glasses,beard}
static var JT := {}; static var RS := {}; static var MT := {}
var sk: Skeleton3D; var B := {}; var tag := "m"; var phase := 0.0; var amp := 0.0; var idle := randf()*9.0; var curl := -1.0; var helmet := []; var hairs := []; var q0 := {}; var py := 0.0; var head: BoneAttachment3D
static func res(n: String) -> Resource:
	if not RS.has(n): RS[n] = load("res://human/"+n)
	return RS[n]
static func mt(tex: String, col := Color.WHITE, rough := 0.85, cut := false) -> StandardMaterial3D:
	var k := tex+col.to_html()
	if not MT.has(k):
		var m := StandardMaterial3D.new(); m.albedo_texture = null if tex == "" else (load("res://tex/"+tex.substr(1)) if tex[0] == "@" else res(tex)); m.albedo_color = col; m.roughness = rough
		if cut: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.12 if tex.begins_with("brow") else 0.35; m.texture_repeat = tex[0] != "@"; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		MT[k] = m
	return MT[k]
var low := false
func _add(n: String, m: Material, near := false) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = res(("lo_" if low else "")+tag+"_"+n+".res"); i.material_override = m; sk.add_child(i); i.skin = RS[tag+"skin"]; i.skeleton = NodePath(".."); i.lod_bias = 0.7
	if near: i.visibility_range_end = 26.0; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i
func setup(k: Dictionary, lo := false) -> Human:
	low = lo
	for c in get_children(): c.free()
	var f := bool(k.f); tag = "f" if f else "m"; B.clear(); hairs.clear(); helmet.clear(); curl = -1.0
	if JT.is_empty(): JT = JSON.parse_string(FileAccess.get_file_as_string("res://human/joints.json"))
	sk = Skeleton3D.new(); var js: Array = JT[tag]; var gp := []; var sn := Skin.new()
	for j in js:
		var i := sk.get_bone_count(); sk.add_bone(j[0]); B[j[0]] = i; var p := Vector3(j[2],j[3],j[4]); gp.append(p); var pa := int(j[1]); if pa >= 0: sk.set_bone_parent(i,pa)
		sk.set_bone_rest(i,Transform3D(Basis(),p-(gp[pa] if pa >= 0 else Vector3.ZERO))); sn.add_bind(i,Transform3D(Basis(),-p))
	if not RS.has(tag+"skin"): RS[tag+"skin"] = sn
	sk.reset_bone_poses(); add_child(sk); py = gp[B.pelvis].y
	for s in ["l","r"]: # rotation that brings the A-pose arm down to the side
		var d: Vector3 = (gp[B["lowerarm_"+s]]-gp[B["upperarm_"+s]]).normalized(); var sg := signf(d.x); q0[s] = Quaternion(d,Vector3(sg*0.16,-1,0.03).normalized()); var e: Vector3 = (gp[B["hand_"+s]]-gp[B["lowerarm_"+s]]).normalized(); q0["e"+s] = Quaternion(e,d.lerp(e,0.35).normalized()); q0["g"+s] = sg
		q0["c"+s] = [(gp[B["middle_01_"+s]]-gp[B["hand_"+s]]).normalized(),(gp[B["index_01_"+s]]-gp[B["pinky_01_"+s]]).normalized()]
	var tc: Color = k.tc; var top := int(k.top); var skn: Color = k.skin; var ref := Color(0.90,0.70,0.56); var st := Color(clampf(skn.r/ref.r,0.3,1.06),clampf(skn.g/ref.g,0.25,1.06),clampf(skn.b/ref.b,0.2,1.06)); var long := top != 1 and top != 2
	_add("body_long" if long else "body_short",mt("skin_f.jpg" if f else ("skin_mb.jpg" if k.beard else "skin_m.jpg"),st,0.62)); _add("eyes",mt("eye.jpg",Color.WHITE,0.15),true); _add("brow",mt("brow.png",Color(0.12,0.09,0.08),0.9,true),true)
	if f: _add("lash",mt("lash.png",Color(0.05,0.05,0.05),0.9,true),true)
	var jean: Color = k.pants; var jm := mt("jeans_f.jpg" if f else "jeans_m.jpg",jean.lightened(0.18)*1.25 if jean.b > jean.r*1.25 else jean*1.35,0.9)
	if top == 3 and not f: _add("jacket",mt("jacket.jpg",(Color.WHITE*0.5+tc*0.9)*1.2,0.85))
	else:
		if top == 3: _add("knit",mt("sweater.jpg",tc*1.15,0.9)); _add("skirt",mt("skirt.jpg",(k.pants as Color)*1.2,0.9)).material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
		else: _add("jeans",jm); _add(["hoodie","tee","polo"][top],mt(["sweater.jpg","tee.jpg","polo.jpg"][top],tc*1.15,0.88))
		if top == 0: _add("hood",mt("",tc*0.9,0.95)); _add("dback",mt("@hoodie.png",Color.WHITE,0.8,true)); _add("dchest",mt("@hoodie.png",Color.WHITE,0.8,true),true)
	_add("shoes",mt("shoes.jpg",(k.shoe as Color)*1.2,0.6)); var hc: Color = k.hc; var hc2 := Color(hc.r*1.9+0.03,hc.g*1.9+0.03,hc.b*1.9+0.03)
	match int(k.hair):
		0: hairs.append(_add("hair_a",mt("hair_ma.png",hc2,0.7,true)))
		1:
			if not f: hairs.append(_add("hair_c",mt("hair_mb.png",hc2,0.7,true)))
			hairs.append(_add("cap",mt("",k.get("cap",Color(0.75,0.06,0.08)),0.85)))
		2: hairs.append(_add("hair_a",mt("hair_fa.png",hc2,0.6,true)))
		3: hairs.append(_add("hijab",mt("hijab.jpg",hc*1.1,0.95)))
		4: hairs.append(_add("hair_b",mt("hair_fb.png",hc2,0.6,true)))
	if k.glasses: hairs.append(_add("glasses",mt("",Color(0.015,0.015,0.02),0.12),true))
	animate(0.0,0.0,0); return self
func ride(on: bool) -> void:
	if on and helmet.is_empty(): helmet.append(_add("helmet",mt("helmet.jpg",Color(0.10,0.10,0.12),0.2)))
	for h in helmet: h.visible = on
	for h in hairs: h.visible = not on
func R(b: String, e: Vector3) -> void: sk.set_bone_pose_rotation(B[b],Quaternion(Basis.from_euler(e)))
func Q(b: String, q: Quaternion) -> void: sk.set_bone_pose_rotation(B[b],q)
func _curl(c: float) -> void:
	if absf(c-curl) < 0.01: return
	curl = c
	for s in ["l","r"]:
		var d: Vector3 = q0["c"+s][0]; var w: Vector3 = q0["c"+s][1]; var ax := (w-d*w.dot(d)).normalized()*(-1.0 if s == "l" else 1.0)*CURL
		for n in ["index","middle","ring","pinky"]: for j in 3: Q("%s_0%d_%s"%[n,j+1,s],Quaternion(ax,c*[0.55,0.75,0.5][j]*(1.0+0.15*["index","middle","ring","pinky"].find(n))))
		Q("thumb_02_"+s,Quaternion(ax,c*0.3))
const CURL := 1.0
# mode: 0 move, 1 sit, 2 wave, 3 ride a motorbike, 4 talk, 5 hitch-hike, 6 lying, 7 pillion seat, 8 phone, 9 getting up, 10 hold an item
var lie := 0.0
func animate(dt: float, speed: float, mode := 0) -> void:
	if sk == null: return
	var run := clampf((speed-2.2)/3.0,0,1); amp = move_toward(amp,clampf(speed/1.5,0,1),dt*6); phase = fmod(phase+dt*(speed*(3.7-1.2*run)),TAU); idle += dt
	lie = move_toward(lie,1.0 if mode == 6 else 0.0,dt*(4.0 if mode == 6 else 1.6)); sk.rotation.x = lie*PI*0.5; sk.position.y = lie*0.13
	var sit := 1.0 if mode == 1 or mode == 7 else 0.0; var rd := 1.0 if mode == 3 else 0.0; var br := sin(idle*1.7)*0.012; var sway := sin(idle*0.6)*0.018*(1.0-amp)*(1.0-sit)*(1.0-rd); var sn := sin(phase)
	sk.set_bone_pose_position(B.pelvis,sk.get_bone_rest(B.pelvis).origin+Vector3(sway,-0.012*amp-0.045*run+absf(sn)*0.03*amp-(py-0.50)*sit,0)); R("pelvis",Vector3(0.12*run*-1.0,sn*0.10*amp,sway*0.8-cos(phase)*0.035*amp))
	R("spine_01",Vector3(-0.03*amp-0.08*run-0.22*rd,-sn*0.10*amp,-sway)); R("spine_02",Vector3(br-0.04*run-0.20*rd,-sn*0.10*amp,cos(phase)*0.02*amp)); R("spine_03",Vector3(br-0.14*rd,-sn*0.06*amp,0)); R("neck_01",Vector3(0.06*run+0.2*rd,sn*0.07*amp,0)); R("head",Vector3(0.10*run+0.30*rd-br,sin(idle*0.37)*0.12*(1.0-amp)*(1.0-rd),0))
	for s in ["r","l"]:
		var p := phase+(0.0 if s == "r" else PI); var sg: float = q0["g"+s]; var sw := sin(p); var c := cos(p)
		var th := lerpf(sw*(0.44+0.40*run)*amp+0.10*run,1.45,sit); var kn := lerpf(-(maxf(0.0,c)*(0.85+0.75*run)+0.05+0.15*run)*amp-0.015,-1.45,sit); if rd > 0: th = 1.18; kn = -1.62
		R("thigh_"+s,Vector3(th,0,sg*(-0.10*(1.0-0.5*sit) if rd == 0 else 0.10))); R("calf_"+s,Vector3(kn,0,0)); R("foot_"+s,Vector3((maxf(0.0,-sw)*-0.35+maxf(0.0,sw)*0.22)*amp+(0.30 if rd > 0 else 0.0),0,sg*(0.10 if rd == 0 else 0.0))); R("ball_"+s,Vector3(maxf(0.0,-sw)*maxf(0.0,c*0.5+0.5)*0.5*amp,0,0))
		var ax := -sw*(0.40+0.42*run)*amp+0.55*sit+0.98*rd; var qa := Quaternion(Vector3.RIGHT,ax)*Quaternion(Vector3.BACK,sg*(0.02+0.05*run+0.20*rd)); var el := 0.14+(0.22+1.15*run)*amp+0.55*sit+0.15*rd
		if mode == 2 and s == "r": qa = Quaternion(Vector3.BACK,2.15*sg); el = 0.0
		if s == "r":
			match mode:
				4: qa = Quaternion(Vector3.RIGHT,0.35+0.18*sin(idle*3.1))*Quaternion(Vector3.BACK,sg*0.18); el = 1.15+0.35*sin(idle*4.3)
				5: qa = Quaternion(Vector3.BACK,1.25*sg)*Quaternion(Vector3.RIGHT,0.25); el = 0.15
				8: qa = Quaternion(Vector3.RIGHT,0.55)*Quaternion(Vector3.BACK,sg*0.25); el = 2.15
				10: qa = Quaternion(Vector3.RIGHT,1.35); el = 0.1
		var q: Quaternion = q0[s]; Q("upperarm_"+s,qa*q); var bend := Quaternion(Vector3.RIGHT,el)
		if mode == 2 and s == "r": bend = Quaternion(Vector3.BACK,sg*(0.55+0.35*sin(idle*9.0)))
		Q("lowerarm_"+s,q.inverse()*bend*q*(q0["e"+s] as Quaternion))
	_curl(1.35 if rd > 0 else (0.25 if mode == 2 else 0.42+0.5*run))
# static riding pose: hands on the grips and feet on the pegs (two-bone solve, rests have no rotation)
func _ik(a: String, b: String, c: String, T: Vector3, pole: Vector3) -> Basis:
	sk.force_update_all_bone_transforms(); var ga := sk.get_bone_global_pose(B[a]); var pb := sk.get_bone_global_pose(sk.get_bone_parent(B[a])).basis
	var u := sk.get_bone_rest(B[b]).origin; var w := sk.get_bone_rest(B[c]).origin; var l1 := u.length(); var l2 := w.length(); var d := T-ga.origin; var D := clampf(d.length(),absf(l1-l2)+0.01,l1+l2-0.004); d = d.normalized()
	var ca := clampf((l1*l1+D*D-l2*l2)/(2*l1*D),-1,1); var pn := (pole-d*pole.dot(d)).normalized(); var k := d*(l1*ca)+pn*(l1*sqrt(1-ca*ca)); var g1 := Basis(Quaternion(u.normalized(),k.normalized())); var g2 := Basis(Quaternion(w.normalized(),(d*D-k).normalized()))
	Q(a,(pb.inverse()*g1).get_rotation_quaternion()); Q(b,(g1.inverse()*g2).get_rotation_quaternion()); return g2
func pose_bike(s: Dictionary) -> void:
	animate(0.0,0.0,0); var L: float = s.lean; sk.set_bone_pose_position(B.pelvis,Vector3(0,s.seat[0]+0.115,s.seat[1])); R("pelvis",Vector3(-L*0.45,0,0)); R("spine_01",Vector3(-L*0.25,0,0)); R("spine_02",Vector3(-L*0.2,0,0)); R("spine_03",Vector3(-L*0.1,0,0)); R("neck_01",Vector3(L*0.4,0,0)); R("head",Vector3(L*0.48,0,0))
	for q in ["r","l"]:
		var g: float = q0["g"+q]; var h := _ik("upperarm_"+q,"lowerarm_"+q,"hand_"+q,Vector3(s.grip[0]*g,s.grip[1]+0.025,s.grip[2]+0.075),Vector3(g*0.8,-0.5,0.2)); Q("hand_"+q,Quaternion.IDENTITY)
		var c := _ik("thigh_"+q,"calf_"+q,"foot_"+q,Vector3(s.peg[0]*g,s.peg[1]+0.095,s.peg[2]+0.07),Vector3(g*0.22,0.3,-1)); Q("foot_"+q,(c.inverse()*Basis.from_euler(Vector3(-0.12,0,0))).get_rotation_quaternion())
	_curl(1.3)
