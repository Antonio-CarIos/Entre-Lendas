class_name HouseInvestigation
extends HouseLevel
## Investigação do térreo/quarto sem reconstruir tiles, escadas ou móveis existentes.

signal bottle_opening_completed()

var narrative: Stage01Narrative
var _shown_entry: StringName = &""
var _effect: Tween
var _base_light: Color
var _saci: SaciActor
var _conversation: SaciConversation
var _release: BottleReleaseEffect
var _departure: SaciDeparture
var _departure_attempted: bool = false

@onready var _light: CanvasModulate = $HouseModulate
@onready var _interactions: Node2D = $NarrativeInteractions


func _ready() -> void:
	super._ready()
	_base_light = _light.color
	_saci = get_node_or_null("YSortRoot/Saci") as SaciActor
	_conversation = get_node_or_null("SaciConversation") as SaciConversation
	_release = get_node_or_null("BottleReleaseEffect") as BottleReleaseEffect
	_departure = get_node_or_null("SaciDeparture") as SaciDeparture
	if _conversation != null:
		bottle_opening_completed.connect(_start_saci_conversation)
		_conversation.whirlwind_requested.connect(_on_whirlwind_requested)
	if _departure != null:
		_departure.finished.connect(_on_departure_finished)
	narrative = HouseInvestigationScript.create()
	_hud.dialogue_context.transient_effects[&"open_bottle"] = _can_open_bottle
	if has_node("YSortRoot/ChaoticInteractions"):
		_hud.dialogue_context.transient_effects[&"leave_chaotic_house"] = _can_leave_chaotic_house
		for area: DialogueInteractable in $YSortRoot/ChaoticInteractions.get_children():
			area.narrative = narrative
	_hud.dialogue_finished.connect(_on_house_dialogue_finished)
	WorldState.stage01.changed.connect(_refresh_story_policy)
	WorldState.scene_transition.transition_finished.connect(_on_arrival_transition_finished)
	AudioManager.preferences_changed.connect(_restore_effects)
	for area: DialogueInteractable in _interactions.get_children():
		area.narrative = narrative
		area.interacted.connect(_on_interacted)
	var pipe: NarrativePipe = get_node_or_null("YSortRoot/State_Organized/Pipe") as NarrativePipe
	if pipe != null:
		pipe.interacted.connect(_on_interacted)
	_refresh_story_policy()
	_try_arrival.call_deferred()


func _exit_tree() -> void:
	_restore_effects()
	if is_instance_valid(_release):
		_release.reset()


func _process(delta: float) -> void:
	var hands: Node2D = get_node_or_null("YSortRoot/State_Organized/Clock/Hands") as Node2D
	if hands != null:
		hands.rotation += delta * (0.22 if WorldState.stage01.final_outcome != WorldStateLogic.Outcome.UNDECIDED else -0.22)
	_try_saci_resume()
	_try_departure_resume()
	var chaos_hands: Node2D = get_node_or_null("YSortRoot/State_Chaotic/Clock/Hands") as Node2D
	if chaos_hands != null and applied_story_state == &"house_chaos":
		chaos_hands.rotation -= delta * (1.5 + sin(Time.get_ticks_msec() * 0.004))
	var wind: Node2D = get_node_or_null("YSortRoot/State_Chaotic/CrookedExit/Wind") as Node2D
	if wind != null:
		wind.position.x = 0.0 if AudioManager.preferences.reduced_effects else sin(Time.get_ticks_msec() * 0.002) * 3.0


func _on_arrival_transition_finished(path: String) -> void:
	if path == scene_file_path:
		_try_arrival()


func _try_arrival() -> void:
	if not is_instance_valid(_hud) or not has_node("YSortRoot/State_Organized/Pipe") or get_tree().current_scene != self \
		or WorldState.scene_transition.is_transitioning:
		return
	if WorldState.stage01.active and WorldState.stage01.phase == &"scene_3_house_clean" \
		and not WorldState.stage01.has_event(&"intro_house_clean") \
		and _hud.mode == GameplayHUD.ModalMode.NONE and player.movement_enabled:
		_hud.start_dialogue(narrative, &"clean.arrival")
	elif WorldState.stage01.active and WorldState.stage01.phase == &"scene_6_house_chaos" \
		and not WorldState.stage01.has_event(&"intro_house_chaos") \
		and _hud.mode == GameplayHUD.ModalMode.NONE and player.movement_enabled:
		_hud.start_dialogue(narrative, &"chaos.arrival")


func _refresh_story_policy() -> void:
	var clean: bool = WorldState.stage01.active and WorldState.stage01.phase == &"scene_3_house_clean"
	var recovery: bool = WorldState.stage01.active and WorldState.stage01.phase == &"incomplete_recovery"
	for area: DialogueInteractable in _interactions.get_children():
		var chaotic: bool = applied_story_state == &"house_chaos"
		area.entry_id = StringName(String(area.entry_id).replace("recovery.", "clean.").replace("chaos.", "clean."))
		if chaotic or recovery:
			area.entry_id = &"chaos.shelf" if area.name == &"Bottle" else StringName(String(area.entry_id).replace("clean.", "chaos."))
		if recovery:
			area.entry_id = &"recovery.shelf" if area.name == &"Bottle" else StringName(String(area.entry_id).replace("chaos.", "recovery."))
		area.set_deferred(&"monitorable", clean or chaotic or recovery)
	if has_node("YSortRoot/ChaoticInteractions"):
		for area: DialogueInteractable in $YSortRoot/ChaoticInteractions.get_children():
			var enabled: bool = applied_story_state == &"house_chaos" or recovery
			if area.name == &"StairsKnot" and recovery:
				enabled = false
			if area.entry_id == &"chaos.bottle":
				enabled = enabled and WorldState.stage01.can_grant_quest_item(&"garrafa_vazia", WorldState.inventory)
			area.visible = enabled
			area.set_deferred(&"monitorable", enabled)
		var door: SceneDoor = $Transitions/FrontDoorToCity
		door.narrative = narrative if applied_story_state == &"house_chaos" else null
		door.entry_id = &"chaos.exit" if door.narrative != null else &""
	var bottle: Node2D = get_node_or_null("YSortRoot/State_Organized/ClosedBottle") as Node2D
	if bottle != null:
		# A estante permanece; somente garrafa/cera/fumaça deixam de aparecer.
		for child_name: String in ["Sprite2D", "RedWax", "Smoke"]:
			(bottle.get_node(child_name) as CanvasItem).visible = not WorldState.stage01.garrafa_aberta
	if not WorldState.stage01.active:
		_departure_attempted = false
		if is_instance_valid(_saci):
			_saci.hide_actor()
		if is_instance_valid(_release):
			_release.reset()
	if story_variants_ready:
		_light.color = Color("9eaab8") if applied_story_state == &"house_chaos" else _base_light


func _can_open_bottle() -> bool:
	return get_tree().current_scene == self and WorldState.stage01.active \
		and WorldState.stage01.phase == &"scene_3_house_clean" and not WorldState.stage01.garrafa_aberta \
		and can_present_saci()


func can_present_saci() -> bool:
	if _conversation == null or _saci == null or _release == null \
		or not _conversation.get_validation_errors(_saci, _hud).is_empty():
		return false
	var marker: Marker2D = get_node_or_null("SpawnPoints/SaciBottleSpawn") as Marker2D
	if marker == null or not marker.global_position.is_finite():
		return false
	var floor_layer: TileMapLayer = get_node("FloorLayer") as TileMapLayer
	if floor_layer.get_cell_source_id(floor_layer.local_to_map(
		floor_layer.to_local(marker.global_position + Vector2(0,-6)))) < 0:
		return false
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(20,12)
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, marker.global_position + Vector2(0,-6))
	query.collision_mask = 1
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _on_interacted() -> void:
	_shown_entry = &""
	if _hud.dialogue_session != null:
		_hud.dialogue_session.changed.connect(_on_story_changed)
		_on_story_changed()


func _on_story_changed() -> void:
	var id: StringName = _hud.dialogue_session.entry.id
	if id == _shown_entry:
		return
	_shown_entry = id
	_restore_effects()
	if id in [&"pipe.memory_bamboo", &"pipe.memory_origins"]:
		if not AudioManager.preferences.reduced_effects:
			_effect = create_tween()
			_effect.tween_property(_light, ^"color", _base_light * Color(0.86, 0.89, 0.96), 0.3)
	elif id == &"bottle.leave":
		AudioManager.play_sfx(&"bamboo_crack")
		var bottle: Node2D = get_node("YSortRoot/State_Organized/ClosedBottle") as Node2D
		AudioManager.play_positional(&"saci_laugh", self, bottle.global_position)
		if not AudioManager.preferences.reduced_effects:
			_effect = create_tween()
			for angle: float in [0.07, -0.07, 0.04, -0.04, 0.0]:
				_effect.tween_property(bottle, ^"rotation", angle, 0.09)
			_effect.parallel().tween_property(_light, ^"color", _base_light * Color(0.82, 0.82, 0.86), 0.2)
			_effect.tween_property(_light, ^"color", _base_light, 0.3)
	elif id == &"bottle.open":
		_release.begin_opening(get_node("YSortRoot/State_Organized/ClosedBottle") as Node2D)


func _restore_effects() -> void:
	if _effect != null and _effect.is_valid():
		_effect.kill()
	_effect = null
	if is_instance_valid(_light):
		_light.color = Color("9eaab8") if story_variants_ready and applied_story_state == &"house_chaos" else _base_light
	var bottle: Node2D = get_node_or_null("YSortRoot/State_Organized/ClosedBottle") as Node2D
	if bottle != null:
		bottle.rotation = 0.0


func _on_house_dialogue_finished(completed: bool, _reason: String) -> void:
	_restore_effects()
	if completed and _hud.dialogue_session.entry.id == &"chaos.leave":
		_leave_chaotic_house()
	var entry_id: StringName = _hud.dialogue_session.entry.id
	if completed and entry_id == &"bottle.open":
		if _can_open_bottle():
			_release.finish_opening()
			if WorldState.stage01.advance_to(&"scene_4_dialogue"):
				bottle_opening_completed.emit()
		else:
			_release.reset()
			_hud.show_notice("Algo impede você de abrir a garrafa agora.")
	elif not completed and entry_id in [&"bottle.open", &"bottle.choice"]:
		if is_instance_valid(_release):
			_release.reset()
		if _reason != "cancelled":
			_hud.show_notice("Algo impede você de abrir a garrafa agora.")


func _start_saci_conversation() -> void:
	if not can_present_saci():
		return
	_saci.global_position = (get_node("SpawnPoints/SaciBottleSpawn") as Marker2D).global_position
	if _conversation.start(_saci, _hud):
		_release.show_smoke(_saci.global_position)


func _try_saci_resume() -> void:
	if not WorldState.stage01.active or WorldState.stage01.phase != &"scene_4_dialogue" \
		or get_tree().current_scene != self or WorldState.scene_transition.is_transitioning \
		or _hud.mode != GameplayHUD.ModalMode.NONE or not can_present_saci():
		return
	_saci.global_position = (get_node("SpawnPoints/SaciBottleSpawn") as Marker2D).global_position
	_conversation.start(_saci, _hud, false)


func _on_whirlwind_requested(actor: SaciActor) -> void:
	_departure_attempted = true
	if _departure == null or not _departure.can_start(actor, _hud, self):
		_conversation.cancel()
		return
	_conversation.release_to_whirlwind()
	_departure.start(actor, _hud, self)


func _try_departure_resume() -> void:
	if _departure_attempted or _departure == null or not WorldState.stage01.active \
		or WorldState.stage01.phase != &"scene_5_whirlwind" \
		or get_tree().current_scene != self or WorldState.scene_transition.is_transitioning \
		or _hud.mode != GameplayHUD.ModalMode.NONE:
		return
	_departure_attempted = true
	_saci.global_position = (get_node("SpawnPoints/SaciBottleSpawn") as Marker2D).global_position
	_departure.start(_saci, _hud, self)


func _on_departure_finished(_completed: bool, _reason: String) -> void:
	_try_arrival.call_deferred()


func _on_transition_requested(traveler: Player, scene_path: String, spawn_name: StringName) -> void:
	if applied_story_state == &"house_chaos" and has_node("YSortRoot/ChaoticInteractions") \
		and scene_path.get_file() == "house_bedroom.tscn":
		_hud.start_dialogue(narrative, &"chaos.bed")
		return
	super._on_transition_requested(traveler, scene_path, spawn_name)


func _can_leave_chaotic_house() -> bool:
	if applied_story_state != &"house_chaos" or not has_node("YSortRoot/ChaoticInteractions"):
		return false
	var door: SceneDoor = $Transitions/FrontDoorToCity
	var next_phase: StringName = &"scene_7_street_hub" if WorldState.stage01.phase == &"scene_6_house_chaos" else &""
	return WorldState.scene_transition.can_open_map(self, door.target_scene, door.target_spawn, next_phase)


func _leave_chaotic_house() -> void:
	if not _can_leave_chaotic_house():
		_hud.show_notice("Não foi possível sair agora. A porta continua aqui; tente novamente.")
		return
	var door: SceneDoor = $Transitions/FrontDoorToCity
	var next_phase: StringName = &"scene_7_street_hub" if WorldState.stage01.phase == &"scene_6_house_chaos" else &""
	if WorldState.scene_transition.open_map(self, door.target_scene, door.target_spawn,
		next_phase, &"chaotic_house_exited"):
		AudioManager.play_sfx(&"door_open")
		AudioManager.set_ambience(&"city_wind")
