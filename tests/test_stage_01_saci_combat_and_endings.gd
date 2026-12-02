extends GutTest
## Contrato da Task 2.20: regras puras e tela real pelo teclado.

const SCREEN: PackedScene = preload("res://stages/stage_01_saci/saci_turn_combat.tscn")
const ITEM_ROOT: String = "res://core/inventory/items/stage_01/"
var stage: Stage01State
var bag: InventorySystem
var fight: SaciCombatController
var _previous: Node
var _screen: SaciBattleEntry
var _fade: float
var _reduced: bool
var _audio_context: String


func before_each() -> void:
	stage = Stage01State.new()
	bag = InventorySystem.new()
	_begin(stage)
	fight = SaciCombatController.new(stage,bag)
	_previous = get_tree().current_scene
	_fade = WorldState.scene_transition.fade_duration
	_reduced = AudioManager.preferences.reduced_effects
	_audio_context = AudioManager.scene_context
	WorldState.scene_transition.fade_duration = 0.05
	AudioManager.preferences.reduced_effects = false


func after_each() -> void:
	get_tree().paused = false
	if WorldState.scene_transition.is_transitioning:
		await wait_for_signal(WorldState.scene_transition.transition_finished,3)
	if get_tree().current_scene != _previous:
		var current: Node = get_tree().current_scene
		get_tree().current_scene = _previous
		if is_instance_valid(current):
			current.free()
	WorldState.reset()
	WorldState.scene_transition.fade_duration = _fade
	AudioManager.preferences.reduced_effects = _reduced
	AudioManager.set_scene_context(_audio_context)
	AudioManager.refresh_preferences()
	await wait_process_frames(2)


func test_opening_and_turn_gates_reject_unknown_or_duplicate_inputs() -> void:
	assert_false(fight.submit_action(&"joke"))
	assert_true(fight.acknowledge_opening())
	assert_false(fight.acknowledge_opening())
	assert_false(fight.submit_action(&"fake"))
	assert_true(fight.submit_action(&"joke"))
	assert_eq(fight.calm,25)
	assert_false(fight.submit_action(&"joke"))
	assert_true(fight.acknowledge_action())
	assert_false(fight.submit_action(&"play"))
	assert_true(fight.acknowledge_response())
	assert_eq(fight.phase,SaciCombatController.Phase.PLAYER_TURN)


func test_gain_values_and_ceiling_come_from_encounter_resource() -> void:
	var config: SaciEncounterData = SaciCombatController.DEFAULT_DATA.duplicate() as SaciEncounterData
	config.joke_gain = 80
	config.play_gain = 80
	fight = SaciCombatController.new(stage,bag,config)
	_open()
	_turn(&"joke")
	assert_eq(fight.calm,80)
	_turn(&"play")
	assert_eq(fight.calm,100)
	assert_eq(SaciCombatController.DEFAULT_DATA.joke_gain,25)


func test_each_friendship_gain_is_unique_and_does_not_farm_calm() -> void:
	_read(stage)
	_add(bag,"cachimbo_fumo")
	_open()
	for id: StringName in [&"joke",&"play",&"origin",&"praise",&"pipe"]:
		_turn(id)
		var before: int = fight.calm
		_turn(id)
		assert_eq(fight.calm,before)
	assert_eq(fight.calm,100)
	assert_eq(bag.get_quantity(&"cachimbo_fumo"),1)


func test_painted_mural_increases_praise_without_changing_source_data() -> void:
	var painted: Stage01State = Stage01State.new()
	_begin(painted,false)
	painted.paint_mural(&"bambu")
	painted.advance_to(&"scene_8_climax")
	fight = SaciCombatController.new(painted,bag)
	_open()
	_turn(&"praise")
	assert_eq(fight.calm,25)
	fight = SaciCombatController.new(stage,bag)
	_open()
	_turn(&"praise")
	assert_eq(fight.calm,15)


func test_origin_needs_three_read_base_clues_and_cannot_use_unlocks_alone() -> void:
	for clue: StringName in Stage01State.BASE_CLUES.slice(0,3):
		stage.unlock_clue(clue)
	_open()
	_turn(&"origin")
	assert_eq(fight.calm,0)
	assert_true(fight.message.is_empty()) # Agora está no próximo turno, sem texto velho.
	_read(stage)
	_turn(&"origin")
	assert_eq(fight.calm,35)


func test_hat_sets_calm_to_100_without_bypassing_pipe_and_three_clues() -> void:
	_add(bag,"gorro_saci")
	_open()
	_turn(&"return_hat")
	assert_eq(fight.calm,100)
	assert_false(fight.unavailable_reason(&"spare").is_empty())
	_turn(&"spare")
	assert_eq(fight.result,SaciCombatController.Result.NONE)
	assert_eq(stage.final_outcome,WorldStateLogic.Outcome.UNDECIDED)
	assert_eq(bag.get_quantity(&"gorro_saci"),1)


func test_capture_three_stages_need_no_hat_and_consume_only_on_final_confirmation() -> void:
	_capture_items()
	_open()
	_turn(&"sieve")
	assert_eq(fight.capture_stage,1)
	assert_eq(fight.get_reservations(),{&"peneira_cruz":1})
	_turn(&"confront")
	assert_eq(fight.capture_stage,2)
	_turn(&"bottle")
	assert_eq(fight.capture_stage,3)
	assert_eq(fight.phase,SaciCombatController.Phase.RESOLUTION)
	assert_eq(bag.get_quantity(&"peneira_cruz"),1)
	assert_eq(bag.get_quantity(&"garrafa_vazia"),1)
	assert_true(fight.confirm_resolution())
	assert_eq(stage.phase,&"epilogue_capture")
	assert_eq(stage.final_outcome,WorldStateLogic.Outcome.CAPTURE)
	assert_false(bag.has_item(&"peneira_cruz"))
	assert_false(bag.has_item(&"garrafa_vazia"))
	assert_true(fight.get_reservations().is_empty())
	assert_false(fight.confirm_resolution())


func test_showing_hat_is_alternative_second_stage_and_never_consumes_hat_in_capture() -> void:
	_capture_items()
	_add(bag,"gorro_saci")
	_open()
	_turn(&"sieve")
	_turn(&"show_hat")
	assert_eq(fight.capture_stage,2)
	_turn(&"bottle")
	assert_true(fight.confirm_resolution())
	assert_true(bag.has_item(&"gorro_saci"))


func test_bottle_out_of_order_and_missing_sieve_do_not_spend_or_advance() -> void:
	_capture_items()
	_open()
	assert_true(fight.submit_action(&"bottle"))
	assert_false(fight.message.is_empty())
	assert_eq(fight.capture_stage,0)
	assert_true(bag.has_item(&"garrafa_vazia"))
	fight.acknowledge_action()
	fight.acknowledge_response()
	bag.remove_item(&"peneira_cruz")
	_turn(&"sieve")
	assert_eq(fight.capture_stage,0)
	assert_true(fight.get_reservations().is_empty())


func test_repeated_sieve_or_hold_cannot_skip_capture_stages() -> void:
	_capture_items()
	_open()
	_turn(&"sieve")
	_turn(&"sieve")
	assert_eq(fight.capture_stage,1)
	_turn(&"confront")
	_turn(&"confront")
	assert_eq(fight.capture_stage,2)
	assert_eq(fight.result,SaciCombatController.Result.NONE)


func test_switching_to_friendship_releases_capture_and_requires_capture_to_start_again() -> void:
	_capture_items()
	_add(bag,"cachimbo_fumo")
	_open()
	_turn(&"sieve")
	_turn(&"confront")
	assert_true(fight.submit_action(&"pipe"))
	assert_eq(fight.capture_stage,0)
	assert_false(fight.get_reservations().has(&"peneira_cruz"))
	assert_eq(fight.text_ids[0],&"friendship.lower_tools")
	assert_eq(fight.get_reservations(),{&"cachimbo_fumo":1})
	assert_eq(bag.get_quantity(&"peneira_cruz"),1)
	fight.acknowledge_action()
	fight.acknowledge_response()
	_turn(&"bottle")
	assert_eq(fight.capture_stage,0)


func test_friendship_requires_100_calm_even_with_three_clues_and_pipe() -> void:
	_read(stage)
	_add(bag,"cachimbo_fumo")
	_open()
	_turn(&"pipe")
	assert_eq(fight.calm,40)
	_turn(&"spare")
	assert_eq(fight.result,SaciCombatController.Result.NONE)
	assert_eq(stage.phase,&"scene_8_climax")


func test_friendship_commits_only_offered_objects_and_preserves_capture_tools() -> void:
	_read(stage)
	_capture_items()
	_add(bag,"cachimbo_fumo")
	_add(bag,"gorro_saci")
	_open()
	_turn(&"pipe")
	_turn(&"return_hat")
	_turn(&"spare")
	assert_true(bag.has_item(&"cachimbo_fumo"))
	assert_true(bag.has_item(&"gorro_saci"))
	assert_true(fight.confirm_resolution())
	assert_eq(stage.phase,&"epilogue_friendship")
	assert_false(bag.has_item(&"cachimbo_fumo"))
	assert_false(bag.has_item(&"gorro_saci"))
	assert_true(bag.has_item(&"peneira_cruz"))
	assert_true(bag.has_item(&"garrafa_vazia"))


func test_friendship_can_keep_pipe_when_calmed_by_conversation_only() -> void:
	_read(stage)
	_add(bag,"cachimbo_fumo")
	_open()
	for action: StringName in [&"joke",&"play",&"origin",&"praise",&"spare"]:
		_turn(action)
	assert_true(fight.confirm_resolution())
	assert_true(bag.has_item(&"cachimbo_fumo"))


func test_cancel_capture_confirmation_returns_to_stage_two_without_consumption() -> void:
	_capture_ready()
	assert_true(fight.cancel_resolution())
	assert_eq(fight.capture_stage,2)
	assert_eq(fight.phase,SaciCombatController.Phase.PLAYER_TURN)
	assert_false(fight.get_reservations().has(&"garrafa_vazia"))
	assert_true(bag.has_item(&"garrafa_vazia"))
	_turn(&"bottle")
	assert_true(fight.confirm_resolution())


func test_changed_inventory_rejects_resolution_without_consuming_remaining_tools() -> void:
	_capture_ready()
	bag.remove_item(&"garrafa_vazia")
	assert_false(fight.confirm_resolution())
	assert_eq(stage.phase,&"scene_8_climax")
	assert_true(bag.has_item(&"peneira_cruz"))
	assert_true(fight.retreat())
	assert_true(fight.get_reservations().is_empty())


func test_retreat_releases_all_offers_without_adding_duplicate_items() -> void:
	_add(bag,"cachimbo_fumo")
	_add(bag,"gorro_saci")
	_open()
	_turn(&"pipe")
	_turn(&"return_hat")
	assert_true(fight.retreat())
	assert_eq(bag.get_quantity(&"cachimbo_fumo"),1)
	assert_eq(bag.get_quantity(&"gorro_saci"),1)
	assert_true(fight.get_reservations().is_empty())
	assert_false(fight.retreat())
	assert_eq(stage.final_outcome,WorldStateLogic.Outcome.UNDECIDED)


func test_three_turns_without_progress_and_without_routes_lead_to_incomplete() -> void:
	_open()
	for index: int in range(3):
		_turn(&"confront")
	assert_eq(fight.idle_turns,3)
	assert_eq(fight.result,SaciCombatController.Result.INCOMPLETE)
	assert_eq(fight.phase,SaciCombatController.Phase.RESOLUTION)
	assert_true(fight.confirm_resolution())
	assert_eq(stage.phase,&"incomplete_recovery")
	assert_eq(stage.final_outcome,WorldStateLogic.Outcome.UNDECIDED)


func test_real_progress_resets_idle_counter_but_repeated_joke_does_not() -> void:
	_open()
	_turn(&"confront")
	_turn(&"confront")
	assert_eq(fight.idle_turns,2)
	_turn(&"joke")
	assert_eq(fight.idle_turns,0)
	_turn(&"joke")
	assert_eq(fight.idle_turns,1)


func test_either_preparation_prevents_forced_incomplete_after_three_idle_turns() -> void:
	for friendship: bool in [false,true]:
		bag.clear()
		fight = SaciCombatController.new(stage,bag)
		if friendship:
			_add(bag,"cachimbo_fumo")
			_read(stage)
		else:
			_capture_items()
		_open()
		for index: int in range(5):
			_turn(&"confront")
		assert_eq(fight.phase,SaciCombatController.Phase.PLAYER_TURN)
		assert_eq(fight.result,SaciCombatController.Result.NONE)


func test_trick_shuffle_lasts_one_turn_and_preserves_action_ids() -> void:
	_capture_items()
	_open()
	_turn(&"joke")
	assert_true(fight.shuffled)
	assert_eq(fight.get_main_actions(),[&"confront",&"act",&"items",&"retreat"])
	_turn(&"play")
	assert_false(fight.shuffled)
	assert_eq(fight.get_main_actions(),SaciCombatController.MAIN_ACTIONS)


func test_consumption_is_atomic_to_observers_and_reentry_cannot_resolve_twice() -> void:
	_capture_ready()
	var observations: Array[bool] = []
	bag.item_removed.connect(func(_id: StringName) -> void:
		observations.append(not bag.has_item(&"peneira_cruz") and not bag.has_item(&"garrafa_vazia"))
		assert_false(fight.confirm_resolution())
		assert_eq(stage.phase,&"epilogue_capture")
	)
	var outcomes: Array[int] = []
	stage.ending_resolved.connect(func(_result: WorldStateLogic.Outcome) -> void: outcomes.append(1))
	assert_true(fight.confirm_resolution())
	assert_eq(observations,[true,true])
	assert_eq(outcomes.size(),1)


func test_invalid_batch_consumption_keeps_every_quantity_intact() -> void:
	_add(bag,"peneira_cruz")
	assert_false(bag.consume_items({&"peneira_cruz":1,&"garrafa_vazia":1}))
	assert_eq(bag.get_quantity(&"peneira_cruz"),1)
	assert_false(bag.consume_items({&"peneira_cruz":0}))


func test_dialogue_factory_preserves_source_texts_indices_and_terminates_only_local_chain() -> void:
	var ids: Array[StringName] = [&"friendship.origin",&"friendship.remembered"]
	var copy: Stage01Narrative = SaciBattleScript.create(fight.data,ids,"O vento espera.")
	assert_true(copy.get_validation_errors().is_empty())
	assert_eq(copy.entries[0].text,fight.data.narrative.find_entry(ids[0]).text)
	assert_eq(copy.entries[0].source_paragraphs,PackedInt32Array([357]))
	assert_eq(copy.entries[1].next_id,&"battle.feedback")
	assert_false(copy.entries[0].cancel_allowed)
	assert_eq(fight.data.narrative.find_entry(&"battle.opening").next_id,&"battle.question")


func test_incomplete_then_new_attempt_preserves_clues_and_can_resolve_capture() -> void:
	_read(stage)
	_open()
	for index: int in range(3):
		_turn(&"confront")
	assert_true(fight.confirm_resolution())
	assert_eq(stage.pistas_saci_lidas,3)
	stage.advance_to(&"scene_7_street_hub")
	stage.advance_to(&"scene_8_climax")
	fight = SaciCombatController.new(stage,bag)
	_capture_ready()
	assert_true(fight.confirm_resolution())
	assert_eq(stage.climax_attempts,2)


func test_inactive_or_wrong_phase_cannot_start_actions_or_publish_outcome() -> void:
	stage.reset()
	assert_false(fight.acknowledge_opening())
	assert_false(fight.submit_action(&"spare"))
	assert_false(fight.confirm_resolution())


func test_sprite_is_visible_before_opening_dialogue_or_first_frame() -> void:
	var screen: SaciBattleEntry = SCREEN.instantiate() as SaciBattleEntry
	get_tree().root.add_child(screen)
	var sprite: AnimatedSprite2D = screen.get_node("SaciArt") as AnimatedSprite2D
	assert_false(screen.has_node("SaciVisual"))
	assert_true(sprite.visible)
	assert_true(sprite.is_playing())
	assert_eq(sprite.animation, &"idle")
	screen.free()


func test_real_screen_opening_keyboard_submenus_echo_and_tab_are_safe() -> void:
	await _load_screen()
	assert_true((_screen.get_node("SaciArt") as AnimatedSprite2D).visible)
	assert_false(_screen.has_node("SaciVisual"))
	await _finish_texts()
	assert_eq(_screen.menu,&"main")
	assert_eq(_screen.selected_id,&"act")
	await _tap(KEY_E)
	assert_eq(_screen.menu,&"act")
	await _tap(KEY_TAB)
	assert_eq((_screen.get_node("GameplayHUD") as GameplayHUD).mode,GameplayHUD.ModalMode.NONE)
	assert_eq(_screen.menu,&"act")
	await _tap(KEY_E,true)
	assert_eq(_screen.controller.calm,0)
	await _tap(KEY_E)
	assert_eq(_screen.controller.calm,25)
	await _tap(KEY_E,true)
	assert_eq(_screen.controller.calm,25)
	await _finish_texts()
	assert_eq(_screen.controller.turns,1)
	assert_eq(_screen.menu,&"main")


func test_real_item_menu_lists_only_owned_resources_and_returns_by_escape() -> void:
	await _load_screen(["garrafa_vazia","cachimbo_fumo"])
	await _finish_texts()
	await _choose(&"items")
	assert_eq(_screen.menu,&"items")
	assert_not_null(_screen.get_node_or_null("Menu/Column/Actions/bottle"))
	assert_null(_screen.get_node_or_null("Menu/Column/Actions/sieve"))
	await _tap(KEY_ESCAPE)
	assert_eq(_screen.menu,&"main")
	assert_eq(WorldState.inventory.get_quantity(&"garrafa_vazia"),1)


func test_real_capture_by_keyboard_consumes_once_records_morality_and_returns_safely() -> void:
	await _load_screen(["peneira_cruz","garrafa_vazia"])
	await _finish_texts()
	await _item(&"sieve")
	await _choose(&"confront")
	await _finish_texts()
	await _item(&"bottle")
	assert_eq(_screen.menu,&"resolution")
	assert_eq(WorldState.nature_balance,0)
	await _choose(&"confirm")
	assert_eq(WorldState.stage01.phase,&"epilogue_capture")
	assert_eq(WorldState.nature_balance,-1)
	assert_false(WorldState.inventory.has_item(&"garrafa_vazia"))
	assert_eq(_screen.menu,&"finished")
	await _tap(KEY_E)
	await _wait_travel()
	assert_eq(get_tree().current_scene.scene_file_path,"res://stages/stage_01_saci/saci_epilogue.tscn")
	assert_eq(WorldState.nature_balance,-1)


func test_real_friendship_by_keyboard_uses_hat_and_pipe_then_confirms_once() -> void:
	await _load_screen(["cachimbo_fumo","gorro_saci"])
	_read(WorldState.stage01)
	await _finish_texts()
	await _act(&"pipe")
	await _act(&"return_hat")
	await _choose(&"act")
	await _choose(&"spare")
	await _finish_texts()
	assert_eq(_screen.menu,&"resolution")
	await _choose(&"confirm")
	assert_eq(WorldState.stage01.phase,&"epilogue_friendship")
	assert_eq(WorldState.nature_balance,1)
	assert_false(WorldState.inventory.has_item(&"cachimbo_fumo"))
	assert_false(WorldState.inventory.has_item(&"gorro_saci"))


func test_real_incomplete_returns_to_city_with_items_and_clues_preserved() -> void:
	await _load_screen(["gorro_saci"])
	_read(WorldState.stage01)
	await _finish_texts()
	for index: int in range(3):
		await _choose(&"confront")
		await _finish_texts()
	assert_eq(_screen.controller.result,SaciCombatController.Result.INCOMPLETE)
	await _choose(&"confirm")
	assert_eq(WorldState.stage01.phase,&"incomplete_recovery")
	await _tap(KEY_E)
	await _wait_travel()
	assert_eq(get_tree().current_scene.scene_file_path,"res://stages/stage_01_saci/santa_teresa_map.tscn")
	assert_eq(WorldState.stage01.pistas_saci_lidas,3)
	assert_eq(WorldState.inventory.get_quantity(&"gorro_saci"),1)
	assert_eq(WorldState.nature_balance,0)


func test_real_retreat_confirmation_can_cancel_then_exit_without_losing_reservations() -> void:
	await _load_screen(["cachimbo_fumo"])
	await _finish_texts()
	await _act(&"pipe")
	WorldState.checkpoints_enabled = true
	await _tap(KEY_ESCAPE)
	assert_true(get_tree().paused)
	assert_eq(_screen.menu, &"main")
	await _tap(KEY_ESCAPE)
	assert_false(get_tree().paused)
	var retreat: Button = _screen.get_node("Menu/Column/Actions/retreat") as Button
	assert_eq(retreat.text, "Recuar")
	await _choose(&"retreat")
	assert_eq(_screen.menu, &"retreat")
	assert_eq(_screen.selected_id, &"no")
	await _tap(KEY_ESCAPE)
	assert_eq(_screen.menu, &"main")
	assert_eq(_screen.selected_id, &"retreat")
	await _choose(&"retreat")
	await _choose(&"no")
	assert_eq(_screen.menu, &"main")
	assert_true(_screen.controller.get_reservations().has(&"cachimbo_fumo"))
	await _choose(&"retreat")
	WorldState.checkpoints_enabled = false
	await _choose(&"yes")
	await _wait_travel()
	assert_eq(WorldState.inventory.get_quantity(&"cachimbo_fumo"),1)
	assert_eq(WorldState.stage01.phase,&"scene_8_climax")


func test_real_reset_during_dialogue_cancels_old_encounter_without_stale_outcome() -> void:
	await _load_screen(["cachimbo_fumo"])
	WorldState.start_new_game()
	await wait_process_frames(2)
	assert_eq(_screen.menu,&"finished")
	assert_eq((_screen.get_node("GameplayHUD") as GameplayHUD).mode,GameplayHUD.ModalMode.NONE)
	assert_eq(WorldState.stage01.phase,&"book_intro")
	assert_eq(WorldState.nature_balance,0)
	assert_true(_screen.controller.get_reservations().is_empty())


func test_reduced_effects_freeze_background_and_remove_green_text_without_altering_rules() -> void:
	await _load_screen()
	await _finish_texts()
	AudioManager.preferences.reduced_effects = true
	AudioManager.refresh_preferences()
	await _choose(&"act")
	await _choose(&"joke")
	await _finish_texts()
	assert_eq(_screen.controller.calm,25)
	assert_false((_screen.get_node("Background/BackdropAnimation") as AnimatedSprite2D).is_playing())
	assert_eq((_screen.get_node("GameplayHUD/Screen/Story") as Control).modulate,Color.WHITE)


func test_missing_reaction_uses_idle_and_missing_art_keeps_sprite_hidden() -> void:
	await _load_screen()
	var image: Image = Image.create(32,32,false,Image.FORMAT_RGBA8)
	image.fill(Color.GREEN)
	var frames: SpriteFrames = SpriteFrames.new()
	frames.add_animation(&"idle")
	frames.add_frame(&"idle",ImageTexture.create_from_image(image))
	frames.add_animation(&"remember")
	var art: SaciBattleArt = SaciBattleArt.new()
	art.frames = frames
	_screen.battle_art = art
	var sprite: AnimatedSprite2D = _screen.get_node("SaciArt") as AnimatedSprite2D
	_screen.call("_play_art", &"remember")
	assert_true(sprite.visible)
	assert_eq(sprite.animation, &"idle")
	_screen.battle_art = null
	_screen.call("_play_art", &"idle")
	assert_false(sprite.visible)
	assert_false(_screen.has_node("SaciVisual"))
	assert_eq(_screen.controller.calm, 0)


func test_real_shuffle_preserves_selected_action_id_and_enter_executes_its_label() -> void:
	await _load_screen(["peneira_cruz","garrafa_vazia"])
	await _finish_texts()
	await _choose(&"act")
	await _choose(&"joke")
	await _finish_texts()
	assert_true(_screen.controller.shuffled)
	assert_eq(_screen.selected_id,&"act")
	var focused: Control = get_viewport().gui_get_focus_owner()
	assert_eq(StringName(focused.get_meta(&"action_id")),&"act")
	await _tap(KEY_ENTER)
	assert_eq(_screen.menu,&"act")
	await _choose(&"play")
	await _finish_texts()
	assert_eq(_screen.controller.calm,50)
	assert_false(_screen.controller.shuffled)
	assert_eq(_screen.selected_id,&"act")


func test_story_panel_keeps_enemy_visible_and_every_page_fits_real_body() -> void:
	await _load_screen()
	var view: DialogueView = _screen.get_node("GameplayHUD/Screen/Story") as DialogueView
	var hud: GameplayHUD = _screen.get_node("GameplayHUD") as GameplayHUD
	var enemy: AnimatedSprite2D = _screen.get_node("SaciArt") as AnimatedSprite2D
	await wait_process_frames(3)
	assert_gte(view.get_global_rect().position.y,enemy.global_position.y)
	assert_false((_screen.get_node("GameplayHUD/Screen/Shade") as Control).visible)
	var font: Font = view.body_label.get_theme_font(&"font")
	var font_size: int = view.body_label.get_theme_font_size(&"font_size")
	for page: String in hud.dialogue_session.pages:
		var measured: Vector2 = font.get_multiline_string_size(page,HORIZONTAL_ALIGNMENT_LEFT,view.body_label.size.x,font_size)
		assert_lte(measured.y,view.body_label.size.y)
	assert_true(hud.dialogue_session.pages.size()>1)
	await _finish_texts()
	for button: Node in _screen.get_node("Menu/Column/Actions").get_children():
		assert_true(_screen.get_global_rect().encloses((button as Control).get_global_rect()))


func test_reset_from_consumption_observer_cannot_publish_old_morality_or_keep_reservations() -> void:
	_capture_ready()
	var endings: Array[int] = []
	stage.ending_resolved.connect(func(_result: WorldStateLogic.Outcome) -> void: endings.append(1))
	bag.inventory_changed.connect(func() -> void:
		stage.reset()
		bag.clear()
	, CONNECT_ONE_SHOT)
	assert_false(fight.confirm_resolution())
	assert_true(endings.is_empty())
	assert_false(stage.active)
	assert_eq(stage.final_outcome,WorldStateLogic.Outcome.UNDECIDED)
	assert_true(fight.get_reservations().is_empty())


func test_changing_from_offered_pipe_to_capture_does_not_consume_friendship_objects() -> void:
	_capture_items()
	_add(bag,"cachimbo_fumo")
	_open()
	_turn(&"pipe")
	_turn(&"sieve")
	_turn(&"confront")
	_turn(&"bottle")
	assert_true(fight.confirm_resolution())
	assert_eq(bag.get_quantity(&"cachimbo_fumo"),1)
	assert_eq(stage.final_outcome,WorldStateLogic.Outcome.CAPTURE)


func test_cancel_friendship_confirmation_then_retreat_preserves_offered_hat() -> void:
	_read(stage)
	_add(bag,"gorro_saci")
	_add(bag,"cachimbo_fumo")
	_open()
	_turn(&"return_hat")
	_turn(&"spare")
	assert_true(fight.cancel_resolution())
	assert_eq(fight.result,SaciCombatController.Result.NONE)
	assert_true(fight.retreat())
	assert_eq(bag.get_quantity(&"gorro_saci"),1)
	assert_eq(bag.get_quantity(&"cachimbo_fumo"),1)
	assert_eq(stage.final_outcome,WorldStateLogic.Outcome.UNDECIDED)


func test_aborting_encounter_during_action_clears_reservations_without_restoring_copies() -> void:
	_add(bag,"cachimbo_fumo")
	_open()
	fight.submit_action(&"pipe")
	fight.abort()
	assert_eq(fight.phase,SaciCombatController.Phase.FINISHED)
	assert_true(fight.get_reservations().is_empty())
	assert_eq(bag.get_quantity(&"cachimbo_fumo"),1)
	assert_false(fight.acknowledge_action())


func test_supplied_character_frames_keep_native_pixels_on_a_shared_canvas() -> void:
	var art: SaciBattleArt = preload("res://core/combat/saci_battle_art.tres")
	var counts: Dictionary[StringName, int] = {&"idle":8, &"attack":13, &"hurt":9, &"laugh":9}
	for clip: StringName in counts:
		assert_eq(art.frames.get_frame_count(clip),counts[clip])
		assert_eq(art.frames.get_animation_speed(clip),8.0)
		assert_eq(art.frames.get_animation_loop(clip),clip == &"idle")
		for index: int in range(counts[clip]):
			var frame: AtlasTexture = art.frames.get_frame_texture(clip,index) as AtlasTexture
			assert_not_null(frame)
			assert_eq(frame.get_size(),Vector2(160,160))
			var folder: StringName = &"laughing" if clip == &"laugh" else clip
			assert_true(frame.atlas.resource_path.ends_with("/%s/frame_%03d.png" % [folder,index]))
			assert_eq(frame.region.size,frame.atlas.get_size())


func test_background_retains_all_gif_frames_and_original_timing() -> void:
	var frames: SpriteFrames = preload("res://core/combat/saci_background_frames.tres")
	assert_eq(frames.get_frame_count(&"default"),30)
	assert_eq(frames.get_animation_speed(&"default"),10.0)
	assert_true(frames.get_animation_loop(&"default"))
	for index: int in range(30):
		var frame: AtlasTexture = frames.get_frame_texture(&"default",index) as AtlasTexture
		assert_eq(frame.region,Rect2((index % 5)*640,floori(index / 5.0)*360,640,360))
		assert_eq(frames.get_frame_duration(&"default",index),1.0)


func test_animation_cues_distinguish_friendly_capture_and_enemy_actions() -> void:
	_read(stage)
	_capture_items()
	_add(bag,"cachimbo_fumo")
	_add(bag,"gorro_saci")
	_open()
	for id: StringName in SaciCombatController.FRIEND_ACTIONS:
		assert_true(fight.submit_action(id))
		assert_eq(fight.cue,&"laugh")
		fight.acknowledge_action()
		assert_eq(fight.cue,&"attack")
		fight.acknowledge_response()
	for id: StringName in [&"sieve",&"show_hat",&"bottle"]:
		assert_true(fight.submit_action(id))
		assert_eq(fight.cue,&"hurt")
		fight.acknowledge_action()
		if fight.phase == SaciCombatController.Phase.SACI_RESPONSE:
			assert_eq(fight.cue,&"attack")
			fight.acknowledge_response()


func test_friendship_readiness_and_unprepared_attempts_are_described_without_numbers() -> void:
	_open()
	assert_true(fight.submit_action(&"spare"))
	assert_false(fight.message.contains("100"))
	assert_true(fight.message.contains("brincar"))
	fight.acknowledge_action()
	fight.acknowledge_response()
	_read(stage)
	_add(bag,"cachimbo_fumo")
	_add(bag,"gorro_saci")
	assert_true(fight.submit_action(&"return_hat"))
	assert_eq(fight.calm,100)
	assert_true(fight.message.contains("aceite sua amizade"))
	assert_false(fight.message.contains("100"))


func test_real_act_has_friendship_choices_and_no_debug_or_separate_spare_button() -> void:
	await _load_screen(["cachimbo_fumo","gorro_saci"])
	await _finish_texts()
	assert_null(_screen.get_node_or_null("Status"))
	assert_null(_screen.get_node_or_null("Menu/Column/Actions/spare"))
	await _choose(&"act")
	for id: StringName in [&"joke",&"play",&"origin",&"praise",&"pipe",&"return_hat",&"spare",&"back"]:
		var button: Button = _screen.get_node("Menu/Column/Actions/"+String(id)) as Button
		assert_true(_screen.get_global_rect().encloses(button.get_global_rect()))
	var proposal: Button = _screen.get_node("Menu/Column/Actions/spare") as Button
	assert_eq(proposal.text,"Propor amizade")
	assert_false(proposal.disabled)
	assert_eq(proposal.modulate,Color.WHITE)
	await _tap(KEY_DOWN)
	assert_eq(_screen.selected_id,&"praise")
	await _tap(KEY_UP)
	assert_eq(_screen.selected_id,&"joke")
	await _choose(&"spare")
	assert_eq(_screen.controller.result,SaciCombatController.Result.NONE)
	assert_eq((_screen.get_node("GameplayHUD") as GameplayHUD).mode,GameplayHUD.ModalMode.STORY)
	assert_false(_screen.controller.message.contains("100"))
	await _finish_texts()
	assert_eq(_screen.menu,&"main")
	assert_eq(WorldState.inventory.get_quantity(&"cachimbo_fumo"),1)


func test_real_background_loops_and_reduced_effects_freeze_without_stopping_rules() -> void:
	await _load_screen()
	var background: AnimatedSprite2D = _screen.get_node("Background/BackdropAnimation") as AnimatedSprite2D
	assert_true(background.is_playing())
	assert_eq(background.sprite_frames.get_frame_count(background.animation),30)
	assert_eq(background.sprite_frames.get_frame_texture(background.animation,background.frame).get_size()*background.scale,_screen.size)
	await wait_for_signal(background.frame_changed,1)
	AudioManager.preferences.reduced_effects = true
	AudioManager.refresh_preferences()
	assert_false(background.is_playing())
	assert_eq(background.frame,0)
	await wait_seconds(0.15)
	assert_eq(background.frame,0)
	AudioManager.preferences.reduced_effects = false
	AudioManager.refresh_preferences()
	assert_true(background.is_playing())
	await wait_for_signal(background.frame_changed,1)
	assert_ne(background.frame,0)


func test_reactions_play_once_then_return_to_default_idle() -> void:
	await _load_screen()
	var sprite: AnimatedSprite2D = _screen.get_node("SaciArt") as AnimatedSprite2D
	for clip: StringName in [&"attack",&"hurt",&"laugh"]:
		_screen.call("_play_art",clip)
		assert_eq(sprite.animation,clip)
		assert_true(sprite.is_playing())
		assert_false(_screen.has_node("SaciVisual"))
		await wait_for_signal(sprite.animation_finished,3)
		assert_eq(sprite.animation,&"idle")
		assert_true(sprite.is_playing())


func test_real_friendly_actions_play_supplied_laughter_and_friendship_celebrates() -> void:
	await _load_screen(["cachimbo_fumo","gorro_saci"])
	_read(WorldState.stage01)
	await _finish_texts()
	var sprite: AnimatedSprite2D = _screen.get_node("SaciArt") as AnimatedSprite2D
	for id: StringName in [&"joke",&"joke",&"play",&"origin",&"praise",&"pipe",&"return_hat"]:
		await _choose(&"act")
		await _choose(id)
		assert_eq(sprite.animation,&"laugh")
		assert_true(sprite.is_playing())
		assert_eq(sprite.sprite_frames.get_frame_count(&"laugh"),9)
		await _finish_texts()
		assert_eq(sprite.animation,&"idle")
	await _choose(&"act")
	await _choose(&"spare")
	assert_eq(sprite.animation,&"laugh")
	await _finish_texts()
	assert_eq(_screen.menu,&"resolution")
	await _choose(&"confirm")
	assert_eq(sprite.animation,&"laugh")
	assert_eq(WorldState.stage01.phase,&"epilogue_friendship")


func test_real_capture_uses_hurt_and_enemy_trick_uses_attack_then_menu_idle() -> void:
	await _load_screen(["peneira_cruz","garrafa_vazia"])
	await _finish_texts()
	await _choose(&"items")
	await _choose(&"sieve")
	var sprite: AnimatedSprite2D = _screen.get_node("SaciArt") as AnimatedSprite2D
	assert_eq(sprite.animation,&"hurt")
	var hud: GameplayHUD = _screen.get_node("GameplayHUD") as GameplayHUD
	for index: int in range(40):
		if _screen.controller.phase == SaciCombatController.Phase.SACI_RESPONSE and hud.mode == GameplayHUD.ModalMode.STORY:
			break
		await _tap(KEY_E)
	assert_eq(_screen.controller.phase,SaciCombatController.Phase.SACI_RESPONSE)
	assert_eq(sprite.animation,&"attack")
	await _finish_texts()
	assert_eq(sprite.animation,&"idle")
	assert_true(_screen.controller.shuffled)


func _begin(target: Stage01State, climax: bool = true) -> void:
	target.begin()
	for phase: StringName in [&"scene_2_sunset",&"scene_3_house_clean",&"scene_4_dialogue",&"scene_5_whirlwind",&"scene_6_house_chaos",&"scene_7_street_hub"]:
		target.advance_to(phase)
	if climax:
		target.advance_to(&"scene_8_climax")


func _add(target: InventorySystem, id: String) -> void:
	target.add_item(load(ITEM_ROOT+id+".tres") as ItemData)


func _read(target: Stage01State) -> void:
	for clue: StringName in [&"clue_origem_saci",&"clue_poder_gorro_parede",&"clue_gorro_vermelho"]:
		target.unlock_clue(clue)
		target.mark_clue_read(clue)


func _open() -> void:
	assert_true(fight.acknowledge_opening())


func _turn(id: StringName) -> void:
	assert_true(fight.submit_action(id))
	assert_true(fight.acknowledge_action())
	if fight.phase == SaciCombatController.Phase.SACI_RESPONSE:
		assert_true(fight.acknowledge_response())


func _capture_items() -> void:
	_add(bag,"peneira_cruz")
	_add(bag,"garrafa_vazia")


func _capture_ready() -> void:
	_capture_items()
	_open()
	_turn(&"sieve")
	_turn(&"confront")
	_turn(&"bottle")


func _load_screen(ids: Array[String] = []) -> void:
	WorldState.start_new_game()
	_begin(WorldState.stage01)
	WorldState.stage01.record_event(&"intro_climax")
	WorldState.stage01.record_event(&"intro_street_hub")
	for id: String in ids:
		_add(WorldState.inventory,id)
	_screen = SCREEN.instantiate() as SaciBattleEntry
	get_tree().root.add_child(_screen)
	get_tree().current_scene = _screen
	await wait_process_frames(3)


func _tap(key: Key, echo: bool = false) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	event.echo = echo
	Input.parse_input_event(event)
	await wait_process_frames(2)
	event = event.duplicate() as InputEventKey
	event.pressed = false
	event.echo = false
	Input.parse_input_event(event)
	await wait_process_frames(2)


func _finish_texts() -> void:
	var hud: GameplayHUD = _screen.get_node("GameplayHUD") as GameplayHUD
	for index: int in range(100):
		await wait_process_frames(2)
		if hud.mode == GameplayHUD.ModalMode.NONE:
			return
		await _tap(KEY_E)
	assert_true(false,"Texto do encontro não terminou")


func _choose(id: StringName) -> void:
	for index: int in range(12):
		if _screen.selected_id == id:
			await _tap(KEY_E)
			return
		await _tap(KEY_RIGHT)
	assert_true(false,"Opção ausente: "+String(id)+" em "+String(_screen.menu))


func _item(id: StringName) -> void:
	await _choose(&"items")
	await _choose(id)
	await _finish_texts()


func _wait_travel() -> void:
	await wait_until(func() -> bool: return not WorldState.scene_transition.is_transitioning,3)
	await wait_process_frames(3)


func _act(id: StringName) -> void:
	await _choose(&"act")
	await _choose(id)
	await _finish_texts()
