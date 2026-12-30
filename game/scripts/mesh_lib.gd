class_name ML
# Procedural mesh builder. Quads are given counter-clockwise seen from outside.
class MB:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var i := PackedInt32Array()
	func quad(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, col := Color.WHITE, u0 := Vector2(0,1), u1 := Vector2(1,0)) -> void:
		var k := v.size(); var nn := (b-a).cross(cc-a)
		if nn.length_squared() < 1e-12: nn = (cc-a).cross(d-a)
		nn = nn.normalized()
		v.append_array([a,b,cc,d]); n.append_array([nn,nn,nn,nn]); c.append_array([col,col,col,col])
		u.append_array([u0,Vector2(u1.x,u0.y),u1,Vector2(u0.x,u1.y)]); i.append_array([k,k+2,k+1,k,k+3,k+2])
	func box(t: Transform3D, s: Vector3, col := Color.WHITE, bottom := false) -> void:
		var h := s*0.5; var p := []
		for q in [Vector3(-h.x,-h.y,h.z),Vector3(h.x,-h.y,h.z),Vector3(h.x,h.y,h.z),Vector3(-h.x,h.y,h.z),Vector3(-h.x,-h.y,-h.z),Vector3(h.x,-h.y,-h.z),Vector3(h.x,h.y,-h.z),Vector3(-h.x,h.y,-h.z)]: p.append(t*q)
		quad(p[0],p[1],p[2],p[3],col); quad(p[5],p[4],p[7],p[6],col); quad(p[1],p[5],p[6],p[2],col); quad(p[4],p[0],p[3],p[7],col); quad(p[3],p[2],p[6],p[7],col)
		if bottom: quad(p[4],p[5],p[1],p[0],col)
	func bx(pos: Vector3, s: Vector3, col := Color.WHITE, bottom := false) -> void: box(Transform3D(Basis(),pos),s,col,bottom)
	# rows of points; out = +1 when d_row x d_col points outward
	func grid(P: Array, out := 1.0, col := Color.WHITE, uvs: Array = [], cols: Array = []) -> void:
		var k := v.size(); var R := P.size(); var C: int = P[0].size()
		for r in R:
			for q in C:
				var dr: Vector3 = P[mini(r+1,R-1)][q]-P[maxi(r-1,0)][q]; var a: Vector3 = P[r][mini(q+1,C-1)]; var b: Vector3 = P[r][maxi(q-1,0)]
				if (P[r][0] as Vector3).distance_squared_to(P[r][C-1]) < 1e-8 and C > 4: a = P[r][(q+1) if q < C-1 else 1]; b = P[r][(q-1) if q > 0 else C-2]
				var nn := dr.cross(a-b)*out
				if nn.length_squared() < 1e-14:
					var r2 := r+1 if r == 0 else r-1
					nn = ((P[R-1][q]-P[0][q]) as Vector3)*(1.0 if r > R/2 else -1.0)
				v.append(P[r][q]); n.append(nn.normalized()); u.append(uvs[r][q] if uvs else Vector2(float(q)/(C-1),float(r)/(R-1))); c.append(cols[r] if cols else col)
		for r in R-1:
			for q in C-1:
				var a := k+r*C+q; var b := a+C
				if out < 0: i.append_array([a,b,a+1,b,b+1,a+1])
				else: i.append_array([a,a+1,b,b,a+1,b+1])
	# loft of ellipses along a transform's Y: rings [y, rx, rz, ox, oz, power]
	func loft(t: Transform3D, rings: Array, seg := 14, col := Color.WHITE, cols: Array = []) -> void:
		var P := []
		for r in rings:
			var row := PackedVector3Array(); var pw: float = r[5] if r.size() > 5 else 1.0
			for q in seg+1:
				var a := TAU*q/seg; var ca := cos(a); var sa := sin(a)
				row.append(t*Vector3((r[3] if r.size() > 3 else 0.0)+r[1]*signf(ca)*pow(absf(ca),pw), r[0], (r[4] if r.size() > 4 else 0.0)+r[2]*signf(sa)*pow(absf(sa),pw)))
			P.append(row)
		grid(P,1.0,col,[],cols)
	func ball(p: Vector3, r: Vector3, col := Color.WHITE, seg := 12, rows := 8) -> void:
		var g := []
		for k in rows+1:
			var a := PI*k/rows-PI/2; g.append([sin(a)*r.y, maxf(cos(a),0.001)*r.x, maxf(cos(a),0.001)*r.z])
		loft(Transform3D(Basis(),p),g,seg,col)
	func commit(m: ArrayMesh, mat: Material) -> ArrayMesh:
		if v.is_empty(): return m
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX]=v; a[Mesh.ARRAY_NORMAL]=n; a[Mesh.ARRAY_TEX_UV]=u; a[Mesh.ARRAY_COLOR]=c; a[Mesh.ARRAY_INDEX]=i
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); m.surface_set_material(m.get_surface_count()-1,mat); return m

static func cv(P: Array, x: float) -> float:
	var N := P.size()
	if x <= P[0][0]: return P[0][1]
	if x >= P[N-1][0]: return P[N-1][1]
	for k in N-1:
		if x <= P[k+1][0]:
			var h: float = P[k+1][0]-P[k][0]; var t: float = (x-P[k][0])/h; var s: float = (P[k+1][1]-P[k][1])/h
			var s0: float = s if k == 0 else (P[k][1]-P[k-1][1])/(P[k][0]-P[k-1][0]); var s1: float = s if k == N-2 else (P[k+2][1]-P[k+1][1])/(P[k+2][0]-P[k+1][0])
			var m0 := 0.0 if s0*s <= 0 else 2*s0*s/(s0+s); var m1 := 0.0 if s1*s <= 0 else 2*s1*s/(s1+s)
			if k == 0: m0 = s
			if k == N-2: m1 = s
			var t2 := t*t; var t3 := t2*t
			return (2*t3-3*t2+1)*P[k][1]+(t3-2*t2+t)*h*m0+(-2*t3+3*t2)*P[k+1][1]+(t3-t2)*h*m1
	return 0.0

static var mats := {}
static func std(key: String, col := Color.WHITE, rough := 0.8, metal := 0.0, tex := "", vcol := true, uvs := 1.0) -> StandardMaterial3D:
	if mats.has(key): return mats[key]
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = rough; m.metallic = metal; m.vertex_color_use_as_albedo = vcol; m.vertex_color_is_srgb = true
	if tex != "": m.albedo_texture = load("res://tex/"+tex); m.uv1_scale = Vector3(uvs,uvs,uvs); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats[key] = m; return m

# ------------------------------------------------------------------ cars
static var car_cache := {}
static func car_mesh(id: String, S: Dictionary) -> ArrayMesh:
	if car_cache.has(id): return car_cache[id]
	var L: float = S.L; var W: float = S.W*0.5; var hl := L*0.5; var R: float = S.R; var Ra := R+0.055
	var zs := PackedFloat32Array()
	for k in 11: zs.append(-hl+0.30*(1-cos(PI*0.5*k/10.0)))
	var z := -hl+0.36
	while z < hl-0.33: zs.append(z); z += 0.062
	for k in 11: zs.append(hl-0.30+0.30*sin(PI*0.5*k/10.0))
	var P := []; var U := []; var CC := []
	for zz in zs:
		var e := absf(zz)/hl; var near := maxf(0.0,(e-0.80)/0.20); var w := W*(1.0-0.17*pow(near,2.6))
		var yt := cv(S.top,zz); var yb: float = 0.2+0.10*pow(near,2.0)
		var arch := 0.0
		for wz in [S.zf,S.zr]:
			var d := absf(zz-wz)
			if d < Ra: yb = maxf(yb,R+sqrt(Ra*Ra-d*d))
			arch = maxf(arch,exp(-pow(d/(Ra*1.05),2.0)))
		w += 0.035*arch
		var ysh := lerpf(yb,yt,0.80) if yb < 0.5 else maxf(yb+0.03,lerpf(0.25,yt,0.86))
		ysh = minf(ysh,yt-0.035); yb = minf(yb,ysh-0.01)
		var half := []
		for k in 9:
			var f := k/8.0; var y := lerpf(yb,ysh,f); var yy := clampf((y-0.2)/(yt-0.2),0,1)
			var x := w*(0.93+0.07*sin(PI*clampf(yy*0.9+0.12,0,1)))
			x -= 0.022*exp(-pow((yy-0.42)/0.12,2.0))*(1.0-arch)*(1.0-near)
			half.append([Vector2(x,y),0.25*f])
		var x0: float = half[8][0].x
		for k in range(1,6):
			var a := PI*0.5*k/5.0; half.append([Vector2(x0-(0.16*W/0.95)*(1-cos(a)),ysh+(yt-ysh)*sin(a)),0.25+0.1*k/5.0])
		var x1: float = half[13][0].x
		for k in range(1,7):
			var f := k/6.0; half.append([Vector2(x1*(1-f),yt+0.03*(1-pow(1-f,2.0))),0.35+0.65*f])
		_mirror(half,zz,P,U)
	var b := MB.new(); b.grid(P,-1.0,Color(0,0,0),U)
	# end caps
	for e in [0,P.size()-1]:
		var row: PackedVector3Array = P[e]; var cnt := row.size(); var sg := -1.0 if e == 0 else 1.0
		for k in cnt/2:
			var a := row[k]; var bb := row[k+1]; var c2 := row[cnt-2-k]; var d := row[cnt-1-k]; var o := Vector3(0,0,sg*0.03)
			if sg < 0: b.quad(d,c2,bb,a,Color(0,0,0)) if false else b.quad(a,d,c2,bb,Color(0,0,0))
			else: b.quad(d,a,bb,c2,Color(0,0,0))
	# greenhouse
	P = []; U = []; var ra: Array = S.roof; var za: float = ra[0][0]; var zd: float = ra[ra.size()-1][0]; var N := 30
	for k in N+1:
		var zz := lerpf(za,zd,float(k)/N); var yr := cv(ra,zz); var yt := minf(cv(S.top,zz),yr-0.002)-0.015
		var hh: float = clampf((yr-yt)/(S.H-cv(S.top,0.0)),0,1); var wb := W*0.895; var wr := lerpf(wb*0.97,W*S.get("tumble",0.68),pow(hh,0.8)); var half := []
		for q in 7: var f := q/6.0; half.append([Vector2(lerpf(wb,wr,f)+0.02*sin(PI*f)*hh,lerpf(yt,yt+(yr-yt)*0.86,f)),0.42*f])
		for q in range(1,5): var a := PI*0.5*q/4.0; half.append([Vector2(wr-0.11*hh*(1-cos(a)),yt+(yr-yt)*(0.86+0.14*sin(a))),0.42+0.16*q/4.0])
		var x1: float = half[10][0].x
		for q in range(1,7): var f := q/6.0; half.append([Vector2(x1*(1-f),yr+0.035*hh*(1-pow(1-f,2.0))),0.58+0.42*f])
		_mirror(half,zz,P,U)
	b.grid(P,-1.0,Color(1,0,0),U)
	var m := ArrayMesh.new(); b.commit(m,null)
	# trim: underbody, mirrors, extras
	var t := MB.new(); var K := Color(0.03,0.03,0.035)
	t.bx(Vector3(0,0.42,0),Vector3(S.W*0.80,0.36,L*0.9),Color(0.01,0.01,0.012),true)
	for s in [-1,1]:
		t.ball(Vector3(s*(W+0.07),cv(S.top,S.d1)+0.10,za+0.42),Vector3(0.11,0.075,0.06),K,10,6)
		t.bx(Vector3(s*(W-0.02),cv(S.top,S.d1)+0.05,za+0.42),Vector3(0.14,0.03,0.04),K)
		if S.get("sport",0) > 0:
			t.loft(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(s*W*0.6,0.33,hl-0.06)),[[0,0.05,0.05],[0.09,0.05,0.05],[0.09,0.035,0.035],[0.02,0.03,0.03]],10,Color(0.6,0.6,0.62))
	if S.get("sport",0) > 1:
		for s in [-1,1]: t.bx(Vector3(s*W*0.55,cv(S.top,hl-0.35)+0.11,hl-0.28),Vector3(0.04,0.24,0.12),K)
		t.box(Transform3D(Basis(Vector3.RIGHT,0.1),Vector3(0,cv(S.top,hl-0.35)+0.24,hl-0.26)),Vector3(S.W*0.88,0.035,0.30),K,true)
	elif S.get("sport",0) > 0: t.box(Transform3D(Basis(Vector3.RIGHT,-0.22),Vector3(0,cv(S.top,hl-0.18)+0.03,hl-0.14)),Vector3(S.W*0.72,0.03,0.17),K,true)
	if S.get("rack",false):
		for s in [-1,1]: t.bx(Vector3(s*W*0.6,S.H+0.09,0.5),Vector3(0.05,0.05,2.0),K,true)
		for q in 5: t.bx(Vector3(0,S.H+0.09,-0.4+q*0.45),Vector3(W*1.25,0.03,0.05),K,true)
		t.loft(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(0.1,0.98,hl-0.02)),[[0,0.33,0.33],[0.02,0.36,0.36],[0.2,0.36,0.36],[0.22,0.3,0.3],[0.22,0.01,0.01]],18,K)
	if S.get("bed",false):
		var y := cv(S.top,1.5); t.bx(Vector3(0,y+0.035,(zd+hl)*0.5),Vector3(S.W*0.80,0.012,hl-zd-0.25),Color(0.015,0.015,0.015))
		for s in [-1,1]: t.bx(Vector3(s*W*0.85,y+0.06,(zd+hl)*0.5),Vector3(0.07,0.07,hl-zd-0.2),K)
		t.loft(Transform3D(Basis(Vector3.FORWARD,PI/2),Vector3(-W*0.72,y+0.3,zd+0.25)),[[0,0.035,0.035],[W*1.44,0.035,0.035]],8,Color(0.5,0.5,0.52))
	if S.get("taxi",false): t.bx(Vector3(0,S.H+0.10,0.1),Vector3(0.5,0.15,0.18),Color(1,0.98,0.85),true)
	t.commit(m,std("trim",Color.WHITE,0.45,0.1)); car_cache[id] = m; return m

static func _mirror(half: Array, z: float, P: Array, U: Array) -> void:
	var row := PackedVector3Array(); var uv := PackedVector2Array()
	for h in half: row.append(Vector3(h[0].x,h[0].y,z)); uv.append(Vector2(z,h[1]))
	for k in range(half.size()-2,-1,-1): row.append(Vector3(-half[k][0].x,half[k][0].y,z)); uv.append(Vector2(z,half[k][1]))
	P.append(row); U.append(uv)

static func wheel_mesh(R: float, w: float, style: int) -> ArrayMesh:
	var key := "w%.2f_%d"%[R,style]
	if car_cache.has(key): return car_cache[key]
	var t := MB.new(); var h := w*0.5; var rr := R*0.72; var X := Transform3D(Basis(Vector3.FORWARD,-PI/2),Vector3.ZERO) # +Y -> +X
	t.loft(X,[[-h,rr*0.9,rr*0.9],[-h,R*0.93,R*0.93],[-h*0.75,R,R],[h*0.75,R,R],[h,R*0.93,R*0.93],[h,rr,rr]],26,Color(0.025,0.025,0.028))
	var rc: Color = [Color(0.72,0.74,0.78),Color(0.06,0.06,0.07),Color(0.85,0.62,0.2),Color(0.55,0.57,0.6)][style%4]
	t.loft(X,[[h,rr,rr],[h+0.012,rr*0.97,rr*0.97],[h-0.02,rr*0.90,rr*0.90],[-h*0.2,rr*0.86,rr*0.86],[-h*0.2,0.01,0.01]],26,Color.WHITE,[rc,rc,rc*0.7,Color(0.05,0.05,0.05),Color(0.05,0.05,0.05)])
	t.loft(X,[[-h*0.1,rr*0.6,rr*0.6],[h*0.1,rr*0.6,rr*0.6],[h*0.1,0.01,0.01]],18,Color(0.3,0.3,0.32))
	var ns: int = [5,10,6,8][style%4]
	for k in ns:
		var a := TAU*k/ns
		for q in ([-0.13,0.13] if style%4 == 0 else [0.0]):
			var B := Basis(Vector3.RIGHT,a+q); t.box(Transform3D(B,Vector3(h-0.03,0,0)+B*Vector3(0,rr*0.5,0)),Vector3(0.035,rr*0.92,rr*(0.10 if style%4 < 2 else 0.17)),rc)
	t.loft(X,[[h-0.02,rr*0.2,rr*0.2],[h+0.01,rr*0.16,rr*0.16],[h+0.01,0.005,0.005]],12,rc)
	var m := ArrayMesh.new(); t.commit(m,std("wheel",Color.WHITE,0.4,0.25)); car_cache[key] = m; return m
