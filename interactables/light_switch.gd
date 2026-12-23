extends Interactable


@export var target_light: Light3D


func get_prompt() -> String:

	if target_light == null:
		return "Işık bağlantısı yok"

	if target_light.visible:
		return "Işığı kapat"

	return "Işığı aç"


func interact() -> void:

	if target_light == null:
		push_warning("Işık bağlantısı yapılmamış!")
		return

	target_light.visible = not target_light.visible
