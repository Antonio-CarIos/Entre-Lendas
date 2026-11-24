class_name StreetCluesScript
extends RefCounted
## Jornais e bambu compartilham o diário existente, sem conceder objetos físicos.

const SOURCE: Stage01Narrative = preload("res://core/dialogue/stage_01/stage_01_script.tres")
const MENUS: Stage01Narrative = preload("res://core/dialogue/stage_01/street_clue_menus.tres")


static func create() -> Stage01Narrative:
	var catalog: Stage01Narrative = SOURCE.duplicate(true) as Stage01Narrative
	for entry: DialogueEntry in MENUS.entries:
		catalog.entries.append(entry.duplicate(true) as DialogueEntry)
	for id: StringName in [&"hub.tram", &"hub.bamboo"]:
		catalog.entries.append(HubInvestigationScript.OBSERVATIONS.find_entry(id).duplicate(true) as DialogueEntry)
	var newspapers: DialogueEntry = catalog.find_entry(&"tram.newspapers")
	newspapers.effects.append("mark_tram_seen")
	newspapers.effects.append("clue:clue_inquerito_1917")
	newspapers.next_id = &"street.inquiry_page"
	var bamboo: DialogueEntry = catalog.find_entry(&"bamboo.crack")
	bamboo.effects.append("clue:clue_bambu_rachado")
	bamboo.next_id = &"street.bamboo_page"
	catalog.find_entry(&"journal.inquiry").speaker = "Diário — O inquérito de 1917"
	catalog.find_entry(&"journal.bamboo").speaker = "Diário — O bambu rachado"
	return catalog


static func refresh(catalog: Stage01Narrative, state: Stage01State, at_bamboo: bool) -> void:
	var observation: StringName = &"hub.bamboo" if at_bamboo else &"hub.tram"
	var description: StringName = &"bamboo.crack" if at_bamboo else &"tram.newspapers"
	var page_choice: StringName = &"street.bamboo_page" if at_bamboo else &"street.inquiry_page"
	var clue: StringName = &"clue_bambu_rachado" if at_bamboo else &"clue_inquerito_1917"
	catalog.find_entry(observation).next_id = description if BackyardPuzzleScript.is_quest_phase(state) else &""
	var entry: DialogueEntry = catalog.find_entry(description)
	entry.text = SOURCE.find_entry(description).text
	var read: bool = clue in state.get_read_clues()
	if read:
		entry.text += "\n\nVocê já registrou essa história no diário. Pode reler quando quiser."
	elif clue in state.get_unlocked_clues():
		entry.text += "\n\nA página está no diário, ainda por ler."
	catalog.find_entry(page_choice).choices[0].label = "Reler" if read else "Ler"
