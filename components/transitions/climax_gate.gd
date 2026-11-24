class_name ClimaxGate
extends Area2D
## Uma tentativa por entrada física; recusar não abre o aviso a cada frame.

signal climb_requested(traveler: Player)

var requested: bool = false


func _ready() -> void:
	body_exited.connect(_on_body_exited)


func _physics_process(_delta: float) -> void:
	for body: Node2D in get_overlapping_bodies():
		var traveler: Player = body as Player
		if traveler != null and traveler.velocity.dot(Vector2.UP) > 0.0:
			request_climb(traveler)


func request_climb(traveler: Player) -> void:
	if requested or not is_instance_valid(traveler) or not traveler.movement_enabled \
		or WorldState.scene_transition.is_transitioning:
		return
	requested = true
	climb_requested.emit(traveler)


func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		requested = false
