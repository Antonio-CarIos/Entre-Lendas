class_name HubInvestigationScript
extends RefCounted
## Observações iniciais do hub, sem antecipar recompensas dos POIs seguintes.

const SOURCE: Stage01Narrative = preload("res://core/dialogue/stage_01/stage_01_script.tres")
const OBSERVATIONS: Stage01Narrative = preload("res://core/dialogue/stage_01/hub_observations.tres")
const CITY_SITES: Array[StringName] = [&"plaza", &"mural", &"tram", &"vendor", &"bamboo"]


static func create() -> Stage01Narrative:
	var catalog: Stage01Narrative = OBSERVATIONS.duplicate(true) as Stage01Narrative
	for id: StringName in [&"city.tram", &"city.sign", &"city.window", &"hub.arrival"]:
		catalog.entries.append(SOURCE.find_entry(id).duplicate(true) as DialogueEntry)
	catalog.find_entry(&"hub.arrival").cancel_allowed = false
	return catalog


static func is_investigating(state: Stage01State) -> bool:
	return state.active and state.phase in [&"scene_6_house_chaos", &"scene_7_street_hub",
		&"scene_8_climax", &"incomplete_recovery"]


static func guidance(state: Stage01State, backyard: bool = false) -> String:
	if not is_investigating(state):
		return ""
	if backyard:
		return "Observe o varal e os animais. E examina os sinais."
	for id: StringName in CITY_SITES:
		if not state.has_event(StringName("hub_observed_" + String(id))):
			return "Explore a rua e converse. O quintal também guarda sinais."
	return "As marcas seguem ao norte. Você pode revisitar qualquer lugar."
