class_name BackyardInvestigation
extends HouseLevel
## Puzzle do varal e identidade única dos itens/pistas do quintal.

var narrative: Stage01Narrative = BackyardPuzzleScript.create()
var _had_cap: bool = false

@onready var _clothesline: HubObservation = $NarrativeInteractions/Clothesline
@onready var _horse: HubObservation = $NarrativeInteractions/Horse
@onready var _micro: HatMicroWhirlwind = $YSortRoot/HatMicroWhirlwind


func _ready() -> void:
	super._ready()
	_had_cap = WorldState.stage01.gorro_obtido
	_clothesline.narrative = narrative
	_horse.narrative = narrative
	_hud.dialogue_context.conditions[&"cap_unclaimed"] = _can_take_cap
	for point: BackyardPuzzlePoint in $YSortRoot/BackyardPuzzle.get_children():
		point.narrative = narrative
		point.interacted.connect(_on_puzzle_interacted.bind(point))
	WorldState.stage01.changed.connect(_refresh_hub)
	_refresh_hub()


func _refresh_hub() -> void:
	var state: Stage01State = WorldState.stage01
	var investigating: bool = HubInvestigationScript.is_investigating(state)
	var puzzle: bool = BackyardPuzzleScript.is_quest_phase(state)
	($BackyardModulate as CanvasModulate).color = Color("9eaab8") if investigating else Color.WHITE
	($YSortRoot/HubChaos as Node2D).visible = investigating
	($YSortRoot/BackyardPuzzleDetails as Node2D).visible = puzzle
	_hud.set_exploration_hint(HubInvestigationScript.guidance(state, true))
	_clothesline.hub_entry_id = (&"yard.clothes_menu" if state.has_event(&"intro_clothesline") \
		else &"clothes.arrival") if puzzle else &"hub.clothesline"
	_horse.hub_entry_id = &"yard.horse" if puzzle else &"hub.horse"
	_clothesline.refresh_story_policy()
	_horse.refresh_story_policy()
	var cap_text: DialogueEntry = narrative.find_entry(&"clothes.caps")
	cap_text.text = "Restam seis gorros falsos balançando. O espaço do gorro que você guardou está vazio." \
		if state.gorro_obtido else BackyardPuzzleScript.SOURCE.find_entry(&"clothes.caps").text
	var just_claimed: bool = state.gorro_obtido and not _had_cap
	_had_cap = state.gorro_obtido
	if not state.active:
		_micro.stop()
	elif just_claimed and get_tree().current_scene == self:
		# Reservar antes do sinal de changed impede reprodução reentrante.
		if state.record_event(&"hat_micro_whirlwind_started"):
			_micro.global_position = ($YSortRoot/State_Organized/Clothesline/HatWhirlwindPoint as Marker2D).global_position
			_micro.begin()


func _can_take_cap() -> bool:
	return WorldState.stage01.can_grant_quest_item(&"gorro_saci", WorldState.inventory)


func _on_puzzle_interacted(point: BackyardPuzzlePoint) -> void:
	if point.false_cap:
		AudioManager.play_positional(&"saci_laugh", self, point.global_position)
