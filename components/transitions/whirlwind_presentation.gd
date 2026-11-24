class_name WhirlwindPresentation
extends Node2D
## Vento desenhado em pixels inteiros e vinheta temporária; não altera sprites/fontes.

var _time: float = 0.0
var _strength: float = 0.0
var _reduced: bool = false
var _screen: ColorRect


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.layer = 8
	add_child(canvas)
	_screen = ColorRect.new()
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = preload("res://assets/shaders/whirlwind_vignette.gdshader")
	_screen.material = shader_material
	canvas.add_child(_screen)
	reset()


func present(anchor: Vector2, seconds: float, strength: float, reduced: bool) -> void:
	global_position = anchor.round()
	_time = seconds
	_strength = clampf(strength, 0.0, 1.0)
	_reduced = reduced
	_screen.visible = true
	(_screen.material as ShaderMaterial).set_shader_parameter(&"strength", _strength)
	queue_redraw()


func reset() -> void:
	_strength = 0.0
	if is_instance_valid(_screen):
		_screen.hide()
		(_screen.material as ShaderMaterial).set_shader_parameter(&"strength", 0.0)
	queue_redraw()


func _draw() -> void:
	if _reduced or _strength <= 0.0:
		return
	for ring: int in range(5):
		var points: PackedVector2Array = []
		var radius: float = (10.0 + ring * 9.0) * (0.4 + _strength * 0.6)
		for index: int in range(18):
			var angle: float = float(index) * TAU / 24.0 + _time * 5.0 + ring
			points.append(Vector2(cos(angle) * radius, sin(angle) * radius * 0.3 - ring * 15).round())
		draw_polyline(points, Color(0.96,0.92,0.84,_strength * 0.6), 2.0, false)
	for index: int in range(9):
		var angle: float = _time * (3.0 + index * 0.15) + index * 2.2
		var point: Vector2 = Vector2(cos(angle)*48, sin(angle)*17 - 12 - index*5).round()
		draw_rect(Rect2(point, Vector2(4,2)), Color(0.7,0.5,0.3,_strength))
