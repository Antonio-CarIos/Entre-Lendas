class_name Stage01EndingScript
extends RefCounted
## Epílogo retomável por trechos confirmados, sem reaplicar moral ou consumo.

const SOURCE: Stage01Narrative = preload("res://core/dialogue/stage_01/stage_01_script.tres")


static func is_epilogue(state: Stage01State) -> bool:
	return state.active and state.phase in [&"epilogue_capture", &"epilogue_friendship"]


static func get_entry_ids(state: Stage01State) -> Array[StringName]:
	var ids: Array[StringName] = []
	if state.final_outcome == WorldStateLogic.Outcome.CAPTURE:
		ids = [&"capture.bottle", &"capture.epilogue"]
		if state.pistas_saci_lidas >= 4:
			ids.append(&"capture.remorse")
	elif state.final_outcome == WorldStateLogic.Outcome.FRIENDSHIP:
		if state.has_event(&"ending_pipe_offered"):
			ids.append(&"friendship.pipe_memory")
		if state.has_event(&"ending_hat_returned"):
			ids.append_array([&"friendship.hat_power", &"friendship.hat_reply"])
		if state.saci_empatico:
			ids.append(&"friendship.empathy")
		if state.muro_pintado:
			ids.append(StringName("friendship.paint_"+String(state.muro_simbolo_escolhido)))
		ids.append_array([&"friendship.promise", &"friendship.epilogue"])
	return ids


static func receipt(id: StringName) -> StringName:
	return StringName("ending_read:"+String(id))


static func create(state: Stage01State) -> Stage01Narrative:
	var script: Stage01Narrative = Stage01Narrative.new()
	if not is_epilogue(state):
		return script
	for id: StringName in get_entry_ids(state):
		if state.has_event(receipt(id)):
			continue
		var entry: DialogueEntry = SOURCE.find_entry(id).duplicate(true) as DialogueEntry
		entry.next_id = &""
		entry.event_id = receipt(id)
		entry.effects.clear()
		entry.condition_id = &"ending.active"
		entry.conditions.clear()
		entry.choices.clear()
		entry.cancel_allowed = false
		script.entries.append(entry)
	for index: int in range(script.entries.size()-1):
		script.entries[index].next_id = script.entries[index+1].id
	return script


static func complete(state: Stage01State) -> bool:
	if not is_epilogue(state):
		return false
	var ids: Array[StringName] = get_entry_ids(state)
	if ids.is_empty():
		return false
	for id: StringName in ids:
		if not state.has_event(receipt(id)):
			return false
	var event: StringName = &"epilogue_capture_seen" if state.final_outcome == WorldStateLogic.Outcome.CAPTURE else &"epilogue_friendship_seen"
	state.record_event(event)
	return state.advance_to(&"completed")
