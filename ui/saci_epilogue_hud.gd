extends "res://ui/saci_battle_hud.gd"
## A tela de conclusão recebe o teclado sem abrir a mochila por trás.

var completion_active: bool = false


func _input(event: InputEvent) -> void:
	if not completion_active:
		super._input(event)
