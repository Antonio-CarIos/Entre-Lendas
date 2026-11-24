class_name BenchPipeVisual
extends Node2D
## PNG original sobre o assento; fumaça pixelada nativa, sem física ou recompensa.

@export_node_path("Node2D") var anchor_path: NodePath
@export var anchor_offset: Vector2 = Vector2(-10, -18)

var _anchor: Node2D
var _age: float = 0.0


func _ready() -> void:
	_anchor = get_node_or_null(anchor_path) as Node2D
	WorldState.stage01.changed.connect(_refresh)
	AudioManager.preferences_changed.connect(_redraw)
	_refresh()


func _process(delta: float) -> void:
	if is_instance_valid(_anchor):
		global_position = _anchor.to_global(anchor_offset)
	if visible and not AudioManager.preferences.reduced_effects:
		_age += delta
		queue_redraw()


func _refresh() -> void:
	visible = is_instance_valid(_anchor) and NarrativePipe.is_available(WorldState.stage01, true)
	_process(0.0)
	queue_redraw()


func _redraw() -> void:
	queue_redraw()


func _draw() -> void:
	for index: int in range(3):
		var progress: float = float(index) / 3.0
		if not AudioManager.preferences.reduced_effects:
			progress = fposmod(progress + _age * 0.24, 1.0)
		var at: Vector2 = Vector2(-7.0 + sin(progress * TAU) * 2.0, -3.0 - progress * 17.0).round()
		draw_rect(Rect2(at, Vector2(2, 2)), Color(0.82, 0.80, 0.75, 0.6 * (1.0 - progress)))
