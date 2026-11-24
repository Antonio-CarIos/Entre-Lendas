class_name HubObservation
extends DialogueInteractable
## A área segue um marcador editável, inclusive se o prop/animal for reposicionado.

@export_node_path("Node2D") var anchor_path: NodePath
@export var anchor_offset: Vector2 = Vector2.ZERO
@export var hub_entry_id: StringName = &""
@export var early_entry_id: StringName = &""

var _anchor: Node2D


func _ready() -> void:
	narrative = HubInvestigationScript.create()
	_anchor = get_node_or_null(anchor_path) as Node2D
	WorldState.stage01.changed.connect(refresh_story_policy)
	sync_anchor()
	refresh_story_policy()


func _process(_delta: float) -> void:
	sync_anchor()


func sync_anchor() -> void:
	if is_instance_valid(_anchor):
		global_position = _anchor.to_global(anchor_offset)


func refresh_story_policy() -> void:
	var investigating: bool = HubInvestigationScript.is_investigating(WorldState.stage01)
	var early: bool = WorldState.stage01.active and WorldState.stage01.phase in [
		&"scene_2_sunset", &"scene_3_house_clean", &"scene_4_dialogue", &"scene_5_whirlwind"]
	entry_id = hub_entry_id if investigating else early_entry_id
	var enabled: bool = is_instance_valid(_anchor) and entry_id != &"" and (investigating or early)
	set_deferred(&"monitorable", enabled)
