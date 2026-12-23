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

# Eğilme ayarları
@export_group("Crouch")

@export var crouch_speed: float = 1.8
@export var stand_height: float = 1.8
@export var crouch_height: float = 1.1

@export var stand_eye_height: float = 1.65
@export var crouch_eye_height: float = 0.95

@export var crouch_transition_speed: float = 12.0


# Kamera efektleri
@export_group("Camera Effects")

@export var normal_fov: float = 75.0
@export var sprint_fov: float = 83.0
@export var fov_speed: float = 8.0

@export var bob_frequency: float = 2.4
@export var bob_amplitude: float = 0.025


# Karakter durumları
var stamina: float
var regen_timer: float = 0.0

var is_sprinting: bool = false
var is_exhausted: bool = false

var is_crouching: bool = false

var bob_time: float = 0.0

var capsule: CapsuleShape3D


# Node referansları
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var ceiling_check: ShapeCast3D = $CeilingCheck

@onready var interaction_ray: RayCast3D = $Head/Camera3D/InteractionRay

@onready var interaction_prompt: Label = $HUD/Screen/InteractionPrompt

func _ready() -> void:

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	stamina = max_stamina

	# Çarpışma şeklini karaktere özel hâle getir
	capsule = collision.shape.duplicate() as CapsuleShape3D
	collision.shape = capsule

	# Başlangıç yüksekliği
	capsule.height = stand_height
	collision.position.y = stand_height / 2.0

	# Kamera başlangıç değerleri
	head.position.y = stand_eye_height
	camera.fov = normal_fov

	# Tavan kontrol mesafesini hesapla
	ceiling_check.position.y = crouch_height - capsule.radius

	ceiling_check.target_position = Vector3(
		0.0,
		stand_height - crouch_height,
		0.0
	)
	interaction_ray.add_exception(self)
	
	interaction_prompt.hide()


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

	handle_crouch(delta)

	handle_stamina(direction, delta)

	handle_movement(direction, delta)

	move_and_slide()

	handle_camera_effects(delta)
	
	handle_interaction()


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
		and not is_crouching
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
	
	if is_crouching:
		current_speed = crouch_speed

	elif is_sprinting:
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
	
func handle_crouch(delta: float) -> void:

	var wants_to_crouch := Input.is_action_pressed("crouch")

	# Ctrl tuşuna basılıyorsa eğil
	if wants_to_crouch:
		is_crouching = true

	# Ctrl bırakıldıysa tavanı kontrol et
	elif is_crouching:

		ceiling_check.force_shapecast_update()

		if not ceiling_check.is_colliding():
			is_crouching = false

	# Hedef yükseklikler
	var target_height := stand_height
	var target_eye_height := stand_eye_height

	if is_crouching:
		target_height = crouch_height
		target_eye_height = crouch_eye_height

	# Fiziksel gövdeyi güncelle
	capsule.height = target_height

	collision.position.y = target_height / 2.0

	# Kamerayı yumuşak şekilde hareket ettir
	var weight := 1.0 - exp(
		-crouch_transition_speed * delta
	)

	head.position.y = lerpf(
		head.position.y,
		target_eye_height,
		weight
	)
	
func handle_camera_effects(delta: float) -> void:

	# Gerçek hareket hızını al
	var real_velocity := get_real_velocity()

	var horizontal_speed := Vector2(
		real_velocity.x,
		real_velocity.z
	).length()

	# Kamera görüş açısı
	var target_fov := normal_fov

	if is_sprinting and horizontal_speed > 0.1:
		target_fov = sprint_fov

	var fov_weight := 1.0 - exp(-fov_speed * delta)

	camera.fov = lerpf(
		camera.fov,
		target_fov,
		fov_weight
	)

	# Kamera sallanması
	var bob_offset := Vector3.ZERO

	if is_on_floor() and horizontal_speed > 0.1:

		bob_time += delta * horizontal_speed

		var amplitude := bob_amplitude

		if is_sprinting:
			amplitude *= 1.4

		elif is_crouching:
			amplitude *= 0.5

		# Dikey hareket
		bob_offset.y = sin(
			bob_time * bob_frequency
		) * amplitude

		# Yatay hareket
		bob_offset.x = cos(
			bob_time * bob_frequency * 0.5
		) * amplitude * 0.5

	# Kamera konumunu yumuşat
	var bob_weight := 1.0 - exp(-14.0 * delta)

	camera.position = camera.position.lerp(
		bob_offset,
		bob_weight
	)
	
func handle_interaction() -> void:

	# Başlangıçta yazıyı gizle
	interaction_prompt.hide()

	# Fare serbestse etkileşim yapma
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	# Işın bir nesneye çarpmıyorsa çık
	if not interaction_ray.is_colliding():
		return

	# Çarpılan nesneyi al
	var collider := interaction_ray.get_collider()

	# Etkileşimli bir nesne mi?
	if collider is Interactable:

		interaction_prompt.text = "[E] " + collider.get_prompt()

		interaction_prompt.show()

		# E tuşuna basıldı mı?
		if Input.is_action_just_pressed("interact"):
			collider.interact()
