extends GutTest
## Task 2.21: textos, retomada, estados dos mapas e encerramento pelo teclado.

const EPILOGUE: PackedScene = preload("res://stages/stage_01_saci/saci_epilogue.tscn")
const CITY: PackedScene = preload("res://stages/stage_01_saci/santa_teresa_map.tscn")
const HOUSE: PackedScene = preload("res://stages/stage_01_saci/house_interior.tscn")
const BEDROOM: PackedScene = preload("res://stages/stage_01_saci/house_bedroom.tscn")
const YARD: PackedScene = preload("res://stages/stage_01_saci/house_backyard.tscn")

var stage: Stage01State
var bag: InventorySystem
var _previous: Node
var _level: HouseLevel
var _hud: GameplayHUD
var _fade: float
var _reduced: bool


func before_each() -> void:
	stage = Stage01State.new()
	bag = InventorySystem.new()
	_previous = get_tree().current_scene
	_fade = WorldState.scene_transition.fade_duration
	_reduced = AudioManager.preferences.reduced_effects
	WorldState.scene_transition.fade_duration = 0.05
	WorldState.reset()
	AudioManager.preferences.reduced_effects = false


func after_each() -> void:
	for action: StringName in [&"move_up",&"move_down",&"interact",&"open_inventory"]:
		Input.action_release(action)
	if WorldState.scene_transition.is_transitioning:
		await wait_for_signal(WorldState.scene_transition.transition_finished,3)
	var current: Node = get_tree().current_scene
	get_tree().current_scene = _previous
	if current != _previous and is_instance_valid(current):
		current.free()
	WorldState.reset()
	WorldState.scene_transition.fade_duration = _fade
	AudioManager.preferences.reduced_effects = _reduced
	AudioManager.refresh_preferences()
	await wait_process_frames(2)


func test_capture_catalog_keeps_full_odt_text_and_remorse_requires_four_read_clues() -> void:
	_resolve(stage,bag,false)
	assert_eq(Stage01EndingScript.get_entry_ids(stage),[&"capture.bottle",&"capture.epilogue"])
	_read(stage,4)
	var copy: Stage01Narrative = Stage01EndingScript.create(stage)
	assert_eq(copy.entries.size(),3)
	assert_true(copy.get_validation_errors().is_empty())
	assert_eq(copy.entries[2].text,"Você sabia o que ele era. Foi assim mesmo?")
	assert_eq(copy.entries[0].text,Stage01EndingScript.SOURCE.find_entry(&"capture.bottle").text)
	assert_eq(copy.entries[0].source_paragraphs,PackedInt32Array([337,338]))
	assert_false(copy.entries[0].cancel_allowed)
	assert_eq(Stage01EndingScript.SOURCE.find_entry(&"capture.epilogue").event_id,&"epilogue_capture_seen")


func test_friendship_catalog_uses_only_real_offers_empathy_and_selected_symbol() -> void:
	_resolve(stage,bag,true,true,true,true,&"bambu")
	var ids: Array[StringName] = Stage01EndingScript.get_entry_ids(stage)
	assert_true(&"friendship.pipe_memory" in ids)
	assert_true(&"friendship.hat_reply" in ids)
	assert_true(&"friendship.empathy" in ids)
	assert_true(&"friendship.paint_bambu" in ids)
	assert_false(&"friendship.paint_gorro" in ids)
	assert_true(Stage01EndingScript.create(stage).get_validation_errors().is_empty())


func test_friendship_without_offers_or_empathy_does_not_invent_conditional_lines() -> void:
	_resolve(stage,bag,true)
	assert_eq(Stage01EndingScript.get_entry_ids(stage),[&"friendship.promise",&"friendship.epilogue"])
	assert_true(bag.has_item(&"cachimbo_fumo"))
	assert_false(stage.has_event(&"ending_pipe_offered"))


func test_all_three_mural_symbols_receive_exactly_their_own_comment() -> void:
	for symbol: StringName in MuralArtCatalog.SYMBOLS:
		var local: Stage01State = Stage01State.new()
		var inventory: InventorySystem = InventorySystem.new()
		_resolve(local,inventory,true,false,false,false,symbol)
		var ids: Array[StringName] = Stage01EndingScript.get_entry_ids(local)
		assert_true(StringName("friendship.paint_"+String(symbol)) in ids)
		assert_eq(ids.size(),3)


func test_reading_receipt_commits_only_at_last_confirmation_and_resume_skips_finished_entry() -> void:
	_resolve(stage,bag,false)
	var session: DialogueSession = _session(stage,bag)
	assert_true(session.start(Stage01EndingScript.create(stage),&"capture.bottle"))
	session.reveal()
	assert_false(stage.has_event(Stage01EndingScript.receipt(&"capture.bottle")))
	session.advance()
	while session.entry.id == &"capture.bottle":
		session.reveal()
		session.advance()
	assert_true(stage.has_event(Stage01EndingScript.receipt(&"capture.bottle")))
	session.abort()
	var resumed: Stage01Narrative = Stage01EndingScript.create(stage)
	assert_eq(resumed.entries[0].id,&"capture.epilogue")
	assert_eq(stage.phase,&"epilogue_capture")


func test_unread_epilogue_cannot_complete_and_complete_is_idempotent() -> void:
	_resolve(stage,bag,true)
	assert_false(Stage01EndingScript.complete(stage))
	_read_catalog(stage,bag)
	assert_true(Stage01EndingScript.complete(stage))
	assert_eq(stage.phase,&"completed")
	assert_false(Stage01EndingScript.complete(stage))
	assert_true(stage.has_event(&"epilogue_friendship_seen"))
	assert_true(Stage01EndingScript.create(stage).entries.is_empty())


func test_incomplete_and_inactive_states_never_create_completion_or_moral_result() -> void:
	_reach(stage)
	stage.advance_to(&"incomplete_recovery")
	assert_true(Stage01EndingScript.create(stage).entries.is_empty())
	assert_false(Stage01EndingScript.complete(stage))
	assert_eq(stage.final_outcome,WorldStateLogic.Outcome.UNDECIDED)
	stage.reset()
	assert_false(Stage01EndingScript.complete(stage))


func test_real_capture_epilogue_completes_once_and_reload_keeps_morality_and_consumption() -> void:
	_resolve(WorldState.stage01,WorldState.inventory,false)
	await _load(EPILOGUE)
	assert_eq(_hud.dialogue_session.entry.id,&"capture.bottle")
	assert_false(_level.player.movement_enabled)
	assert_true((_level.get_node("YSortRoot/EndingTableau/Bottle") as Sprite2D).visible)
	assert_true((_level.get_node("YSortRoot/EndingTableau/Sieve") as Sprite2D).visible)
	assert_false((_level.get_node("YSortRoot/EndingTableau/Saci") as Sprite2D).visible)
	await _finish()
	assert_eq(WorldState.stage01.phase,&"completed")
	assert_eq(WorldState.nature_balance,-1)
	assert_false(WorldState.inventory.has_item(&"garrafa_vazia"))
	assert_true((_level.get_node("Completion/Screen") as Control).visible)
	await _load(EPILOGUE)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	assert_eq(WorldState.stage01.phase,&"completed")
	assert_eq(WorldState.nature_balance,-1)
	assert_false(WorldState.inventory.has_item(&"peneira_cruz"))


func test_real_friendship_epilogue_has_petals_and_completes_without_second_reward() -> void:
	_resolve(WorldState.stage01,WorldState.inventory,true,true,true,true,&"gorro")
	await _load(EPILOGUE)
	await _finish()
	assert_eq(WorldState.stage01.phase,&"completed")
	assert_eq(WorldState.nature_balance,1)
	assert_true((_level.get_node("YSortRoot/EndingTableau/Petals") as Node2D).visible)
	assert_false((_level.get_node("YSortRoot/EndingTableau/Saci") as Sprite2D).visible)
	assert_true(WorldState.stage01.has_event(&"ending_fx_petals_laugh"))
	await _load(EPILOGUE)
	assert_eq(WorldState.nature_balance,1)
	assert_true(WorldState.inventory.get_items().is_empty())


func test_real_epilogue_reentry_resumes_after_confirmed_text_and_does_not_restart_pop() -> void:
	_resolve(WorldState.stage01,WorldState.inventory,false)
	await _load(EPILOGUE)
	for index: int in range(40):
		if _hud.dialogue_session.entry.id == &"capture.epilogue":
			break
		await _tap(KEY_E)
	assert_true(WorldState.stage01.has_event(Stage01EndingScript.receipt(&"capture.bottle")))
	assert_true(WorldState.stage01.has_event(&"ending_fx_cork_pop"))
	await _load(EPILOGUE)
	assert_eq(_hud.dialogue_session.entry.id,&"capture.epilogue")
	await _finish()
	assert_eq(WorldState.nature_balance,-1)


func test_completion_keyboard_credits_scroll_and_tab_cannot_open_inventory() -> void:
	_resolve(WorldState.stage01,WorldState.inventory,true)
	await _load(EPILOGUE)
	await _finish()
	var screen: SaciEpilogue = _level as SaciEpilogue
	await _choose(&"credits")
	assert_eq(screen.page,&"credits")
	assert_true((_level.get_node("Completion/Screen/Panel/Content/Credits") as RichTextLabel).text.contains("cutscene"))
	await _tap(KEY_DOWN)
	await _tap(KEY_TAB)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	await _tap(KEY_ESCAPE)
	assert_eq(screen.page,&"ending")
	assert_eq(screen.selected_id,&"menu")


func test_completion_returns_to_menu_without_erasing_result() -> void:
	_resolve(WorldState.stage01,WorldState.inventory,false)
	await _load(EPILOGUE)
	await _finish()
	await _choose(&"menu")
	await _travel()
	assert_is(get_tree().current_scene,MainMenu)
	assert_eq(WorldState.stage01.phase,&"completed")
	assert_eq(WorldState.nature_balance,-1)


func test_completion_new_game_clears_previous_outcome_and_starts_original_book() -> void:
	_resolve(WorldState.stage01,WorldState.inventory,true,true,true)
	await _load(EPILOGUE)
	await _finish()
	await _choose(&"new_game")
	await _travel()
	assert_eq(get_tree().current_scene.scene_file_path,"res://stages/stage_01_saci/scene_01_book_intro.tscn")
	assert_eq(WorldState.stage01.phase,&"book_intro")
	assert_eq(WorldState.nature_balance,0)
	assert_eq(WorldState.stage01.final_outcome,WorldStateLogic.Outcome.UNDECIDED)
	assert_true(WorldState.inventory.get_items().is_empty())


func test_new_game_during_epilogue_aborts_modal_and_never_publishes_completion() -> void:
	_resolve(WorldState.stage01,WorldState.inventory,false)
	await _load(EPILOGUE)
	WorldState.start_new_game()
	await wait_process_frames(3)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	assert_eq((_level as SaciEpilogue).page,&"unavailable")
	assert_eq(WorldState.stage01.phase,&"book_intro")
	assert_false(WorldState.stage01.has_event(&"epilogue_capture_seen"))


func test_f6_epilogue_without_resolved_story_offers_return_without_advancing() -> void:
	await _load(EPILOGUE)
	assert_false(WorldState.stage01.active)
	assert_eq((_level as SaciEpilogue).page,&"unavailable")
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	assert_eq(WorldState.nature_balance,0)
	await _choose(&"plaza")
	await _travel()
	assert_eq(get_tree().current_scene.scene_file_path,CITY.resource_path)
	assert_false(WorldState.stage01.active)


func test_capture_restores_city_and_fades_mural_without_deleting_painting() -> void:
	_resolve(WorldState.stage01,WorldState.inventory,false,false,false,false,&"redemoinho")
	await _load(CITY)
	assert_false((_level.get_node("YSortRoot/StreetChaos") as Node2D).visible)
	assert_false((_level.get_node("Footprints") as Node2D).visible)
	assert_eq((_level.get_node("CityModulate") as CanvasModulate).color,Color.WHITE)
	var panel: MuralPanel = _panel(6)
	assert_true((panel.get_node("Art") as Sprite2D).material is ShaderMaterial)
	assert_eq(WorldState.stage01.muro_simbolo_escolhido,&"redemoinho")
	assert_false((panel.get_node("EndingFlowers") as Node2D).visible)
	assert_eq(AudioManager.ambience_id,&"")
	assert_eq(AudioManager.director.requested_music,&"")
	assert_null(AudioManager.play_sfx(&"saci_laugh"))


func test_friendship_flower_asset_is_used_for_blank_panel_and_symbols_are_preserved() -> void:
	_resolve(WorldState.stage01,WorldState.inventory,true)
	await _load(CITY)
	var blank: MuralPanel = _panel(6)
	var art: MuralArtCatalog = (_level.get_node("YSortRoot/SharedProps/MuralWall/MuralInvestigation") as MuralInvestigation).art
	assert_eq((blank.get_node("Art") as Sprite2D).texture,art.flower_panel_texture)
	assert_true((blank.get_node("EndingFlowers") as Node2D).visible)
	assert_false((_level.get_node("YSortRoot/StreetChaos") as Node2D).visible)
	assert_eq((_level.get_node("CityModulate") as CanvasModulate).color,Color("ffeed8"))
	assert_true((art.flower_panel_texture as AtlasTexture).atlas.resource_path.ends_with("muro_quadro_6_flores.png"))


func test_painted_symbol_keeps_original_texture_with_flowers_around_it() -> void:
	_resolve(WorldState.stage01,WorldState.inventory,true,false,false,false,&"bambu")
	await _load(CITY)
	var art: MuralArtCatalog = (_level.get_node("YSortRoot/SharedProps/MuralWall/MuralInvestigation") as MuralInvestigation).art
	assert_eq((_panel(6).get_node("Art") as Sprite2D).texture,art.get_painted_panel(&"bambu"))
	assert_true((_panel(1).get_node("EndingFlowers") as Node2D).visible)


func test_all_house_maps_use_organized_variant_after_both_outcomes_with_clear_feet() -> void:
	for friendship: bool in [false,true]:
		WorldState.reset()
		_resolve(WorldState.stage01,WorldState.inventory,friendship)
		for scene: PackedScene in [HOUSE,BEDROOM,YARD]:
			await _load(scene)
			assert_true((_level.get_node("YSortRoot/State_Organized") as Node2D).visible)
			var chaos: Node2D = _level.get_node_or_null("YSortRoot/State_Chaotic") as Node2D
			if chaos != null:
				assert_false(chaos.visible)
			assert_true(_feet_clear(_level.player.position))
			assert_eq(WorldState.nature_balance,1 if friendship else -1)


func test_recovery_and_original_clock_remain_backwards_and_final_clock_is_restored() -> void:
	_reach(WorldState.stage01)
	WorldState.stage01.advance_to(&"incomplete_recovery")
	await _load(HOUSE)
	var hands: Node2D = _level.get_node("YSortRoot/State_Organized/Clock/Hands") as Node2D
	var previous: float = hands.rotation
	await wait_process_frames(4)
	assert_lt(hands.rotation,previous)
	assert_true((_level.get_node("YSortRoot/State_Organized") as Node2D).visible)
	assert_false((_level.get_node("YSortRoot/State_Chaotic") as Node2D).visible)
	assert_false((_level.get_node("YSortRoot/ChaoticInteractions/StairsKnot") as Area2D).monitorable)
	for final: bool in [false,true]:
		WorldState.reset()
		if final:
			_resolve(WorldState.stage01,WorldState.inventory,false)
		await _load(HOUSE)
		hands = _level.get_node("YSortRoot/State_Organized/Clock/Hands") as Node2D
		previous = hands.rotation
		await wait_process_frames(4)
		if final:
			assert_gt(hands.rotation,previous)
		else:
			assert_lt(hands.rotation,previous)


func test_recovery_keeps_unclaimed_bottle_accessible_and_stairs_can_reach_bedroom() -> void:
	_reach(WorldState.stage01)
	WorldState.stage01.advance_to(&"incomplete_recovery")
	await _load(HOUSE)
	assert_true(_feet_clear(Vector2(587,417)))
	await _interact(Vector2(587,417),Vector2.UP)
	assert_eq(_hud.dialogue_session.entry.id,&"chaos.bottle")
	for index: int in range(40):
		if _hud.dialogue_session.is_decision() and _hud.dialogue_session.revealed:
			break
		await _tap(KEY_E)
	await _tap(KEY_E)
	await _finish()
	assert_eq(WorldState.inventory.get_quantity(&"garrafa_vazia"),1)
	_level.player.position = Vector2(496,608)
	Input.action_press(&"move_up")
	await wait_until(func() -> bool: return WorldState.scene_transition.is_transitioning,2)
	Input.action_release(&"move_up")
	await _travel()
	assert_eq(get_tree().current_scene.scene_file_path,BEDROOM.resource_path)
	assert_eq(WorldState.stage01.phase,&"incomplete_recovery")
	assert_eq(WorldState.inventory.get_quantity(&"garrafa_vazia"),1)


func test_recovery_can_then_investigate_and_resolve_either_route_without_previous_moral_result() -> void:
	for friendship: bool in [false,true]:
		var local: Stage01State = Stage01State.new()
		var inventory: InventorySystem = InventorySystem.new()
		_reach(local)
		var fight: SaciCombatController = SaciCombatController.new(local,inventory)
		fight.acknowledge_opening()
		for index: int in range(3):
			_turn(fight,&"confront")
		assert_true(fight.confirm_resolution())
		assert_eq(local.phase,&"incomplete_recovery")
		assert_eq(local.final_outcome,WorldStateLogic.Outcome.UNDECIDED)
		local.mark_tram_seen()
		_read(local,3)
		local.advance_to(&"scene_7_street_hub")
		local.advance_to(&"scene_8_climax")
		fight = SaciCombatController.new(local,inventory)
		fight.acknowledge_opening()
		if friendship:
			_add(inventory,"cachimbo_fumo")
			_add(inventory,"gorro_saci")
			_turn(fight,&"return_hat")
			_turn(fight,&"spare")
		else:
			_add(inventory,"peneira_cruz")
			_add(inventory,"garrafa_vazia")
			_turn(fight,&"sieve")
			_turn(fight,&"confront")
			_turn(fight,&"bottle")
		assert_true(fight.confirm_resolution())
		_read_catalog(local,inventory)
		assert_true(Stage01EndingScript.complete(local))
		assert_eq(local.phase,&"completed")
		assert_eq(local.climax_attempts,2)


func test_reduced_petals_keep_static_composition_and_no_damage_body() -> void:
	_resolve(WorldState.stage01,WorldState.inventory,true)
	await _load(EPILOGUE)
	await _finish()
	var tableau: EndingTableau = _level.get_node("YSortRoot/EndingTableau") as EndingTableau
	AudioManager.preferences.reduced_effects = true
	var petal: Node2D = tableau.get_node("Petals/Petal0") as Node2D
	tableau._process(0)
	var at: Vector2 = petal.position
	tableau._process(1)
	assert_eq(petal.position,at)
	assert_true(tableau.find_children("*","PhysicsBody2D",true,false).is_empty())


func test_completion_buttons_and_credits_stay_inside_viewport_with_visible_keyboard_focus() -> void:
	_resolve(WorldState.stage01,WorldState.inventory,true)
	await _load(EPILOGUE)
	await _finish()
	for button: Node in _level.get_node("Completion/Screen/Panel/Content/Buttons").get_children():
		assert_true(_level.get_viewport_rect().encloses((button as Control).get_global_rect()))
	assert_eq(StringName(get_viewport().gui_get_focus_owner().get_meta(&"action_id")),&"menu")
	await _choose(&"credits")
	var credits: Control = _level.get_node("Completion/Screen/Panel/Content/Credits") as Control
	assert_true(_level.get_viewport_rect().encloses(credits.get_global_rect()))
	assert_gt(credits.size.y,32.0)


func _reach(target: Stage01State, empathy: bool = false, symbol: StringName = &"") -> void:
	target.begin()
	for next: StringName in [&"scene_2_sunset",&"scene_3_house_clean",&"scene_4_dialogue",&"scene_5_whirlwind",&"scene_6_house_chaos",&"scene_7_street_hub",&"scene_8_climax"]:
		target.advance_to(next)
		if next == &"scene_4_dialogue" and empathy:
			target.mark_empathy()
		if next == &"scene_7_street_hub" and symbol != &"":
			target.paint_mural(symbol)


func _resolve(target: Stage01State, inventory: InventorySystem, friendship: bool, pipe: bool = false, hat: bool = false, empathy: bool = false, symbol: StringName = &"") -> void:
	_reach(target,empathy,symbol)
	var spent: Dictionary[StringName,int] = {}
	if friendship:
		_read(target,3)
		_add(inventory,"cachimbo_fumo")
		if pipe:
			spent[&"cachimbo_fumo"] = 1
		if hat:
			_add(inventory,"gorro_saci")
			spent[&"gorro_saci"] = 1
		assert_true(target.resolve_ending(WorldStateLogic.Outcome.FRIENDSHIP,inventory,100,pipe,spent))
	else:
		_add(inventory,"peneira_cruz")
		_add(inventory,"garrafa_vazia")
		assert_true(target.resolve_ending(WorldStateLogic.Outcome.CAPTURE,inventory,0,false,{&"peneira_cruz":1,&"garrafa_vazia":1}))


func _read(target: Stage01State, count: int) -> void:
	for id: StringName in [&"clue_origem_saci",&"clue_poder_gorro_parede",&"clue_gorro_vermelho",&"clue_inquerito_1917"].slice(0,count):
		target.unlock_clue(id)
		target.mark_clue_read(id)


func _session(target: Stage01State, inventory: InventorySystem) -> DialogueSession:
	var context: DialogueContext = DialogueContext.new(target,inventory)
	context.conditions[&"ending.active"] = func() -> bool: return Stage01EndingScript.is_epilogue(target)
	return DialogueSession.new(context)


func _read_catalog(target: Stage01State, inventory: InventorySystem) -> void:
	var catalog: Stage01Narrative = Stage01EndingScript.create(target)
	var session: DialogueSession = _session(target,inventory)
	assert_true(session.start(catalog,catalog.entries[0].id))
	for index: int in range(200):
		if not session.active:
			return
		session.reveal()
		session.advance()
	assert_true(false,"Epílogo não terminou")


func _add(target: InventorySystem, id: String) -> void:
	target.add_item(load("res://core/inventory/items/stage_01/%s.tres" % id) as ItemData)


func _load(scene: PackedScene) -> void:
	var current: Node = get_tree().current_scene
	get_tree().current_scene = _previous
	if current != _previous and is_instance_valid(current):
		current.free()
	_level = scene.instantiate() as HouseLevel
	get_tree().root.add_child(_level)
	get_tree().current_scene = _level
	_hud = _level.get_node("GameplayHUD") as GameplayHUD
	await wait_physics_frames(4)


func _tap(key: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	await wait_process_frames(2)
	event = event.duplicate() as InputEventKey
	event.pressed = false
	Input.parse_input_event(event)
	await wait_process_frames(2)


func _finish() -> void:
	for index: int in range(200):
		if _hud.mode != GameplayHUD.ModalMode.STORY:
			return
		await _tap(KEY_E)
	assert_true(false,"Texto não terminou")


func _choose(id: StringName) -> void:
	for index: int in range(8):
		if (_level as SaciEpilogue).selected_id == id:
			await _tap(KEY_E)
			return
		await _tap(KEY_DOWN)
	assert_true(false,"Botão ausente: "+String(id))


func _travel() -> void:
	await wait_until(func() -> bool: return not WorldState.scene_transition.is_transitioning,3)
	await wait_process_frames(3)


func _interact(at: Vector2, facing: Vector2) -> void:
	_level.player.position = at
	_level.player.facing_direction = facing
	_level.player.call("_update_presentation",Vector2.ZERO)
	await wait_physics_frames(3)
	await _tap(KEY_E)


func _feet_clear(at: Vector2) -> bool:
	var shape: CollisionShape2D = _level.player.get_node("CollisionShape2D") as CollisionShape2D
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = shape.shape
	query.transform = Transform2D(0,at)*shape.transform
	query.collision_mask = 1
	return _level.player.get_world_2d().direct_space_state.intersect_shape(query).is_empty()


func _panel(index: int) -> MuralPanel:
	return _level.get_node("YSortRoot/SharedProps/MuralWall/MuralInvestigation/Panel%02d" % index) as MuralPanel


func _turn(fight: SaciCombatController, id: StringName) -> void:
	assert_true(fight.submit_action(id))
	assert_true(fight.acknowledge_action())
	if fight.phase == SaciCombatController.Phase.SACI_RESPONSE:
		assert_true(fight.acknowledge_response())
