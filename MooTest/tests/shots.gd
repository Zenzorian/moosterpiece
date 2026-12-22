extends SceneTree
## Renders the location from fixed viewpoints and prints frame times.
## Godot --path . --resolution 1920x1080 --script res://tests/shots.gd -- [view ...]   -> shots/*.png

## name: [position (y above ground), yaw deg (0 north, 90 east), pitch deg]
const VIEWS := {
	"start": [Vector3(-6.2, 1.62, -2.6), -8, 0],
	"stool": [Vector3(-8.75, 1.1, -6.0), 0, 2],
	"platform": [Vector3(-14.5, 1.62, -4.6), 78, -4],
	"house": [Vector3(-7.5, 1.62, -1.0), 128, 4],
	"porch": [Vector3(-1.2, 1.97, 7.9), -52, 2],
	"apple": [Vector3(1.0, 1.62, 1.5), -80, 4],
	"barn_in": [Vector3(3.4, 1.62, -7.6), 90, -3],
	"barn_front": [Vector3(-1.5, 1.62, -3.2), 60, 6],
	"house_front": [Vector3(-3.4, 1.62, 5.2), 112, 6],
	"garden": [Vector3(6.0, 1.62, 1.2), 172, 2],
	"tank": [Vector3(-12.6, 1.62, 6.2), 226, -4],
	"arch": [Vector3(14.6, 1.62, -5.5), 2, 5],
	"orchard": [Vector3(12.0, 1.62, -16.8), -88, 3],
	"gate": [Vector3(-15.5, 1.62, -7.9), -92, 1],
	"road": [Vector3(-21.0, 1.62, 26.0), 8, 2],
	"meadow_w": [Vector3(-60.0, 1.62, -20.0), -62, 3],
	"meadow_back": [Vector3(-58.0, 1.62, -4.0), 92, 3],
	"meadow_n": [Vector3(-10.0, 1.62, -62.0), -20, 4],
	"meadow_s": [Vector3(20.0, 1.62, 62.0), -25, 3],
	"east": [Vector3(56.0, 1.62, 6.0), -80, 3],
	"flowers": [Vector3(-34.0, 1.0, -28.0), -40, -6],
	"aerial": [Vector3(-38.0, 26.0, 34.0), 48, -24],
}


func _initialize() -> void:
	var farm: Node = load("res://scenes/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	farm.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	cam.fov = 65
	cam.near = 0.08
	cam.far = 6500
	root.add_child(cam)
	cam.make_current()
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	DirAccess.make_dir_recursive_absolute("res://shots")
	var names := OS.get_cmdline_user_args()
	for view: String in names if names else PackedStringArray(VIEWS.keys()):
		var v: Array = VIEWS[view]
		var at: Vector3 = v[0]
		var hit := root.world_3d.direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(at + Vector3.UP * (0.4 if view != "aerial" else 60.0), at + Vector3.DOWN * 80))
		cam.position = at
		if hit:
			cam.position.y = hit.position.y + at.y
		cam.rotation = Vector3(deg_to_rad(v[2]), -deg_to_rad(v[1]), 0)
		for i in 12:
			await process_frame
		var gpu := 0.0
		for i in 8:
			await process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()) / 8.0
		root.get_texture().get_image().save_png("res://shots/%s.png" % view)
		print("%-12s gpu %.1f ms, %d draws, %.2f M tris" % [view, gpu,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	quit()
