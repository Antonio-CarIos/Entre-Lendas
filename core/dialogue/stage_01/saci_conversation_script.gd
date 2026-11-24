class_name SaciConversationScript
extends RefCounted
## Encenação da Cena 4. Não executa a saída/desmaio da Cena 5 antecipadamente.

const SOURCE: Stage01Narrative = preload("res://core/dialogue/stage_01/stage_01_script.tres")


static func create(form: StringName = &"whirlwind") -> Stage01Narrative:
	var catalog: Stage01Narrative = SOURCE.duplicate(true) as Stage01Narrative
	for entry: DialogueEntry in catalog.get_scene_entries(&"scene_04"):
		entry.cancel_allowed = false
	catalog.find_entry(&"saci.farewell").next_id = &""
	var identity: DialogueEntry = catalog.find_entry(&"saci.identity")
	identity.text = identity.text.replace("Saci.(risonho)", "Saci.")
	identity.stage_direction = "Risonho. " + identity.stage_direction
	if form == &"whirlwind":
		catalog.find_entry(&"saci.appears").text = "A fumaça se enrola num redemoinho. Um gorro vermelho. Depois dois olhos. Depois um sorriso largo demais.\nO vento gira sob o menino e assenta a poeira no chão."
		catalog.find_entry(&"saci.farewell").stage_direction = "O redemoinho ganha força; o gorro balança. Iniciar Cena 5."
	return catalog
