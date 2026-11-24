class_name PlazaBenchInvestigation
extends HubObservation
## A área existente do banco também oferece a unidade narrativa da casa.


func _ready() -> void:
	super._ready()
	var observation: DialogueEntry = narrative.find_entry(hub_entry_id).duplicate(true) as DialogueEntry
	narrative = HouseInvestigationScript.create()
	narrative.entries.append(observation)
	narrative.find_entry(&"pipe.keep").choices[0].label = "Guardar"
	narrative.find_entry(&"pipe.keep").choices[1].label = "Deixar"
	refresh_story_policy()


func refresh_story_policy() -> void:
	super.refresh_story_policy()
	# super._ready() também chama este método antes de compor o catálogo do banco.
	if narrative.find_entry(&"bench.pipe") == null:
		return
	var state: Stage01State = WorldState.stage01
	var observation: DialogueEntry = narrative.find_entry(hub_entry_id)
	observation.next_id = &"bench.pipe" if NarrativePipe.is_available(state, true) else &""
	observation.text = "O banco está vazio. A sombra continua virada para o lado errado, e um rastro de terra atravessa a praça." \
		if state.is_quest_item_claimed(&"cachimbo_fumo") \
		else HubInvestigationScript.OBSERVATIONS.find_entry(hub_entry_id).text
	narrative.find_entry(&"bench.pipe").next_id = NarrativePipe.next_memory_entry(state)
