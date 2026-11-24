class_name BackyardPuzzlePoint
extends DialogueInteractable
## Origem interativa estável; o balanço afeta somente a arte do gorro falso.

@export_node_path("Marker2D") var anchor_path: NodePath
@export var anchor_offset: Vector2 = Vector2.ZERO
@export var quest_item_id: StringName = &""
@export var false_cap: bool = false
@export var sway_phase: float = 0.0

var _anchor: Marker2D
var _art_origin: Vector2

@onready var _art: Node2D = $Art


func _ready() -> void:
	_anchor = get_node_or_null(anchor_path) as Marker2D
	_art_origin = _art.position
	WorldState.stage01.changed.connect(refresh_story_policy)
	refresh_story_policy()


func _process(_delta: float) -> void:
	if is_instance_valid(_anchor):
		global_position = _anchor.to_global(anchor_offset)
	var wave: float = 0.0
	if false_cap and not AudioManager.preferences.reduced_effects:
		wave = sin(Time.get_ticks_msec() * 0.002 + sway_phase)
	_art.position = _art_origin + Vector2(roundf(wave * 2.0), 0)


func refresh_story_policy() -> void:
	var enabled: bool = BackyardPuzzleScript.is_quest_phase(WorldState.stage01)
	if quest_item_id != &"":
		enabled = enabled and WorldState.stage01.can_grant_quest_item(quest_item_id, WorldState.inventory)
	visible = enabled
	set_deferred(&"monitorable", enabled and is_instance_valid(_anchor))
