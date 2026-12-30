extends Node3D
func _ready():
	var id := OS.get_environment("RID"); RenderingServer.render_loop_enabled = false; var w := World.new(); add_child(w); var t := Time.get_ticks_msec(); await w.build(id); RenderingServer.render_loop_enabled = true; print("BUILD ",id," ",Time.get_ticks_msec()-t,"ms")
	var c := CarVis.new().setup("corniche",Color(0.75,0.02,0.03)); add_child(c); c.position = Vector3(-3.6,0.02,-100); c.rotation.y = PI
	var cam := Camera3D.new(); cam.fov = 62; cam.near = 0.2; cam.far = 4000; add_child(cam); cam.current = true; var L: Vector3 = w.loop[30]
	for v in [["a",Vector3(-3.6,2.6,-107),Vector3(-3.0,2.6,0)],["b",Vector3(150,70,-420),Vector3(0,10,50)],["c",L+Vector3(0,3,0),w.loop[42]+Vector3(0,1.5,0)],["d",Vector3(60,95,330),Vector3(0,80,480)]]:
		cam.look_at_from_position(v[1],v[2]); for q in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/claude-0/s/467002195843/scratchpad/w_%s_%s.jpg"%[id,v[0]])
		print(v[0]," prims ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
