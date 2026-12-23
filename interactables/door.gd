extends Interactable


# Kapı ayarları
@export_group("Door Settings")

@export var open_angle: float = 90.0
@export var animation_duration: float = 0.8
@export var is_locked: bool = false


# Kapı durumları
var is_open: bool = false
var is_moving: bool = false

var closed_angle: float


func _ready() -> void:

	# Kapının başlangıç açısını kaydet
	closed_angle = rotation_degrees.y


func get_prompt() -> String:

	if is_locked:
		return "Kapı kilitli"

	if is_moving:
		return "Kapı hareket ediyor"

	if is_open:
		return "Kapıyı kapat"

	return "Kapıyı aç"


func interact() -> void:

	# Kapı hareket ediyorsa işlem yapma
	if is_moving:
		return

	# Kapı kilitliyse işlem yapma
	if is_locked:
		print("Kapı kilitli!")
		return

	toggle_door()


func toggle_door() -> void:

	is_moving = true

	var target_angle: float

	if is_open:
		target_angle = closed_angle

	else:
		target_angle = closed_angle + open_angle

	# Yeni animasyon oluştur
	var tween := create_tween()

	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)

	tween.set_trans(Tween.TRANS_SINE)

	tween.set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(
		self,
		"rotation_degrees:y",
		target_angle,
		animation_duration
	)

	# Animasyonun tamamlanmasını bekle
	await tween.finished

	# Kapının durumunu güncelle
	is_open = not is_open

	is_moving = false
