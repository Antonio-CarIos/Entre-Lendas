class_name ClimaxInvestigationScript
extends RefCounted
## Subida, praça e abertura do encontro, sem antecipar regras de turnos.

const SOURCE: Stage01Narrative = preload("res://core/dialogue/stage_01/stage_01_script.tres")
const MENUS: Stage01Narrative = preload("res://core/dialogue/stage_01/climax_menus.tres")


static func create() -> Stage01Narrative:
	var catalog: Stage01Narrative = SOURCE.duplicate(true) as Stage01Narrative
	for entry: DialogueEntry in MENUS.entries:
		catalog.entries.append(entry.duplicate(true) as DialogueEntry)
	catalog.find_entry(&"climax.warning").choices[0].effect_id = &""
	catalog.find_entry(&"climax.climb").text = "As pegadas se juntam numa trilha só. Elas sobem. Você sobe junto.\nO vento aumenta a cada degrau. As roupas dos postes voam na mesma direção. Até o céu parece girar."
	catalog.find_entry(&"climax.arrival").text = "A praça está no centro de um furacão. Bancos, páginas, sapatos, gorros... tudo girando devagar.\nNo meio, o Saci gira sobre seu próprio redemoinho, rindo. Já não é uma risadinha. É uma risada que ocupa o céu inteiro."
	# A abertura é utilizável agora; menus e resolução pertencem à Task 2.20.
	catalog.find_entry(&"battle.opening").next_id = &""
	return catalog


static func is_clean_phase(state: Stage01State) -> bool:
	return state.active and state.phase in [&"scene_2_sunset", &"scene_3_house_clean", &"scene_4_dialogue", &"scene_5_whirlwind"]


static func can_visit_freely(state: Stage01State) -> bool:
	return is_clean_phase(state) or (state.active and state.final_outcome != WorldStateLogic.Outcome.UNDECIDED)


static func can_visit(state: Stage01State) -> bool:
	return can_visit_freely(state) or (state.active and state.phase in [&"scene_7_street_hub", &"incomplete_recovery", &"scene_8_climax"])


static func is_prepared(state: Stage01State, inventory: InventorySystem) -> bool:
	return state.is_capture_prepared(inventory) or state.is_friendship_prepared(inventory)


static func entry_phase(state: Stage01State) -> StringName:
	if state.phase == &"incomplete_recovery":
		return &"scene_7_street_hub"
	return &"scene_8_climax" if state.phase == &"scene_7_street_hub" else &""


static func refresh(catalog: Stage01Narrative, state: Stage01State) -> void:
	catalog.find_entry(&"climax.warning").choices[0].next_id = &"climax.enter" \
		if state.has_event(&"intro_climb") else &"climax.climb"
