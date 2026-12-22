extends CharacterBody3D


# Hareket ayarları
@export_group("Movement")

@export var walk_speed: float = 3.5
@export var sprint_speed: float = 6.5
@export var acceleration: float = 20.0
@export var deceleration: float = 25.0


# Kamera ayarları
@export_group("Camera")

@export var mouse_sensitivity: float = 0.002


# Stamina ayarları
@export_group("Stamina")

@export var max_stamina: float = 100.0
@export var stamina_drain: float = 20.0
@export var stamina_regen: float = 15.0
@export var regen_delay: float = 1.5
@export var recovery_threshold: float = 30.0


# Karakter durumları
var stamina: float
var regen_timer: float = 0.0

var is_sprinting: bool = false
var is_exhausted: bool = false


# Node referansları
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	stamina = max_stamina


func _unhandled_input(event: InputEvent) -> void:

	# Fareyi serbest bırak
	if event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return

	# Fareyi tekrar yakala
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Fare hareketleri
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			handle_mouse_look(event)


func _physics_process(delta: float) -> void:

	apply_gravity(delta)

	var direction := get_movement_direction()

	handle_stamina(direction, delta)

	handle_movement(direction, delta)

	move_and_slide()
	
	print(
		"Stamina: ", snappedf(stamina, 0.1),
		" | Sprint: ", is_sprinting,
		" | Exhausted: ", is_exhausted
	)


func handle_mouse_look(event: InputEventMouseMotion) -> void:

	rotate_y(-event.screen_relative.x * mouse_sensitivity)

	head.rotate_x(
		-event.screen_relative.y * mouse_sensitivity
	)

	head.rotation.x = clampf(
		head.rotation.x,
		deg_to_rad(-85.0),
		deg_to_rad(85.0)
	)


func apply_gravity(delta: float) -> void:

	if not is_on_floor():
		velocity += get_gravity() * delta


func get_movement_direction() -> Vector3:

	var input_dir := Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
        "move_backward"
	)

	var local_direction := Vector3(
		input_dir.x,
		0.0,
		input_dir.y
	)

	return transform.basis * local_direction


func handle_stamina(direction: Vector3, delta: float) -> void:

	var wants_to_sprint := Input.is_action_pressed("sprint")
	var is_moving := direction.length_squared() > 0.0

	is_sprinting = (
		wants_to_sprint
		and is_moving
		and not is_exhausted
		and stamina > 0.0
		and is_on_floor()
	)

	if is_sprinting:

		# Koşarken stamina tüket
		stamina -= stamina_drain * delta

		regen_timer = regen_delay

		# Stamina tamamen tükendiğinde
		if stamina <= 0.0:
			stamina = 0.0
			is_exhausted = true
			is_sprinting = false

	else:

		# Yenilenme gecikmesi
		if regen_timer > 0.0:
			regen_timer = maxf(regen_timer - delta, 0.0)

		else:

			# Stamina yenile
			stamina += stamina_regen * delta

			stamina = minf(stamina, max_stamina)

			# Yeterince dinlendiyse tekrar koşabilir
			if stamina >= recovery_threshold:
				is_exhausted = false


func handle_movement(direction: Vector3, delta: float) -> void:

	var current_speed: float = walk_speed

	if is_sprinting:
		current_speed = sprint_speed

	var target_velocity := direction * current_speed

	var horizontal_velocity := Vector3(
		velocity.x,
		0.0,
		velocity.z
	)

	var rate: float = acceleration

	if direction.is_zero_approx():
		rate = deceleration

	horizontal_velocity = horizontal_velocity.move_toward(
		target_velocity,
		rate * delta
	)

	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z
