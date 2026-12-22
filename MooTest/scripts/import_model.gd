@tool
extends EditorScenePostImport
## Runs on every .glb: binds res://materials by material name, saves meshes used by MultiMeshes,
## and gives the walkable part of the terrain its collision.

const SHARED_MESHES := ["tree_far", "conifer_far", "bush", "rock_a"]
const TERRAIN_COLLISION_RADIUS := 130.0


func _post_import(scene: Node) -> Object:
	var file := get_source_file().get_file().get_basename()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: ArrayMesh = node.mesh
		for i in mesh.get_surface_count():
			var path := "res://materials/%s.tres" % mesh.surface_get_material(i).resource_name
			assert(ResourceLoader.exists(path), "No material " + path)
			mesh.surface_set_material(i, load(path))
		if file in SHARED_MESHES:
			ResourceSaver.save(mesh, "res://assets/meshes/%s.res" % file)
		if file == "terrain":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_add_ground_collision(scene, mesh)
	return scene


func _add_ground_collision(scene: Node, mesh: ArrayMesh) -> void:
	var faces := PackedVector3Array()
	var all := mesh.get_faces()
	for i in range(0, all.size(), 3):
		if Vector2(all[i].x, all[i].z).length() < TERRAIN_COLLISION_RADIUS:
			faces.append_array(all.slice(i, i + 3))
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = ConcavePolygonShape3D.new()
	shape.shape.set_faces(faces)
	scene.add_child(body)
	body.owner = scene
	body.add_child(shape)
	shape.owner = scene
