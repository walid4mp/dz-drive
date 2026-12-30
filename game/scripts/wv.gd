extends Node3D
# contact sheet of looks: LOOKS = json list of look dictionaries, OUT file, BACK=1, COLS
func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X; var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55,0.62,0.70); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.75,0.80,0.9); e.ambient_light_energy = 0.55; we.environment = e; add_child(we)
	var su := DirectionalLight3D.new(); su.rotation_degrees = Vector3(-38,-28,0); su.light_energy = 1.5; add_child(su)
	var L: Array = JSON.parse_string(OS.get_environment("LOOKS")); var c := int(OS.get_environment("COLS")) if OS.has_environment("COLS") else 8; var hd := OS.has_environment("HEAD"); var rows := ceili(L.size()/float(c)); var dx := 0.42 if hd else 0.84; var dy := 0.48 if hd else 1.95
	for i in L.size():
		var h := Human.new().setup(Wear.clean(L[i]),OS.has_environment("LO")); add_child(h); h.position = Vector3((i%c-(c-1)*0.5)*dx,-(i/c)*dy,(i/c)*1.0-3.0); h.rotation.y = 0.0 if OS.has_environment("BACK") else PI+(0.4 if hd else 0.3)
		if L[i].has("helmet"): h.ride(true)
		for q in 20: h.animate(0.05,float(L[i].get("v",0.0)),int(L[i].get("m",0)))
	var cam := Camera3D.new(); add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = rows*dy; cam.position = Vector3(0,(1.62 if hd else 0.93)-(rows-1)*dy*0.5,6); for q in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT")); get_tree().quit()
