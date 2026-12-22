@tool
class_name MeadowLayer
extends Node3D
## One layer of grass or flowers: a carpet of chunks that follows the camera.
## All chunks share one MultiMesh; the shader puts plants on the terrain and hides them where nothing grows.

enum Kind { BLADES, CARDS }

@export var kind := Kind.BLADES
@export var material: ShaderMaterial
@export var chunk_size := 8.0
@export var radius := 26.0
@export var per_chunk := 1400
@export var blades := 5
@export var blade_segments := 3

var _chunks: Array[MultiMeshInstance3D] = []
var _side := 0


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _blade_tuft() if kind == Kind.BLADES else _flower_cards()
	mm.instance_count = per_chunk
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	for i in per_chunk:
		var at := Vector3(rng.randf() - 0.5, 0.0, rng.randf() - 0.5) * chunk_size
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at))
	# The shader lifts plants to the terrain, so culling needs the full height range.
	mm.custom_aabb = AABB(Vector3(-chunk_size / 2, -20, -chunk_size / 2), Vector3(chunk_size, 32, chunk_size))
	_side = ceili(radius / chunk_size) * 2 + 1
	for i in _side * _side:
		var c := MultiMeshInstance3D.new()
		c.multimesh = mm
		c.material_override = material
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.position = Vector3.DOWN * 1000  # placed on the first frame
		add_child(c)
		_chunks.append(c)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if Engine.is_editor_hint():
		# by name: the class itself does not exist in exported builds
		cam = Engine.get_singleton(&"EditorInterface").get_editor_viewport_3d().get_camera_3d()
	if cam == null:
		return
	var half := _side / 2
	var cx := roundi(cam.global_position.x / chunk_size)
	var cz := roundi(cam.global_position.z / chunk_size)
	for i in _side:
		for j in _side:
			# Each chunk owns the cells congruent to its index, so only the rim moves as the camera walks.
			var x := cx - half + posmod(i - cx + half, _side)
			var z := cz - half + posmod(j - cz + half, _side)
			var c := _chunks[i * _side + j]
			var at := Vector3(x, 0, z) * chunk_size
			if c.position != at:
				c.transform = Transform3D(Basis(Vector3.UP, posmod(hash(Vector2i(x, z)), 4) * PI / 2), at)
				c.visible = Vector2(x - cx, z - cz).length() * chunk_size < radius + chunk_size


func _blade_tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for b in blades:
		var yaw := TAU * b / blades + rng.randf_range(-0.4, 0.4)
		var out := Vector3(cos(yaw), 0, sin(yaw))
		var side := Vector3(-out.z, 0, out.x)
		var root := out * rng.randf_range(0.01, 0.07)
		var tall := rng.randf_range(0.65, 1.0)
		var lean := rng.randf_range(0.08, 0.34)
		var width := rng.randf_range(0.011, 0.018)
		var prev: Array[Vector3] = []
		for s in blade_segments + 1:
			var t := float(s) / blade_segments
			var p := root + out * lean * t * t + Vector3.UP * tall * t
			var w := side * width * (1.0 - t * t)
			var row: Array[Vector3] = [p - w, p + w]
			if s > 0:
				var t0 := float(s - 1) / blade_segments
				var tris := [[prev[0], t0], [prev[1], t0], [row[1], t], [prev[0], t0], [row[1], t], [row[0], t]]
				for v: Array in tris.slice(0, 3 if s == blade_segments else 6):
					st.set_normal(out)
					st.set_uv(Vector2(0, v[1]))
					st.add_vertex(v[0])
			prev = row
	st.index()
	return st.commit()


func _flower_cards() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		var side := Vector3(cos(k * PI / 2), 0, sin(k * PI / 2)) * 0.5
		var corners := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
		for uv: Vector2 in corners:
			st.set_normal(Vector3.UP)
			st.set_uv(uv)
			st.add_vertex(side * (uv.x * 2 - 1) + Vector3.UP * uv.y)
	st.index()
	return st.commit()
