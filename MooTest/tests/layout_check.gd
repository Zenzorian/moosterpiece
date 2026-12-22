extends SceneTree
## Compares the assembled yard with the dimensions on docs/yard_scheme.webp.
## Godot --headless --path . --script res://tests/layout_check.gd


func _initialize() -> void:
	var farm: Node = load("res://scenes/farm.tscn").instantiate()
	root.add_child(farm)
	await physics_frame
	await physics_frame
	var yard := farm.get_node("Yard")
	var at := func(n: String) -> Vector2:
		var p: Vector3 = yard.get_node(n).global_position
		return Vector2(p.x, p.z)
	var bad := 0
	for c: Array in [
		["stool - tank", at.call("Stool").distance_to(at.call("Tank")), 17.6],
		["stool - pump", at.call("Stool").distance_to(at.call("Pump")), 16.2],
		["house east side - yard wall", 17.5 - (at.call("House").x + 5.0), 5.0],
		["barn - house", (at.call("House").y - 2.5) - (at.call("Barn").y + 3.25), 10.0],
		["west wall - ramp", (at.call("Platform").x - 5.0 - 2.2) + 17.5, 5.7],
		["gate clear width", _gap(Vector3(-17.5, 0.7, -7.93), Vector3.BACK), 1.84],
		["arch clear width", _gap(Vector3(15.0, 0.7, -10.75), Vector3.RIGHT), 2.9],
	]:
		var ok: bool = absf(c[1] - c[2]) < 0.15
		bad += int(not ok)
		print("%s %s: %.2f m (scheme %.2f)" % ["ok  " if ok else "FAIL", c[0], c[1], c[2]])
	quit(bad)


## Free width between the nearest colliders on both sides.
func _gap(from: Vector3, dir: Vector3) -> float:
	var width := 0.0
	for s: float in [-1.0, 1.0]:
		var hit := root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * s * 5.0))
		width += from.distance_to(hit.position) if hit else INF
	return width
