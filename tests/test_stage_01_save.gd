extends GutTest

const MENU: PackedScene = preload("res://ui/main_menu.tscn")
const CHECKPOINT: String = "user://test_stage_01_save.json"
const PREFS: String = "user://test_stage_01_save_preferences.cfg"

var _previous: Node
var _path: String
var _fade: float
var _active_slot: int


func before_each() -> void:
	_previous = get_tree().current_scene
	_path = WorldState.stage_save.file_path
	_fade = WorldState.scene_transition.fade_duration
	_active_slot = WorldState.stage_save.active_slot
	WorldState.stage_save.active_slot = 1
	WorldState.stage_save.file_path = CHECKPOINT
	WorldState.scene_transition.fade_duration = 0.05
	for slot: int in range(1, 4):
		WorldState.stage_save.clear(slot)
	WorldState.reset()


func after_each() -> void:
	if get_tree().paused:
		await _tap(KEY_ESCAPE)
	if WorldState.scene_transition.is_transitioning:
		await wait_for_signal(WorldState.scene_transition.transition_finished, 3.0)
	var current: Node = get_tree().current_scene
	get_tree().current_scene = _previous
	if is_instance_valid(current) and current != _previous:
		current.queue_free()
	WorldState.reset()
	for slot: int in range(1, 4):
		WorldState.stage_save.clear(slot)
	WorldState.stage_save.file_path = _path
	WorldState.stage_save.active_slot = _active_slot
	WorldState.scene_transition.fade_duration = _fade
	await wait_process_frames(2)


func test_round_trip_restores_inventory_journal_and_one_time_progress() -> void:
	_reach(&"scene_7_street_hub")
	var state: Stage01State = WorldState.stage01
	state.mark_tram_seen()
	state.paint_mural(&"bambu")
	state.read_mural_panel(3)
	state.unlock_clue(&"clue_crina_cavalo")
	state.mark_clue_read(&"clue_crina_cavalo")
	state.grant_quest_item(Stage01Save.ITEMS[&"fita_vermelha"], WorldState.inventory)
	WorldState.inventory.remove_item(&"fita_vermelha")
	WorldState.inventory.add_item(Stage01Save.ITEMS[&"peneira_cruz"], 2)
	WorldState.mark_pickup_collected(&"house_pickup")
	state.record_event(&"dialogue_effect:street.clue/choice:read/primary")
	var data: Dictionary = _snapshot(Stage01Save.CITY, ["house_pickup"])
	assert_eq(WorldState.stage_save.write_checkpoint(data), OK)
	WorldState.reset()
	assert_true(WorldState.restore_saved_game(WorldState.stage_save.read_checkpoint()))
	assert_eq(state.phase, &"scene_7_street_hub")
	assert_true(state.saci_empatico)
	assert_eq(state.muro_simbolo_escolhido, &"bambu")
	assert_true(state.viu_muro_ou_bonde)
	assert_eq(state.get_read_mural_panels(), [3])
	assert_eq(state.get_read_clues(), [&"clue_crina_cavalo"])
	assert_eq(state.get_unlocked_clues(), [&"clue_crina_cavalo"])
	assert_true(state.has_event(&"dialogue_effect:street.clue/choice:read/primary"))
	assert_true(state.is_quest_item_claimed(&"fita_vermelha"))
	assert_true(WorldState.is_pickup_collected(&"house_pickup"))
	assert_eq(WorldState.inventory.get_quantity(&"peneira_cruz"), 2)
	assert_false(WorldState.inventory.has_item(&"fita_vermelha"))


func test_bad_versions_paths_spawns_and_item_ids_leave_previous_file_intact() -> void:
	_reach(&"scene_2_sunset")
	var original: Dictionary = _snapshot(Stage01Save.CITY)
	assert_eq(WorldState.stage_save.write_checkpoint(original), OK)
	for change: Dictionary in [
		{"version": 2}, {"stage": 3}, {"scene": "res://tests/fixtures/inventory_mechanics_lab.tscn"},
		{"spawn": "../Player"}, {"inventory": {"foreign_item": 1}}, {"inventory": {"peneira": 1.25}},
		{"pickups": [12]}, {"story": {"phase": "scene_4_dialogue"}}
	]:
		var invalid: Dictionary = original.duplicate(true)
		invalid.merge(change, true)
		assert_eq(WorldState.stage_save.write_checkpoint(invalid), ERR_INVALID_DATA)
		assert_false(WorldState.stage_save.read_checkpoint().is_empty())
	assert_eq(WorldState.stage_save.read_checkpoint()["spawn"], "PlayerEntrySpawn")


func test_corrupt_save_leaves_new_game_available() -> void:
	var file: FileAccess = FileAccess.open(CHECKPOINT, FileAccess.WRITE)
	file.store_string("{incompleto")
	file.close()
	var menu: MainMenu = _mount_menu()
	await wait_process_frames(2)
	assert_false(menu.has_node("Main/Margin/Buttons/Continue"))
	assert_string_contains((menu.get_node("Hint") as Label).text, "inválido")
	assert_true(menu.request_new_game())
	await _wait_transition()
	assert_eq(WorldState.stage01.phase, &"book_intro")
	assert_false(FileAccess.file_exists(CHECKPOINT))


func test_new_game_writes_first_checkpoint_after_city_arrival_dialogue() -> void:
	var menu: MainMenu = _mount_menu()
	assert_true(menu.request_new_game())
	await _wait_transition()
	assert_false(FileAccess.file_exists(CHECKPOINT))
	await _tap(KEY_ESCAPE)
	await _wait_transition()
	var city: HouseLevel = get_tree().current_scene as HouseLevel
	assert_not_null(city)
	var hud: GameplayHUD = city.get_node("GameplayHUD") as GameplayHUD
	assert_eq(hud.mode, GameplayHUD.ModalMode.STORY)
	assert_false(FileAccess.file_exists(CHECKPOINT))
	for step: int in range(20):
		if not hud.dialogue_session.active:
			break
		hud.dialogue_session.reveal()
		hud.dialogue_session.advance()
	await wait_process_frames(2)
	var data: Dictionary = WorldState.stage_save.read_checkpoint()
	assert_eq(data.get("scene"), Stage01Save.CITY)
	assert_has(data.get("story", {}).get("events", []), "intro_city")


func test_keyboard_continue_and_new_game_confirmation_reset_flags() -> void:
	_reach(&"scene_2_sunset")
	WorldState.stage01.record_event(&"intro_city")
	WorldState.inventory.add_item(Stage01Save.ITEMS[&"gorro_saci"])
	assert_eq(WorldState.stage_save.write_checkpoint(_snapshot(Stage01Save.CITY)), OK)
	var menu: MainMenu = _mount_menu()
	await wait_process_frames(2)
	assert_false(menu.request_new_game())
	assert_eq(menu.page, MainMenu.Page.NEW_GAME_CONFIRM)
	await _tap(KEY_ESCAPE)
	await _tap(KEY_E)
	await wait_until(func() -> bool: return not menu._book_busy, 1.0)
	assert_eq(menu.page, MainMenu.Page.SLOTS)
	await _tap(KEY_E)
	await _wait_transition()
	var city: HouseLevel = get_tree().current_scene as HouseLevel
	assert_not_null(city)
	assert_eq(city.player.global_position, (city.get_node("SpawnPoints/PlayerEntrySpawn") as Marker2D).global_position)
	assert_true(WorldState.inventory.has_item(&"gorro_saci"))
	await _tap(KEY_ESCAPE)
	await _tap(KEY_UP)
	await _tap(KEY_E)
	assert_true(get_tree().paused)
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	await _wait_transition()
	var returned: MainMenu = get_tree().current_scene as MainMenu
	assert_not_null(returned)
	assert_false(returned.request_new_game())
	assert_eq(returned.page, MainMenu.Page.NEW_GAME_CONFIRM)
	assert_true(returned.request_new_game(true))
	await _wait_transition()
	assert_eq(WorldState.stage01.phase, &"book_intro")
	assert_true(WorldState.inventory.get_items().is_empty())
	assert_true(WorldState.stage01.get_seen_events().is_empty())
	assert_false(FileAccess.file_exists(CHECKPOINT))


func test_three_slots_choose_resume_and_replace_only_selected_journey() -> void:
	_reach(&"scene_2_sunset")
	WorldState.stage01.record_event(&"intro_city")
	for slot: int in range(1, 4):
		assert_eq(WorldState.stage_save.write_checkpoint(_snapshot(Stage01Save.CITY,
			["pickup_%d" % slot]), slot), OK)

	var menu: MainMenu = _mount_menu()
	await _tap(KEY_E)
	await wait_until(func() -> bool: return not menu._book_busy, 1.0)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	await _wait_transition()
	assert_eq(WorldState.stage_save.active_slot, 3)
	assert_true(WorldState.is_pickup_collected(&"pickup_3"))
	assert_false(WorldState.is_pickup_collected(&"pickup_1"))
	await _tap(KEY_ESCAPE)
	await _tap(KEY_UP)
	await _tap(KEY_ENTER)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	await _wait_transition()

	menu = get_tree().current_scene as MainMenu
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	await wait_until(func() -> bool: return not menu._book_busy, 1.0)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	assert_true(menu._art.confirm_replace)
	await _tap(KEY_ENTER)
	assert_false(menu._art.confirm_replace)
	assert_eq(WorldState.stage_save.read_checkpoint(2).get("pickups"), ["pickup_2"])
	await _tap(KEY_ENTER)
	await _tap(KEY_RIGHT)
	await _tap(KEY_ENTER)
	await _wait_transition()
	assert_eq(WorldState.stage_save.active_slot, 2)
	assert_eq(WorldState.stage_save.read_checkpoint(2).get("scene"), Stage01Save.INTRO)
	assert_eq(WorldState.stage_save.read_checkpoint(1).get("pickups"), ["pickup_1"])
	assert_eq(WorldState.stage_save.read_checkpoint(3).get("pickups"), ["pickup_3"])


func test_continue_finds_slot_two_without_slot_one_and_reopens_intro() -> void:
	WorldState.start_new_game()
	assert_eq(WorldState.stage_save.write_checkpoint(_snapshot(Stage01Save.INTRO), 2), OK)
	var menu: MainMenu = _mount_menu()
	await _tap(KEY_ENTER)
	await wait_until(func() -> bool: return not menu._book_busy, 1.0)
	assert_eq(menu.page, MainMenu.Page.SLOTS)
	assert_eq(menu._art.selected_slot, 2)
	await _tap(KEY_UP)
	await _tap(KEY_ENTER)
	assert_false(WorldState.scene_transition.is_transitioning)
	assert_string_contains(menu._art.message, "não tem uma jornada")
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	await _wait_transition()
	assert_eq(get_tree().current_scene.scene_file_path, Stage01Save.INTRO)
	assert_eq(WorldState.stage_save.active_slot, 2)
	assert_true(WorldState.stage_save.read_checkpoint(1).is_empty())


func test_pause_follows_inventory_and_dialogue_and_shares_options() -> void:
	_reach(&"scene_7_street_hub")
	WorldState.stage01.record_event(&"intro_street_hub")
	WorldState.checkpoints_enabled = true
	var city: HouseLevel = _mount(Stage01Save.CITY) as HouseLevel
	await wait_process_frames(2)
	var hud: GameplayHUD = city.get_node("GameplayHUD") as GameplayHUD
	hud.show_notice("Teste de prioridade")
	await _tap(KEY_ESCAPE)
	assert_false(get_tree().paused)
	assert_eq(hud.mode, GameplayHUD.ModalMode.NONE)
	await _tap(KEY_TAB)
	assert_eq(hud.mode, GameplayHUD.ModalMode.INVENTORY)
	await _tap(KEY_ESCAPE)
	assert_false(get_tree().paused)
	assert_eq(hud.mode, GameplayHUD.ModalMode.NONE)
	await _tap(KEY_ESCAPE)
	assert_true(get_tree().paused)
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	assert_true(get_tree().paused)
	assert_not_null(WorldState.get_node_or_null("StagePause/PauseScreen/MainMenu/Options"))
	await _tap(KEY_ESCAPE)
	assert_true(get_tree().paused)
	await _tap(KEY_ESCAPE)
	assert_false(get_tree().paused)
	assert_true(city.player.movement_enabled)


func test_modal_defers_checkpoint_until_the_player_finishes_interaction() -> void:
	_reach(&"scene_6_house_chaos")
	WorldState.stage01.record_event(&"intro_house_chaos")
	WorldState.checkpoints_enabled = true
	var house: HouseLevel = _mount(Stage01Save.HOUSE) as HouseLevel
	var hud: GameplayHUD = house.get_node("GameplayHUD") as GameplayHUD
	hud.show_notice("Ainda há texto")
	WorldState.inventory.add_item(Stage01Save.ITEMS[&"garrafa_vazia"])
	await wait_process_frames(3)
	assert_false(FileAccess.file_exists(CHECKPOINT))
	await _tap(KEY_ESCAPE)
	var data: Dictionary = WorldState.stage_save.read_checkpoint()
	assert_eq(data.get("spawn"), "PlayerWakeUpSpawn")
	assert_eq((data.get("inventory", {}) as Dictionary).get("garrafa_vazia"), 1.0)


func test_interrupted_battle_resumes_before_reservations() -> void:
	_reach(&"scene_8_climax")
	WorldState.inventory.add_item(Stage01Save.ITEMS[&"peneira_cruz"])
	WorldState.inventory.add_item(Stage01Save.ITEMS[&"garrafa_vazia"])
	WorldState.checkpoints_enabled = true
	assert_eq(WorldState.checkpoint_before_battle(), OK)
	var battle: SaciBattleEntry = _mount(Stage01Save.BATTLE) as SaciBattleEntry
	await wait_process_frames(2)
	battle.controller.acknowledge_opening()
	assert_true(battle.controller.submit_action(&"sieve"))
	assert_true(battle.controller.get_reservations().has(&"peneira_cruz"))
	await wait_process_frames(2)
	var saved: Dictionary = WorldState.stage_save.read_checkpoint()
	assert_eq(saved.get("scene"), Stage01Save.CLIMAX)
	assert_eq(saved.get("spawn"), "FromBattle")
	assert_true(WorldState.restore_saved_game(saved))
	assert_true(WorldState.inventory.has_item(&"peneira_cruz"))
	assert_true(WorldState.inventory.has_item(&"garrafa_vazia"))
	assert_eq(WorldState.stage01.final_outcome, WorldStateLogic.Outcome.UNDECIDED)


func test_epilogue_receipt_and_completed_outcome_survive_reload_without_reapplying_morality() -> void:
	_reach(&"scene_8_climax")
	WorldState.inventory.add_item(Stage01Save.ITEMS[&"peneira_cruz"])
	WorldState.inventory.add_item(Stage01Save.ITEMS[&"garrafa_vazia"])
	var state: Stage01State = WorldState.stage01
	assert_true(state.resolve_ending(WorldStateLogic.Outcome.CAPTURE, WorldState.inventory,
		0, false, {&"peneira_cruz": 1, &"garrafa_vazia": 1}))
	state.record_event(Stage01EndingScript.receipt(&"capture.bottle"))
	assert_eq(WorldState.stage_save.write_checkpoint(_snapshot(Stage01Save.EPILOGUE)), OK)
	WorldState.reset()
	watch_signals(WorldState)
	assert_true(WorldState.restore_saved_game(WorldState.stage_save.read_checkpoint()))
	assert_signal_not_emitted(WorldState, &"entity_outcome_changed")
	assert_eq(Stage01EndingScript.create(state).entries[0].id, &"capture.epilogue")
	assert_eq(WorldState.nature_balance, -1)
	assert_false(WorldState.inventory.has_item(&"garrafa_vazia"))
	state.record_event(Stage01EndingScript.receipt(&"capture.epilogue"))
	assert_true(Stage01EndingScript.complete(state))
	assert_eq(WorldState.stage_save.write_checkpoint(_snapshot(Stage01Save.EPILOGUE)), OK)
	assert_true(WorldState.restore_saved_game(WorldState.stage_save.read_checkpoint()))
	assert_eq(state.phase, &"completed")
	assert_eq(WorldState.nature_balance, -1)
	assert_false(WorldState.register_entity_outcome(&"saci", WorldStateLogic.Outcome.CAPTURE))


func test_epilogue_autosaves_after_a_confirmed_entry_before_the_next_one_finishes() -> void:
	_reach(&"scene_8_climax")
	WorldState.inventory.add_item(Stage01Save.ITEMS[&"peneira_cruz"])
	WorldState.inventory.add_item(Stage01Save.ITEMS[&"garrafa_vazia"])
	assert_true(WorldState.stage01.resolve_ending(WorldStateLogic.Outcome.CAPTURE, WorldState.inventory))
	WorldState.checkpoints_enabled = true
	var epilogue: SaciEpilogue = _mount(Stage01Save.EPILOGUE) as SaciEpilogue
	await wait_process_frames(2)
	var hud: GameplayHUD = epilogue.get_node("GameplayHUD") as GameplayHUD
	var session: DialogueSession = hud.dialogue_session
	assert_eq(session.entry.id, &"capture.bottle")
	for step: int in range(20):
		if session.entry.id != &"capture.bottle":
			break
		session.reveal()
		session.advance()
	await wait_process_frames(2)
	assert_eq(session.entry.id, &"capture.epilogue")
	var data: Dictionary = WorldState.stage_save.read_checkpoint()
	assert_false(data.is_empty())
	assert_has(data.get("story", {}).get("events", []), "ending_read:capture.bottle")
	assert_false("ending_read:capture.epilogue" in data.get("story", {}).get("events", []))
	assert_eq(WorldState.nature_balance, -1)


func test_confirmed_c_can_continue_in_city_with_tools_and_clues() -> void:
	_reach(&"scene_8_climax")
	var state: Stage01State = WorldState.stage01
	state.unlock_clue(&"clue_bambu_rachado")
	state.mark_clue_read(&"clue_bambu_rachado")
	WorldState.inventory.add_item(Stage01Save.ITEMS[&"garrafa_vazia"])
	WorldState.inventory.add_item(Stage01Save.ITEMS[&"fita_vermelha"])
	var battle: SaciBattleEntry = _mount(Stage01Save.BATTLE) as SaciBattleEntry
	await wait_process_frames(2)
	var fight: SaciCombatController = battle.controller
	fight.acknowledge_opening()
	for step: int in range(3):
		assert_true(fight.submit_action(&"confront"))
		fight.acknowledge_action()
		fight.acknowledge_response()
	assert_true(fight.confirm_resolution())
	var hud: GameplayHUD = battle.get_node("GameplayHUD") as GameplayHUD
	hud.dialogue_session.abort("test_confirmed_c")
	battle.call("_show_finished", "Voltar à investigação")
	WorldState.checkpoints_enabled = true
	await wait_process_frames(2)
	var data: Dictionary = WorldState.stage_save.read_checkpoint()
	assert_eq(data.get("scene"), Stage01Save.CITY)
	assert_eq(data.get("spawn"), "FromClimax")
	assert_true(WorldState.restore_saved_game(data))
	assert_eq(state.phase, &"incomplete_recovery")
	assert_true(state.has_event(&"incomplete_attempt:1"))
	assert_eq(state.pistas_saci_lidas, 1)
	assert_true(WorldState.inventory.has_item(&"garrafa_vazia"))
	assert_true(WorldState.inventory.has_item(&"fita_vermelha"))
	assert_eq(WorldState.nature_balance, 0)


func _reach(phase: StringName) -> void:
	var state: Stage01State = WorldState.stage01
	state.begin()
	while state.phase != phase:
		assert_true(state.advance_to(Stage01State.NEXT_PHASES[state.phase]))
		if state.phase == &"scene_4_dialogue":
			state.mark_empathy()


func _snapshot(path: String, pickups: Array[String] = []) -> Dictionary:
	return Stage01Save.make_checkpoint(WorldState.stage01, WorldState.inventory, pickups, path)


func _mount_menu() -> MainMenu:
	var menu: MainMenu = MENU.instantiate() as MainMenu
	menu.preferences_path = PREFS
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	return menu


func _mount(path: String) -> Node:
	var scene: Node = (load(path) as PackedScene).instantiate()
	get_tree().root.add_child(scene)
	get_tree().current_scene = scene
	return scene


func _wait_transition() -> void:
	if WorldState.scene_transition.is_transitioning:
		await wait_for_signal(WorldState.scene_transition.transition_finished, 3.0)


func _tap(key: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	await wait_process_frames(1)
	var release: InputEventKey = event.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	await wait_process_frames(1)
