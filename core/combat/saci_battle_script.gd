class_name SaciBattleScript
extends RefCounted
## Encadeia apenas os trechos escolhidos pelas regras, sem efeitos narrativos duplicados.


static func create(encounter: SaciEncounterData, ids: Array[StringName], notice: String = "") -> Stage01Narrative:
	var catalog: Stage01Narrative = Stage01Narrative.new()
	for id: StringName in ids:
		var source: DialogueEntry = encounter.narrative.find_entry(id)
		if source == null:
			continue
		var entry: DialogueEntry = source.duplicate(true) as DialogueEntry
		entry.next_id = &""
		entry.event_id = &""
		entry.condition_id = &""
		entry.conditions.clear()
		entry.effects.clear()
		entry.choices.clear()
		entry.cancel_allowed = false
		catalog.entries.append(entry)
	if not notice.is_empty():
		var feedback: DialogueEntry = DialogueEntry.new()
		feedback.id = &"battle.feedback"
		feedback.text = notice
		feedback.cancel_allowed = false
		catalog.entries.append(feedback)
	for index: int in range(catalog.entries.size()-1):
		catalog.entries[index].next_id = catalog.entries[index+1].id
	return catalog
