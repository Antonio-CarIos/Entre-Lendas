class_name NarrativePipe
extends DialogueInteractable
## Casa e banco são oportunidades para a mesma unidade, inclusive após consumo.

@export var at_bench: bool = false


func _ready() -> void:
	narrative = HouseInvestigationScript.create()
	WorldState.stage01.changed.connect(refresh_story_policy)
	refresh_story_policy()


func refresh_story_policy() -> void:
	var state: Stage01State = WorldState.stage01
	var allowed: bool = is_available(state, at_bench)
	visible = allowed
	set_deferred(&"monitorable", allowed)
	entry_id = &"bench.pipe" if at_bench else &"clean.pipe"
	var description: DialogueEntry = narrative.find_entry(entry_id)
	description.next_id = next_memory_entry(state)


static func is_available(state: Stage01State, on_bench: bool) -> bool:
	return state.active and not state.is_quest_item_claimed(&"cachimbo_fumo") \
		and (state.phase in [&"scene_7_street_hub", &"incomplete_recovery"] if on_bench \
		else state.phase == &"scene_3_house_clean")


static func next_memory_entry(state: Stage01State) -> StringName:
	if state.cachimbo_memoria:
		return &"pipe.keep" if &"clue_origem_saci" in state.get_read_clues() else &"journal.origin"
	return &"pipe.memory_origins" if state.has_event(&"pipe_memory_bamboo") else &"pipe.memory_bamboo"
