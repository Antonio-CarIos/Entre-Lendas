class_name HatMicroWhirlwind
extends Node2D
## Pequeno efeito nativo local, sem corpo, fade de tela ou bloqueio de controles.

signal started()
signal finished()

@export_range(0.1, 2.0, 0.1) var duration: float = 1.0

var running: bool = false
var _age: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


func begin() -> void:
	if running:
		return
	_age = 0.0
	running = true
	visible = true
	queue_redraw()
	started.emit()


func stop() -> void:
	if not running:
		return
	running = false
	visible = false
	finished.emit()


func _process(delta: float) -> void:
	if not running:
		return
	_age += delta
	if _age >= duration:
		stop()
	else:
		queue_redraw()


func _draw() -> void:
	if not running:
		return
	var alpha: float = 1.0 - _age / maxf(duration, 0.1)
	var turn: float = 0.0 if AudioManager.preferences.reduced_effects else _age * 7.0
	for row: int in range(4):
		var points: PackedVector2Array = []
		var radius: float = 4.0 + row * 3.0
		for part: int in range(13):
			var angle: float = float(part) / 12.0 * TAU + turn
			points.append(Vector2(cos(angle) * radius, -5.0 - row * 6.0 + sin(angle) * 3.0).round())
		draw_polyline(points, Color(0.84,0.75,0.57,alpha), 1.0)
