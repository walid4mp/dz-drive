class_name Decks extends RefCounted
# Bridges and ramps: roads that rise above the relief at the real grade-separated crossings (data: dz-tools/geo/bridges.py).
# A deck is an offset above the terrain per road point. Height queries carry the current height, so cars pass over and under.
var W; var dk := PackedFloat32Array(); var nd := PackedFloat32Array(); var ad := {}; var cells := {}
var hi := PackedFloat32Array(); var nh := {}; var bare := [] # hi: real altitude of a bridge over a valley, 0 = follows the relief; bare: circles without pillars (hanging bridges)
const OPEN := 4.2; const STEP_UP := 0.7
class Sg:
	var a: Vector2; var b: Vector2; var da: float; var db: float; var w: float; var e: int; var ya := 0.0; var yb := 0.0
func load_from(w, path: String) -> void:
	W = w; if not FileAccess.file_exists(path): return
	var b := FileAccess.get_file_as_bytes(path); dk = b.slice(4).decompress(b.decode_s32(0),FileAccess.COMPRESSION_DEFLATE).to_float32_array()
	var hp := path.replace("deck.bin","high.bin"); if FileAccess.file_exists(hp): var c := FileAccess.get_file_as_bytes(hp); hi = c.slice(4).decompress(c.decode_s32(0),FileAccess.COMPRESSION_DEFLATE).to_float32_array()
	if hi.size() != dk.size(): hi.resize(dk.size()); hi.fill(0.0)
	var n: int = W.nodes.size()/2; nd.resize(n); nd.fill(0.0); var jw := {}
	for e in W.ecount():
		var i0: int = W.eof[e]; var i1: int = W.eof[e+1]; var up := false
		for i in range(i0,i1): if dk[i] > 0.03 or hi[i] > 0.0: up = true
		if not up: continue
		var hw := wid(e); var s := 0.0; var S := PackedFloat32Array(); var D := PackedFloat32Array(); var Y := PackedFloat32Array()
		for i in range(i0,i1):
			if i > i0: s += pt(i).distance_to(pt(i-1)); _add(pt(i-1),pt(i),dk[i-1],dk[i],hw,e,hi[i-1],hi[i])
			S.append(s); D.append(dk[i]); Y.append(hi[i])
		ad[e] = [S,D,Y]
		for k in 2: var q: int = W.eab[2*e+k]; nd[q] = D[0] if k == 0 else D[-1]; var yh: float = Y[0] if k == 0 else Y[-1]; jw[q] = maxf(jw.get(q,0.0),hw); nh[q] = maxf(nh.get(q,0.0),yh)
	for q in jw: if W.deg[q] > 1: var p := Vector2(W.nodes[2*q],W.nodes[2*q+1]); _add(p,p,nd[q],nd[q],jw[q],-1-q,nh[q],nh[q])
func pt(i: int) -> Vector2: return Vector2(W.ept[2*i],W.ept[2*i+1])
func wid(e: int) -> float: var sd: float = W.eat[4*e+2]*0.1; return W.ew(e)*0.5+(sd if sd > 0.7 else 0.0)
func _add(a: Vector2, b: Vector2, da: float, db: float, w: float, e: int, ya := 0.0, yb := 0.0) -> void:
	var s := Sg.new(); s.a = a; s.b = b; s.da = da; s.db = db; s.w = w; s.e = e; s.ya = ya; s.yb = yb; var m := w+2.5
	for x in range(floori((minf(a.x,b.x)-m)/32),floori((maxf(a.x,b.x)+m)/32)+1):
		for z in range(floori((minf(a.y,b.y)-m)/32),floori((maxf(a.y,b.y)+m)/32)+1):
			var k := Vector2i(x,z); if not cells.has(k): cells[k] = []
			cells[k].append(s)
func on(s: Sg, p: Vector2) -> Vector2: # distance to the axis, deck height there
	var d := s.b-s.a; var l := d.length_squared(); var t := clampf((p-s.a).dot(d)/l,0.0,1.0) if l > 0.0001 else 0.0; return Vector2(p.distance_to(s.a+d*t),lerpf(s.da,s.db,t) if s.ya <= 0.0 or s.yb <= 0.0 else maxf(0.0,lerpf(s.ya,s.yb,t)-W.terr(p.x,p.y)))
func at(x: float, z: float, lim: float) -> float: # height above the relief of the highest deck here that is not above lim
	var L = cells.get(Vector2i(floori(x/32),floori(z/32))); if L == null: return 0.0
	var best := 0.0; var p := Vector2(x,z)
	var near := -1.0; var br := 1e9
	for s in L:
		var q := on(s,p); if q.x > s.w+0.1 or q.y > lim: continue
		if q.y > best: best = q.y
		if q.y > lim-1.7 and q.x/s.w < br: br = q.x/s.w; near = q.y
	return near if near >= 0.0 else best # where roads merge, the one whose middle is closest
func off(e: int, s: float, p := Vector2.INF) -> float: # along road e, s metres from its start; p: the exact place, for the bridges with a real altitude
	var r = ad.get(e); if r == null: return 0.0
	var S: PackedFloat32Array = r[0]; var i := clampi(S.bsearch(s),1,S.size()-1); var t := clampf((s-S[i-1])/maxf(S[i]-S[i-1],0.001),0.0,1.0)
	if p != Vector2.INF and r[2][i-1] > 0.0 and r[2][i] > 0.0: return maxf(0.0,lerpf(r[2][i-1],r[2][i],t)-W.terr(p.x,p.y))
	return lerpf(r[1][i-1],r[1][i],t)
func on_edge(e: int, p: Vector2) -> float: # height of road e next to p
	if not ad.has(e): return 0.0
	var bd := 1e9; var h := 0.0
	for i in range(W.eof[e]+1,W.eof[e+1]): var a := pt(i-1); var d := pt(i)-a; var t := clampf((p-a).dot(d)/maxf(d.length_squared(),0.001),0.0,1.0); var l := p.distance_squared_to(a+d*t); if l < bd: bd = l; h = lerpf(dk[i-1],dk[i],t) if hi[i-1] <= 0.0 or hi[i] <= 0.0 else maxf(0.0,lerpf(hi[i-1],hi[i],t)-W.terr(p.x,p.y))
	return h
func mouth(p: Vector2, e: int, d: float) -> bool: # another deck at the same height continues here
	for s in cells.get(Vector2i(floori(p.x/32),floori(p.y/32)),[]):
		if s.e == e: continue
		var q := on(s,p); if q.x < s.w-0.15 and absf(q.y-d) < 1.7: return true
	return false
func push(p: Vector2, r: float, y: float, base: float) -> Vector2: # parapets on top, solid ramps and abutments from below
	var L = cells.get(Vector2i(floori(p.x/32),floori(p.y/32))); if L == null: return Vector2.ZERO
	var up = null; var ul := 1e9; var lo = null; var ll := 1e9
	for s in L:
		var q := on(s,p)
		if y > base+q.y-STEP_UP-0.05:
			if q.x-s.w < ul and y < base+q.y+3.0: ul = q.x-s.w; up = s
		elif q.y < OPEN and q.x-s.w < ll: ll = q.x-s.w; lo = s
	if up != null and ul > -r and ul < 0.9:
		var h := on(up,p).y
		if h > STEP_UP+0.1: var c: Vector2 = up.a if up.a == up.b else Geometry2D.get_closest_point_to_segment(p,up.a,up.b); return (c-p).normalized()*(ul+r)
	if lo != null and ll < r+0.25 and (up == null or ul > -0.2) and not _lane(p,y-base):
		var c: Vector2 = lo.a if lo.a == lo.b else Geometry2D.get_closest_point_to_segment(p,lo.a,lo.b); return (p-c).normalized()*(r+0.25-ll)
	return Vector2.ZERO
func _lane(p: Vector2, h: float) -> bool: # a lower road squeezed against a ramp in the real map stays open
	var c: Vector2i = W.ck(p.x,p.y); var ci: int = c.y*W.NCX+c.x; if c.x < 0 or c.y < 0 or c.x >= W.NCX or c.y >= W.NCZ: return false
	for k in range(W.pofs[ci],W.pofs[ci+1]):
		var e: int = W.pcs[3*k]; if W.ecls(e) == 7: continue
		for i in range(W.eof[e]+W.pcs[3*k+1],W.eof[e]+W.pcs[3*k+2]): if p.distance_to(Geometry2D.get_closest_point_to_segment(p,pt(i),pt(i+1))) < W.ew(e)*0.5-0.3 and absf(on_edge(e,p)-h) < 0.8: return true
	return false
# ---------------------------------------------------------------- the visible structure of one piece of road
const CON := Color(0.62,0.60,0.56,1); const DARK := Color(0.36,0.35,0.33,1); const CAP := Color(0.74,0.72,0.68,1)
func build(b, out: Dictionary, o: Vector3, e: int, P2: PackedVector2Array, l0: float, roads: Array) -> void:
	var w := wid(e); var n := P2.size(); var rows := []; var s := l0
	for q in n:
		if q > 0: s += P2[q].distance_to(P2[q-1])
		var d := (P2[mini(q+1,n-1)]-P2[maxi(q-1,0)]).normalized(); var h := off(e,s,P2[q]); var r := Vector2(-d.y,d.x); var R := [h,s,[],P2[q]]
		for sg in [1.0,-1.0]: var p: Vector2 = P2[q]+r*w*sg; var pp: Vector2 = P2[q]+r*(w+0.28)*sg; var t: float = W.terr(p.x,p.y); R[2].append([Vector3(p.x-o.x,t,p.y-o.z),Vector3(pp.x-o.x,W.terr(pp.x,pp.y),pp.y-o.z),h > 0.05 and mouth(p+r*0.35*sg,e,off(e,s,p+r*0.35*sg)),Vector3(r.x*sg,0,r.y*sg),Vector3(0,off(e,s,p)+0.03,0),Vector3(0,off(e,s,pp)+0.03,0)])
		rows.append(R)
	for q in n-1:
		var A: Array = rows[q]; var B: Array = rows[q+1]; if maxf(A[0],B[0]) < 0.06: continue
		var op: bool = minf(A[0],B[0]) >= OPEN
		for k in 2:
			var a: Array = A[2][k]; var c: Array = B[2][k]; if a[2] and c[2]: continue
			var bt := Vector3(0,-0.95,0); var ya: Vector3 = a[4]; var yb: Vector3 = c[4]; var a1: Vector3 = a[1]+a[5]; var c1: Vector3 = c[1]+c[5]
			_q(b,(a1+bt) if op else a[1]+Vector3(0,-0.5,0),(c1+bt) if op else c[1]+Vector3(0,-0.5,0),c1,a1,a[3],CON)
			var pa := Vector3(0,0.85*smoothstep(0.45,0.8,A[0]),0); var pc := Vector3(0,0.85*smoothstep(0.45,0.8,B[0]),0); if pa.y+pc.y < 0.02: _q(b,a[0]+ya,c[0]+yb,c1,a1,Vector3.UP,CAP); continue
			_q(b,a1,c1,c1+pc,a1+pa,a[3],CON); _q(b,a[0]+ya,c[0]+yb,c[0]+yb+pc,a[0]+ya+pa,-a[3],CON); _q(b,a[0]+ya+pa,c[0]+yb+pc,c1+pc,a1+pa,Vector3.UP,CAP)
		var und := Vector3(0,-0.95,0)
		var A0: Vector3 = A[2][0][1]+A[2][0][5]; var A1: Vector3 = A[2][1][1]+A[2][1][5]
		if op: _q(b,A0+und,B[2][0][1]+B[2][0][5]+und,B[2][1][1]+B[2][1][5]+und,A1+und,Vector3.DOWN,DARK)
		var pv: bool = q > 0 and minf(rows[q-1][0],A[0]) >= OPEN
		if q > 0 and pv != op and A[0] > 2.0: _q(b,A[2][0][1]+Vector3(0,-0.5,0),A[2][1][1]+Vector3(0,-0.5,0),A1+und*0.2,A0+und*0.2,Vector3((P2[q+1]-P2[q]).x,0,(P2[q+1]-P2[q]).y).normalized()*(1.0 if op else -1.0),DARK)
		var pit := 17.0 if A[0] < 14.0 else 34.0
		if op and floori(A[1]/pit) != floori(B[1]/pit):
			var c: Vector2 = A[3]; var clear := true; for g in bare: if c.distance_to(Vector2(g.x,g.y)) < g.z: clear = false
			for g in roads: if g[3] != e and c.distance_to(Geometry2D.get_closest_point_to_segment(c,g[0],g[1])) < g[2]+1.6 and on_edge(g[3],c) < A[0]-2.0: clear = false; break
			if not clear: continue
			var t: float = W.terr(c.x,c.y); var hh: float = A[0]-0.9; var tk := 0.55+maxf(0.0,hh-12.0)*0.02; for z in 4: var f := Vector3([1,0,-1,0][z],0,[0,1,0,-1][z]); var g := Vector3(-f.z,0,f.x)*tk; var m := Vector3(c.x-o.x,t,c.y-o.z)+f*tk; _q(b,m-g+Vector3(0,-0.5,0),m+g+Vector3(0,-0.5,0),m+g+Vector3(0,hh,0),m-g+Vector3(0,hh,0),f,CON)
			W._circ4(out,c.x,c.y,tk+0.2,t+hh)
func _q(b, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nn: Vector3, col: Color) -> void: b.q4(p0,p1,p2,p3,nn,col,Vector2.ZERO,Vector2.ONE,0.0,0.0)
