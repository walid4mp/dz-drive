class_name Yard extends Node3D
# What stands on a site: yard, warehouse, office, station, staff. Built when the player comes near, local -z faces the road.
const BAYS := [-17.0,-11.0,-5.0,1.0]; const REAR := 5.0; const NAVY := Color(0.02,0.045,0.11); const GOLD := Color(1.0,0.72,0.08)
static var M := {}
var W: World; var s: Dictionary; var fl := 0.0; var staff := []; var bh := 0.0
static func mat(k: String) -> StandardMaterial3D:
	if M.has(k): return M[k]
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 0.85; m.albedo_texture = load("res://tex/%s.jpg"%k); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; M[k] = m; return m
static func goods(k: String) -> Mesh: # Poly Haven, CC0
	if not M.has("g"+k): var g: ArrayMesh = load("res://goods/%s.res"%k); var m := StandardMaterial3D.new(); m.albedo_texture = load("res://goods/%s.jpg"%k); m.roughness = 0.85; g.surface_set_material(0,m); M["g"+k] = g
	return M["g"+k]
func gy(x: float, z: float) -> float: var p := to_g(Vector3(x,0,z)); return W.terr(p.x,p.z)-s.p.y # height of the land here, relative to the site
func to_g(l: Vector3) -> Vector3: return s.p+l.rotated(Vector3.UP,s.yaw)
func to_l(p: Vector3) -> Vector3: return (p-s.p).rotated(Vector3.UP,-s.yaw)
func add(b: ML.MB, m: Material, vis := 900.0, par: Node3D = null) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = b.commit(ArrayMesh.new(),m); i.visibility_range_end = vis; (par if par else self).add_child(i); return i
func circ(x: float, z: float, r: float) -> void: if not s.has("solid"): Landmarks.circ(to_g(Vector3(x,0,z)),r)
func txt(t: String, p: Vector3, sz: float, c: Color, vis := 260.0, yaw := PI, par: Node3D = null) -> void: var l := Label3D.new(); l.text = t; l.font = UI.font(); l.font_size = 72; l.pixel_size = sz/72.0; l.outline_size = 0; l.modulate = c; l.position = p; l.rotation.y = yaw; l.visibility_range_end = vis; (par if par else self).add_child(l)
func logo(p: Vector3, w: float) -> void: var g := Shops.logo(w); g.position = p; g.visibility_range_end = 700; add_child(g)
func wall(b: ML.MB, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, c: Color) -> void: # corrugated sheet, 1 texture per 2.4 m
	var a := Vector3(x0,y0,z0); var e := Vector3(x1,y0,z1); var l := a.distance_to(e)/2.4; b.quad(a,e,Vector3(x1,y1,z1),Vector3(x0,y1,z0),c,Vector2(0,y1/2.4-y0/2.4),Vector2(l,0))
func man(p: Vector3, yaw: float, top := 18, mode := 0, f := 0) -> Human: var h := Human.new().setup(G.look({"f":f,"skin":1+staff.size()%2,"face":staff.size()%3,"hair":5 if f == 0 else 3,"hc":0,"top":top,"tc":10,"bot":1,"pants":1,"shoe":0}),true); add_child(h); h.position = p; h.rotation.y = yaw; staff.append([h,mode]); return h
func build(w: World, q: Dictionary) -> Yard:
	W = w; s = q; position = s.p; rotation.y = s.yaw; w.depots.add_child(self); var h: Vector2 = w.depots.size_of(s.k); var b := ML.MB.new(); var nx := int(h.x); var nz := int(h.y)+1; var P := []; var U := []; var C := []
	for a in nz+1: # paved ground that follows the land
		var row := PackedVector3Array(); var ur := PackedVector2Array(); for e in nx+1: var x := lerpf(-h.x,h.x,float(e)/nx); var z := lerpf(-h.y-3.6,h.y,float(a)/nz); row.append(Vector3(x,gy(x,z)+0.035,z)); ur.append(Vector2(x,z)/5.0)
		P.append(row); U.append(ur)
	b.grid(P,1.0,Color(1.25,1.24,1.2) if s.k != "bus" else Color(1.1,1.1,1.1),U); var gm := add(b,mat("ph_yard"),1500.0); gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if s.k == "bus": _bus()
	elif s.k == "rest": _rest()
	else: _depot()
	s.solid = true; return self
func line(b: ML.MB, a: Vector2, c: Vector2, w: float, col: Color) -> void: # paint on the ground, laid over the relief
	var d := (c-a).normalized(); var n := Vector2(-d.y,d.x)*w*0.5; var k := maxi(1,int(a.distance_to(c)/2.0))
	for i in k:
		var p := a.lerp(c,float(i)/k); var q := a.lerp(c,float(i+1)/k); var V := func(o: Vector2) -> Vector3: return Vector3(o.x,gy(o.x,o.y)+0.055,o.y)
		var A: Vector3 = V.call(p-n); var B2: Vector3 = V.call(q-n); var C2: Vector3 = V.call(q+n); var D: Vector3 = V.call(p+n); if (B2-A).cross(C2-A).y > 0: b.quad(A,B2,C2,D,col)
		else: b.quad(D,C2,B2,A,col)
func _depot() -> void:
	fl = -1e9; for x in [-20.0,-8.0,4.0,14.0,22.0]: for z in [12.0,20.5]: fl = maxf(fl,gy(x,z))
	fl += 0.08; var wl: Color = {"cargo":Color(0.80,0.86,0.95),"port":Color(0.62,0.74,0.90),"parcel":Color(0.98,0.90,0.70)}.get(s.k,Color.WHITE); var w := ML.MB.new(); var b := ML.MB.new(); var H := fl+8.0; var X0 := -21.0; var X1 := 7.0; var Z0 := 12.0; var Z1 := 20.8
	# painted bays
	var ln := ML.MB.new(); for x in BAYS: for e in [-1,1]: line(ln,Vector2(x+e*1.9,-10),Vector2(x+e*1.9,REAR+0.6),0.14,GOLD)
	for x in BAYS: line(ln,Vector2(x-1.9,REAR+0.6),Vector2(x+1.9,REAR+0.6),0.22,Color(1,1,1)); for q in 5: line(ln,Vector2(x-2.0,8.0+q*0.75),Vector2(x+2.0,8.5+q*0.75),0.16,GOLD if q%2 == 0 else NAVY)
	for q in 3: line(ln,Vector2(10+q*4.4,-12),Vector2(10+q*4.4,-3),0.12,Color(1,1,1))
	add(ln,ML.std("yline",Color.WHITE,0.9),260).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# warehouse shell with four open doors
	b.quad(Vector3(X0,fl,Z1),Vector3(X1,fl,Z1),Vector3(X1,fl,Z0),Vector3(X0,fl,Z0),Color(0.50,0.50,0.49)); b.quad(Vector3(X0,fl-2.5,Z0),Vector3(X1,fl-2.5,Z0),Vector3(X1,fl,Z0),Vector3(X0,fl,Z0),Color(0.4,0.4,0.4)) if false else null
	for x in BAYS: var g := gy(x,Z0-2.6)+0.05; b.quad(Vector3(x+2.0,g,Z0-2.6),Vector3(x-2.0,g,Z0-2.6),Vector3(x-2.0,fl,Z0),Vector3(x+2.0,fl,Z0),Color(0.42,0.42,0.42)); for e in [-1,1]: b.box(Transform3D(Basis(),Vector3(x+e*2.05,fl+0.55,Z0-0.5)),Vector3(0.16,1.1,0.16),GOLD)
	var e0 := X0; for x in BAYS+[X1+2.0]: wall(w,x-2.0,e0,fl-2.5,H,Z0,Z0,wl); e0 = x+2.0 # between the doors
	for x in BAYS: wall(w,x+2.0,x-2.0,fl+4.4,H,Z0,Z0,wl); b.bx(Vector3(x,fl+4.45,Z0-0.05),Vector3(4.3,0.35,0.3),NAVY); b.bx(Vector3(x,fl+4.75,Z0-1.0),Vector3(4.4,0.08,2.0),NAVY,true); for e in [-1,1]: b.bx(Vector3(x+e*2.05,fl+2.2,Z0-0.05),Vector3(0.22,4.4,0.3),NAVY)
	wall(w,X0,X0,fl-2.5,H,Z0,Z1,wl); wall(w,X1,X1,fl-2.5,H,Z1,Z0,wl); wall(w,X0,X1,fl-2.5,H,Z1,Z1,wl); for q in 2: wall(w,X0,X1,fl,H,Z1-0.1,Z1-0.1,Color(0.7,0.7,0.72)) if q == 1 else wall(w,X1,X0,fl,H,Z1-0.1,Z1-0.1,Color(0.62,0.64,0.68))
	wall(w,X0+0.1,X0+0.1,fl,H,Z1,Z0,Color(0.62,0.64,0.68)); wall(w,X1-0.1,X1-0.1,fl,H,Z0,Z1,Color(0.62,0.64,0.68))
	b.box(Transform3D(Basis(Vector3.RIGHT,-0.05),Vector3((X0+X1)*0.5,H+0.2,(Z0+Z1)*0.5)),Vector3(X1-X0+0.8,0.25,Z1-Z0+1.0),Color(0.42,0.46,0.52),true); b.bx(Vector3((X0+X1)*0.5,H-0.55,Z0-0.12),Vector3(X1-X0+0.2,1.5,0.2),NAVY); b.bx(Vector3((X0+X1)*0.5,H-1.34,Z0-0.14),Vector3(X1-X0+0.2,0.1,0.24),GOLD)
	for x in BAYS: b.bx(Vector3(x,H-0.35,16.0),Vector3(0.25,0.06,3.0),Color(3,3,2.8))
	add(w,mat("ph_factory"),1600)
	# office, the place where contracts are signed
	var ox := 15.0; var OH := fl+3.4; b.bx(Vector3(ox,(fl+OH)*0.5-1.0,17.2),Vector3(13.0,OH-fl+2.0,7.2),Color(0.93,0.93,0.91)); b.bx(Vector3(ox,OH+0.1,17.0),Vector3(13.6,0.3,8.2),NAVY); b.bx(Vector3(ox,OH-0.2,12.95),Vector3(13.7,0.1,0.1),GOLD)
	for q in 4: if q != 2: b.bx(Vector3(ox-4.8+q*3.2,fl+1.75,13.57),Vector3(2.5,1.4,0.06),Color(0.10,0.17,0.25)); b.bx(Vector3(ox-4.8+q*3.2,fl+1.02,13.52),Vector3(2.7,0.08,0.2),Color(0.6,0.6,0.62))
	b.bx(Vector3(ox+1.6,fl+1.15,13.56),Vector3(1.5,2.3,0.08),Color(0.12,0.20,0.30)); b.bx(Vector3(ox+1.6,fl-0.6,12.9),Vector3(2.4,1.24,1.4),Color(0.55,0.55,0.55)); b.bx(Vector3(ox+1.6,fl+2.65,12.8),Vector3(2.8,0.1,1.7),NAVY,true)
	# fence on both sides
	for e in [-1,1]:
		for q in 15:
			var z := -20.0+q*2.7; var y := gy(e*23.6,z); if z > 12 and e < 0: continue
			b.bx(Vector3(e*23.6,y+0.9,z),Vector3(0.09,2.0,0.09),Color(0.55,0.56,0.58)); if z > 18: continue
			for r in [0.35,1.0,1.75]: var y2 := gy(e*23.6,z+2.7); b.box(Transform3D(Basis(Vector3.RIGHT,-atan2(y2-y,2.7)),Vector3(e*23.6,(y+y2)*0.5+r,z+1.35)),Vector3(0.05,0.05,2.72),Color(0.62,0.63,0.65))
		for q in 27: circ(e*23.6,-20.0+q*1.5,0.75)
	for q in range(0,29): circ(X0+q,Z0+0.3,0.55)
	for q in range(0,14): circ(ox-6.5+q,14.0,0.6)
	for q in 9: circ(X0,Z0+q,0.55); circ(21.6,Z0+2+q,0.6)
	# lamp posts and the sign by the road
	for x in [-23.0,8.6,23.0]: var y := gy(x,-15); b.bx(Vector3(x,y+4.0,-15),Vector3(0.16,8.0,0.16),Color(0.4,0.41,0.43)); b.bx(Vector3(x-signf(x)*0.5,y+8.0,-15),Vector3(1.4,0.12,0.4),Color(0.4,0.41,0.43)); b.bx(Vector3(x-signf(x)*0.6,y+7.92,-15),Vector3(1.0,0.05,0.3),Color(3,3,2.7)); circ(x,-15,0.2)
	var sy := gy(20.5,-19); for e in [-1,1]: b.bx(Vector3(20.5+e*2.0,sy+1.2,-19),Vector3(0.16,2.6,0.16),Color(0.4,0.41,0.43))
	b.bx(Vector3(20.5,sy+3.3,-19),Vector3(5.6,2.5,0.24),NAVY); b.bx(Vector3(20.5,sy+2.1,-19),Vector3(5.6,0.12,0.28),GOLD); circ(18.5,-19,0.2); circ(22.5,-19,0.2)
	for e in [0,PI]: var N := Node3D.new(); N.position = Vector3(20.5,sy+3.3,-19); N.rotation.y = e; add_child(N); txt("WHSTO LOGISTICS",Vector3(0,0.72,-0.14),0.52,GOLD,300,PI,N); txt(str(W.depots.KN[s.k][0])+" · "+str(s.n[0]),Vector3(0,0.02,-0.14),0.40,Color.WHITE,220,PI,N); txt(str(W.depots.KN[s.k][1])+" · "+str(s.n[1]),Vector3(0,-0.62,-0.14),0.40,Color(0.85,0.9,1),220,PI,N)
	add(b,ML.std("shop",Color.WHITE,0.7),1400); logo(Vector3(-7,H+1.4,Z0-0.3),5.0); txt("WHSTO LOGISTICS",Vector3(2.0,H-0.55,Z0-0.26),0.95,Color.WHITE,420); txt(str(W.depots.KN[s.k][0])+" · "+str(s.n[0]),Vector3(-15.0,H-0.55,Z0-0.26),0.85,GOLD,420); b.bx(Vector3(ox,OH+0.95,12.9),Vector3(8.6,1.1,0.12),NAVY) if false else null; txt("مكتب العقود  ·  CONTRATS",Vector3(ox,OH-0.62,13.45),0.55,Color.WHITE,200)
	for k in 4: txt(str(k+1),Vector3(BAYS[k],fl+5.3,Z0-0.12),0.95,NAVY,200)
	_racks(X0,X1,Z1); man(Vector3(ox+3.4,gy(ox+3.4,11.8)+0.03,11.8),0.4,2,0,1); man(Vector3(8.6,gy(8.6,8.5)+0.03,8.5),-0.6)
	var fk := Forklift.new().setup(false); fk.position = Vector3(9.6,gy(9.6,4.5)+0.03,4.5); fk.rotation.y = 0.5; add_child(fk); circ(9.6,4.5,1.0); s.fk = fk
	if s.k == "port": # stacks along the side
		for q in 5: var c: Color = [Color(0.10,0.30,0.55),Color(0.62,0.13,0.10),Color(0.12,0.42,0.28),Color(0.80,0.45,0.08),Color(0.45,0.47,0.50)][q]; var lv := q/3; var xx := 12.2+(q%3)*2.7+lv*1.2; var y := maxf(gy(xx,0),gy(xx,6))+0.05+lv*2.6; var n := Cargo.container(c,6.06); n.position = Vector3(xx,y,3.0); add_child(n)
		for q in 7: for x in [11.2,13.6,16.2,18.6]: circ(x,0.3+q*0.95,0.7)
func _racks(x0: float, x1: float, z1: float) -> void: # stock seen through the doors
	var b := ML.MB.new(); var it := {}
	for q in 9:
		var x := x0+2.0+q*3.0; if x > x1-1.5: break
		for y in [0.0,1.9,3.8]:
			b.bx(Vector3(x,fl+y+0.06,z1-1.4),Vector3(2.8,0.10,1.1),Color(0.85,0.38,0.05)); for e in [-1,1]: b.bx(Vector3(x+e*1.4,fl+2.8,z1-0.9),Vector3(0.09,5.6,0.09),Color(0.05,0.14,0.35)); b.bx(Vector3(x+e*1.4,fl+2.8,z1-1.9),Vector3(0.09,5.6,0.09),Color(0.05,0.14,0.35))
			var k: String = ["boxes","crates","cement","boxes","furn","crates"][(q*2+int(y))%6]; var u := Cargo.unit(k,q+int(y)); u.position = Vector3(x,fl+y+0.12,z1-1.4); u.scale = Vector3.ONE*0.95; add_child(u); it[q] = u
	add(b,ML.std("shop",Color.WHITE,0.7),140)
func _bus() -> void:
	fl = -1e9; for x in [-15.0,0.0,15.0]: for z in [4.0,13.0]: fl = maxf(fl,gy(x,z))
	fl += 0.1; var b := ML.MB.new(); var ln := ML.MB.new(); var H := fl+5.0
	for q in 2: line(ln,Vector2(-17,[-2.3,-7.4][q]),Vector2(17,[-2.3,-7.4][q]),0.14,GOLD if q == 0 else Color.WHITE)
	for x in [-8.5,8.5]: for e in 3: line(ln,Vector2(x-4.0+e*4.0,-6.0),Vector2(x-2.4+e*4.0,-6.0),0.5,Color.WHITE)
	add(ln,ML.std("yline",Color.WHITE,0.9),260).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q in 17: var x := -16.0+q*2.0; var y := maxf(gy(x-1,-0.6),gy(x+1,-0.6)); b.bx(Vector3(x,y-0.2,-0.2),Vector3(2.02,0.72,3.4),Color(0.66,0.66,0.64)); b.bx(Vector3(x,y+0.165,-1.8),Vector3(2.02,0.02,0.22),GOLD)
	for x in [-11.0,0.0,11.0]: # shelters on the platform
		var y := gy(x,0)+0.17; for e in [-1,1]: b.bx(Vector3(x+e*3.0,y+1.3,0.9),Vector3(0.10,2.6,0.10),NAVY)
		b.bx(Vector3(x,y+2.65,0.3),Vector3(7.0,0.12,2.4),NAVY,true); b.bx(Vector3(x,y+2.62,-0.92),Vector3(7.0,0.18,0.06),GOLD); b.bx(Vector3(x,y+0.45,0.75),Vector3(4.0,0.08,0.45),Color(0.55,0.36,0.20)); for e in [-1.6,1.6]: b.bx(Vector3(x+e,y+0.2,0.75),Vector3(0.08,0.42,0.4),Color(0.3,0.3,0.32)); circ(x+e*1.9,0.9,0.15)
	b.bx(Vector3(0,(fl+H)*0.5-1.0,9.2),Vector3(30,H-fl+2.0,8.4),Color(0.93,0.92,0.88)); b.bx(Vector3(0,H+0.15,8.6),Vector3(31,0.35,10.4),NAVY); b.bx(Vector3(0,H-0.1,3.45),Vector3(31,0.12,0.1),GOLD)
	for q in 9: if q != 4: b.bx(Vector3(-13.2+q*3.3,fl+1.7,4.97),Vector3(2.7,2.4,0.06),Color(0.10,0.18,0.27))
	b.bx(Vector3(0,fl+1.3,4.96),Vector3(3.0,2.6,0.08),Color(0.14,0.24,0.34)); b.bx(Vector3(0,fl+1.3,4.93),Vector3(0.05,2.6,0.08),Color(0.7,0.7,0.72)); b.bx(Vector3(0,fl-0.5,4.4),Vector3(4.0,1.04,1.4),Color(0.6,0.6,0.58))
	for q in 31: circ(-15+q,5.4,0.6)
	for e in [-1,1]: for q in 8: circ(e*15,6+q,0.6)
	var x := 16.6; var sy := gy(x,-13); b.bx(Vector3(x,sy+2.6,-13),Vector3(0.5,5.2,0.5),NAVY); b.bx(Vector3(x,sy+5.0,-13),Vector3(0.6,2.2,2.6),NAVY); b.bx(Vector3(x,sy+3.85,-13),Vector3(0.64,0.1,2.64),GOLD); circ(x,-13,0.4)
	for e in [-1,1]: txt("BUS",Vector3(x+e*0.32,sy+5.3,-13),0.85,Color.WHITE,300,e*PI*0.5); txt(str(s.n[0]),Vector3(x+e*0.32,sy+4.4,-13),0.42,GOLD,200,e*PI*0.5)
	add(b,ML.std("shop",Color.WHITE,0.7),1400); logo(Vector3(-11.5,H+1.2,4.6),3.4); txt("محطة الحافلات · "+str(s.n[0]),Vector3(6.0,H-0.55,4.9),0.80,NAVY,420); txt("GARE ROUTIÈRE · "+str(s.n[1]).to_upper(),Vector3(-6.0,H-0.55,4.9),0.62,NAVY,420)
	var B := Node3D.new(); B.position = Vector3(-6.6,fl+3.05,4.55); add_child(B); var bb := ML.MB.new(); bb.bx(Vector3(-6.6,fl+3.05,4.72),Vector3(7.2,2.3,0.16),Color(0.02,0.03,0.05)); bb.bx(Vector3(-6.6,fl+4.28,4.70),Vector3(7.4,0.12,0.24),GOLD); add(bb,ML.std("shop",Color.WHITE,0.7),400)
	txt("المغادرات · DÉPARTS",Vector3(2.0,0.92,0),0.26,GOLD,90,PI,B); txt("--:--",Vector3(-3.0,0.92,0),0.30,Color.WHITE,90,PI,B); for q in 6: for e in 3: txt("",Vector3([3.0,1.9,-1.3][e],0.55-q*0.29,0),0.22,[GOLD,Color(0.5,1,0.6),Color.WHITE][e],70,PI,B)
	bd = B
	man(Vector3(3.0,fl+0.03,4.4),0.2,2,0,1); man(Vector3(-14.0,gy(-14,-0.4)+0.19,-0.4),0.3)
func _rest() -> void: # rest area: truck park, cafe and restaurant, prayer room, picnic tables
	fl = -1e9; for x in [-15.0,0.0,15.0]: for z in [5.0,13.0]: fl = maxf(fl,gy(x,z))
	fl += 0.1; var b := ML.MB.new(); var ln := ML.MB.new(); var H := fl+3.8; for q in 6: line(ln,Vector2(-16.5+q*4.2,-12.5),Vector2(-14.5+q*4.2,-1.5),0.13,Color.WHITE)
	add(ln,ML.std("yline",Color.WHITE,0.9),260).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.bx(Vector3(-3,(fl+H)*0.5-1.0,10.0),Vector3(22,H-fl+2.0,7.6),Color(0.95,0.93,0.87)); b.bx(Vector3(-3,H+0.12,9.6),Vector3(23,0.3,9.4),Color(0.50,0.20,0.10)); b.bx(Vector3(-3,H-0.55,6.12),Vector3(22.1,0.9,0.12),NAVY); b.bx(Vector3(-3,fl+2.75,4.7),Vector3(22,0.09,3.0),Color(0.55,0.13,0.10),true); for x in [-13.6,-6.6,0.6,7.6]: b.bx(Vector3(x,fl+1.2,3.4),Vector3(0.09,3.2,0.09),Color(0.3,0.3,0.32)); circ(x,3.4,0.12)
	for q in 6: if q != 2: b.bx(Vector3(-12.2+q*3.6,fl+1.4,6.17),Vector3(2.8,1.7,0.06),Color(0.12,0.19,0.27))
	b.bx(Vector3(-5,fl+1.15,6.16),Vector3(1.6,2.3,0.08),Color(0.30,0.18,0.10)); b.bx(Vector3(-3,fl-0.6,4.7),Vector3(22,1.18,3.0),Color(0.70,0.68,0.62)); for q in 23: circ(-14+q,6.6,0.6)
	for q in 5: # tables with stools under the awning
		var x := -12.0+q*4.4; if absf(x+5) < 1.2: x += 1.6
		b.bx(Vector3(x,fl+0.72,4.5),Vector3(0.9,0.05,0.9),Color(0.93,0.93,0.92)); b.bx(Vector3(x,fl+0.35,4.5),Vector3(0.08,0.7,0.08),Color(0.35,0.35,0.37)); for e in [-1,1]: b.bx(Vector3(x+e*0.85,fl+0.42,4.5),Vector3(0.42,0.05,0.42),Color(0.72,0.12,0.10)); b.bx(Vector3(x+e*0.85,fl+0.2,4.5),Vector3(0.06,0.42,0.06),Color(0.35,0.35,0.37))
		if q%2 == 0: var h := man(Vector3(x-0.85,fl+0.42-0.44,4.5),-PI*0.5,18+q,1); h.position.y = fl+0.02
	var mx := 12.6; b.bx(Vector3(mx,(fl+H)*0.5-0.9,10.5),Vector3(6.2,H-fl+1.4,6.0),Color(0.97,0.97,0.95)); b.loft(Transform3D(Basis(),Vector3(mx,H-0.2,10.5)),[[0,1.7,1.7],[0.7,1.6,1.6],[1.3,1.1,1.1],[1.7,0.4,0.4],[1.8,0.02,0.02]],14,Color(0.10,0.42,0.28)); b.bx(Vector3(mx+2.6,fl+3.6,8.0),Vector3(1.1,7.4,1.1),Color(0.97,0.97,0.95)); b.bx(Vector3(mx+2.6,fl+7.5,8.0),Vector3(1.4,0.25,1.4),Color(0.10,0.42,0.28)); b.bx(Vector3(mx-0.6,fl+1.1,7.46),Vector3(1.3,2.2,0.08),Color(0.30,0.18,0.10)); for q in 7: circ(mx-3+q,7.8,0.6)
	for q in 2: var x := -10.3+q*8.4; var t := CarVis.new().setup(["actros","fh"][q],G.PAINT[[3,6][q]],0,0,q+2); add_child(t); t.light(); t.position = Vector3(x,gy(x,-7)+0.04,-7); t.rotation.y = PI-0.18; for e in 5: circ(x-(e-2)*0.25,-7+(e-2)*1.4,1.35)
	var sy := gy(15.5,-13.5); for e in [-1,1]: b.bx(Vector3(15.5+e*1.6,sy+1.2,-13.5),Vector3(0.14,2.6,0.14),Color(0.4,0.41,0.43)); circ(15.5+e*1.6,-13.5,0.2)
	b.bx(Vector3(15.5,sy+3.2,-13.5),Vector3(4.6,2.3,0.2),Color(0.03,0.28,0.66)); add(b,ML.std("shop",Color.WHITE,0.7),1400); for e in [0,PI]: var N := Node3D.new(); N.position = Vector3(15.5,sy+3.2,-13.5); N.rotation.y = e; add_child(N); txt("استراحة "+str(s.n[0]),Vector3(0,0.55,-0.12),0.62,Color.WHITE,260,PI,N); txt("AIRE DE REPOS",Vector3(0,-0.15,-0.12),0.42,Color.WHITE,220,PI,N); txt("P  PL · CAFÉ",Vector3(0,-0.72,-0.12),0.40,GOLD,200,PI,N)
	txt("مقهى ومطعم المسافر  ·  CAFÉ RESTAURANT",Vector3(-3,H-0.55,6.04),0.6,GOLD,320); man(Vector3(-3.6,fl+0.03,4.0),0.1,2,0,1)
var J: Jobs; var bd: Node3D; var bl := []; var bt := 0.0
func tick(dt: float) -> void:
	for q in staff: q[0].animate(dt,0.0,q[1])
	bt -= dt; if bd == null or bt > 0: return
	bt = 5.0; if J == null: return
	if bl.is_empty(): bl = J.bus.offers(s)
	var L := Timetable.board(bl,6); bd.get_child(1).text = Timetable.hm(Timetable.now()); for q in L.size(): var c: Dictionary = L[q][1]; var n: String = str(c.to.n[0]) if c.to.has("n") else Jobs.city_of(c.to.w,c.to.id)[0] if c.to.w != W.id else Jobs.site_name(c.to.w,c.to.id)[0]; for e in 3: bd.get_child(2+q*3+e).text = [Timetable.hm(L[q][0]),str(c.no),n.left(22)][e]
