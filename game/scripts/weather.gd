class_name Weather extends Node3D
# day, dusk and night (one day = 24 minutes) and rain. night and rain run 0..1
var P: Play; var W: World; var t := 10.0; var night := 0.0; var rain := 0.0; var want := 0.0; var wt := 150.0; var e0 := {}; var mm: MultiMeshInstance3D; var au: AudioStreamPlayer; var wind: AudioStreamPlayer; var drops := []; var last := -1.0; const N := 260
func setup(p: Play) -> void:
	P = p; W = p.W; t = [10.0,11.0,22.5][int(G.s.tod)]; e0 = {"se":W.sun.light_energy,"sc":W.sun.light_color,"sr":W.sun.rotation_degrees,"ae":W.env.ambient_light_energy,"ac":W.env.ambient_light_color,"fc":W.env.fog_light_color,"fd":W.env.fog_density}
	mm = MultiMeshInstance3D.new(); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; var b := BoxMesh.new(); b.size = Vector3(0.012,0.75,0.012); m.mesh = b; m.instance_count = N; mm.multimesh = m; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.75,0.82,0.92,0.34); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mm.material_override = mt; mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mm.custom_aabb = AABB(Vector3(-20,-20,-20),Vector3(40,40,40)); mm.visible = false; add_child(mm)
	for k in N: drops.append(Vector3(randf_range(-11,11),randf_range(-4,9),randf_range(-11,11)))
	au = AudioStreamPlayer.new(); au.stream = EngineSnd.loop("rain"); au.volume_db = -80; add_child(au); wind = AudioStreamPlayer.new(); wind.stream = EngineSnd.loop("wind"); wind.volume_db = -80; add_child(wind); _apply()
func reset() -> void: t = [10.0,11.0,22.5][int(G.s.tod)]; if int(G.s.wx) != 0: want = 1.0 if int(G.s.wx) == 2 else 0.0; rain = want
func tick(dt: float) -> void:
	if int(G.s.tod) == 0: t = lerpf(t,W.hour(),1.0-exp(-dt*0.8)) if W is Motorway else fmod(t+dt/60.0,24.0)
	match int(G.s.wx):
		0: wt -= dt; if wt < 0: want = 1.0 if want == 0 and randf() < 0.45 and W.id not in ["ghardaia","sahara","mway"] else 0.0; wt = randf_range(90,200)
		1: want = 0.0
		2: want = 1.0
	rain = move_toward(rain,want,dt*0.12); if P.scr_off(): au.volume_db = -80; wind.volume_db = -80
	else: au.volume_db = linear_to_db(maxf(0.0001,G.s.sfx*rain*0.45)); wind.volume_db = linear_to_db(maxf(0.0001,G.s.sfx*clampf((P.vel.length()-14.0)/45.0,0,1)*0.4)); 
	for q in [au,wind]: if q.volume_db > -70 and not q.playing: q.play()
	mm.visible = rain > 0.05
	if mm.visible:
		mm.position = P.cam.position; mm.multimesh.visible_instance_count = int(N*rain); var v := -P.vel*0.75 if P.driving else Vector3.ZERO; v.y = -15.0; var d := v.normalized(); var x := d.cross(Vector3.RIGHT).normalized(); var b := Basis(x,-d,x.cross(-d))
		for k in int(N*rain): var q: Vector3 = drops[k]+v*dt; q = Vector3(wrapf(q.x,-11,11),wrapf(q.y,-4,9),wrapf(q.z,-11,11)); drops[k] = q; mm.multimesh.set_instance_transform(k,Transform3D(b,q))
	W.env.sky_rotation.y += dt*0.0012; var key: float = t+rain*100+W.air.gold*31+W.air.dust*17+W.air.clear*7+float(W.air.get("az",0.0))*0.03; if absf(key-last) > 0.01: last = key; _apply()
func _apply() -> void:
	var h := sin((t-6.0)/12.0*PI); night = clampf(0.2-h*3.2,0,1)
	var dusk := clampf(1.0-absf(h)*3.0,0,1); var cl := 1.0-0.30*rain; var s := W.sun; s.light_energy = lerpf(e0.se,0.30,night)*cl; var gd: float = W.air.gold; var c: Color = World.SUNC[0].lerp(World.SUNC[1],gd); s.light_color = c.lerp(Color(1.0,0.56,0.28),dusk*0.75).lerp(Color(0.52,0.64,1.0),night)
	var r: Vector3 = e0.sr; r.x = lerpf(-(14.0+absf(h)*46.0)*lerpf(1.0,0.52,gd),-50.0,night*night); if int(G.s.tod) == 0: r.y += (t-10.0)*7.0*(1.0-night)
	r.y += float(W.air.get("az",0.0))*(1.0-night)
	s.rotation_degrees = r; s.shadow_opacity = 1.0-0.8*night if W is Motorway else 1.0; var e := W.env; e.ambient_light_energy = lerpf(e0.ae,0.36,night)*(1.0+0.22*rain); var a: Color = World.AMB[0].lerp(World.AMB[1],gd); e.ambient_light_color = a.lerp(Color(0.50,0.57,0.85),night); var f: Color = World.FOGC[0].lerp(World.FOGC[1],gd).lerp(Color(0.80,0.62,0.48),W.air.dust); e.fog_light_color = (f.lerp(Color(0.62,0.66,0.72),rain).lerp(Color(0.95,0.62,0.42),dusk*0.5)*lerpf(1.0,0.07,night)); e.fog_density = e0.fd*(1.0+rain*4.0+W.air.dust*1.6+gd*0.7); e.fog_sky_affect = rain*0.75
	RenderingServer.global_shader_parameter_set("night",night); RenderingServer.global_shader_parameter_set("wet",rain); var m := W.skm; var B := Basis.from_euler(e.sky_rotation).inverse(); for q in [["gold",gd],["dusk",dusk*(1.0-night)],["dust",W.air.dust],["clear",W.air.clear*(1.0-rain)],["nightf",night],["rain",rain],["sund",B*W.sun.basis.z]]: m.set_shader_parameter(q[0],q[1])
func clock() -> String: return "%02d:%02d"%[int(t),int(fmod(t,1.0)*60)]
func _exit_tree() -> void: RenderingServer.global_shader_parameter_set("night",0.0); RenderingServer.global_shader_parameter_set("wet",0.0)
