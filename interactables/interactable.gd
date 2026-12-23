class_name Interactable
extends StaticBody3D


@export var interaction_text: String = "Etkileşime gir"


func get_prompt() -> String:
	return interaction_text


func interact() -> void:
	pass
