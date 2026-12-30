extends Node
# dev only: screenshots of the streamed worlds. ID=oran|dz V="x,z,yaw,height;..."
func _ready() -> void:
	RenderingServer.render_loop_enabled = false; G.s = G.defaults(); var t0 := Time.get_ticks_msec(); var w := GeoWorld.new(); add_child(w); w.progress.connect(func(f): if int(f*100)%20 == 0: print("%d%% %d ms"%[f*100,Time.get_ticks_msec()-t0])); await w.build(OS.get_environment("ID")); print("ready ",Time.get_ticks_msec()-t0," ms spawn ",w.spawn," nodes ",w.nodes.size()/2)
	var cam := Camera3D.new(); cam.far = 12000; cam.near = 0.3; cam.fov = 62; add_child(cam); cam.current = true; var k := 0
	for q in OS.get_environment("V").split(";"):
		var a := q.split(","); var p := Vector3(float(a[0]),0,float(a[1])); if a[0] == "s": p = w.spawn
		if a[0].begins_with("@"): p = Landmarks.at(float(a[0].substr(1)),float(a[1]))
		t0 = Time.get_ticks_msec(); await w.warm(p); p.y = w.ground(p.x,p.z)+float(a[3]); cam.position = p; cam.rotation = Vector3(float(a[4]) if a.size() > 4 else -0.06,float(a[2]),0); RenderingServer.render_loop_enabled = true; for t in 4: await RenderingServer.frame_post_draw
		print(k," warm+draw ",Time.get_ticks_msec()-t0," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," street ",w.street(p)); get_viewport().get_texture().get_image().save_jpg("/tmp/claude-0/s/467002195843/scratchpad/s_%s%d.jpg"%[w.id,k],0.92); RenderingServer.render_loop_enabled = false; k += 1
	get_tree().quit()
