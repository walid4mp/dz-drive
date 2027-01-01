class_name UI
const YEL := Color(1.0,0.76,0.10); const BLU := Color(0.12,0.39,0.84); const GRN := Color(0.05,0.58,0.25); const PUR := Color(0.42,0.17,0.77); const RED := Color(0.82,0.12,0.20); const SLT := Color(0.20,0.27,0.40); const PAN := Color(0.035,0.075,0.16,0.88)
static var _f: FontVariation; static var _fb: FontVariation
static func font(bold := true) -> FontVariation:
	if _f == null:
		_f = FontVariation.new(); _f.base_font = load("res://fonts/Cairo.ttf"); _f.variation_opentype = {"wght":600}; _fb = FontVariation.new(); _fb.base_font = _f.base_font; _fb.variation_opentype = {"wght":850}
	return _fb if bold else _f
static func theme() -> Theme: var t := Theme.new(); t.default_font = font(false); t.default_font_size = 22; return t
static func box(c: Color, r := 10, skew := 0.0, bc := Color.TRANSPARENT, bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.skew = Vector2(skew,0); s.border_color = bc; s.set_border_width_all(bw); s.anti_aliasing = true; s.content_margin_left = 16; s.content_margin_right = 16; s.content_margin_top = 4; s.content_margin_bottom = 4; return s
class Ico extends Control:
	var n := ""; var c := Color.WHITE
	func _init(nn := "", s := 28.0, cc := Color.WHITE) -> void: n = nn; c = cc; custom_minimum_size = Vector2(s,s); mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void: UI.ico(self,n,size/2,minf(size.x,size.y)/2,c)
static func ico(o: CanvasItem, n: String, p: Vector2, s: float, c: Color) -> void:
	var pl := func(a: Array, w: float):
		var r := PackedVector2Array()
		for q in range(0,a.size(),2): r.append(p+Vector2(a[q],a[q+1])*s)
		o.draw_polyline(r,c,w*s,true)
	match n:
		"plus": o.draw_rect(Rect2(p+Vector2(-0.75,-0.25)*s,Vector2(1.5,0.5)*s),c); o.draw_rect(Rect2(p+Vector2(-0.25,-0.75)*s,Vector2(0.5,1.5)*s),c)
		"minus": o.draw_rect(Rect2(p+Vector2(-0.75,-0.2)*s,Vector2(1.5,0.4)*s),c)
		"food": o.draw_line(p+Vector2(-0.45,-0.8)*s,p+Vector2(-0.45,0.85)*s,c,0.2*s); o.draw_line(p+Vector2(-0.7,-0.8)*s,p+Vector2(-0.7,-0.2)*s,c,0.13*s); o.draw_line(p+Vector2(-0.2,-0.8)*s,p+Vector2(-0.2,-0.2)*s,c,0.13*s); o.draw_line(p+Vector2(-0.72,-0.2)*s,p+Vector2(-0.18,-0.2)*s,c,0.16*s); _pg(o,[0.3,-0.85,0.75,-0.5,0.75,0.15,0.5,0.15,0.5,0.85,0.3,0.85],p,s,c)
		"school": _pg(o,[0,-0.7,1.0,-0.2,0,0.3,-1.0,-0.2],p,s,c); _pg(o,[-0.55,0.15,0,0.42,0.55,0.15,0.55,0.55,0,0.8,-0.55,0.55],p,s,c)
		"mosque": o.draw_circle(p+Vector2(0,0.05)*s,0.52*s,c); o.draw_rect(Rect2(p+Vector2(-0.6,0.1)*s,Vector2(1.2,0.7)*s),c); o.draw_rect(Rect2(p+Vector2(0.72,-0.75)*s,Vector2(0.2,1.55)*s),c); o.draw_line(p+Vector2(0,-0.45)*s,p+Vector2(0,-0.9)*s,c,0.12*s)
		"plane": _pg(o,[0,-0.95,0.16,-0.6,0.16,-0.2,0.95,0.3,0.95,0.5,0.16,0.25,0.12,0.65,0.4,0.88,0,0.8,-0.4,0.88,-0.12,0.65,-0.16,0.25,-0.95,0.5,-0.95,0.3,-0.16,-0.2,-0.16,-0.6],p,s,c)
		"bed": o.draw_rect(Rect2(p+Vector2(-0.9,0.0)*s,Vector2(1.8,0.42)*s),c); o.draw_rect(Rect2(p+Vector2(-0.95,-0.5)*s,Vector2(0.18,1.2)*s),c); o.draw_rect(Rect2(p+Vector2(0.78,0.0)*s,Vector2(0.18,0.7)*s),c); o.draw_circle(p+Vector2(-0.45,-0.2)*s,0.2*s,c)
		"cart": pl.call([-0.95,-0.65,-0.6,-0.65,-0.35,0.3,0.6,0.3,0.85,-0.4,-0.5,-0.4],0.17); o.draw_circle(p+Vector2(-0.25,0.68)*s,0.17*s,c); o.draw_circle(p+Vector2(0.5,0.68)*s,0.17*s,c)
		"tools": pl.call([-0.7,0.75,0.25,-0.2],0.3); o.draw_arc(p+Vector2(0.42,-0.4)*s,0.36*s,-0.2,4.9,14,c,0.24*s,true)
		"home": _pg(o,[0,-0.85,0.95,0.0,0.65,0.0,0.65,0.8,-0.65,0.8,-0.65,0.0,-0.95,0.0],p,s,c)
		"eye": o.draw_arc(p+Vector2(0,0.45)*s,0.95*s,PI*1.2,PI*1.8,14,c,0.15*s,true); o.draw_arc(p+Vector2(0,-0.45)*s,0.95*s,PI*0.2,PI*0.8,14,c,0.15*s,true); o.draw_circle(p,0.3*s,c)
		"shield": _pg(o,[0,-0.9,0.75,-0.6,0.68,0.2,0,0.9,-0.68,0.2,-0.75,-0.6],p,s,c)
		"search": o.draw_arc(p+Vector2(-0.15,-0.15)*s,0.5*s,0,TAU,22,c,0.2*s,true); o.draw_line(p+Vector2(0.22,0.22)*s,p+Vector2(0.8,0.8)*s,c,0.26*s)
		"play": _pg(o,[-0.6,-0.8,0.85,0,-0.6,0.8],p,s,c)
		"left": pl.call([0.35,-0.7,-0.4,0,0.35,0.7],0.28)
		"right": pl.call([-0.35,-0.7,0.4,0,-0.35,0.7],0.28)
		"moto": o.draw_arc(p+Vector2(-0.58,0.28)*s,0.30*s,0,TAU,20,c,0.13*s,true); o.draw_arc(p+Vector2(0.58,0.28)*s,0.30*s,0,TAU,20,c,0.13*s,true); _pg(o,[-0.55,0.30,-0.25,-0.28,0.10,-0.34,0.28,-0.12,0.78,-0.30,0.62,0.02,0.22,0.12,0.12,0.36,-0.22,0.36,-0.28,0.0],p,s,c); o.draw_line(p+Vector2(-0.58,0.28)*s,p+Vector2(-0.28,-0.55)*s,c,0.12*s); o.draw_line(p+Vector2(-0.28,-0.55)*s,p+Vector2(-0.05,-0.60)*s,c,0.12*s)
		"car": _pg(o,[-0.95,0.45,-0.95,0.0,-0.7,-0.1,-0.45,-0.55,0.45,-0.55,0.7,-0.1,0.95,0.0,0.95,0.45],p,s,c); _pg(o,[-0.48,-0.1,-0.33,-0.4,0.33,-0.4,0.48,-0.1],p,s,Color(0,0,0,0.45)); o.draw_circle(p+Vector2(-0.55,0.45)*s,0.2*s,c); o.draw_circle(p+Vector2(0.55,0.45)*s,0.2*s,c); o.draw_circle(p+Vector2(-0.68,0.14)*s,0.1*s,Color(0,0,0,0.45)); o.draw_circle(p+Vector2(0.68,0.14)*s,0.1*s,Color(0,0,0,0.45))
		"pin": o.draw_circle(p+Vector2(0,-0.3)*s,0.55*s,c); _pg(o,[-0.48,-0.05,0.48,-0.05,0,0.9],p,s,c); o.draw_circle(p+Vector2(0,-0.3)*s,0.22*s,Color(0,0,0,0.5))
		"users":
			for e in [[-0.55,0.0,0.75],[0.55,0.0,0.75],[0,0.08,1.0]]: o.draw_circle(p+Vector2(e[0],e[1]-0.42*e[2])*s,0.26*s*e[2],c); _half(o,p+Vector2(e[0],e[1]+0.45)*s,0.46*s*e[2],c)
		"person": o.draw_circle(p+Vector2(0,-0.45)*s,0.36*s,c); _half(o,p+Vector2(0,0.75)*s,0.68*s,c)
		"gear":
			o.draw_arc(p,0.48*s,0,TAU,32,c,0.32*s,true); for k in 8: var a := TAU*k/8; o.draw_line(p+Vector2.from_angle(a)*0.55*s,p+Vector2.from_angle(a)*0.92*s,c,0.26*s,true)
		"flag":
			for a in 2: for b in 4: if (a+b)%2 == 0: o.draw_rect(Rect2(p+Vector2(-0.5+b*0.35,-0.8+a*0.35)*s,Vector2(0.35,0.35)*s),c)
			o.draw_rect(Rect2(p+Vector2(-0.68,-0.9)*s,Vector2(0.14,1.8)*s),c); for b in 4: if b%2 == 0: o.draw_rect(Rect2(p+Vector2(-0.5+b*0.35,-0.1)*s,Vector2(0.35,0.3)*s),c)
		"trophy": _pg(o,[-0.5,-0.8,0.5,-0.8,0.42,0.0,0.12,0.3,0.12,0.55,0.45,0.85,-0.45,0.85,-0.12,0.55,-0.12,0.3,-0.42,0.0],p,s,c); o.draw_arc(p+Vector2(-0.52,-0.4)*s,0.26*s,PI*0.5,PI*1.5,12,c,0.12*s,true); o.draw_arc(p+Vector2(0.52,-0.4)*s,0.26*s,-PI*0.5,PI*0.5,12,c,0.12*s,true)
		"coin": o.draw_circle(p,0.92*s,Color(0.86,0.52,0.05)); o.draw_circle(p,0.78*s,Color(1,0.80,0.18)); o.draw_arc(p,0.55*s,0,TAU,24,Color(0.86,0.55,0.05),0.12*s,true); _pg(o,[0,-0.36,0.1,-0.1,0.36,-0.1,0.15,0.08,0.22,0.34,0,0.18,-0.22,0.34,-0.15,0.08,-0.36,-0.1,-0.1,-0.1],p,s,Color(0.86,0.52,0.05))
		"pause": o.draw_rect(Rect2(p+Vector2(-0.55,-0.7)*s,Vector2(0.36,1.4)*s),c); o.draw_rect(Rect2(p+Vector2(0.19,-0.7)*s,Vector2(0.36,1.4)*s),c)
		"cam": o.draw_rect(Rect2(p+Vector2(-0.85,-0.45)*s,Vector2(1.1,0.9)*s),c); _pg(o,[0.35,-0.08,0.88,-0.42,0.88,0.42,0.35,0.08],p,s,c)
		"horn": _pg(o,[-0.8,-0.22,-0.35,-0.22,0.3,-0.65,0.3,0.65,-0.35,0.22,-0.8,0.22],p,s,c); o.draw_arc(p+Vector2(0.3,0)*s,0.45*s,-0.8,0.8,12,c,0.12*s,true)
		"door": o.draw_arc(p,0.62*s,0,TAU,28,c,0.18*s,true); o.draw_circle(p,0.2*s,c); for a in [PI/2,PI*1.17,-PI*0.17]: o.draw_line(p,p+Vector2.from_angle(a)*0.58*s,c,0.16*s,true)
		"run": o.draw_circle(p+Vector2(0.28,-0.68)*s,0.19*s,c); pl.call([0.15,-0.42,-0.1,0.1,0.25,0.38,0.12,0.85],0.2); pl.call([-0.1,0.1,-0.35,0.45,-0.8,0.45],0.2); pl.call([-0.6,-0.1,-0.4,-0.38,0.12,-0.36,0.35,-0.05,0.7,-0.12],0.16)
		"wave":
			_pg(o,[-0.4,0.8,-0.5,0.1,0.5,0.1,0.4,0.8],p,s,c); for k in 4: o.draw_line(p+Vector2(-0.38+k*0.25,0.2)*s,p+Vector2(-0.44+k*0.29,-0.62-0.14*(k%3))*s,c,0.2*s,true)
			o.draw_line(p+Vector2(0.42,0.4)*s,p+Vector2(0.8,-0.02)*s,c,0.2*s,true)
		"dance": o.draw_circle(p+Vector2(0.05,-0.72)*s,0.19*s,c); pl.call([-0.75,-0.75,-0.45,-0.35,0.05,-0.38,0.45,-0.25,0.75,-0.62],0.16); pl.call([0.05,-0.4,-0.05,0.12,0.4,0.42,0.2,0.88],0.2); pl.call([-0.05,0.12,-0.4,0.45,-0.7,0.8],0.2)
		"gun": pl.call([-0.8,-0.35,0.85,-0.35],0.36); pl.call([-0.5,-0.3,-0.68,0.7],0.34); o.draw_arc(p+Vector2(-0.18,0.02)*s,0.2*s,0,PI,12,c,0.1*s,true)
		"rifle": pl.call([-0.95,0.42,-0.3,0.08],0.34); pl.call([-0.35,0.05,0.2,-0.14],0.24); pl.call([0.2,-0.14,0.98,-0.4],0.11); pl.call([-0.3,-0.3,0.2,-0.48],0.18); pl.call([-0.2,0.1,-0.14,0.42],0.13)
		"bat": pl.call([-0.8,0.8,-0.1,0.1],0.14); pl.call([-0.1,0.1,0.7,-0.7],0.32)
		"blade": pl.call([-0.85,0.85,-0.45,0.45],0.2); pl.call([-0.66,0.24,-0.24,0.66],0.13); _pg(o,[-0.48,0.32,0.62,-0.82,0.85,-0.85,0.8,-0.6,-0.32,0.48],p,s,c)
		"sit": o.draw_circle(p+Vector2(-0.2,-0.68)*s,0.2*s,c); pl.call([-0.25,-0.4,-0.25,0.2,0.35,0.2,0.35,0.8],0.24); pl.call([-0.55,-0.3,-0.55,0.45,0.05,0.45,0.05,0.85],0.12)
		"pedal":
			o.draw_style_box(box(c,int(0.18*s)),Rect2(p+Vector2(-0.5,-0.9)*s,Vector2(1.0,1.8)*s)); for a in 4: for b in 2: o.draw_circle(p+Vector2(-0.2+b*0.4,-0.58+a*0.39)*s,0.11*s,Color(0,0,0,0.5))
		"hand": o.draw_arc(p,0.7*s,0,TAU,30,c,0.13*s,true); o.draw_line(p+Vector2(0,-0.35)*s,p+Vector2(0,0.12)*s,c,0.17*s,true); o.draw_circle(p+Vector2(0,0.36)*s,0.11*s,c)
		"lock": o.draw_rect(Rect2(p+Vector2(-0.55,-0.1)*s,Vector2(1.1,0.85)*s),c); o.draw_arc(p+Vector2(0,-0.12)*s,0.36*s,PI,TAU,16,c,0.17*s,true)
		"check": pl.call([-0.6,0.05,-0.15,0.5,0.65,-0.5],0.26)
		"x": pl.call([-0.5,-0.5,0.5,0.5],0.22); pl.call([-0.5,0.5,0.5,-0.5],0.22)
		"chat": _pg(o,[-0.85,-0.6,0.85,-0.6,0.85,0.35,-0.1,0.35,-0.5,0.8,-0.45,0.35,-0.85,0.35],p,s,c); for k in 3: o.draw_circle(p+Vector2(-0.4+k*0.4,-0.13)*s,0.11*s,Color(0,0,0,0.5))
		"reset": o.draw_arc(p,0.6*s,-PI*0.35,PI*1.35,24,c,0.2*s,true); _pg(o,[-0.05,-0.95,0.62,-0.72,0.1,-0.22],p,s,c)
		"box": _pg(o,[0,-0.85,0.8,-0.45,0,-0.05,-0.8,-0.45],p,s,c); _pg(o,[-0.8,-0.3,-0.07,0.08,-0.07,0.9,-0.8,0.5],p,s,c.darkened(0.15)); _pg(o,[0.8,-0.3,0.07,0.08,0.07,0.9,0.8,0.5],p,s,c.darkened(0.3))
		"phone": o.draw_style_box(box(c,int(0.2*s)),Rect2(p+Vector2(-0.52,-0.92)*s,Vector2(1.04,1.84)*s)); o.draw_rect(Rect2(p+Vector2(-0.36,-0.66)*s,Vector2(0.72,1.14)*s),Color(0,0,0,0.5)); o.draw_circle(p+Vector2(0,0.70)*s,0.10*s,Color(0,0,0,0.5))
		"call": o.draw_arc(p+Vector2(0.50,-0.50)*s,1.02*s,PI*0.52,PI*0.98,16,c,0.30*s,true); _pg(o,[-0.88,-0.78,-0.42,-0.92,-0.20,-0.42,-0.52,-0.20,-0.78,-0.40],p,s,c); _pg(o,[0.78,0.88,0.92,0.42,0.42,0.20,0.20,0.52,0.40,0.78],p,s,c)
		"mic": o.draw_line(p+Vector2(0,-0.55)*s,p+Vector2(0,0.05)*s,c,0.52*s); o.draw_circle(p+Vector2(0,-0.55)*s,0.26*s,c); o.draw_circle(p+Vector2(0,0.05)*s,0.26*s,c); o.draw_arc(p+Vector2(0,0.05)*s,0.50*s,0,PI,16,c,0.13*s,true); o.draw_line(p+Vector2(0,0.55)*s,p+Vector2(0,0.9)*s,c,0.14*s)
		"key": o.draw_arc(p,0.62*s,-PI*0.32,PI*1.32,28,c,0.18*s,true); o.draw_line(p+Vector2(0,-0.88)*s,p+Vector2(0,-0.1)*s,c,0.18*s,true)
		"jump": _pg(o,[0,-0.9,0.6,-0.25,0.24,-0.25,0.24,0.35,-0.24,0.35,-0.24,-0.25,-0.6,-0.25],p,s,c); o.draw_line(p+Vector2(-0.6,0.72)*s,p+Vector2(0.6,0.72)*s,c,0.2*s,true)
		"hood": _pg(o,[-0.9,0.65,-0.9,0.2,-0.35,0.08,0.9,0.08,0.9,0.65],p,s,c); o.draw_line(p+Vector2(0.35,-0.02)*s,p+Vector2(-0.6,-0.72)*s,c,0.2*s,true)
		"boot": _pg(o,[-0.9,0.65,-0.9,0.08,0.35,0.08,0.9,0.2,0.9,0.65],p,s,c); o.draw_line(p+Vector2(-0.35,-0.02)*s,p+Vector2(0.6,-0.72)*s,c,0.2*s,true)
		"light": _pg(o,[-0.05,-0.6,-0.45,-0.52,-0.75,-0.2,-0.75,0.2,-0.45,0.52,-0.05,0.6],p,s,c); for k in 4: o.draw_line(p+Vector2(0.15,-0.5+k*0.33)*s,p+Vector2(0.82,-0.62+k*0.41)*s,c,0.13*s,true)
		"drift": o.draw_arc(p+Vector2(-0.75,0.7)*s,1.05*s,-PI*0.5,-0.08,18,c,0.13*s,true); o.draw_arc(p+Vector2(-0.75,0.7)*s,1.42*s,-PI*0.5,-0.06,18,c,0.13*s,true); _pg(o,[0.05,-0.9,0.85,-0.55,0.62,-0.02,-0.18,-0.37],p,s,c)
		"wheelie": o.draw_arc(p+Vector2(-0.45,0.5)*s,0.34*s,0,TAU,20,c,0.14*s,true); o.draw_arc(p+Vector2(0.42,-0.5)*s,0.34*s,0,TAU,20,c,0.14*s,true); pl.call([-0.45,0.5,-0.3,-0.12,0.1,-0.05,0.42,-0.5],0.2); o.draw_circle(p+Vector2(-0.42,-0.55)*s,0.17*s,c); o.draw_line(p+Vector2(-0.9,0.92)*s,p+Vector2(0.9,0.92)*s,c,0.1*s)
		"seat": o.draw_circle(p+Vector2(0.1,-0.66)*s,0.22*s,c); pl.call([-0.5,-0.55,-0.32,0.5,0.55,0.5],0.3); pl.call([0.55,0.5,0.62,0.86],0.18)
		"cross": o.draw_rect(Rect2(p+Vector2(-0.22,-0.75)*s,Vector2(0.44,1.5)*s),c); o.draw_rect(Rect2(p+Vector2(-0.75,-0.22)*s,Vector2(1.5,0.44)*s),c)
		"aim": o.draw_arc(p,0.55*s,0,TAU,26,c,0.13*s,true); o.draw_circle(p,0.13*s,c); for k in 4: var v := Vector2.from_angle(k*PI/2); o.draw_line(p+v*0.4*s,p+v*0.95*s,c,0.13*s)
		"road": _pg(o,[-0.8,0.85,-0.25,-0.85,0.25,-0.85,0.8,0.85],p,s,c); for k in 3: o.draw_line(p+Vector2(0,-0.65+k*0.5)*s,p+Vector2(0,-0.42+k*0.52)*s,Color(0,0,0,0.6),(0.08+0.04*k)*s)
		"ball": o.draw_arc(p,0.75*s,0,TAU,30,c,0.13*s,true); var pg := []; for k in 5: var v := Vector2.from_angle(-PI/2+TAU*k/5); pg.append_array([v.x*0.34,v.y*0.34]); o.draw_line(p+v*0.3*s,p+v*0.75*s,c,0.1*s,true); if k == 4: _pg(o,pg,p,s,c)
		"cloud": for e in [[-0.45,0.2,0.36],[0.0,-0.12,0.48],[0.48,0.18,0.36],[0.0,0.3,0.34]]: o.draw_circle(p+Vector2(e[0],e[1])*s,e[2]*s,c)
		"fuel": o.draw_rect(Rect2(p+Vector2(-0.65,-0.8)*s,Vector2(0.85,1.6)*s),c); o.draw_rect(Rect2(p+Vector2(-0.48,-0.62)*s,Vector2(0.5,0.45)*s),Color(0,0,0,0.5)); pl.call([0.2,-0.1,0.48,-0.1,0.48,0.5,0.75,0.5,0.75,-0.4,0.45,-0.7],0.14)
		"haz": o.draw_polyline(PackedVector2Array([p+Vector2(0,-0.8)*s,p+Vector2(0.85,0.65)*s,p+Vector2(-0.85,0.65)*s,p+Vector2(0,-0.8)*s]),c,0.18*s,true); o.draw_polyline(PackedVector2Array([p+Vector2(0,-0.25)*s,p+Vector2(0.38,0.4)*s,p+Vector2(-0.38,0.4)*s,p+Vector2(0,-0.25)*s]),c,0.12*s,true)
		"parkb": o.draw_arc(p,0.62*s,0,TAU,30,c,0.13*s,true); for k in [-1,1]: o.draw_arc(p,0.92*s,-0.7+(PI if k < 0 else 0.0),0.7+(PI if k < 0 else 0.0),12,c,0.12*s,true); if k > 0: pl.call([-0.16,0.36,-0.16,-0.34,0.10,-0.34,0.22,-0.16,0.10,0.02,-0.16,0.02],0.13)
		"hook","unhook": o.draw_rect(Rect2(p+Vector2(-0.95,-0.45)*s,Vector2(1.05,0.75)*s),c); for k in [-0.7,-0.3]: o.draw_circle(p+Vector2(k,0.45)*s,0.17*s,c); if k > -0.5: pl.call([0.62,-0.5,0.62,0.05,0.2,0.05] if n == "hook" else [0.35,-0.35,0.85,0.25],0.17); if n == "unhook": pl.call([0.85,-0.35,0.35,0.25],0.17)
		"truck": o.draw_rect(Rect2(p+Vector2(-0.95,-0.6)*s,Vector2(1.2,0.95)*s),c); _pg(o,[0.32,-0.25,0.68,-0.25,0.95,0.05,0.95,0.35,0.32,0.35],p,s,c.darkened(0.12)); for k in [-0.6,-0.2,0.62]: o.draw_circle(p+Vector2(k,0.48)*s,0.19*s,c)
		"bus": o.draw_style_box(box(c,int(0.16*s)),Rect2(p+Vector2(-0.95,-0.55)*s,Vector2(1.9,1.0)*s)); for k in 4: o.draw_rect(Rect2(p+Vector2(-0.82+k*0.42,-0.4)*s,Vector2(0.34,0.36)*s),Color(0,0,0,0.5)); if k%2 == 0: o.draw_circle(p+Vector2(-0.5+k*0.5,0.52)*s,0.19*s,c)
		"drop": _pg(o,[-0.14,-0.9,0.14,-0.9,0.14,0.2,-0.14,0.2],p,s,c); o.draw_circle(p+Vector2(0,0.45)*s,0.38*s,c)
		"nos": o.draw_line(p+Vector2(-0.4,0.69)*s,p+Vector2(0.15,-0.26)*s,c,0.6*s,true); o.draw_circle(p+Vector2(-0.4,0.69)*s,0.3*s,c); o.draw_circle(p+Vector2(0.15,-0.26)*s,0.3*s,c); pl.call([0.2,-0.35,0.42,-0.73],0.2); pl.call([0.25,-0.85,0.72,-0.58],0.14)
		"up": pl.call([-0.6,0.3,0,-0.35,0.6,0.3],0.28)
		"down": pl.call([-0.6,-0.3,0,0.35,0.6,-0.3],0.28)
		"shirt": _pg(o,[-0.35,-0.8,-0.95,-0.4,-0.7,0.05,-0.5,-0.08,-0.5,0.8,0.5,0.8,0.5,-0.08,0.7,0.05,0.95,-0.4,0.35,-0.8,0,-0.55],p,s,c)
		"clock": o.draw_arc(p,0.72*s,0,TAU,30,c,0.18*s,true); pl.call([0,-0.42,0,0.05,0.32,0.2],0.16)
	if n == "star": var r := []; for k in 10: var a := -PI/2+k*PI/5; var q := 0.92 if k%2 == 0 else 0.40; r.append_array([cos(a)*q,sin(a)*q]); if k == 9: _pg(o,r,p,s,c)
static func _pg(o: CanvasItem, a: Array, p: Vector2, s: float, c: Color) -> void:
	var r := PackedVector2Array()
	for q in range(0,a.size(),2): r.append(p+Vector2(a[q],a[q+1])*s)
	o.draw_colored_polygon(r,c)
static func _half(o: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	var a := PackedVector2Array()
	for k in 17: a.append(p+Vector2(-cos(PI*k/16.0)*r,-sin(PI*k/16.0)*r*0.95))
	o.draw_colored_polygon(a,c)
static func label(t: String, sz := 22, bold := false, c := Color.WHITE) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font",font(bold)); l.add_theme_font_size_override("font_size",sz); l.add_theme_color_override("font_color",c); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
static func btn(t: String, c: Color, cb: Callable, icon := "", sz := Vector2(220,52), fs := 24, skew := 0.16) -> Button:
	var b := Button.new(); b.custom_minimum_size = sz; b.focus_mode = Control.FOCUS_NONE; var dark := c.get_luminance() > 0.5; var fc := Color(0.06,0.07,0.10) if dark else Color.WHITE
	for k in [["normal",c],["hover",c],["pressed",c.darkened(0.25)],["disabled",Color(0.25,0.28,0.34,0.8)]]: var s := box(k[1],9,skew,k[1].lightened(0.35),2); s.shadow_color = Color(0,0,0,0.35); s.shadow_size = 4; s.shadow_offset = Vector2(0,3); b.add_theme_stylebox_override(k[0],s)
	var h := HBoxContainer.new(); h.set_anchors_preset(Control.PRESET_FULL_RECT); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation",12); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; if icon != "": var i := Ico.new(icon,sz.y*0.52,fc); i.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(i)
	if t != "": h.add_child(label(t,fs,true,fc))
	b.add_child(h); b.pressed.connect(func(): G.snd("click"); cb.call()); return b
static func panel(c := PAN, r := 14, bc := Color(0.35,0.55,0.9,0.35)) -> PanelContainer:
	var p := PanelContainer.new(); var s := box(c,r,0,bc,2); s.set_content_margin_all(16); p.add_theme_stylebox_override("panel",s); return p
static func put(par: Control, n: Control, a: Array, m: Array) -> Control: # anchors l,t,r,b  offsets l,t,r,b
	par.add_child(n)
	if n.is_layout_rtl(): a = [1.0-a[2],a[1],1.0-a[0],a[3]]; m = [-m[2],m[1],-m[0],m[3]] # keep physical coordinates
	n.anchor_left = a[0]; n.anchor_top = a[1]; n.anchor_right = a[2]; n.anchor_bottom = a[3]; n.offset_left = m[0]; n.offset_top = m[1]; n.offset_right = m[2]; n.offset_bottom = m[3]; n.grow_horizontal = Control.GROW_DIRECTION_BOTH; return n
static func vb(sep := 10) -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation",sep); return v
static func hb(sep := 10) -> HBoxContainer: var v := HBoxContainer.new(); v.add_theme_constant_override("separation",sep); return v
static func spacer() -> Control: var c := Control.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
static func bar(v: float, c := YEL, w := 180.0, h := 12.0) -> ProgressBar:
	var p := ProgressBar.new(); p.max_value = 1; p.step = 0.001; p.value = v; p.show_percentage = false; p.custom_minimum_size = Vector2(w,h); var a := box(Color(1,1,1,0.14),6); var b := box(c,6); for s in [a,b]: s.set_content_margin_all(0)
	p.add_theme_stylebox_override("background",a); p.add_theme_stylebox_override("fill",b); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; return p
