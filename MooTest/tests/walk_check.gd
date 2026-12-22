extends SceneTree
## Walks the real player controller along the farm route and fails if it gets stuck or falls through.
## Godot --headless --fixed-fps 60 --path . --script res://tests/walk_check.gd

## name, where to walk (x, z), expected ground height (null: rolling meadow)
const ROUTE := [
	["stool", Vector2(-9.6, -5.2), 0.0], ["ramp foot", Vector2(-13.0, -7.6), 0.0], ["platform", Vector2(-4.6, -7.66), 0.45],
	["barn aisle", Vector2(8.0, -7.55), 0.0], ["barn exit", Vector2(15.0, -7.5), 0.0], ["arch, orchard", Vector2(15.0, -15.0), 0.0],
	["orchard row", Vector2(-15.0, -16.6), 0.0], ["outer path", Vector2(-24.0, -8.4), null], ["gate", Vector2(-15.5, -7.93), 0.0],
	["tank", Vector2(-14.0, 6.9), 0.0], ["pump", Vector2(-6.4, 8.6), 0.0], ["porch steps", Vector2(-1.2, 7.92), 0.0], ["door", Vector2(2.0, 7.92), 0.35],
	["porch back", Vector2(-1.2, 7.92), 0.0], ["flower bed", Vector2(1.0, 2.2), 0.0], ["gate again", Vector2(-15.5, -7.93), 0.0],
	["road", Vector2(-27.0, -9.5), null], ["meadow", Vector2(-55.0, -2.0), null],
]


func _initialize() -> void:
	var farm: Node = load("res://scenes/farm.tscn").instantiate()
	root.add_child(farm)
	var player: CharacterBody3D = farm.get_node("Player")
	await physics_frame
	var bad := 0
	Input.action_press("move_forward")
	for step: Array in ROUTE:
		var goal: Vector2 = step[1]
		var from := Vector2(player.position.x, player.position.z)
		var budget := int(from.distance_to(goal) / 2.6 * 60.0 * 1.5) + 60
		while budget > 0 and Vector2(player.position.x, player.position.z).distance_to(goal) > 0.35:
			var to := goal - Vector2(player.position.x, player.position.z)
			player.rotation.y = atan2(-to.x, -to.y)
			await physics_frame
			budget -= 1
		var level: bool = player.position.y > -8.0 if step[2] == null else absf(player.position.y - step[2]) < 0.08
		var ok := budget > 0 and level
		bad += int(not ok)
		print("%s %-14s at (%.1f, %.2f, %.1f)" % ["ok  " if ok else "FAIL", step[0], player.position.x, player.position.y, player.position.z])
		if not ok:
			player.position = Vector3(goal.x, 1.5, goal.y)
	quit(bad)
