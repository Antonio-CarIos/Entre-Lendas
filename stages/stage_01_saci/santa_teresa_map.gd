class_name SantaTeresaMap
extends HouseLevel
## Cidade do concept_street; aparência derivada do progresso global quando ativo.

const SUNSET: Color = Color("ffdfb3")
const STREET_HUB: Color = Color("9eaab8")
const STORY: Stage01Narrative = preload("res://core/dialogue/stage_01/stage_01_script.tres")

@export_enum("concept_daylight", "scene_2_sunset", "scene_7_street_hub") var phase: String = "concept_daylight"
@export_file("*.tscn") var climax_scene: String = "res://stages/stage_01_saci/saci_climax.tscn"

var _window_tween: Tween
var _vendor_message: String = ""
var _hub_narrative: Stage01Narrative
var _street_clue_session: DialogueSession
var _vendor_narrative: Stage01Narrative
var _vendor_session: DialogueSession
var _slope_narrative: Stage01Narrative
var _slope_session: DialogueSession

@onready var _preview_phase: String = phase

@onready var _entrance: SceneDoor = $Transitions/EnterHouse
@onready var _window: Sprite2D = $YSortRoot/SharedProps/HouseFacade/LeftWindow
@onready var _window_scale: Vector2 = _window.scale
@onready var _vendor: DialogueInteractable = $YSortRoot/SharedProps/Quitanda/Quitandeira/InteractionArea
@onready var _climb_gate: ClimaxGate = $Transitions/ClimbGate


func _ready() -> void:
	super._ready()
	_vendor_message = _vendor.message
	_hub_narrative = HubInvestigationScript.create()
	_vendor_narrative = VendorInvestigationScript.create()
	_slope_narrative = ClimaxInvestigationScript.create()
	_climb_gate.climb_requested.connect(_on_climb_requested)
	_hud.dialogue_context.transient_effects[&"enter_house"] = _can_enter_house
	_hud.dialogue_context.conditions[&"vendor.can_take_sieve"] = _can_take_sieve
	_hud.dialogue_context.transient_effects[&"vendor.give_sieve"] = _give_sieve
	_vendor.interacted.connect(_on_vendor_interacted)
	WorldState.inventory.inventory_changed.connect(_refresh_vendor)
	_hud.dialogue_finished.connect(_on_city_dialogue_finished)
	WorldState.stage01.changed.connect(_refresh_story_policy)
	WorldState.scene_transition.transition_finished.connect(_on_arrival_transition_finished)
	AudioManager.preferences_changed.connect(_refresh_window_motion)
	AudioManager.preferences_changed.connect(_refresh_memory_effect)
	($NarrativeInteractions/HouseWindow as DialogueInteractable).interacted.connect(_on_window_interacted)
	($NarrativeInteractions/PlazaBench as DialogueInteractable).interacted.connect(_on_bench_interacted)
	($NarrativeInteractions/Tram as DialogueInteractable).interacted.connect(_on_street_clue_interacted)
	($NarrativeInteractions/BambooGrove as DialogueInteractable).interacted.connect(_on_street_clue_interacted)
	($NarrativeInteractions/BambooGrove as DialogueInteractable).interacted.connect(_on_bamboo_interacted)
	_refresh_story_policy()
	if not WorldState.stage01.active:
		apply_city_state(StringName(phase))
	_try_arrival.call_deferred()


func _exit_tree() -> void:
	_stop_window_motion()


func _on_arrival_transition_finished(scene_path: String) -> void:
	if scene_path == scene_file_path:
		_try_arrival()


func _try_arrival() -> void:
	var state: Stage01State = WorldState.stage01
	if get_tree().current_scene != self or WorldState.scene_transition.is_transitioning:
		return
	if state.active and state.phase == &"scene_2_sunset" and not state.has_event(&"intro_city") \
		and _hud.mode == GameplayHUD.ModalMode.NONE and player.movement_enabled:
		_hud.start_dialogue(STORY, &"city.arrival")
	elif state.active and state.phase == &"incomplete_recovery" and state.has_event(StringName("incomplete_attempt:%d" % state.climax_attempts)) and not state.has_event(StringName("recovery_arrival_%d" % state.climax_attempts)) and _hud.mode == GameplayHUD.ModalMode.NONE:
		var recovery: Stage01Narrative = Stage01Narrative.new()
		var entry: DialogueEntry = STORY.find_entry(&"incomplete.clock").duplicate(true) as DialogueEntry
		entry.event_id = StringName("recovery_arrival_%d" % state.climax_attempts)
		entry.cancel_allowed = false
		recovery.entries.append(entry)
		_hud.start_dialogue(recovery,entry.id)
	elif state.active and state.phase in [&"scene_7_street_hub", &"incomplete_recovery"] \
		and not state.has_event(&"intro_street_hub") \
		and _hud.mode == GameplayHUD.ModalMode.NONE and player.movement_enabled:
		_hud.start_dialogue(_hub_narrative, &"hub.arrival")


func _refresh_story_policy() -> void:
	var state: Stage01State = WorldState.stage01
	if _slope_session != null and _slope_session.active and not ClimaxInvestigationScript.can_visit(state):
		_slope_session.abort("slope_unavailable")
	if _vendor_session != null and _vendor_session.active \
		and not BackyardPuzzleScript.is_quest_phase(state):
		_vendor_session.abort("vendor_unavailable")
	if _street_clue_session != null and _street_clue_session.active \
		and not BackyardPuzzleScript.is_quest_phase(state):
		_street_clue_session.abort("street_clue_unavailable")
	var early: bool = state.active and state.phase in [
		&"scene_2_sunset", &"scene_3_house_clean", &"scene_4_dialogue", &"scene_5_whirlwind"]
	_entrance.narrative = STORY if state.active and state.phase == &"scene_2_sunset" else null
	_entrance.entry_id = &"city.door" if _entrance.narrative != null else &""
	_refresh_vendor()
	if is_instance_valid(_vendor):
		_vendor.message = "Boa tarde, minha filha! A casa logo ali está com a porta entreaberta. Parece que alguém está esperando você." \
			if early else _vendor_message
		_vendor.narrative = _vendor_narrative if HubInvestigationScript.is_investigating(state) else null
		_vendor.entry_id = &"hub.vendor" if _vendor.narrative != null else &""
	_hud.set_exploration_hint(HubInvestigationScript.guidance(state))
	_refresh_window_motion()


func _can_enter_house() -> bool:
	return WorldState.stage01.active and WorldState.stage01.phase == &"scene_2_sunset" \
		and WorldState.scene_transition.can_open_map(self, _entrance.target_scene,
			_entrance.target_spawn, &"scene_3_house_clean")


func _on_city_dialogue_finished(completed: bool, reason: String) -> void:
	_street_clue_session = null
	_vendor_session = null
	_slope_session = null
	_refresh_memory_effect()
	if not completed:
		if _hud.dialogue_session.entry.id in [&"city.door", &"city.enter"] \
			and reason not in ["cancelled", "scene_exited", "travel_started", "sequence_ended"]:
			_hud.show_notice("Não foi possível entrar na casa. A porta continua aqui; tente novamente.")
		return
	if _hud.dialogue_session.entry.id == &"hub.north":
		_climb_gate.request_climb.call_deferred(player)
		return
	if _hud.dialogue_session.entry.id in [&"climax.climb", &"climax.enter"]:
		_travel_to_climax.call_deferred()
		return
	if _hud.dialogue_session.entry.id != &"city.enter":
		return
	# Só confirmar o texto de entrada autoriza a viagem; avanço ocorre sob o fade.
	if not WorldState.scene_transition.open_map(self, _entrance.target_scene,
		_entrance.target_spawn, &"scene_3_house_clean", &"house_entered"):
		_hud.show_notice("Não foi possível entrar na casa. Tente novamente pela porta.")
	else:
		AudioManager.play_sfx(&"door_open")


func _refresh_window_motion() -> void:
	var enabled: bool = WorldState.stage01.active and WorldState.stage01.phase in [
		&"scene_2_sunset", &"scene_3_house_clean", &"scene_4_dialogue", &"scene_5_whirlwind"]
	if not enabled or AudioManager.preferences.reduced_effects:
		_stop_window_motion()
		return
	if _window_tween != null and _window_tween.is_valid():
		return
	_window_tween = create_tween().set_loops()
	_window_tween.tween_property(_window, ^"scale:x", _window_scale.x * 0.65, 0.35)
	_window_tween.tween_property(_window, ^"scale:x", _window_scale.x, 0.35)
	_window_tween.tween_interval(3.0)


func _stop_window_motion() -> void:
	if _window_tween != null and _window_tween.is_valid():
		_window_tween.kill()
	_window_tween = null
	if is_instance_valid(_window):
		_window.scale = _window_scale


func _on_window_interacted() -> void:
	if WorldState.stage01.phase in [&"scene_2_sunset", &"scene_3_house_clean"]:
		AudioManager.play_positional(&"saci_laugh", self, _window.global_position)


func _on_bench_interacted() -> void:
	if _hud.dialogue_session != null:
		_hud.dialogue_session.changed.connect(_refresh_memory_effect)
		_refresh_memory_effect()


func _on_street_clue_interacted() -> void:
	if BackyardPuzzleScript.is_quest_phase(WorldState.stage01):
		_street_clue_session = _hud.dialogue_session


func _on_vendor_interacted() -> void:
	if BackyardPuzzleScript.is_quest_phase(WorldState.stage01):
		_vendor_session = _hud.dialogue_session


func _refresh_vendor() -> void:
	VendorInvestigationScript.refresh(_vendor_narrative, WorldState.stage01, WorldState.inventory)


func _on_climb_requested(traveler: Player) -> void:
	var state: Stage01State = WorldState.stage01
	if traveler != player or _hud.mode != GameplayHUD.ModalMode.NONE or not ClimaxInvestigationScript.can_visit(state):
		return
	if not WorldState.scene_transition.can_open_map(self, climax_scene, &"FromCity", ClimaxInvestigationScript.entry_phase(state)):
		_hud.show_notice("Não foi possível subir agora. Você pode tentar novamente.")
		return
	if ClimaxInvestigationScript.can_visit_freely(state) or state.phase == &"scene_8_climax" \
		or (ClimaxInvestigationScript.is_prepared(state, WorldState.inventory) and state.has_event(&"intro_climb")):
		_travel_to_climax()
		return
	ClimaxInvestigationScript.refresh(_slope_narrative, state)
	var entry: StringName = &"climax.climb" if ClimaxInvestigationScript.is_prepared(state, WorldState.inventory) else &"climax.warning"
	if _hud.start_dialogue(_slope_narrative, entry):
		_slope_session = _hud.dialogue_session


func _travel_to_climax() -> void:
	if not ClimaxInvestigationScript.can_visit(WorldState.stage01):
		return
	if not WorldState.scene_transition.open_map(self, climax_scene, &"FromCity", ClimaxInvestigationScript.entry_phase(WorldState.stage01)):
		_hud.show_notice("Não foi possível subir agora. Você pode tentar novamente.")


func _can_take_sieve() -> bool:
	return is_instance_valid(_vendor) and _vendor.is_inside_tree() \
		and not WorldState.inventory.has_item(&"peneira_cruz") \
		and WorldState.stage01.can_grant_quest_item(&"peneira", WorldState.inventory)


func _give_sieve() -> bool:
	return _can_take_sieve() and WorldState.stage01.grant_quest_item(VendorInvestigationScript.SIEVE, WorldState.inventory)


func _on_bamboo_interacted() -> void:
	if BackyardPuzzleScript.is_quest_phase(WorldState.stage01):
		($YSortRoot/CrackedBamboo as StreetClueVisual).start_wind()


func _refresh_memory_effect() -> void:
	var color: Color = SUNSET if phase == "scene_2_sunset" else STREET_HUB \
		if phase == "scene_7_street_hub" else Color.WHITE
	if is_instance_valid(_hud) and _hud.dialogue_session != null and _hud.dialogue_session.active \
		and _hud.dialogue_session.entry.id in [&"pipe.memory_bamboo", &"pipe.memory_origins"] \
		and not AudioManager.preferences.reduced_effects:
		color *= Color(0.86, 0.89, 0.96)
	($CityModulate as CanvasModulate).color = color


func _apply_map_visual_state(visual_state: StringName) -> void:
	super._apply_map_visual_state(visual_state)
	if visual_state in [&"scene_2_sunset", &"scene_7_street_hub"]:
		apply_city_state(visual_state)
	elif visual_state == &"incomplete_recovery":
		apply_city_state(&"scene_7_street_hub")
	elif visual_state in [&"epilogue_capture", &"epilogue_friendship"]:
		apply_city_state(&"concept_daylight")
	elif not WorldState.stage01.active:
		apply_city_state(StringName(_preview_phase))


func apply_city_state(new_phase: StringName) -> void:
	if new_phase not in [&"concept_daylight", &"scene_2_sunset", &"scene_7_street_hub"]:
		return
	phase = String(new_phase)
	var color: Color = Color.WHITE
	if new_phase == &"scene_2_sunset":
		color = SUNSET
	elif new_phase == &"scene_7_street_hub":
		color = STREET_HUB
	($CityModulate as CanvasModulate).color = color
	_refresh_memory_effect()
	($YSortRoot/StreetChaos as Node2D).visible = new_phase == &"scene_7_street_hub"
	($Footprints as Node2D).visible = new_phase == &"scene_7_street_hub"
