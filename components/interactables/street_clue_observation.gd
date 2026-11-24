class_name StreetClueObservation
extends HubObservation
## Especializa as áreas existentes, conservando chegada/observação antes do hub.

@export var at_bamboo: bool = false


func _ready() -> void:
	super._ready()
	narrative = StreetCluesScript.create()
	refresh_story_policy()
	interacted.connect(_on_interacted)


func refresh_story_policy() -> void:
	super.refresh_story_policy()
	if narrative.find_entry(&"tram.newspapers") == null:
		return
	StreetCluesScript.refresh(narrative, WorldState.stage01, at_bamboo)


func _on_interacted() -> void:
	if at_bamboo and BackyardPuzzleScript.is_quest_phase(WorldState.stage01):
		AudioManager.play_positional(&"saci_laugh", self, global_position)
