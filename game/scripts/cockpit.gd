class_name Cockpit extends Control
# Live instruments drawn into a texture: left half the dials, right half the navigation screen
var P: Play; var vp: SubViewport; var map: ColorRect; var t := 0.0; const S := Vector2(1024,440)
static func make(p: Play) -> Cockpit:
	var v := SubViewport.new(); v.size = Vector2i(S); v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_DISABLED; p.add_child(v); var c := Cockpit.new(); c.P = p; c.vp = v; c.size = S; v.add_child(c); return c
func _ready() -> void:
	clip_contents = true; map = ColorRect.new(); map.position = Vector2(512,0); map.size = Vector2(512,440); var m := ShaderMaterial.new(); var s := Shader.new(); s.code = "shader_type canvas_item; uniform sampler2D map : filter_linear_mipmap; uniform vec2 center = vec2(0.5); uniform float ang = 0.0; uniform vec2 zoom = vec2(0.02); void fragment(){ vec2 q = UV-vec2(0.5,0.62); q.x *= 1.16; float c = cos(ang); float s = sin(ang); vec2 p = center+vec2(c*q.x-s*q.y,s*q.x+c*q.y)*zoom; COLOR = vec4(texture(map,p).rgb*0.85,1.0); }"
	m.shader = s; map.material = m; map.show_behind_parent = true; add_child(map)
func bind(c: CarVis) -> void: # put the live picture on the two screens of this vehicle
	for q in c.dials.size(): c.dials[q].material_override = c.dials[q].material_override.duplicate(); c.dials[q].material_override.albedo_texture = vp.get_texture()
func tick(dt: float) -> void:
	t -= dt; if t > 0: return
	t = 0.07 if P.cammode == 2 else 0.5; queue_redraw(); vp.render_target_update_mode = SubViewport.UPDATE_ONCE; var p := P.pos; var mt: ShaderMaterial = map.material; mt.set_shader_parameter("map",P.W.map_tex); mt.set_shader_parameter("center",P.W.m2p(p.x,p.z)); mt.set_shader_parameter("ang",-P.yaw); mt.set_shader_parameter("zoom",Vector2.ONE*340.0*(1.6 if P.W.scale_km > 1 else 1.0)/P.W.map_span())
func _tx(s: String, p: Vector2, fs: int, c := Color.WHITE, w := 400.0) -> void: draw_string(UI.font(),p-Vector2(w*0.5,0),s,HORIZONTAL_ALIGNMENT_CENTER,w,fs,c)
func _dial(c: Vector2, r: float, v: float, mx: float, step: float, red: float, div: float) -> void:
	draw_circle(c,r+8,Color(0.16,0.18,0.22)); draw_circle(c,r+3,Color(0.012,0.014,0.02)); var A := func(x: float) -> float: return deg_to_rad(135.0+270.0*clampf(x/mx,0,1.02))
	draw_arc(c,r-4,A.call(red),A.call(mx),24,Color(0.9,0.12,0.1),7,true); var n := int(round(mx/step)); for k in n+1: var a: float = A.call(k*step); var d := Vector2.from_angle(a); draw_line(c+d*(r-2),c+d*(r-20),Color.WHITE,4,true); _tx(str(int(k*step/div)),c+d*(r-42)+Vector2(0,9),25)
	for k in n*2: draw_line(c+Vector2.from_angle(A.call(k*step*0.5))*(r-2),c+Vector2.from_angle(A.call(k*step*0.5))*(r-11),Color(0.7,0.75,0.8),2,true)
	var h := Vector2.from_angle(A.call(v)); draw_line(c-h*18,c+h*(r-24),Color(1,0.35,0.05),7,true); draw_circle(c,17,Color(0.10,0.11,0.13))
func _draw() -> void:
	draw_rect(Rect2(0,0,512,440),Color(0.02,0.022,0.03)); var e := P.eng; var T: Array = EngineSnd.T[e.ty]; var on := P.eon; var hv := P.car.heavy; var red: float = T[1]; var mx := ceilf(red*1.12/(500.0 if hv else 1000.0))*(500.0 if hv else 1000.0); var v := absf(P.vel.dot(P.fwd(P.yaw)))*3.6; var vmx: float = 140.0 if hv else maxf(180.0,ceilf(float(P.spec.v)/40.0)*40.0)
	_dial(Vector2(128,190),112,e.rpm if on else 0.0,mx,(500.0 if hv else 1000.0) if mx < 9500 else 2000.0,red,100.0 if hv else 1000.0); _dial(Vector2(384,190),112,v,vmx,20.0 if vmx <= 200 else 40.0,vmx*0.99,1.0)
	_tx("x100 rpm" if hv else "x1000 rpm",Vector2(128,262),19,Color(0.6,0.65,0.7)); _tx("km/h",Vector2(384,262),19,Color(0.6,0.65,0.7)); _tx(str(int(v)),Vector2(384,240),32,UI.YEL); _tx(P.gear_text(),Vector2(256,150),52,UI.YEL,120)
	_tx("%d km"%int(G.s.km),Vector2(256,190),19,Color(0.75,0.8,0.85),140); _tx(P.sky.clock() if P.sky else "",Vector2(256,60),26,Color(0.75,0.8,0.85),140)
	# fuel and engine temperature
	for q in [[Vector2(40,330),P.tank/100.0,"fuel",P.tank < 12],[Vector2(292,330),(P.rig.temp-40.0)/80.0,"hot",P.rig.temp > 105]]:
		var o: Vector2 = q[0]; UI.ico(self,q[2] if q[2] != "hot" else "drop",o,15,UI.RED if q[3] else Color(0.7,0.8,0.9)); draw_rect(Rect2(o+Vector2(26,-7),Vector2(150,14)),Color(0.15,0.17,0.2)); draw_rect(Rect2(o+Vector2(26,-7),Vector2(150*clampf(q[1],0,1),14)),UI.RED if q[3] else Color(0.35,0.8,0.5))
	# tell-tales: they light only when the thing they stand for is really on
	var bl := P.rig.lamp_on(); var W := [["◀",bl and P.rig.blink in [1,3],Color(0.1,1,0.3)],["▶",bl and P.rig.blink in [2,3],Color(0.1,1,0.3)],["☼",P.lights(),Color(0.3,0.6,1)],["(P)",P.rig.park,Color(1,0.2,0.15)],["⚠",P.rig.dmg > 45,Color(1,0.6,0.1)],["▯",P.car.op != null and P.car.op.on,Color(1,0.3,0.2)]]
	for k in W.size(): var c := Vector2(52+k*82,398); draw_rect(Rect2(c-Vector2(34,26),Vector2(68,46)),Color(0.06,0.07,0.09)); _tx(W[k][0],c+Vector2(0,11),32,W[k][2] if W[k][1] else Color(0.18,0.2,0.23),70)
	# navigation
	var c := Vector2(768,273); var sc := 512.0/(340.0*(1.6 if P.W.scale_km > 1 else 1.0))/1.16*1.0; var pp := Vector2(P.pos.x,P.pos.z)
	if P.route.size() > 1:
		var r := PackedVector2Array(); for q in P.route.slice(0,90): r.append(c+((q-pp).rotated(P.yaw)*sc).limit_length(900))
		var box := PackedVector2Array([Vector2(513,0),Vector2(1024,0),Vector2(1024,440),Vector2(513,440)]); for s in Geometry2D.intersect_polyline_with_polygon(r,box): if s.size() > 1: draw_polyline(s,Color(0.2,0.65,1),12,true)
	draw_colored_polygon(PackedVector2Array([c+Vector2(0,-24),c+Vector2(18,18),c+Vector2(0,8),c+Vector2(-18,18)]),Color(0.2,1,0.45)); draw_rect(Rect2(512,0,512,66),Color(0.02,0.05,0.12,0.92)); draw_rect(Rect2(512,382,512,58),Color(0.02,0.05,0.12,0.92))
	var h := P.hud.hint; var far := P.beacon.visible or P.ms != "" or P.nav
	if far and h.size() == 2: var g: float = signf(h[0]); draw_polyline(PackedVector2Array([Vector2(556-10*g,52),Vector2(556-10*g,24),Vector2(556+12*g,24)]),UI.GRN.lightened(0.4),8,true); _tx("%d m"%int(h[1]),Vector2(640,44),30,Color.WHITE,130)
	_tx(P.hud.street if P.hud.street != "" else "WHSTO DZ DRIVE",Vector2(840 if far and h.size() == 2 else 768,44),26,UI.YEL,340); _tx((P.dist_text() if far else "GPS"),Vector2(768,421),30,Color.WHITE,480)
