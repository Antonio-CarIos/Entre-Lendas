class_name MuralInvestigationScript
extends RefCounted
## Recursos locais; a versão cultural da lenda não altera a forma oficial do ator.

const SOURCE: Stage01Narrative = preload("res://core/dialogue/stage_01/stage_01_script.tres")
const MENUS: Stage01Narrative = preload("res://core/dialogue/stage_01/mural_menus.tres")


static func create() -> Stage01Narrative:
	var catalog: Stage01Narrative = SOURCE.duplicate(true) as Stage01Narrative
	var observation: DialogueEntry = HubInvestigationScript.OBSERVATIONS.find_entry(&"hub.mural").duplicate(true) as DialogueEntry
	catalog.entries.append(observation)
	catalog.entries.append(MENUS.find_entry(&"mural.menu").duplicate(true) as DialogueEntry)
	for index: int in range(1,7):
		var entry: DialogueEntry = catalog.find_entry(StringName("mural.panel_%d" % index))
		entry.conditions.append(String(ready_condition(index)))
		entry.effects = PackedStringArray(["mural.read_%d" % index])
	var details: Dictionary[int,StringName] = {1:&"journal.mural_indigenous",3:&"journal.mural_african",4:&"journal.mural_european"}
	for index: int in details:
		var panel: DialogueEntry = catalog.find_entry(StringName("mural.panel_%d" % index))
		var insight: DialogueEntry = SOURCE.find_entry(details[index])
		panel.text += "\n\n" + insight.text
		panel.source_paragraphs.append_array(insight.source_paragraphs)
	for choice: DialogueChoiceData in catalog.find_entry(&"mural.symbols").choices:
		choice.condition_id = StringName("mural.can_paint_%s" % choice.id)
		choice.effect_id = StringName("mural.paint_%s" % choice.id)
	return catalog


static func ready_condition(index: int) -> StringName:
	return StringName("mural.panel_%d_ready" % index)


static func refresh(catalog: Stage01Narrative, state: Stage01State, art: MuralArtCatalog, panel: int = 0) -> StringName:
	var target: StringName = &"mural.menu" if panel == 0 else StringName("mural.panel_%d" % panel)
	catalog.find_entry(&"mural.arrival").next_id = target
	var sixth: DialogueEntry = catalog.find_entry(&"mural.panel_6")
	sixth.text = SOURCE.find_entry(&"mural.panel_6").text
	sixth.next_id = &"mural.paint_choice" if art.can_paint() else &""
	if state.muro_pintado:
		sixth.text = "“Cada um conta o Saci do seu jeito.”\nVocê reconhece sua pintura: %s. Agora sua versão também faz parte desse causo." % String(state.muro_simbolo_escolhido)
		sixth.next_id = &""
	if not state.has_event(&"intro_mural") and art.has_all_panels():
		target = &"mural.arrival"
	var observation: DialogueEntry = catalog.find_entry(&"hub.mural")
	observation.next_id = target if panel == 0 else &""
	return target
