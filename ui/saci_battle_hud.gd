extends GameplayHUD
## A mochila da exploração não abre por baixo dos menus do encontro.


func _ready() -> void:
	super._ready()
	_story.anchor_top = 0.55
	_story.offset_top = 0.0
	_story.panel_height_ratio = 0.45
	_story.reserved_height = 92.0


func _set_mode(next_mode: ModalMode) -> void:
	super._set_mode(next_mode)
	_shade.hide()


func _input(event: InputEvent) -> void:
	if mode != ModalMode.NONE:
		super._input(event)


func _refresh_objective() -> void:
	super._refresh_objective()
	($Screen/Objective as Label).hide()
	($Screen/ExplorationHint as Label).hide()
