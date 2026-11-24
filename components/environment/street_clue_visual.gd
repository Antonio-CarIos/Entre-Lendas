class_name StreetClueVisual
extends Node2D
## Objetos editáveis compostos de nós, sem PNG novo ou colisão de bloqueio.

@export_node_path("Node2D") var anchor_path: NodePath
@export var anchor_offset: Vector2 = Vector2.ZERO
@export var at_bamboo: bool = false

var _anchor: Node2D
var _wind_remaining: float = 0.0

@onready var _art: Node2D = $Art
@onready var _wind: Node2D = get_node_or_null("Wind") as Node2D


func _ready() -> void:
	_anchor = get_node_or_null(anchor_path) as Node2D
	WorldState.stage01.changed.connect(_refresh)
	AudioManager.preferences_changed.connect(_refresh)
	_refresh()


func start_wind() -> void:
	if visible and at_bamboo:
		_wind_remaining = 0.8
		_process(0.0)


func _process(delta: float) -> void:
	if is_instance_valid(_anchor):
		global_position = _anchor.to_global(anchor_offset).round()
	if not at_bamboo:
		return
	var reduced: bool = AudioManager.preferences.reduced_effects
	var glow: float = WorldState.stage01.get_bamboo_resonance() \
		if visible and not reduced else 0.0
	_art.modulate = Color.WHITE.lerp(Color(1.22,1.14,0.94), glow)
	_wind_remaining = maxf(0.0, _wind_remaining - delta)
	if is_instance_valid(_wind):
		_wind.visible = visible and not reduced and _wind_remaining > 0.0
		_wind.position.x = roundf((0.8 - _wind_remaining) * 10.0) if _wind.visible else 0.0


func _refresh() -> void:
	visible = is_instance_valid(_anchor) and BackyardPuzzleScript.is_quest_phase(WorldState.stage01)
	if not visible:
		_wind_remaining = 0.0
	_process(0.0)
