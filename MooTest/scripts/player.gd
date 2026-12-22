extends CharacterBody3D
## First-person walk: WASD, mouse look, Esc frees the cursor, a click captures it again.

const SPEED := 2.6
const MOUSE := 0.0022
## shortcut: round invisible border of the walkable meadow, replace with level design when the map grows
const BORDER := 95.0

@onready var camera: Camera3D = $Camera


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.relative.x * MOUSE
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * MOUSE, -1.45, 1.45)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var want := global_basis * Vector3(input.x, 0, input.y) * SPEED
	velocity.x = move_toward(velocity.x, want.x, 14.0 * delta)
	velocity.z = move_toward(velocity.z, want.z, 14.0 * delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
	move_and_slide()
	var flat := Vector2(position.x, position.z).limit_length(BORDER)
	position.x = flat.x
	position.z = flat.y
