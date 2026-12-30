class_name Pulse extends RefCounted
# How busy the streets around the player are: the hour of the day and what really stands there (shops, venues and buildings of the map file)
var P: Play; var W: World; var kind := ""; var hood := 1.0; var men := 1.0; var cars := 1.0; var t := 0.0; var at := Vector3(1e9,0,0); var cc := {}
const MEN := [0.10,0.06,0.05,0.05,0.08,0.20,0.35,0.70,0.90,1.0,1.0,1.0,0.85,0.70,0.75,0.90,1.0,1.0,1.0,0.95,0.80,0.60,0.38,0.20]
const SEA := [0.35,0.18,0.08,0.05,0.05,0.15,0.30,0.45,0.60,0.75,0.85,0.90,0.80,0.75,0.80,0.90,1.0,1.0,1.0,1.0,1.0,1.0,0.85,0.60] # the evening walk by the water
const CAR := [0.22,0.16,0.14,0.14,0.18,0.32,0.55,0.95,1.0,0.85,0.80,0.85,0.90,0.80,0.80,0.90,1.0,1.0,0.95,0.80,0.65,0.50,0.38,0.28]
func setup(p: Play) -> void: P = p; W = p.W; look(W.spawn)
static func _h(a: Array, h: float) -> float: var i := int(h)%24; return lerpf(a[i],a[(i+1)%24],fmod(h,1.0))
func count(k: Vector2i) -> int: # buildings of one map square
	if cc.has(k): return cc[k]
	var n := 0
	if W is GeoWorld and k.x >= 0 and k.y >= 0 and k.x < W.NCX and k.y < W.NCZ:
		var ci: int = k.y*W.NCX+k.x; var a: int = W.bo+W.BB.decode_s32(4*ci); var e: int = W.bo+W.BB.decode_s32(4*ci+4)
		while a < e: a += 4+4*W.BB[a+1]; n += 1
	cc[k] = n; return n
func look(c: Vector3) -> void: # what kind of place is this
	at = c; if not W.geo or W.scale_km > 1: kind = "road" if W.geo else "town"; hood = 0.8; return
	var sh := 0; for e in P.plc.L: if absf(e.p.x-c.x) < 260 and absf(e.p.z-c.z) < 260 and e.k != "hood": sh += 1
	var k: Vector2i = W.ck(c.x,c.z); var n := 0; for a in range(-1,2): for b in range(-1,2): n += count(k+Vector2i(a,b))
	var ha: float = pow(3.0*W.CH,2)/10000.0; var d := n/ha; var sea := false
	for r in [120.0,280.0,440.0]: for q in 8: var x: float = c.x+cos(q*PI/4)*r; var z: float = c.z+sin(q*PI/4)*r; if W.terr(x,z) < 0.3: sea = true
	if sea: kind = "coast"; hood = clampf(0.55+sh*0.03,0.55,1.0)
	elif sh >= 14: kind = "centre"; hood = 1.0
	elif d > 14.0: kind = "popular"; hood = clampf(0.62+d*0.010+sh*0.02,0.62,1.0)
	elif d > 3.0: kind = "modern"; hood = clampf(0.45+sh*0.04,0.45,0.9)
	else: kind = "outside"; hood = 0.22
func tick(dt: float) -> void:
	t -= dt; if t > 0: return
	t = 1.0; var c := P.me_pos(); if c.distance_to(at) > 90.0: look(c)
	var h: float = P.sky.t; men = clampf(hood*_h(SEA if kind == "coast" else MEN,h)*(1.0-0.55*P.sky.rain),0.0,1.0); cars = clampf(_h(CAR,h)*{"centre":1.0,"popular":0.85,"coast":0.85,"modern":0.8,"outside":0.7}.get(kind,0.95),0.15,1.0)
func people(n: int) -> int: return maxi(1,ceili(n*men))
func traffic(n: int) -> int: return maxi(3,ceili(n*cars))
