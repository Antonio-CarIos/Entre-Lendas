class_name BackyardPuzzleScript
extends RefCounted
## Encenação local dos POIs 1/5; não modifica roteiro/diário compartilhados.

const SOURCE: Stage01Narrative = preload("res://core/dialogue/stage_01/stage_01_script.tres")
const MENUS: Stage01Narrative = preload("res://core/dialogue/stage_01/backyard_puzzle_menus.tres")


static func create() -> Stage01Narrative:
	var catalog: Stage01Narrative = SOURCE.duplicate(true) as Stage01Narrative
	for entry: DialogueEntry in MENUS.entries:
		catalog.entries.append(entry.duplicate(true) as DialogueEntry)
	for id: StringName in [&"hub.clothesline", &"hub.horse"]:
		catalog.entries.append(HubInvestigationScript.OBSERVATIONS.find_entry(id).duplicate(true) as DialogueEntry)
	catalog.find_entry(&"clothes.arrival").next_id = &"yard.clothes_menu"
	catalog.find_entry(&"clothes.arrival").effects.append("flag:hub_observed_clothesline")
	for id: StringName in [&"clothes.socks", &"clothes.shirt", &"clothes.dress", &"clothes.note"]:
		catalog.find_entry(id).next_id = &"yard.clothes_menu"
	catalog.find_entry(&"clothes.caps").next_id = &"yard.caps_menu"
	catalog.find_entry(&"clothes.cap_taken").next_id = &"journal.cap"
	for choice: DialogueChoiceData in catalog.find_entry(&"clothes.cap_choice").choices:
		if choice.id == &"take":
			choice.effects.append("clue:clue_gorro_vermelho")
	var horse: DialogueEntry = catalog.find_entry(&"yard.horse")
	horse.effects.append("clue:clue_crina_cavalo")
	horse.effects.append("flag:hub_observed_horse")
	horse.next_id = &"yard.horse_page"
	return catalog


static func is_quest_phase(state: Stage01State) -> bool:
	return state.active and state.phase in [&"scene_7_street_hub", &"incomplete_recovery"]
