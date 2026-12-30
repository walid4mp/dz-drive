class_name Forklift extends Node3D
# Counterbalance truck (own geometry): forward is -z like the cars, the forks carry a load
var mast: Node3D; var forks: Node3D; var wh := []; var man: Human; var carry: Node3D; var lp := Vector3.ZERO; var has := false
func setup(driver := true) -> Forklift:
	var Y := Color(0.95,0.62,0.05); var K := Color(0.07,0.07,0.08); var b := ML.MB.new(); b.bx(Vector3(0,0.62,0.35),Vector3(1.12,0.62,1.5),Y); b.loft(Transform3D(Basis(Vector3.RIGHT,PI*0.5),Vector3(0,0.72,1.0)),[[0,0.56,0.45,0,0,0.4],[0.42,0.52,0.42,0,0,0.5],[0.52,0.38,0.32,0,0,0.6]],16,K)
	b.bx(Vector3(0,0.98,0.45),Vector3(0.6,0.16,0.55),K); b.box(Transform3D(Basis(Vector3.RIGHT,-0.15),Vector3(0,1.28,0.78)),Vector3(0.56,0.52,0.12),K); for x in [-0.5,0.5]: b.box(Transform3D(Basis(Vector3.RIGHT,-0.16),Vector3(x,1.55,-0.28)),Vector3(0.07,1.35,0.07),K); b.bx(Vector3(x,1.6,1.0),Vector3(0.07,1.35,0.07),K)
	for q in 6: b.bx(Vector3(0,2.25,-0.15+q*0.23),Vector3(1.08,0.05,0.05),K)
	b.box(Transform3D(Basis(Vector3.RIGHT,-0.5),Vector3(0,1.28,-0.12)),Vector3(0.05,0.5,0.05),K); b.loft(Transform3D(Basis(Vector3.RIGHT,-0.5),Vector3(0,1.5,-0.02)),[[0,0.17,0.17],[0.03,0.17,0.17]],16,K); b.bx(Vector3(0,2.36,0.3),Vector3(0.14,0.12,0.14),Color(3.0,1.4,0.1))
	var i := MeshInstance3D.new(); i.mesh = b.commit(ArrayMesh.new(),ML.std("shop",Color.WHITE,0.7)); i.visibility_range_end = 220; add_child(i)
	for q in [[-0.52,0.33,-0.42],[0.52,0.33,-0.42],[-0.48,0.27,0.95],[0.48,0.27,0.95]]: var w := MeshInstance3D.new(); var c := ML.MB.new(); c.loft(Transform3D(Basis(Vector3.BACK,PI*0.5),Vector3(0.11,0,0)),[[0,0.02,0.02],[0,q[1],q[1]],[0.22,q[1],q[1]],[0.22,0.02,0.02]],16,K); c.bx(Vector3(signf(q[0])*0.115,0,0),Vector3(0.02,0.2,0.2),Y); w.mesh = c.commit(ArrayMesh.new(),ML.std("shop",Color.WHITE,0.7)); w.position = Vector3(q[0],q[1],q[2]); add_child(w); wh.append(w)
	mast = Node3D.new(); mast.position = Vector3(0,0,-0.62); add_child(mast); var m := ML.MB.new(); for x in [-0.36,0.36]: m.bx(Vector3(x,1.15,0),Vector3(0.10,2.2,0.14),K)
	m.bx(Vector3(0,2.2,0),Vector3(0.8,0.08,0.12),K); var mi := MeshInstance3D.new(); mi.mesh = m.commit(ArrayMesh.new(),ML.std("shop",Color.WHITE,0.7)); mast.add_child(mi)
	forks = Node3D.new(); mast.add_child(forks); var f := ML.MB.new(); for x in [-0.28,0.28]: f.bx(Vector3(x,0.03,-0.68),Vector3(0.13,0.05,1.15),Color(0.25,0.25,0.27)); f.bx(Vector3(x,0.35,-0.12),Vector3(0.13,0.7,0.06),Color(0.25,0.25,0.27))
	f.bx(Vector3(0,0.55,-0.10),Vector3(1.0,0.10,0.05),K); f.bx(Vector3(0,0.2,-0.10),Vector3(1.0,0.10,0.05),K); var fi := MeshInstance3D.new(); fi.mesh = f.commit(ArrayMesh.new(),ML.std("shop",Color.WHITE,0.7)); forks.add_child(fi); forks.position.y = 0.06
	if driver: man = Human.new().setup(G.look({"f":0,"skin":1,"hair":5,"hc":0,"top":18,"tc":10,"bot":1,"pants":1,"shoe":0}),true); add_child(man); man.position = Vector3(0,0.62,0.52); man.animate(0.0,0.0,1)
	return self
func lift(y: float, dt: float) -> void: forks.position.y = move_toward(forks.position.y,maxf(y,0.06),dt*1.6)
func take(u: Node3D) -> void: carry = u; if u.get_parent(): u.get_parent().remove_child(u)
func grab(u: Node3D) -> void: take(u); forks.add_child(u); u.transform = Transform3D(Basis(),Vector3(0,0.06,-0.75))
func move_to(p: Vector3, yaw: float, dt: float) -> void: # wheels turn with the distance
	var d := (p-position).dot(Vector3(-sin(yaw),0,-cos(yaw))); position = p; rotation.y = yaw; for w in wh: w.rotation.x -= d/0.3
	has = dt > 0
