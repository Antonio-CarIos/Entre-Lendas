extends GutTest
## Quitandeira real, confiança por POIs, entrega única e receita no inventário.

const CITY: PackedScene = preload("res://stages/stage_01_saci/santa_teresa_map.tscn")
const HOUSE: PackedScene = preload("res://stages/stage_01_saci/house_interior.tscn")
const YARD: PackedScene = preload("res://stages/stage_01_saci/house_backyard.tscn")
const VENDOR: String = "YSortRoot/SharedProps/Quitanda/Quitandeira"
const SIEVE: ItemData = preload("res://core/inventory/items/stage_01/peneira.tres")
const RIBBON: ItemData = preload("res://core/inventory/items/stage_01/fita_vermelha.tres")

var _previous: Node
var _level: HouseLevel
var _hud: GameplayHUD
var _fade: float


func before_each() -> void:
	_previous = get_tree().current_scene
	_fade = WorldState.scene_transition.fade_duration
	WorldState.scene_transition.fade_duration = 0.05
	WorldState.start_new_game()
	for phase: StringName in [&"scene_2_sunset", &"scene_3_house_clean", &"scene_4_dialogue", &"scene_5_whirlwind", &"scene_6_house_chaos", &"scene_7_street_hub"]:
		WorldState.stage01.advance_to(phase)
	WorldState.stage01.record_event(&"intro_house_chaos")
	WorldState.stage01.record_event(&"intro_street_hub")
	await _load(CITY)


func after_each() -> void:
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right", &"interact", &"open_inventory"]:
		Input.action_release(action)
	if WorldState.scene_transition.is_transitioning:
		await wait_for_signal(WorldState.scene_transition.transition_finished, 3.0)
	var current: Node = get_tree().current_scene
	get_tree().current_scene = _previous
	if current != _previous and is_instance_valid(current):
		current.free()
	WorldState.reset()
	WorldState.scene_transition.fade_duration = _fade
	await wait_process_frames(2)


func test_local_catalog_has_complete_branches_without_changing_source_or_duplicating_odt() -> void:
	var catalog: Stage01Narrative = VendorInvestigationScript.create()
	assert_true(catalog.get_validation_errors().is_empty())
	var saw_count: int = 0
	for entry: DialogueEntry in catalog.entries:
		if entry.id == &"vendor.saw":
			saw_count += 1
	assert_eq(saw_count, 1)
	for id: StringName in [&"vendor.greeting", &"vendor.saw", &"vendor.recipe", &"vendor.give", &"vendor.distrust"]:
		assert_eq(catalog.find_entry(id).text, VendorInvestigationScript.SOURCE.find_entry(id).text)
	assert_eq(catalog.find_entry(&"vendor.saw").next_id, &"vendor.greeting")
	assert_eq(catalog.find_entry(&"vendor.give").effects, PackedStringArray(["vendor.give_sieve"]))
	assert_eq(VendorInvestigationScript.SOURCE.find_entry(&"vendor.recipe").choices[0].effect_id, &"claim_peneira")
	assert_true(VendorInvestigationScript.SOURCE.find_entry(&"vendor.give").effects.is_empty())
	assert_eq(HubInvestigationScript.OBSERVATIONS.find_entry(&"hub.vendor").next_id, &"")


func test_npc_stays_idle_behind_counter_and_production_maps_have_no_test_sieve() -> void:
	var npc: StaticBody2D = _level.get_node(VENDOR) as StaticBody2D
	var sprite: AnimatedSprite2D = npc.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var counter: StaticBody2D = _level.get_node("YSortRoot/SharedProps/Quitanda/Counter") as StaticBody2D
	var at: Vector2 = npc.global_position
	assert_eq(sprite.animation, &"idle_down")
	assert_eq(sprite.sprite_frames.get_frame_count(&"idle_down"), 1)
	assert_true(sprite.is_playing())
	assert_lte(at.y, counter.global_position.y)
	await _greeting()
	assert_false(_level.player.movement_enabled)
	await _tap(KEY_ESCAPE)
	assert_true(_level.player.movement_enabled)
	assert_eq(npc.global_position, at)
	assert_eq(sprite.animation, &"idle_down")
	for scene: PackedScene in [HOUSE, YARD, CITY]:
		var map: Node = scene.instantiate()
		for node: Node in map.find_children("*", "Area2D", true, false):
			var pickup: CollectibleItem = node as CollectibleItem
			if pickup != null and pickup.item_data != null:
				assert_false(pickup.item_data.id in [&"peneira", &"peneira_cruz"])
		map.free()


func test_saw_branch_keeps_fuba_and_bread_story_and_returns_to_two_questions() -> void:
	await _greeting()
	assert_eq(_choices(), [&"how", &"saw"])
	await _choose(&"saw")
	assert_eq(_hud.dialogue_session.entry.id, &"vendor.saw")
	assert_true(_hud.dialogue_session.entry.text.contains("fubá"))
	assert_true(_hud.dialogue_session.entry.text.contains("pão"))
	await _until(&"vendor.greeting", true)
	assert_eq(_choices(), [&"how", &"saw"])
	assert_true(WorldState.inventory.get_items().is_empty())
	assert_false(WorldState.stage01.viu_muro_ou_bonde)
	await _tap(KEY_ESCAPE)


func test_without_trust_recipe_directs_to_mural_or_tram_without_giving_sieve() -> void:
	await _recipe()
	assert_eq(_choices(), [&"investigate", &"back"])
	assert_true(_hud.dialogue_session.entry.text.contains("fita em cruz"))
	assert_true(_hud.dialogue_session.entry.text.contains("garrafa bem tampada"))
	await _choose(&"investigate")
	assert_eq(_hud.dialogue_session.entry.id, &"vendor.distrust")
	assert_true(_hud.dialogue_session.entry.text.contains("muro ou no bonde"))
	await _finish()
	assert_false(WorldState.stage01.peneira_entregue)
	assert_true(WorldState.inventory.get_items().is_empty())
	assert_true(_level.player.movement_enabled)


func test_real_tram_content_unlocks_one_sieve_only_after_full_handover_text() -> void:
	await _read_tram()
	assert_true(WorldState.stage01.viu_muro_ou_bonde)
	assert_eq(WorldState.stage01.pistas_saci_lidas, 0)
	await _recipe()
	assert_eq(_choices(), [&"take", &"back"])
	await _choose(&"take")
	assert_eq(_hud.dialogue_session.entry.id, &"vendor.give")
	assert_false(WorldState.stage01.peneira_entregue)
	assert_false(WorldState.inventory.has_item(&"peneira"))
	await _finish()
	assert_true(WorldState.stage01.peneira_entregue)
	assert_eq(WorldState.inventory.get_quantity(&"peneira"), 1)
	assert_eq(WorldState.stage01.pistas_saci_lidas, 0)


func test_real_first_mural_panel_is_enough_without_tram_or_five_panel_clue() -> void:
	await _start_at(Vector2(644,184))
	await _until(&"mural.panel_1")
	await _finish()
	assert_true(WorldState.stage01.viu_muro_ou_bonde)
	assert_eq(WorldState.stage01.get_read_mural_panels(), [1])
	assert_false(&"clue_inquerito_1917" in WorldState.stage01.get_unlocked_clues())
	assert_false(&"clue_mural_origens" in WorldState.stage01.get_unlocked_clues())
	await _take_sieve()
	assert_eq(WorldState.inventory.get_quantity(&"peneira"), 1)


func test_vendor_first_then_investigation_changes_distrust_to_available_handover() -> void:
	await _recipe()
	await _choose(&"investigate")
	await _finish()
	await _read_tram()
	await _take_sieve()
	assert_eq(WorldState.inventory.get_quantity(&"peneira"), 1)
	assert_true(WorldState.stage01.has_event(&"hub_observed_vendor"))


func test_back_and_cancel_during_handover_do_not_claim_sieve_or_block_retry() -> void:
	WorldState.stage01.mark_tram_seen()
	await _recipe()
	await _choose(&"back")
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_false(WorldState.stage01.peneira_entregue)
	await _recipe()
	await _choose(&"take")
	await _tap(KEY_ESCAPE)
	assert_false(WorldState.stage01.peneira_entregue)
	assert_true(WorldState.inventory.get_items().is_empty())
	assert_true(_level.player.movement_enabled)
	await _take_sieve()
	assert_eq(WorldState.inventory.get_quantity(&"peneira"), 1)


func test_repeated_visits_keep_both_questions_without_second_reward() -> void:
	WorldState.stage01.mark_tram_seen()
	await _take_sieve()
	for visit: int in range(2):
		await _greeting()
		assert_eq(_choices(), [&"how", &"saw"])
		await _choose(&"how")
		assert_eq(_hud.dialogue_session.entry.id, &"vendor.already_helped")
		await _finish()
		assert_eq(WorldState.inventory.get_quantity(&"peneira"), 1)


func test_story_sieve_combines_by_keyboard_and_npc_never_replaces_used_result() -> void:
	WorldState.stage01.mark_tram_seen()
	await _take_sieve()
	await _tap(KEY_TAB)
	var panel: InventoryPanel = _hud.get_node("Screen/Inventory") as InventoryPanel
	await _tap(KEY_E)
	await _tap(KEY_RIGHT)
	var combine: Button = panel.get_node("Options").get_child(1) as Button
	assert_eq(combine.text, "Combinar")
	assert_true(combine.disabled)
	await _tap(KEY_TAB)
	assert_true(WorldState.stage01.grant_quest_item(RIBBON, WorldState.inventory))
	await _tap(KEY_TAB)
	await _tap(KEY_E)
	await _tap(KEY_RIGHT)
	assert_false(combine.disabled)
	await _tap(KEY_E)
	assert_eq(panel.focus_zone, InventoryPanel.FocusZone.CONFIRM)
	await _tap(KEY_E) # Não, selecionado inicialmente.
	assert_true(WorldState.inventory.has_item(&"peneira"))
	assert_true(WorldState.inventory.has_item(&"fita_vermelha"))
	await _tap(KEY_E)
	await _tap(KEY_LEFT)
	await _tap(KEY_E)
	assert_eq(panel.focus_zone, InventoryPanel.FocusZone.RESULT)
	assert_false(WorldState.inventory.has_item(&"peneira"))
	assert_false(WorldState.inventory.has_item(&"fita_vermelha"))
	assert_eq(WorldState.inventory.get_quantity(&"peneira_cruz"), 1)
	var icon: TextureRect = panel.get_node("CenterModal/ResultIcon") as TextureRect
	assert_eq(icon.texture, InventorySystem.CROSS_SIEVE.icon)
	assert_null(icon.material)
	await _tap(KEY_ENTER)
	await _tap(KEY_TAB)
	await _greeting()
	await _choose(&"how")
	assert_eq(_hud.dialogue_session.entry.id, &"vendor.already_helped")
	assert_true(_hud.dialogue_session.entry.text.contains("já amarrou"))
	await _finish()
	assert_true(WorldState.inventory.remove_item(&"peneira_cruz"))
	await _greeting()
	await _choose(&"how")
	assert_true(_hud.dialogue_session.entry.text.contains("já foi entregue"))
	await _finish()
	assert_false(WorldState.inventory.has_item(&"peneira"))
	assert_false(WorldState.stage01.can_grant_quest_item(&"peneira", WorldState.inventory))


func test_handover_survives_real_house_trip_and_cannot_be_repeated() -> void:
	WorldState.stage01.mark_tram_seen()
	await _take_sieve()
	assert_true(WorldState.scene_transition.travel_to(_level, _level.player, HOUSE.resource_path, &"FromCity"))
	await _travel_finished()
	assert_eq(_level.scene_file_path, HOUSE.resource_path)
	assert_eq(WorldState.inventory.get_quantity(&"peneira"), 1)
	assert_true(WorldState.scene_transition.travel_to(_level, _level.player, CITY.resource_path, &"FromHouseInterior"))
	await _travel_finished()
	await _greeting()
	await _choose(&"how")
	assert_eq(_hud.dialogue_session.entry.id, &"vendor.already_helped")
	await _finish()
	assert_eq(WorldState.inventory.get_quantity(&"peneira"), 1)


func test_recovery_keeps_unclaimed_sieve_available_without_restarting_story() -> void:
	WorldState.stage01.advance_to(&"scene_8_climax")
	WorldState.stage01.advance_to(&"incomplete_recovery")
	await _read_tram()
	await _take_sieve()
	assert_eq(WorldState.stage01.phase, &"incomplete_recovery")
	assert_eq(WorldState.inventory.get_quantity(&"peneira"), 1)


func test_new_game_during_gift_clears_modal_trust_and_pending_reward() -> void:
	WorldState.stage01.mark_tram_seen()
	await _recipe()
	await _choose(&"take")
	WorldState.start_new_game()
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_true(_level.player.movement_enabled)
	assert_false(WorldState.stage01.peneira_entregue)
	assert_false(WorldState.stage01.viu_muro_ou_bonde)
	assert_true(WorldState.inventory.get_items().is_empty())


func test_leaving_investigation_during_gift_cannot_commit_reward() -> void:
	WorldState.stage01.mark_tram_seen()
	await _recipe()
	await _choose(&"take")
	WorldState.stage01.advance_to(&"scene_8_climax")
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_false(_hud.dialogue_session.active)
	assert_true(_level.player.movement_enabled)
	assert_false(WorldState.stage01.peneira_entregue)


func test_removed_vendor_area_cannot_commit_pending_gift_or_leave_movement_locked() -> void:
	WorldState.stage01.mark_tram_seen()
	await _recipe()
	await _choose(&"take")
	var area: Area2D = _level.get_node(VENDOR + "/InteractionArea") as Area2D
	area.get_parent().remove_child(area)
	area.free()
	await _finish()
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_true(_level.player.movement_enabled)
	assert_false(WorldState.stage01.peneira_entregue)


func test_existing_cross_sieve_never_causes_a_second_sieve_even_without_story_claim() -> void:
	WorldState.inventory.add_item(InventorySystem.CROSS_SIEVE)
	WorldState.stage01.mark_tram_seen()
	await _greeting()
	await _choose(&"how")
	assert_eq(_hud.dialogue_session.entry.id, &"vendor.already_helped")
	await _finish()
	assert_false(WorldState.inventory.has_item(&"peneira"))
	assert_eq(WorldState.inventory.get_quantity(&"peneira_cruz"), 1)


func test_reentrant_inventory_listener_cannot_duplicate_handover() -> void:
	WorldState.stage01.mark_tram_seen()
	WorldState.inventory.item_added.connect(func(item: ItemData, _quantity: int) -> void:
		if item.id == &"peneira":
			assert_false(_level.call("_give_sieve"))
	)
	watch_signals(WorldState.inventory)
	await _take_sieve()
	assert_eq(WorldState.inventory.get_quantity(&"peneira"), 1)
	assert_signal_emit_count(WorldState.inventory, &"item_added", 1)


func test_f6_and_early_city_keep_legacy_notice_without_quest_rewards() -> void:
	WorldState.reset()
	await _start_at(Vector2(144,560))
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NOTICE)
	await _tap(KEY_E)
	WorldState.start_new_game()
	WorldState.stage01.advance_to(&"scene_2_sunset")
	WorldState.stage01.record_event(&"intro_city")
	await _load(CITY)
	await _start_at(Vector2(144,560))
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NOTICE)
	assert_true((_hud.get_node("Screen/Dialogue/Text") as Label).text.contains("porta entreaberta"))
	await _tap(KEY_E)
	assert_true(WorldState.inventory.get_items().is_empty())
	assert_false(WorldState.stage01.peneira_entregue)


func _greeting() -> void:
	await _start_at(Vector2(144,560))
	assert_eq(_hud.mode, GameplayHUD.ModalMode.STORY)
	assert_eq(_hud.dialogue_session.entry.id, &"hub.vendor")
	await _until(&"vendor.greeting", true)
	assert_eq(_hud.dialogue_session.entry.text, "Psiu! Ele foi embora?")
	assert_false(_level.player.movement_enabled)


func _recipe() -> void:
	await _greeting()
	await _choose(&"how")
	assert_eq(_hud.dialogue_session.entry.id, &"vendor.recipe")
	await _until(&"vendor.recipe", true)


func _take_sieve() -> void:
	await _recipe()
	await _choose(&"take")
	assert_eq(_hud.dialogue_session.entry.id, &"vendor.give")
	await _finish()


func _read_tram() -> void:
	await _start_at(Vector2(176,336))
	await _until(&"street.inquiry_page", true)
	await _tap(KEY_ESCAPE)


func _choices() -> Array[StringName]:
	var ids: Array[StringName] = []
	for choice: DialogueChoiceData in _hud.dialogue_session.get_choices():
		ids.append(choice.id)
	return ids


func _choose(id: StringName) -> void:
	await _until(_hud.dialogue_session.entry.id, true)
	var ids: Array[StringName] = _choices()
	assert_true(id in ids, "Opção disponível: " + String(id))
	for index: int in range(ids.find(id)):
		await _tap(KEY_DOWN)
	await _tap(KEY_E)


func _start_at(at: Vector2) -> void:
	var collider: CollisionShape2D = _level.player.get_node("CollisionShape2D") as CollisionShape2D
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = collider.shape
	query.transform = Transform2D(0.0,at) * collider.transform
	query.collision_mask = 1
	assert_true(_level.player.get_world_2d().direct_space_state.intersect_shape(query).is_empty(), "Pés livres em " + str(at))
	_level.player.position = at
	_level.player.facing_direction = Vector2.UP
	_level.player.call("_update_presentation", Vector2.ZERO)
	await wait_physics_frames(3)
	await _tap(KEY_E)


func _until(id: StringName, decision: bool = false) -> void:
	for index: int in range(100):
		if _hud.dialogue_session.active and _hud.dialogue_session.entry.id == id \
			and (not decision or (_hud.dialogue_session.is_decision() and _hud.dialogue_session.revealed)):
			return
		await _tap(KEY_E)
	assert_true(false, "Trecho esperado: " + String(id))


func _finish() -> void:
	for index: int in range(100):
		if not _hud.dialogue_session.active:
			return
		if _hud.dialogue_session.is_decision():
			await _tap(KEY_ESCAPE)
			return
		await _tap(KEY_E)
	assert_true(false, "Diálogo não terminou")


func _load(scene: PackedScene) -> void:
	var current: Node = get_tree().current_scene
	get_tree().current_scene = _previous
	if current != _previous and is_instance_valid(current):
		current.free()
	_level = scene.instantiate() as HouseLevel
	get_tree().root.add_child(_level)
	get_tree().current_scene = _level
	_hud = _level.get_node("GameplayHUD") as GameplayHUD
	await wait_physics_frames(3)


func _travel_finished() -> void:
	await wait_until(func() -> bool: return not WorldState.scene_transition.is_transitioning, 3.0)
	assert_false(WorldState.scene_transition.is_transitioning)
	_level = get_tree().current_scene as HouseLevel
	_hud = _level.get_node("GameplayHUD") as GameplayHUD
	await wait_physics_frames(3)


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
