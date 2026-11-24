extends GutTest
## Fluxo de produção com os PNGs reais, interação por E e marcador físico da casa.

const HOUSE: PackedScene = preload("res://stages/stage_01_saci/house_interior.tscn")

var _previous: Node
var _house: HouseInvestigation
var _hud: GameplayHUD
var _actor: SaciActor
var _director: SaciConversation
var _reduced: bool


func before_each() -> void:
	_previous = get_tree().current_scene
	_reduced = AudioManager.preferences.reduced_effects
	WorldState.start_new_game()
	WorldState.stage01.advance_to(&"scene_2_sunset")
	WorldState.stage01.advance_to(&"scene_3_house_clean")
	WorldState.stage01.record_event(&"intro_house_clean")
	_load_house()
	await wait_physics_frames(3)


func after_each() -> void:
	get_tree().current_scene = _previous
	if is_instance_valid(_house):
		_house.free()
	WorldState.reset()
	AudioManager.preferences.reduced_effects = _reduced
	AudioManager.refresh_preferences()
	await wait_process_frames(2)


func test_curious_story_with_real_assets() -> void:
	await _route(&"curious", &"story")


func test_curious_plans_with_real_assets() -> void:
	await _route(&"curious", &"plans")


func test_identity_story_with_real_assets() -> void:
	await _route(&"identity", &"story")


func test_identity_plans_with_real_assets() -> void:
	await _route(&"identity", &"plans")


func test_empathy_story_with_real_assets() -> void:
	await _route(&"empathy", &"story")


func test_empathy_plans_with_real_assets_and_reduced_effects() -> void:
	AudioManager.preferences.reduced_effects = true
	await _route(&"empathy", &"plans")


func test_bottle_conversation_departure_and_wake_restore_playable_exploration() -> void:
	await _route(&"empathy", &"story")
	var departure: SaciDeparture = _house.get_node("SaciDeparture") as SaciDeparture
	departure.request_skip()
	await wait_until(func() -> bool: return not departure.running, 6.0)
	await wait_process_frames(2)
	assert_eq(_hud.dialogue_session.entry.id, &"chaos.arrival")
	assert_false(_house.player.movement_enabled)
	for index: int in range(12):
		if not _hud.dialogue_session.active:
			break
		_hud.dialogue_session.reveal()
		_hud.dialogue_session.advance()
	await wait_process_frames(2)
	assert_true(WorldState.stage01.has_event(&"intro_house_chaos"))
	assert_eq(WorldState.stage01.phase,&"scene_6_house_chaos")
	assert_true(WorldState.stage01.saci_empatico)
	assert_true(WorldState.stage01.has_event(&"whirlwind_departed"))
	assert_true(_house.player.movement_enabled)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	assert_false(WorldState.scene_transition.has_presentation())
	assert_false(WorldState.inventory.has_item(&"garrafa_vazia"))


func test_blocked_or_outside_marker_prevents_irreversible_opening() -> void:
	var marker: Marker2D = _house.get_node("SpawnPoints/SaciBottleSpawn") as Marker2D
	marker.position = Vector2(480,336)
	assert_false(_house.can_present_saci())
	marker.position = Vector2(-2000,-2000)
	assert_false(_house.can_present_saci())
	await _approach_bottle()
	await _until(&"bottle.choice", true)
	await _tap(KEY_E)
	assert_false(WorldState.stage01.garrafa_aberta)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NOTICE)
	assert_eq(_actor.form, &"hidden")
	assert_false(WorldState.scene_transition.has_presentation())


func test_preflight_rechecks_art_at_pop_and_allows_a_later_retry() -> void:
	await _open_to_pop()
	var visuals: SaciVisuals = _actor.visuals
	_actor.visuals = SaciVisuals.new()
	await _until(&"bottle.open", true)
	await _tap(KEY_E)
	assert_false(WorldState.stage01.garrafa_aberta)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NOTICE)
	assert_false(_director.running)
	_actor.visuals = visuals
	await _tap(KEY_E)
	assert_true(_house.player.movement_enabled)
	await _open_to_pop()
	await _until(&"saci.greeting", true)
	assert_true(WorldState.stage01.garrafa_aberta)
	assert_eq(_actor.form, &"whirlwind")


func test_reload_scene_four_resumes_one_actor_and_preserves_empathy() -> void:
	await _open_to_pop()
	await _until(&"saci.greeting", true)
	assert_true(_hud.dialogue_session.choose(&"empathy"))
	get_tree().current_scene = _previous
	_house.free()
	_load_house()
	await wait_physics_frames(3)
	await _until(&"saci.greeting", true)
	assert_true(WorldState.stage01.saci_empatico)
	assert_eq(_house.find_children("*", "SaciActor", true, false).size(), 1)
	assert_eq(_actor.form, &"whirlwind")
	assert_eq(_actor.global_position, Vector2(496,416))
	assert_false(_house.player.movement_enabled)
	assert_false(WorldState.inventory.has_item(&"garrafa_vazia"))


func test_reset_restores_wax_and_cleans_smoke_actor_and_input() -> void:
	await _open_to_pop()
	await _until(&"saci.greeting", true)
	WorldState.reset()
	await wait_process_frames(3)
	assert_false(_director.running)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_true(_house.player.movement_enabled)
	assert_false(WorldState.scene_transition.has_presentation())
	assert_eq(_actor.form, &"hidden")
	var wax: Polygon2D = _house.get_node("YSortRoot/State_Organized/ClosedBottle/RedWax") as Polygon2D
	assert_true(wax.is_visible_in_tree())
	assert_eq(wax.modulate.a, 1.0)
	assert_eq(_house.get_node("BottleReleaseEffect").get_child_count(), 0)


func test_default_conversation_uses_official_form_and_preserves_source() -> void:
	assert_true(_director.get_validation_errors(_actor, _hud).is_empty())
	assert_true(_actor.visuals.get_missing_conversation_clips().is_empty())
	var catalog: Stage01Narrative = SaciConversationScript.create()
	assert_true(catalog.find_entry(&"saci.appears").text.contains("redemoinho"))
	assert_false(catalog.find_entry(&"saci.appears").text.contains("Uma perna só pousa"))
	assert_true(SaciConversationScript.SOURCE.find_entry(&"saci.appears").text.contains("Uma perna só pousa"))
	assert_eq((_house.get_node("SpawnPoints/SaciBottleSpawn") as Marker2D).position, Vector2(496,416))
	assert_true(_house.can_present_saci())


func _route(first: StringName, second: StringName) -> void:
	watch_signals(_house)
	watch_signals(_director)
	await _open_to_pop()
	assert_false(WorldState.stage01.garrafa_aberta)
	await _until(&"saci.greeting", true)
	assert_signal_emit_count(_house, &"bottle_opening_completed", 1)
	assert_eq(_actor.form, &"whirlwind")
	assert_eq(_actor.action, &"idle")
	assert_eq(_actor.sprite.offset, Vector2(0,-40))
	assert_eq(_actor.sprite.scale, Vector2.ONE)
	assert_eq(_actor.sprite.modulate.a, 1.0)
	assert_eq(_actor.collision_layer, 0)
	assert_eq(_house.find_children("*", "SaciActor", true, false).size(), 1)
	await _tap(KEY_ESCAPE)
	await _tap(KEY_TAB)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.STORY)
	assert_true(_hud.dialogue_session.choose(first))
	await _until(&"saci.common", true)
	assert_true(_hud.dialogue_session.choose(second))
	await _until(&"saci.farewell", true)
	assert_eq(WorldState.stage01.phase, &"scene_4_dialogue")
	assert_false(_house.player.movement_enabled)
	await _tap(KEY_E)
	await wait_process_frames(4)
	assert_eq(WorldState.stage01.phase, &"scene_5_whirlwind")
	assert_eq(WorldState.stage01.saci_empatico, first == &"empathy")
	assert_true(WorldState.stage01.has_event(&"saci_conversation_completed"))
	assert_signal_emit_count(_director, &"whirlwind_requested", 1)
	assert_false(_house.player.movement_enabled)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.SEQUENCE)
	assert_false(_director.start(_actor, _hud))
	assert_false(WorldState.inventory.has_item(&"garrafa_vazia"))
	assert_true((_house.get_node("YSortRoot/State_Organized/ClosedBottle/Shelf") as Sprite2D).is_visible_in_tree())
	assert_false((_house.get_node("YSortRoot/State_Organized/ClosedBottle/Sprite2D") as Sprite2D).visible)
	assert_false(WorldState.stage01.has_event(&"whirlwind_departed"))
	assert_true(WorldState.scene_transition.has_presentation())
	assert_true((_house.get_node("SaciDeparture") as SaciDeparture).running)
	assert_false(_director.waiting_for_whirlwind)


func _load_house() -> void:
	_house = HOUSE.instantiate() as HouseInvestigation
	get_tree().root.add_child(_house)
	get_tree().current_scene = _house
	_hud = _house.get_node("GameplayHUD") as GameplayHUD
	_actor = _house.get_node("YSortRoot/Saci") as SaciActor
	_director = _house.get_node("SaciConversation") as SaciConversation


func _approach_bottle() -> void:
	_house.player.position = Vector2(560,394)
	_house.player.facing_direction = Vector2.UP
	_house.player.call("_update_presentation", Vector2.ZERO)
	await wait_physics_frames(3)
	await _tap(KEY_E)


func _open_to_pop() -> void:
	await _approach_bottle()
	await _until(&"bottle.choice", true)
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id, &"bottle.open")


func _until(id: StringName, reveal: bool = false) -> void:
	for index: int in range(100):
		var session: DialogueSession = _hud.dialogue_session
		if session != null and session.active and session.entry.id == id:
			if reveal:
				for page: int in range(session.pages.size()):
					session.reveal()
					if session.page_index == session.pages.size() - 1:
						break
					session.advance()
			await wait_process_frames(2)
			return
		if session != null and session.active:
			await _tap(KEY_E)
		else:
			await wait_process_frames(2)
	assert_true(false, "Não alcançou " + String(id))


func _tap(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await wait_process_frames(2)
	event = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	Input.parse_input_event(event)
	await wait_process_frames(2)
