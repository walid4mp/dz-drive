class_name Human extends Node3D
# Realistic skinned people (CC0 MakeHuman bodies and clothes, see CREDITS). look: indices into the Wear tables
static var JT := {}; static var RS := {}; static var MT := {}
var sk: Skeleton3D; var B := {}; var tag := "m"; var phase := 0.0; var amp := 0.0; var idle := randf()*9.0; var curl := -1.0; var helmet := []; var hairs := []; var q0 := {}; var py := 0.0; var head: BoneAttachment3D
static func res(n: String) -> Resource:
	if not RS.has(n): RS[n] = load("res://human/"+n)
	return RS[n]
static func mt(tex: String, col := Color.WHITE, rough := 0.85, cut := false, two := false) -> StandardMaterial3D:
	var k := tex+col.to_html()+("2" if two else "")+str(rough)
	if not MT.has(k):
		var m := StandardMaterial3D.new(); m.albedo_texture = null if tex == "" else (load("res://tex/"+tex.substr(1)) if tex[0] == "@" else res(tex)); m.albedo_color = col; m.roughness = rough
		if cut: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.12 if tex.begins_with("brow") else 0.35; m.texture_repeat = tex[0] != "@"; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if two: m.cull_mode = BaseMaterial3D.CULL_DISABLED
		MT[k] = m
	return MT[k]
static func _metal(c: Color) -> StandardMaterial3D: var m := mt("",c,0.22,false,true); m.metallic = 0.75; m.emission_enabled = true; m.emission = c*0.10; return m
var aim := 0.0 # seconds a gun stays raised after a shot
var held: BoneAttachment3D; var hold_mode := 0; var hid := ""
func hold(id: String, c := Color.WHITE) -> void: # shows a piece of equipment in the right hand
	if held and is_instance_valid(held): held.free()
	held = null; hid = id; hold_mode = 0; if id == "" or sk == null: return
	hold_mode = 10 if id in ["torch","paint","mega","bino"] else 11; aim = 1.0 if id in Gear.GUNS else 0.0; for q in 12: animate(0.05,0.0,hold_mode)
	sk.force_update_all_bone_transforms(); var g := sk.get_bone_global_pose(B.hand_r); held = BoneAttachment3D.new(); held.bone_name = "hand_r"; sk.add_child(held); var m := Gear.mesh(id,c); held.add_child(m)
	var tip := sk.get_bone_global_pose(B.middle_01_r).origin; m.transform = Transform3D(g.basis.orthonormalized().inverse(),Vector3.ZERO)*Transform3D(m.transform.basis,(tip-g.origin)*0.85+Vector3(0.0,0.0,-0.02)+{"ball":Vector3(-0.03,0.13,-0.02),"shield":Vector3(-0.10,0,0),"bino":Vector3(-0.05,0.03,0)}.get(id,Vector3.ZERO)); aim = 0.0
	if id in Gear.MELEE or id == "target": # the handle lies across the palm, whatever the arm does
		var fw: Vector3 = q0["cr"][0]; var up: Vector3 = (q0["cr"][1]-fw*fw.dot(q0["cr"][1])).normalized(); m.transform = Transform3D(Basis(up.cross(-fw),up,-fw),(sk.get_bone_rest(B.middle_01_r).origin)*0.85+fw.cross(up)*0.0)
		if id == "target": m.scale = Vector3.ONE*0.5; m.position -= m.basis.y*0.7
var low := false; var L := {}; var cloak: MeshInstance3D
func _hair(i: MeshInstance3D) -> void: hairs.append(i) # everything that comes off under a helmet
func _add(n: String, m: Material, near := false) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = res(("lo_" if low else "")+tag+"_"+n+".res"); i.material_override = m; i.name = n; sk.add_child(i); i.lod_bias = 0.7
	if G.safe < 2: i.skin = RS[tag+"skin"]; i.skeleton = NodePath("..") # after two failed starts people are drawn stiff: moving skeletons crash some graphics drivers
	if near: i.visibility_range_end = 26.0; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i
func setup(k: Dictionary, lo := false) -> Human:
	low = lo; held = null
	for c in get_children(): c.free()
	var f := bool(k.f); tag = "f" if f else "m"; B.clear(); _bi.clear(); _was = 0; _fade = 0.0; hairs.clear(); helmet.clear(); cloak = null; curl = -1.0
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
	var w := Wear.clean(k.get("w",k)); L = w; var gi: float = [0.945,1.0,1.075][w.build]; var gt: float = [0.955,1.0,1.045][w.tall]; sk.scale = Vector3(gi*lerpf(1.0,gt,0.5),gt,gi*lerpf(1.0,gt,0.5)); var d: Dictionary = Wear.TOPS[w.top]; var tc: Color = Wear.COL[w.tc]; var pc: Color = Wear.PANT[w.pants]
	var skn: Color = G.SKIN[w.skin]; var ref := Color(0.90,0.70,0.56); var st := Color(clampf(skn.r/ref.r,0.3,1.06),clampf(skn.g/ref.g,0.25,1.06),clampf(skn.b/ref.b,0.2,1.06)); var stx := "skin_"+tag; var mesh_beard: bool = w.beard == 1 and (w.age > 0 or w.skin == 3)
	if w.skin == 3: stx += "q" if w.age == 2 else "k"; st = Color(1.05,1.0,0.98)
	elif w.age > 0: stx += "o" if w.age == 2 else "a"
	elif w.beard == 1 and not f: stx += "b"
	var sm := mt(stx+".jpg",st,0.62); _add("trunk_"+("suit" if f and w.top in [10,24] else str(d.body)),sm); _add("head_%d"%w.face,sm); _add("eyes",mt("eye.jpg",Color.WHITE,0.15),true); var bw := Color(0.12,0.09,0.08) if w.age < 2 else Color(0.45,0.43,0.40); _add("brow",mt("brow.png",bw,0.9,true),true)
	if f: _add("lash",mt("lash.png",Color(0.05,0.05,0.05),0.9,true),true)
	match int(w.top):
		0: _add("hoodie",mt("sweater.jpg",tc*1.15,0.88)); _add("hood",mt("",tc*0.9,0.95)); _add("dback",mt("@hoodie.png",Color.WHITE,0.8,true)); _add("dchest",mt("@hoodie.png",Color.WHITE,0.8,true),true)
		3: _add("knit",mt("sweater.jpg",tc*1.15,0.9))
		_:
			for q in d.m:
				var tx: String = q[1]; if tx == "suit": tx = "suit_%s.jpg"%tag
				var c: Color = q[2] if q[2] is Color else (tc*1.3 if q[2] == "c" else ((Color.WHITE*0.5+tc*0.9)*1.2 if q[2] == "half" else (Color.WHITE*0.72+tc*0.55 if q[2] == "pale" else (Color.WHITE*1.1+tc*3.0 if q[2] == "lift" else Color.WHITE)))); c.a = 1.0
				var i := _add(q[0],mt(tx,c,q[3],tx.ends_with("png"),q[0] in ["cloak","caftan","robe","robe_cape","kabyle","even","summer","suit","fsuit","tux","bow","dbsuit","jup"]))
				if q[0] == "cloak": cloak = i
	if not d.get("full",false):
		var bi: int = d.get("set",w.bot) if w.top == 8 else w.bot; if w.top == 3: bi = 5
		var bd: Dictionary = Wear.BOTS[bi]
		if bi == 0: _add("jeans",mt("jeans_%s%s.jpg"%[tag,"" if pc.b > pc.r*1.25 else "g"],pc.lightened(0.18)*1.25 if pc.b > pc.r*1.25 else pc*1.3,0.9))
		else: _add(bd.m[0],mt(bd.m[1],(tc if w.top == 8 else pc)*1.35,0.9,bd.m[1].ends_with("png"),bi == 5)); if bd.has("x"): _add(bd.x,mt("stripe.png",Color.WHITE,0.8,true))
	var sh: Dictionary = Wear.SHOES[w.shoe]; var stex: String = sh.m[1]; if stex == "sh_ank": stex += tag+".jpg"
	if w.top != 26: _add(sh.m[0],mt(stex,Color.WHITE if sh.m[2] == "n" else (Wear.COL[w.shc] as Color)*1.2,0.6))
	var hc: Color = G.HAIRC[w.hc] if w.age < 2 or w.hair == 3 else Color(0.42,0.41,0.40); var hc2 := Color(hc.r*1.45+0.03,hc.g*1.45+0.03,hc.b*1.45+0.03)
	var hat: Dictionary = Wear.HATS[w.hat]; var covered: bool = w.hat > 0 and not hat.get("keep",false); var hr := Wear.hair(w.hair)
	if w.hair == 3: _hair(_add("hijab",mt("hijab.jpg",hc*1.1,0.95)))
	elif covered and hr[3] != "": _hair(_add("hair_c",mt("hair_fa.png" if f else "hair_mb.png",hc2,0.7,true)))
	elif hr[3] != "": _hair(_add(hr[3],mt(hr[4],hc2,0.65,true)))
	if w.hat > 0:
		var hcol: Color = hat.get("fix",Wear.COL[w.htc]); if w.hat == 13: hcol = tc*1.2 if w.top in [13,14,15] else hcol
		_hair(_add(hat.m[0],mt(hat.m[1],hcol*(1.3 if hat.m[1] != "" else 1.0),0.35 if w.hat in [10,11] else 0.88,false,true)))
	if w.glasses > 0: var gl: Dictionary = Wear.GLASS[w.glasses]; _hair(_add(gl.m[0],mt(gl.m[1],gl.m[2],0.12,gl.m[1] != "",true),true))
	if w.beard > 1 or mesh_beard: var be: Dictionary = Wear.BEARDS[3 if mesh_beard else w.beard]; _hair(_add(be.m[0],mt(be.m[1],Color(hc.r*2.2+0.02,hc.g*2.2+0.02,hc.b*2.2+0.02),0.8,true)))
	if w.neck in [1,2]: _add("chain",_metal(Color(0.95,0.68,0.22) if w.neck == 1 else Color(0.80,0.82,0.85)),true)
	elif w.neck == 3: _add("scarf",mt("wool.jpg",(Wear.COL[w.nc] as Color)*1.3,0.97,false,true))
	if w.watch > 0: _add("watch_s",_metal(Color(0.95,0.68,0.22)) if w.watch == 1 else mt("",Color(0.02,0.02,0.02),0.7),true); _add("watch_f",_metal(Color(0.98,0.80,0.40) if w.watch == 1 else Color(0.20,0.21,0.23)),true)
	if w.bag == 1: var bm := mt("wool.jpg",(Wear.COL[w.bgc] as Color)*1.25,0.85); _add("pack",bm); _add("straps",mt("",(Wear.COL[w.bgc] as Color)*0.6,0.9,false,true))
	elif w.bag == 2: _add("cross",mt("",(Wear.COL[w.bgc] as Color)*0.8,0.6))
	if w.glove > 0: _add("gloves",mt("",[Color.BLACK,Color(0.03,0.03,0.035),Color(0.32,0.17,0.08),Color(0.65,0.04,0.05)][w.glove],0.55),true)
	match int(w.mask):
		1: _hair(_add("facemask",mt("facemask.png",(Wear.COL[w.mc] as Color)*1.05,0.9,true)))
		2: _hair(_add("domino",mt("domino.png",(Wear.COL[w.mc] as Color)*1.3,0.5,true)))
		3: _hair(_add("catmask",mt("catmask.png",Color.WHITE,0.5,true)))
	animate(0.0,0.0,0); return self
func ride(on: bool) -> void:
	if on and helmet.is_empty():
		var c: Color = Wear.COL[int(L.get("hmc",0))]; helmet.append(_add("helmet",mt("helmet.jpg",c*1.25+Color(0.04,0.04,0.05),0.2)) if int(L.get("helm",0)) == 0 else _add("openhelm",mt("",c+Color(0.03,0.03,0.03),0.2,false,true)))
	for h in helmet: h.visible = on
	for h in hairs: h.visible = not on
	if cloak: cloak.visible = not on
	if on and int(L.get("helm",0)) == 1 and int(L.get("glasses",0)) > 0: for h in hairs: if h.name.begins_with("gl") or h.name.begins_with("aviator"): h.visible = true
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
# ---- recorded movement (human/moves.bin, made by tools/moves): 20 bones at 20 frames a second. The order of MOVES is the network code 20+k: only add at the end
const MOVES := ["salsa","salsa2","lambada","whirl","charles","charles2","indian","indian2","mac","chick","russ","robot","twist","party","party2","club","mick","moon","brk","brk2","mj","flip","wheel","bow","shoot","swing"]
static var MV := {}; static var MB := PackedByteArray()
static func moves() -> Dictionary:
	if MV.is_empty(): MV = JSON.parse_string(FileAccess.get_file_as_string("res://human/moves.json")); MB = FileAccess.get_file_as_bytes("res://human/moves.bin")
	return MV.c
static func mlen(n: String) -> float: return (int(moves()[n].n)-(0 if int(MV.c[n].l) == 1 else 1))/float(MV.fps)
static func moff(n: String, t: float) -> Vector3: # where the pelvis is, relative to standing still
	var c: Dictionary = moves()[n]; var o: int = int(c.o)+mini(int(t*float(MV.fps)),int(c.n)-1)*166; return Vector3(MB.decode_s16(o),MB.decode_s16(o+2),MB.decode_s16(o+4))/4000.0
var _bi := PackedInt32Array(); var _was := 0; var _fade := 0.0; var _old: Array[Quaternion] = []; var _oldp := Vector3.ZERO; var clip := ""; var ct := 0.0; var gait := 0.0
func _sample(n: String, t: float, k: float) -> void: # k: weight over the present pose
	var c: Dictionary = moves()[n]; var N := int(c.n); var f: float = t*float(MV.fps); var a := int(f); var u := f-a; var b := a+1
	if int(c.l) == 1: a = a%N; b = b%N
	else: a = mini(a,N-1); b = mini(b,N-1)
	var A := int(c.o)+a*166; var C := int(c.o)+b*166; var q := py/0.93439/4000.0
	var p := Vector3(MB.decode_s16(A),MB.decode_s16(A+2),MB.decode_s16(A+4)).lerp(Vector3(MB.decode_s16(C),MB.decode_s16(C+2),MB.decode_s16(C+4)),u)*q+sk.get_bone_rest(B.pelvis).origin
	sk.set_bone_pose_position(B.pelvis,p if k >= 1.0 else sk.get_bone_pose_position(B.pelvis).lerp(p,k))
	for i in 20:
		var x := A+6+i*8; var y := C+6+i*8; var v := Vector4(MB.decode_s16(x),MB.decode_s16(x+2),MB.decode_s16(x+4),MB.decode_s16(x+6)); var w := Vector4(MB.decode_s16(y),MB.decode_s16(y+2),MB.decode_s16(y+4),MB.decode_s16(y+6)); if v.dot(w) < 0: w = -w
		v = v.lerp(w,u).normalized(); var r := Quaternion(v.x,v.y,v.z,v.w); sk.set_bone_pose_rotation(_bi[i],r if k >= 1.0 else sk.get_bone_pose_rotation(_bi[i]).slerp(r,k))
func animate(dt: float, speed: float, mode := 0) -> void:
	if sk == null: return
	if _bi.is_empty() or _old.is_empty(): moves(); _bi.clear(); _old.clear(); for b in MV.b: _bi.append(B[b]); _old.append(Quaternion.IDENTITY)
	if aim > 0: aim -= dt
	if mode == 11 and hid in Gear.GUNS: mode = (13 if hid == "pistol" else 14) if aim > 0 else 15
	var loco := speed > 0.35 and not low and mode in [0,10,11,13,14,15]; var kind := mode if mode >= 20 else (100+(mode if mode > 12 else 0) if loco else 200+mode)
	if kind != _was: # every change of movement melts into the next one
		_fade = 0.28 if _was != 0 and mode != 6 else 0.0; _was = kind; ct = 0.0; _oldp = sk.get_bone_pose_position(B.pelvis); for i in 20: _old[i] = sk.get_bone_pose_rotation(_bi[i])
	if mode >= 20:
		clip = MOVES[mini(mode-20,MOVES.size()-1)]; var l := mlen(clip); lie = 0.0; sk.rotation.x = 0.0; sk.position.y = 0.0; amp = 0.0
		ct = fmod(Time.get_unix_time_from_system(),l) if int(MV.c[clip].l) == 1 else minf(ct+dt,l); _sample(clip,ct,1.0); for s in ["r","l"]: R("ball_"+s,Vector3.ZERO)
		_curl(0.35 if not clip in ["shoot","swing"] else 1.3)
	elif loco:
		var v: Dictionary = MV.c; var w := speed/py*0.93439; var k := smoothstep(2.1,4.2,w); var k2 := smoothstep(6.0,8.0,w); var lw := mlen("walk"); var lj := mlen("jog")
		var rate := lerpf(w/float(v.walk.v)/lw,w/float(v.jog.v)/lj,k); rate = clampf(rate,0.35,lerpf(1.55,2.0,k)); gait = fposmod(gait+dt*rate,1.0); idle += dt; lie = move_toward(lie,0.0,dt*1.6); sk.rotation.x = lie*PI*0.5; sk.position.y = lie*0.13; amp = 1.0; phase = gait*TAU
		if k < 1.0: _sample("walk",gait*lw,1.0)
		if k > 0.0: _sample("jog",gait*lj,k)
		if k2 > 0.0: _sample("sprint",gait*mlen("sprint"),k2)
		for s in ["r","l"]: R("ball_"+s,Vector3.ZERO)
		if mode >= 13: _guns(mode)
		elif mode >= 10: var sg: float = q0["gr"]; var q: Quaternion = q0["r"]; Q("clavicle_r",Quaternion.IDENTITY); Q("upperarm_r",(Quaternion(Vector3.RIGHT,1.35) if mode == 10 else Quaternion(Vector3.RIGHT,0.30)*Quaternion(Vector3.BACK,sg*0.10))*q); Q("lowerarm_r",q.inverse()*Quaternion(Vector3.RIGHT,0.1 if mode == 10 else 1.15)*q*(q0["er"] as Quaternion)); Q("hand_r",Quaternion.IDENTITY)
		_curl(0.45+0.5*k)
	else:
		if _fade > 0 or ct == 0.0: for b in ["clavicle_l","clavicle_r","hand_l","hand_r"]: Q(b,Quaternion.IDENTITY)
		_move(dt,speed,mode if mode < 13 else 0); ct += dt
		if mode >= 13: _guns(mode)
	if _fade > 0:
		_fade -= dt; var k := smoothstep(0.0,0.28,maxf(0.0,_fade)); sk.set_bone_pose_position(B.pelvis,sk.get_bone_pose_position(B.pelvis).lerp(_oldp,k)); for i in 20: Q(MV.b[i],sk.get_bone_pose_rotation(_bi[i]).slerp(_old[i],k))
func _guns(mode: int) -> void: # 13 pistol in both hands, 14 rifle at the shoulder, 15 carried low
	var sh := sk.get_bone_rest(B.upperarm_r).origin.x; var y := (sk.get_bone_global_rest(B.upperarm_r).origin.y); var s := sk.scale; var U := Basis(Vector3.UP,0.0); _curl(1.15)
	for b in ["clavicle_l","clavicle_r"]: Q(b,Quaternion.IDENTITY)
	var r := Vector3(0.05,y-0.02,-0.50); var l := Vector3(0.00,y-0.05,-0.47)
	if mode == 14: r = Vector3(0.13,y-0.04,-0.27); l = Vector3(0.10,y-0.05,-0.56)
	elif mode == 15: r = Vector3(0.14,y-0.38,-0.24) if hid == "rifle" else Vector3(0.20,y-0.46,-0.10); l = Vector3(-0.06,y-0.30,-0.46)
	_ik("upperarm_r","lowerarm_r","hand_r",r*s,Vector3(0.7,-0.8,0.1)); _turn("hand_r",Basis(Vector3.RIGHT,0.0 if mode < 15 else (0.45 if hid == "rifle" else -0.9)))
	if mode < 15 or hid == "rifle": _ik("upperarm_l","lowerarm_l","hand_l",l*s,Vector3(-0.7,-0.8,0.1)); _turn("hand_l",Basis(Vector3.UP,-0.35))
func _turn(b: String, g: Basis) -> void: sk.force_update_all_bone_transforms(); Q(b,(sk.get_bone_global_pose(sk.get_bone_parent(B[b])).basis.orthonormalized().inverse()*g).get_rotation_quaternion()) # wanted rotation in body space
# mode: 0 move, 1 sit, 2 wave, 3 ride a motorbike, 4 talk, 5 hitch-hike, 6 lying, 7 pillion seat, 8 phone, 9 getting up, 10 point an item, 11 carry one
var lie := 0.0
func _move(dt: float, speed: float, mode := 0) -> void:
	if sk == null: return
	var run := clampf((speed-2.2)/3.0,0,1); amp = move_toward(amp,clampf(speed/1.5,0,1),dt*6); phase = fmod(phase+dt*(speed*(3.7-1.2*run)),TAU); idle += dt
	lie = move_toward(lie,1.0 if mode == 6 else 0.0,dt*(4.0 if mode == 6 else 1.6)); sk.rotation.x = lie*PI*0.5; sk.position.y = lie*0.13
	var sit := 1.0 if mode == 1 or mode == 7 or mode == 12 else 0.0; var rd := 1.0 if mode == 3 else 0.0; var br := sin(idle*1.7)*0.012; var sway := sin(idle*0.6)*0.018*(1.0-amp)*(1.0-sit)*(1.0-rd); var sn := sin(phase)
	sk.set_bone_pose_position(B.pelvis,sk.get_bone_rest(B.pelvis).origin+Vector3(sway,-0.012*amp-0.045*run+absf(sn)*0.03*amp-(py-0.50)*sit,0)); R("pelvis",Vector3(0.12*run*-1.0,sn*0.10*amp,sway*0.8-cos(phase)*0.035*amp))
	R("spine_01",Vector3(-0.03*amp-0.08*run-0.22*rd,-sn*0.10*amp,-sway)); R("spine_02",Vector3(br-0.04*run-0.20*rd,-sn*0.10*amp,cos(phase)*0.02*amp)); R("spine_03",Vector3(br-0.14*rd,-sn*0.06*amp,0)); R("neck_01",Vector3(0.06*run+0.2*rd,sn*0.07*amp,0)); R("head",Vector3(0.10*run+0.30*rd-br,sin(idle*0.37)*0.12*(1.0-amp)*(1.0-rd),0))
	for s in ["r","l"]:
		var p := phase+(0.0 if s == "r" else PI); var sg: float = q0["g"+s]; var sw := sin(p); var c := cos(p)
		var th := lerpf(sw*(0.44+0.40*run)*amp+0.10*run,1.45,sit); var kn := lerpf(-(maxf(0.0,c)*(0.85+0.75*run)+0.05+0.15*run)*amp-0.015,-1.45,sit); if rd > 0: th = 1.18; kn = -1.62
		R("thigh_"+s,Vector3(th,0,sg*(-0.10*(1.0-0.5*sit) if rd == 0 else 0.10))); R("calf_"+s,Vector3(kn,0,0)); R("foot_"+s,Vector3((maxf(0.0,-sw)*-0.35+maxf(0.0,sw)*0.22)*amp+(0.30 if rd > 0 else 0.0),0,sg*(0.10 if rd == 0 else 0.0))); R("ball_"+s,Vector3(maxf(0.0,-sw)*maxf(0.0,c*0.5+0.5)*0.5*amp,0,0))
		var ax := -sw*(0.40+0.42*run)*amp+0.55*sit+0.98*rd; var qa := Quaternion(Vector3.RIGHT,ax)*Quaternion(Vector3.BACK,sg*(0.02+0.05*run+0.20*rd)); var el := 0.14+(0.22+1.15*run)*amp+0.55*sit+0.15*rd
		if mode == 12: qa = Quaternion(Vector3.RIGHT,0.16)*Quaternion(Vector3.BACK,sg*-0.06); el = 1.05 # passenger, hands in the lap
		if mode == 2 and s == "r": qa = Quaternion(Vector3.BACK,2.15*sg); el = 0.0
		if s == "r":
			match mode:
				4: qa = Quaternion(Vector3.RIGHT,0.35+0.18*sin(idle*3.1))*Quaternion(Vector3.BACK,sg*0.18); el = 1.15+0.35*sin(idle*4.3)
				5: qa = Quaternion(Vector3.BACK,1.25*sg)*Quaternion(Vector3.RIGHT,0.25); el = 0.15
				8: qa = Quaternion(Vector3.RIGHT,0.55)*Quaternion(Vector3.BACK,sg*0.25); el = 2.15
				10: qa = Quaternion(Vector3.RIGHT,1.35); el = 0.1
				11: qa = Quaternion(Vector3.RIGHT,0.30+ax*0.25)*Quaternion(Vector3.BACK,sg*0.10); el = 1.15
		var q: Quaternion = q0[s]; Q("upperarm_"+s,qa*q); var bend := Quaternion(Vector3.RIGHT,el)
		if mode == 2 and s == "r": bend = Quaternion(Vector3.BACK,sg*(0.55+0.35*sin(idle*9.0)))
		Q("lowerarm_"+s,q.inverse()*bend*q*(q0["e"+s] as Quaternion))
	_curl(1.35 if rd > 0 else (0.25 if mode == 2 else 0.42+0.5*run))
# static riding pose: hands on the grips and feet on the pegs (two-bone solve, rests have no rotation)
func _ik(a: String, b: String, c: String, T: Vector3, pole: Vector3) -> Basis:
	T /= sk.scale; sk.force_update_all_bone_transforms(); var ga := sk.get_bone_global_pose(B[a]); var pb := sk.get_bone_global_pose(sk.get_bone_parent(B[a])).basis
	var u := sk.get_bone_rest(B[b]).origin; var w := sk.get_bone_rest(B[c]).origin; var l1 := u.length(); var l2 := w.length(); var d := T-ga.origin; var D := clampf(d.length(),absf(l1-l2)+0.01,l1+l2-0.004); d = d.normalized()
	var ca := clampf((l1*l1+D*D-l2*l2)/(2*l1*D),-1,1); var pn := (pole-d*pole.dot(d)).normalized(); var k := d*(l1*ca)+pn*(l1*sqrt(1-ca*ca)); var g1 := Basis(Quaternion(u.normalized(),k.normalized())); var g2 := Basis(Quaternion(w.normalized(),(d*D-k).normalized()))
	Q(a,(pb.inverse()*g1).get_rotation_quaternion()); Q(b,(g1.inverse()*g2).get_rotation_quaternion()); return g2
func pose_bike(s: Dictionary) -> void:
	animate(0.0,0.0,0); var L: float = s.lean; sk.set_bone_pose_position(B.pelvis,Vector3(0,s.seat[0]+0.115,s.seat[1])/sk.scale); R("pelvis",Vector3(-L*0.45,0,0)); R("spine_01",Vector3(-L*0.25,0,0)); R("spine_02",Vector3(-L*0.2,0,0)); R("spine_03",Vector3(-L*0.1,0,0)); R("neck_01",Vector3(L*0.4,0,0)); R("head",Vector3(L*0.48,0,0))
	for q in ["r","l"]:
		var g: float = q0["g"+q]; var h := _ik("upperarm_"+q,"lowerarm_"+q,"hand_"+q,Vector3(s.grip[0]*g,s.grip[1]+0.025,s.grip[2]+0.075),Vector3(g*0.8,-0.5,0.2)); Q("hand_"+q,Quaternion.IDENTITY)
		var c := _ik("thigh_"+q,"calf_"+q,"foot_"+q,Vector3(s.peg[0]*g,s.peg[1]+0.095,s.peg[2]+0.07),Vector3(g*0.22,0.3,-1)); Q("foot_"+q,(c.inverse()*Basis.from_euler(Vector3(-0.12,0,0))).get_rotation_quaternion())
	_curl(1.3)
# driver: both hands follow the rim of the steering wheel, re-gripping on long turns; in the cab view the head is not drawn
func at_wheel(c: CarVis, inside: bool, dt: float) -> void:
	if c.bike or c.swheel == null or sk == null: return
	animate(dt,0.0,1); sk.set_bone_pose_scale(B.head,Vector3.ONE*(0.001 if inside else 1.0)); sk.set_bone_pose_scale(B.neck_01,Vector3.ONE*(0.05 if inside else 1.0)); for h in hairs: if is_instance_valid(h): h.visible = not inside
	var rr: float = c.swheel.get_meta("r",0.185); var X := transform.affine_inverse()*c.swheel.transform.orthonormalized(); var spin: float = c.swheel.get_child(0).rotation.z
	for q in ["r","l"]:
		var g: float = q0["g"+q]; var a := wrapf(spin,-0.9,0.9); var an := (0.15 if g > 0 else PI-0.15)+a
		var p := X*Vector3(cos(an)*rr,sin(an)*rr,0.03); _ik("upperarm_"+q,"lowerarm_"+q,"hand_"+q,p+Vector3(g*0.01,-0.03,0.07),Vector3(g*0.9,-0.8,0.2)); Q("hand_"+q,Quaternion(Vector3.RIGHT,0.25))
	_curl(1.2)
