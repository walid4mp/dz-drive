class_name SignArt extends Control
# Draws the pictograms of all road signs into one atlas (tests "t_signart" saves it as tex/signs.png). 6 x 4 cells of 256 px
const K := ["lim30","lim50","lim60","lim80","lim100","lim120","nopass","bendL","bendR","stop","yield","walk","ring","fuel","bus","rest","freight","tollw","policew","shop"]
const S := 256.0; const NX := 6; const NY := 4
func _draw() -> void:
	for i in K.size(): cell(K[i],Vector2(i%NX+0.5,i/NX+0.5)*S)
func pg(c: Vector2, a: Array, col: Color) -> void: var r := PackedVector2Array(); for q in range(0,a.size(),2): r.append(c+Vector2(a[q],a[q+1])*S*0.5); if q == a.size()-2: draw_colored_polygon(r,col)
func tx(c: Vector2, t: String, z: int, col: Color, dy := 0.0) -> void: var f := UI.font(); var w := f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,z).x; draw_string(f,c+Vector2(-w/2,z*0.36+dy),t,HORIZONTAL_ALIGNMENT_LEFT,-1,z,col)
func disc(c: Vector2) -> void: draw_circle(c,122,Color(0.92,0.92,0.92),true,-1,true); draw_circle(c,118,Color(0.80,0.05,0.08),true,-1,true); draw_circle(c,90,Color(0.97,0.97,0.97),true,-1,true)
func tri(c: Vector2, up := 1.0) -> void: for q in [[0.97,Color(0.92,0.92,0.92)],[0.93,Color(0.80,0.05,0.08)],[0.62,Color(0.97,0.97,0.97)]]: var o := 0.10*up; pg(c,[0,(-0.93*q[0]+o*0.0)*up+0.12*up*(1-q[0])*1.0,0.98*q[0],0.78*q[0]*up+0.12*up*(1-q[0]),-0.98*q[0],0.78*q[0]*up+0.12*up*(1-q[0])],q[1])
func sq(c: Vector2, col := Color(0.03,0.28,0.66)) -> void: draw_style_box(UI.box(Color(0.95,0.95,0.95),26),Rect2(c-Vector2(120,120),Vector2(240,240))); draw_style_box(UI.box(col,20),Rect2(c-Vector2(112,112),Vector2(224,224)))
func pl(c: Vector2, a: Array, w: float, col := Color(0.05,0.05,0.06)) -> void: var r := PackedVector2Array(); for q in range(0,a.size(),2): r.append(c+Vector2(a[q],a[q+1])*S*0.5); if q == a.size()-2: draw_polyline(r,col,w,true)
func cell(k: String, c: Vector2) -> void:
	var B := Color(0.05,0.05,0.06); match k:
		"nopass": disc(c); for e in [[-0.27,Color(0.80,0.05,0.08)],[0.27,B]]: draw_style_box(UI.box(e[1],10),Rect2(c+Vector2(e[0]*128-26,-14),Vector2(52,46))); draw_style_box(UI.box(e[1],10),Rect2(c+Vector2(e[0]*128-18,-38),Vector2(36,30))); draw_rect(Rect2(c+Vector2(e[0]*128-24,30),Vector2(12,14)),e[1]); draw_rect(Rect2(c+Vector2(e[0]*128+12,30),Vector2(12,14)),e[1])
		"bendL","bendR": tri(c); var g := -1.0 if k == "bendL" else 1.0; pl(c,[-0.12*g,0.55,-0.12*g,0.20,0.14*g,-0.06],22.0); pg(c,[0.30*g,-0.24,0.02*g,-0.13,0.24*g,0.10],B)
		"stop":
			for q in [[1.0,Color(0.95,0.95,0.95)],[0.94,Color(0.78,0.04,0.07)]]: var a := []; for i in 8: a.append(cos(PI/8+i*PI/4)*0.97*q[0]); a.append(sin(PI/8+i*PI/4)*0.97*q[0]); if i == 7: pg(c,a,q[1])
			tx(c,"قف",86,Color.WHITE,-40); tx(c,"STOP",62,Color.WHITE,46)
		"yield": tri(c,-1.0)
		"walk": tri(c); draw_circle(c+Vector2(4,-32),11,B); pl(c,[0.03,-0.14,0.0,0.18,-0.14,0.50],15); pl(c,[0.0,0.18,0.14,0.32,0.16,0.50],15); pl(c,[-0.14,0.12,0.02,-0.10,0.18,0.08],11); for e in 4: draw_rect(Rect2(c+Vector2(-66+e*36,70),Vector2(20,8)),B)
		"ring":
			tri(c); for i in 3: var a := i*TAU/3+0.3; draw_arc(c+Vector2(0,26),34,a,a+1.45,14,B,12,true); var e := a; var q := Vector2(cos(e),sin(e))*34+Vector2(0,26); var t := Vector2(sin(e),-cos(e)); draw_colored_polygon(PackedVector2Array([c+q+t*20,c+q+Vector2(cos(e),sin(e))*15,c+q-Vector2(cos(e),sin(e))*15]),B)
		"fuel": sq(c); UI.ico(self,"fuel",c+Vector2(0,-22),64,Color.WHITE); tx(c,"300 m",40,Color.WHITE,80)
		"bus": sq(c); UI.ico(self,"bus",c+Vector2(0,-30),74,Color.WHITE); tx(c,"200 m",40,Color.WHITE,76)
		"rest": sq(c); tx(c,"P",120,Color.WHITE,-32); tx(c,"استراحة 200 م",30,Color.WHITE,76)
		"freight": sq(c,Color(0.96,0.96,0.96)); UI.ico(self,"truck",c+Vector2(0,-26),80,B); tx(c,"200 m",40,B,76)
		"tollw": sq(c); tx(c,"دفع",78,Color.WHITE,-38); tx(c,"PÉAGE",46,Color.WHITE,52)
		"policew": disc(c); draw_rect(Rect2(c+Vector2(-84,-10),Vector2(168,20)),B); tx(c,"شرطة",42,B,-40); tx(c,"POLICE",32,B,38)
		_: if k.begins_with("lim"): disc(c); tx(c,k.substr(3),104 if k.length() < 6 else 80,B)
