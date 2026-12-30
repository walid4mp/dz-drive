class_name RigNet extends RefCounted
# Trailer, cargo, passengers, doors and lights of other players' vehicles
static func mine(P: Play) -> Array: # what the others need to draw: [trailer, paint, name, emblem, goods, seed, passengers, axle style, vehicle loaded]
	var J: Jobs = P.jobs; var j: Dictionary = G.s.job if J and J.on() else {}; var t := P.rig.tl; var g := ""; var cg: bool = j.get("t","") == "cargo" and int(j.st) >= 2; var own: bool = int(j.get("own",0)) == 1 and Company.has(); if cg and (t and t.has_meta("job") or not t and not Trailer.SPEC.has(j.v) and J.fits(G.s.car,j.v)): g = str(j.g)
	var px := []; if J and J.bus: for p in J.bus.px: if p.st == "sit": px.append(int(p.seat)); px.append(int(p.sd)&0x3fffffff)
	return [t.id if t else "",(int(G.s.co.get("col",0)) if own else int(j.get("c",0))) if t and t.has_meta("job") else 0,str(G.s.co.name).left(24) if own else (str(j.get("bn","WHSTO LOGISTICS")).left(24) if t and t.has_meta("job") else ""),int(G.s.co.logo) if own else -1,g,int(j.get("c",0)),px.slice(0,120),int(j.get("c",0))%4,int(G.s.co.get("td",0)) if own else 0,int(G.s.co.get("tc",0)) if own else 0]
static func clean(a) -> Array:
	if not a is Array or a.size() != 10 or not a[6] is Array or a[6].size() > 120 or a[6].size()%2 == 1 or not a[6].all(func(x): return x is int): return []
	for k in [1,3,5,7,8,9]: if not a[k] is int: return []
	for k in [0,2,4]: if not a[k] is String: return []
	return [a[0] if Trailer.SPEC.has(a[0]) else "",clampi(a[1],0,G.PAINT.size()-1),a[2].left(24),clampi(a[3],-1,Company.LOGOS.size()-1),a[4] if Cargo.GOODS.has(a[4]) else "",clampi(a[5],0,99),a[6],clampi(a[7],0,3),clampi(a[8],0,Trailer.DES.size()-1),clampi(a[9],0,G.PAINT.size()-1)]
static func dress(P: Play, R: Dictionary, a: Array) -> void: # builds or changes what hangs on the vehicle
	if R.get("tl") and is_instance_valid(R.tl): R.tl.queue_free()
	R.erase("tl"); if R.car.body and R.car.body.has_node("cargo"): R.car.body.get_node("cargo").free()
	for h in R.get("px",[]): if is_instance_valid(h): h.queue_free()
	R.px = []; if a.is_empty() or R.car.body == null: return
	if a[0] != "" and R.car.spec.get("kind","") == "tractor":
		var t := Trailer.new().setup(a[0],G.PAINT[a[1]] if a[0] != "ttank" else Color(0.8,0.82,0.85),a[7]); P.add_child(t); if a[2] != "": t.livery(a[2],G.tr3(Cargo.GOODS[a[4]].n) if a[4] != "" else "")
		if a[3] >= 0: t.logo(a[3]); t.design(a[8],G.PAINT[a[9]])
		R.tl = t; R.ty = 1e9; if a[4] != "" and Cargo.GOODS[a[4]].veh.has(a[0]): _fill(t.load,a[4],a[0],a[5])
	elif a[4] != "" and Cargo.GOODS[a[4]].veh.has(R.car.id): var n := Node3D.new(); n.name = "cargo"; R.car.body.add_child(n); _fill(n,a[4],R.car.id,a[5])
	if R.car.spec.has("seats"): for q in range(0,mini(a[6].size(),2*[12,20,32,60][int(G.s.q)]),2):
		var s: int = a[6][q]; if s < 1 or s >= R.car.spec.seats.size(): continue
		var r := RandomNumberGenerator.new(); r.seed = a[6][q+1]; var h := Human.new().setup(G.look(G.rand_look(r)),true); R.car.body.add_child(h); BusLine.settle_in(h,R.car,s); R.px.append(h)
static func _fill(n: Node3D, g: String, v: String, c: int) -> void: var S := Cargo.slots(g,v); for i in S.size(): var u := Cargo.unit(Cargo.GOODS[g].u,c+i,Cargo.fit(v)); n.add_child(u); u.position = S[i][0]; u.rotation.x = S[i][1]
static func flags(P: Play) -> int: # indicators, doors, parking brake, brake lights
	var f: int = P.rig.blink&3; var o = P.car.op; if o and P.car.heavy: f |= (4 if o.any_open() and not o.want[6] > 0.5 else 0)|(8 if o.want[6] > 0.5 else 0)
	if P.rig.tl and P.rig.tl.want > 0.5: f |= 8
	return f|(16 if P.rig.park else 0)|(32 if P.driving and float(P.hud.inp.brake) > 0.1 else 0)
static func show(P: Play, R: Dictionary, s: Array, dt: float) -> void: # every frame
	var f := int(s[14]); var c: CarVis = R.car; R.bt = fmod(R.get("bt",0.0)+dt,0.74); var on: bool = R.bt < 0.40; var L := 1.0 if on and f&1 else 0.0; var Q := 1.0 if on and f&2 else 0.0; c.lamp.set_shader_parameter("indl",L); c.lamp.set_shader_parameter("indr",Q); c.lamp.set_shader_parameter("brake",1.0 if f&48 else 0.0)
	if c.op and c.heavy and R.get("df",-1) != f&12:
		R.df = f&12; if c.op.dw.size() > 0: c.op.group(-1,f&4 != 0)
		if f&8: c.op.swing(6)
		else: c.op.shut(6)
	if not R.has("tl"): return
	var t: Trailer = R.tl; t.visible = c.visible and bool(s[2]); if not t.visible: return
	var h: Vector3 = c.global_transform*Vector3(0,0,c.spec.hitch); var y := float(s[13]); R.ty = y if R.ty > 1e8 else lerp_angle(R.ty,y,1-exp(-10*dt)); var b: Vector3 = h-P.fwd(R.ty)*float(t.spec.D); b.y = P.W.ground(b.x,b.z,c.position.y); var z := (b-h).normalized(); var x := Vector3.UP.cross(z).normalized(); t.global_transform = Transform3D(Basis(x,z.cross(x),z),h); t.yaw = R.ty; t.roll(dt,s[3])
	for k in [["indl",L],["indr",Q],["brake",1.0 if f&48 else 0.0],["lights",1.0 if int(s[9])&1 else 0.3]]: t.lamp.set_shader_parameter(k[0],k[1])
	if (t.want > 0.5) != (f&8 != 0): t.door(f&8 != 0)
static func solid(R: Dictionary) -> Array: # points that other vehicles bump into
	var c: CarVis = R.car; var o := []; if not c.heavy: return [c.position]
	var f := -c.basis.z; var L: float = c.spec.L; var n := int(L/2.4); for i in n+1: o.append(c.position+f*(L*0.5-1.1-(L-2.2)*i/maxi(n,1)))
	if R.has("tl") and is_instance_valid(R.tl): var g: Vector3 = R.tl.global_basis.z; for i in int(float(R.tl.spec.z1)/2.4)+1: o.append(R.tl.global_position+g*minf(2.4*i,float(R.tl.spec.z1)-1.0))
	return o
