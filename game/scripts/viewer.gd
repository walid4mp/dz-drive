extends Node3D
func _ready():
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_SKY; var s := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://tex/sky_day.jpg"); s.sky_material = pm; e.sky = s; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.ambient_light_sky_contribution = 1.0; we.environment = e; add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-42,150,0); l.shadow_enabled = true; l.light_energy = 1.3; l.light_color = Color(1,0.95,0.86); add_child(l)
	var g := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(80,80); g.mesh = pl; var gm := ML.std("asph",Color.WHITE,0.9,0,"asphalt.png",false,20); g.material_override = gm; add_child(g)
	var ids := CarVis.SPEC.keys(); var cols := [Color.WHITE,Color(0.5,0.53,0.58),Color(1,0.72,0.02),Color(0.82,0.74,0.58),Color(0.75,0.6,0.36),Color(0.015,0.015,0.02),Color(0.75,0.02,0.03),Color(0.05,0.55,0.12),Color(0.02,0.15,0.75)]
	for k in 9: var c := CarVis.new().setup(ids[k],cols[k],k%4,[0,0,0,0,0,0,1,0,2][k],k%8); add_child(c); c.position = Vector3((k%3-1)*4.2,0,(k/3)*-6.5); c.rotation_degrees.y = 180-35 if OS.get_environment("REAR") == "" else -35
	var base := {"f":false,"skin":Color(0.87,0.66,0.5),"hair":0,"hc":Color(0.07,0.05,0.04),"top":0,"tc":Color(0.04,0.04,0.05),"pants":Color(0.13,0.19,0.32),"shoe":Color.WHITE,"glasses":true,"beard":true}
	for k in 6:
		var d := base.duplicate(); d.merge([{},{"f":true,"hair":2,"top":1,"tc":Color(0.85,0.3,0.5),"glasses":false,"beard":false},{"hair":1,"top":2,"tc":Color(0.0,0.42,0.2),"glasses":false},{"f":true,"hair":3,"hc":Color(0.8,0.72,0.62),"top":3,"tc":Color(0.25,0.35,0.5),"glasses":false,"beard":false},{},{"top":1,"tc":Color(0.8,0.05,0.06),"beard":false,"glasses":false}][k],true)
		var h := Human.new().setup(d); add_child(h); h.position = Vector3(-3+k*1.2,0,6); h.rotation_degrees.y = 180 if k != 4 else 0; h.phase = 1.0
		for q in 20: h.animate(0.03,[0,0,1.6,0,0,6][k],[0,2,0,0,0,0][k])
	var cam := Camera3D.new(); add_child(cam); cam.fov = 40
	for v in [[Vector3(0,5.5,11),Vector3(0,0,-5),"cars"],[Vector3(0,1.3,11),Vector3(0,0.95,6),"hum"],[Vector3(2.8,1.2,5.8),Vector3(0.3,0.5,0),"close"]]:
		for h in get_children(): if h is Human: h.visible = v[2] == "hum"
		cam.look_at_from_position(v[0],v[1]); cam.current = true
		for q in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/467002195843/scratchpad/v_%s%s.png"%[v[2],OS.get_environment("REAR")])
	get_tree().quit()
