class_name StageEndingVisual
extends Node
## Paleta final sobre o mundo, abaixo da HUD; sem alterar tiles, física ou PNGs.

var _level: HouseLevel
var _canvas: CanvasLayer
var _material: ShaderMaterial


func configure(level: HouseLevel) -> void:
	_level = level
	_canvas = CanvasLayer.new()
	_canvas.name = "EndingPalette"
	_canvas.layer = 1
	add_child(_canvas)
	var overlay: ColorRect = ColorRect.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_material = ShaderMaterial.new()
	_material.shader = preload("res://assets/shaders/ending_palette.gdshader")
	overlay.material = _material
	_canvas.add_child(overlay)
	refresh()


func refresh() -> void:
	if not is_instance_valid(_level):
		return
	var result: WorldStateLogic.Outcome = WorldState.stage01.final_outcome
	_canvas.visible = result != WorldStateLogic.Outcome.UNDECIDED
	_material.set_shader_parameter(&"saturation",1.18 if result == WorldStateLogic.Outcome.CAPTURE else 1.0)


func _process(_delta: float) -> void:
	refresh()
	if _canvas.visible:
		for child: Node in _level.get_children():
			if child is CanvasModulate:
				(child as CanvasModulate).color = Color.WHITE if WorldState.stage01.final_outcome == WorldStateLogic.Outcome.CAPTURE else Color("ffeed8")
