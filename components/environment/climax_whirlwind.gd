class_name ClimaxWhirlwind
extends Node2D
## Vento e objetos nativos em torno da arte oficial, sem dano ou corpo físico.

var _clock: float = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var reduced: bool = AudioManager.preferences.reduced_effects
	if not reduced and not WorldState.scene_transition.is_transitioning:
		_clock = fposmod(_clock + delta, 12.0)
	var step: float = floorf(_clock * 8.0) / 8.0 if not reduced else 0.0
	for child: Node in $OrbitingObjects.get_children():
		var object: Node2D = child as Node2D
		var index: int = child.get_index()
		var angle: float = step * 1.4 + float(index) * TAU / 4.0
		object.position = Vector2(roundf(cos(angle) * (102.0 + index * 8.0)), -90.0 + roundf(sin(angle) * 54.0))
		object.rotation = 0.0 if reduced else sin(angle) * 0.2
	for child: Node in $WindBands.get_children():
		var band: Line2D = child as Line2D
		band.position.x = roundf(sin(step * 3.0 + child.get_index()) * 4.0)
