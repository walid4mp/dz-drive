extends Node3D
# dev only: people / vehicles viewer
func _ready() -> void:
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_SKY; var s := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://tex/sky_day.jpg"); s.sky_material = pm; e.sky = s; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.8; we.environment = e; add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-42,150,0); l.shadow_enabled = true; l.light_energy = 0.95; l.light_color = Color(1,0.95,0.86); add_child(l); l.directional_shadow_max_distance = 30
	var g := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(400,400); g.mesh = pl; g.material_override = ML.std("asph",Color.WHITE,0.9,0,"asphalt.png",false,100); add_child(g)
	var cam := Camera3D.new(); add_child(cam); cam.fov = 40; cam.current = true; var out := "/tmp/claude-0/s/467002195843/scratchpad/w_"
	var w := OS.get_environment("SET")
	if w == "hum":
		var b := {"f":false,"skin":Color(0.87,0.66,0.5),"hair":0,"hc":Color(0.07,0.05,0.04),"top":0,"tc":Color(0.04,0.04,0.05),"pants":Color(0.13,0.19,0.32),"shoe":Color.WHITE,"glasses":true,"beard":true}; var hs := []
		for k in 9:
			var d := b.duplicate(); d.merge([{},{"f":true,"hair":2,"top":1,"tc":Color(0.85,0.3,0.5),"glasses":false,"beard":false},{"hair":1,"top":2,"tc":Color(0.0,0.42,0.2),"glasses":false,"beard":false},{"f":true,"hair":3,"hc":Color(0.8,0.72,0.62),"top":3,"tc":Color(0.25,0.35,0.5),"glasses":false,"beard":false},{},{"top":1,"tc":Color(0.8,0.05,0.06),"glasses":false},{"f":true,"hair":4,"hc":Color(0.18,0.09,0.05),"tc":Color(0.9,0.9,0.9),"glasses":false,"beard":false},{"top":3},{}][k],true)
			var h := Human.new().setup(d,OS.has_environment("LO")); add_child(h); hs.append(h); h.position = Vector3(-3.6+k*0.9,0,0); h.rotation_degrees.y = 180 if k != 4 else 0; h.phase = 1.0; if k == 8: h.ride(true)
			for q in 30: h.animate(0.03,[0,0,1.5,0,0,5.5,0,0,0][k],[0,2,0,0,0,0,1,0,3][k])
		for v in [[Vector3(-1.8,1.2,3.6),Vector3(-1.8,0.92,0),"h1"],[Vector3(1.8,1.2,3.6),Vector3(1.8,0.92,0),"h2"],[Vector3(-3.6,1.66,0.9),Vector3(-3.6,1.58,0),"h3"],[Vector3(-2.3,1.6,1.1),Vector3(-2.3,1.45,0),"h4"],[Vector3(-4.6,1.5,-2.3),Vector3(-2.4,0.9,0),"h5"]]:
			cam.look_at_from_position(v[0],v[1]); for q in 3: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out+v[2]+".png")
	if w == "cars": await cars(cam,out)
	if w == "hv": await hv(cam,out)
	get_tree().quit()
func cars(cam: Camera3D, out: String) -> void:
	var ids := OS.get_environment("IDS").split(","); var cols := [Color(0.72,0.015,0.02),Color(0.012,0.012,0.016),Color(0.01,0.12,0.62),Color(0.93,0.93,0.93),Color(0.42,0.45,0.5),Color(0.95,0.55,0.0)]
	for k in ids.size():
		var c := CarVis.new().setup(ids[k],cols[k%6],int(OS.get_environment("WH")) if OS.has_environment("WH") else k%5,0,k%8); add_child(c); c.position.x = 100.0; if c.bike and not OS.has_environment("NORIDER"): c.set_rider({"f":k%2 == 1,"skin":Color(0.87,0.66,0.5),"hair":0,"hc":Color(0.07,0.05,0.04),"top":k%3,"tc":Color(0.04,0.04,0.05),"pants":Color(0.13,0.19,0.32),"shoe":Color.WHITE,"glasses":false,"beard":true}); cam.fov = 22
		for v in [[Vector3(-3.4,1.25,-4.6),"f"],[Vector3(-7.2,0.9,0.0),"s"]] if OS.get_environment("SIDE") != "" else ([[Vector3(-3.4,1.25,-4.6),"f"],[Vector3(3.6,1.35,4.6),"r"]] if not OS.has_environment("ALL") else [[Vector3(-3.4,1.25,-4.6),"f"],[Vector3(3.6,1.35,4.6),"r"],[Vector3(-6.2,0.9,0.0),"s"],[Vector3(0,1.0,-5.6),"n"]]):
			cam.fov = 22 if c.bike else 29; cam.look_at_from_position(c.position+v[0],c.position+Vector3(0,0.62,0)); for q in 3: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out+ids[k]+"_"+v[1]+".png")
		c.free()

func hv(cam: Camera3D, out: String) -> void: # trucks, buses, trailers
	var k := 0
	for id in OS.get_environment("IDS").split(","):
		var tl := id in Trailer.IDS; var n: Node3D; var L: float
		if tl:
			n = Trailer.new().setup(id,G.PAINT[k%8],0); L = 13.6; add_child(n); n.position.z = -5.0
			if OS.has_environment("OPEN"): n.door(true)
		else:
			n = CarVis.new().setup(id,G.PAINT[[8,0,1,4,3,5,2][k%7]],k%4,0,k%8); L = n.spec.L; add_child(n); if OS.has_environment("CAB"): n.cabin()
			if OS.has_environment("OPEN"): n.op.swing(1); n.op.swing(2); n.op.swing(6)
		RenderingServer.render_loop_enabled = false # needs --fixed-fps 60
		k += 1; for q in 90 if OS.has_environment("OPEN") else 2: await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		var d := L*0.62+4.2; var V := [[Vector3(-d*0.72,2.4,-d*1.12),"f"],[Vector3(d*0.78,3.0,d*1.08),"r"]]
		if OS.has_environment("EYE"): V = [[n.seat_at(0)+Vector3(0,1.27,-0.12),"f"]]
		for v in V:
			cam.fov = 34; cam.near = 0.1; cam.look_at_from_position(v[0],Vector3(0,1.7,0))
			if OS.has_environment("EYE"): cam.fov = 78; cam.near = 0.15; cam.look_at_from_position(v[0],v[0]+Vector3(0.10,-0.24,-1))
			for q in 3: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out+id+"_"+v[1]+".png")
		n.free()
