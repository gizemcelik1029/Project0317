extends CharacterBody3D

# Movement settings
@export var walk_speed: float = 4.0
@export var mouse_sensitivity: float = 0.002

# Node references
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:

	# Release the mouse
	if event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return

	# Capture the mouse again
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Mouse look
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:

			rotate_y(-event.screen_relative.x * mouse_sensitivity)

			head.rotate_x(
				-event.screen_relative.y * mouse_sensitivity
			)

			head.rotation.x = clampf(
				head.rotation.x,
				deg_to_rad(-85.0),
				deg_to_rad(85.0)
			)


func _physics_process(delta: float) -> void:

	# Gravity
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Movement input
	var input_dir := Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
        "move_backward"
	)

	# Convert local movement to world movement
	var direction := transform.basis * Vector3(
		input_dir.x,
		0.0,
		input_dir.y
	)

	# Apply movement
	velocity.x = direction.x * walk_speed
	velocity.z = direction.z * walk_speed

	# Move the character
	move_and_slide()
