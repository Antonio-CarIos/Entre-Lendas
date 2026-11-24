class_name HubChaosVisual
extends Node2D
## Apenas apresentação: ancora no prop, anima em pixels inteiros e não cria colisões.

@export_node_path("Node2D") var anchor_path: NodePath
@export var anchor_offset: Vector2 = Vector2.ZERO
@export var motion: Vector2 = Vector2(0, 2)
@export var phase_offset: float = 0.0

var _anchor: Node2D
var _origin: Vector2
var _angle: float


func _ready() -> void:
	_anchor = get_node_or_null(anchor_path) as Node2D
	_origin = position
	_angle = rotation


func _process(_delta: float) -> void:
	var base: Vector2 = _origin
	if is_instance_valid(_anchor):
		base = (transform * to_local(_anchor.to_global(anchor_offset))).round()
	var wave: float = 0.0 if AudioManager.preferences.reduced_effects else sin(Time.get_ticks_msec() * 0.0015 + phase_offset)
	position = base + (motion * wave).round()
	rotation = _angle
