extends GutTest
## Banco real, memória compartilhada, recusas e viagens com a física de produção.

const CITY: PackedScene = preload("res://stages/stage_01_saci/santa_teresa_map.tscn")
const HOUSE: PackedScene = preload("res://stages/stage_01_saci/house_interior.tscn")
const PIPE: ItemData = preload("res://core/inventory/items/stage_01/cachimbo_fumo.tres")
const VISUAL_PATH: String = "YSortRoot/SharedProps/PlazaBench/BenchPipe"

var _previous: Node
var _level: HouseLevel
var _hud: GameplayHUD
var _fade: float
var _reduced: bool


func before_each() -> void:
	_previous = get_tree().current_scene
	_fade = WorldState.scene_transition.fade_duration
	_reduced = AudioManager.preferences.reduced_effects
	WorldState.scene_transition.fade_duration = 0.05
	AudioManager.preferences.reduced_effects = false
	WorldState.start_new_game()
	WorldState.stage01.advance_to(&"scene_2_sunset")
	WorldState.stage01.advance_to(&"scene_3_house_clean")
	WorldState.stage01.record_event(&"intro_house_clean")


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
	AudioManager.preferences.reduced_effects = _reduced
	AudioManager.refresh_preferences()
	await wait_process_frames(2)


func test_catalog_is_local_and_bench_has_only_one_interaction_area() -> void:
	await _city()
	var bench: PlazaBenchInvestigation = _bench()
	assert_true(bench.narrative.get_validation_errors().is_empty())
	assert_eq(bench.narrative.find_entry(&"hub.plaza").next_id, &"bench.pipe")
	assert_eq(bench.narrative.find_entry(&"pipe.keep").choices[0].label, "Guardar")
	assert_eq(bench.narrative.find_entry(&"pipe.keep").choices[1].label, "Deixar")
	assert_eq(HouseInvestigationScript.SOURCE.find_entry(&"pipe.keep").choices[0].label, "Sim")
	assert_true(HouseInvestigationScript.SOURCE.find_entry(&"pipe.memory_bamboo").effects.is_empty())
	assert_eq(HubInvestigationScript.OBSERVATIONS.find_entry(&"hub.plaza").next_id, &"")
	var visual: BenchPipeVisual = _visual()
	assert_true(visual.visible)
	assert_true(visual.find_children("*", "CollisionObject2D", true, false).is_empty())
	var sprite: Sprite2D = visual.get_node("Sprite2D") as Sprite2D
	assert_same(sprite.texture, PIPE.icon)
	assert_not_null(sprite.material)
	assert_eq(sprite.scale, Vector2(0.75, 0.75))
	assert_eq(PIPE.icon.resource_path, "res://assets/art/items/stage_01/cachimbo_fumo.png")


func test_bench_memory_is_complete_and_reading_and_pickup_are_separate() -> void:
	await _city()
	await _start()
	assert_false(_level.player.movement_enabled)
	await _until(&"pipe.memory_bamboo")
	assert_eq(_hud.dialogue_session.entry.speaker, "Saci")
	for text: String in ["bambu", "Sete anos", "setenta e sete", "cogumelo"]:
		assert_true(_hud.dialogue_session.entry.text.contains(text))
	await _until(&"pipe.memory_origins")
	assert_true(_hud.dialogue_session.entry.text.contains("Saci-Cererê"))
	await _until(&"journal.origin")
	assert_true(WorldState.stage01.cachimbo_memoria)
	assert_true(&"clue_origem_saci" in WorldState.stage01.get_unlocked_clues())
	assert_eq(WorldState.stage01.pistas_saci_lidas, 0)
	assert_false(WorldState.inventory.has_item(PIPE.id))
	await _until(&"pipe.keep", true)
	assert_eq(WorldState.stage01.pistas_saci_lidas, 1)
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id, &"pipe.kept")
	assert_eq(WorldState.inventory.get_quantity(PIPE.id), 1)
	assert_false(_visual().visible)
	await _finish()
	assert_true(_level.player.movement_enabled)
	await _start()
	assert_eq(_hud.dialogue_session.entry.next_id, &"")
	assert_true(_hud.dialogue_session.entry.text.contains("vazio"))
	await _finish()
	_assert_unique()


func test_leave_and_revisit_skip_completed_memory_and_reading() -> void:
	await _city()
	await _start()
	await _until(&"pipe.keep", true)
	await _leave()
	assert_true(_visual().visible)
	assert_false(WorldState.stage01.is_quest_item_claimed(PIPE.id))
	await _load(CITY)
	await _start()
	await _until(&"bench.pipe")
	assert_eq(_hud.dialogue_session.entry.next_id, &"pipe.keep")
	await _until(&"pipe.keep", true)
	await _tap(KEY_E)
	await _finish()
	_assert_unique()


func test_cancel_before_first_memory_acknowledgement_does_not_mark_it_seen() -> void:
	await _city()
	await _start()
	await _until(&"pipe.memory_bamboo")
	await _tap(KEY_ESCAPE)
	assert_false(WorldState.stage01.has_event(&"pipe_memory_bamboo"))
	assert_false(WorldState.stage01.cachimbo_memoria)
	assert_true(WorldState.stage01.get_unlocked_clues().is_empty())
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_true(_level.player.movement_enabled)
	await _start()
	await _until(&"bench.pipe")
	assert_eq(_hud.dialogue_session.entry.next_id, &"pipe.memory_bamboo")


func test_interrupted_memory_resumes_at_second_chunk_without_replaying_first() -> void:
	await _city()
	await _start()
	await _until(&"pipe.memory_origins")
	assert_true(WorldState.stage01.has_event(&"pipe_memory_bamboo"))
	assert_false(WorldState.stage01.cachimbo_memoria)
	await _load(CITY)
	await _start()
	await _until(&"bench.pipe")
	assert_eq(_hud.dialogue_session.entry.next_id, &"pipe.memory_origins")
	await _until(&"pipe.keep", true)
	await _tap(KEY_E)
	await _finish()
	_assert_unique()


func test_cancelled_journal_resumes_page_without_replaying_memory_or_counting_read() -> void:
	await _city()
	await _start()
	await _until(&"journal.origin")
	await _tap(KEY_ESCAPE)
	assert_eq(WorldState.stage01.pistas_saci_lidas, 0)
	await _load(CITY)
	await _start()
	await _until(&"bench.pipe")
	assert_eq(_hud.dialogue_session.entry.next_id, &"journal.origin")
	await _until(&"pipe.keep", true)
	await _leave()
	assert_eq(WorldState.stage01.pistas_saci_lidas, 1)
	assert_false(WorldState.inventory.has_item(PIPE.id))


func test_house_first_pickup_and_consumption_keep_bench_empty() -> void:
	await _load(HOUSE)
	await _start(true)
	await _until(&"pipe.keep", true)
	await _tap(KEY_E)
	await _finish()
	await _city()
	assert_false(_visual().visible)
	await _empty_bench()
	assert_true(WorldState.inventory.remove_item(PIPE.id))
	await _load(CITY)
	assert_false(_visual().visible)
	await _empty_bench()
	assert_eq(WorldState.inventory.get_quantity(PIPE.id), 0)
	assert_true(WorldState.stage01.is_quest_item_claimed(PIPE.id))
	assert_eq(WorldState.stage01.get_seen_events().count(&"pipe_memory"), 1)
	assert_eq(WorldState.stage01.pistas_saci_lidas, 1)


func test_house_first_refusal_then_bench_pickup_share_memory_and_quantity() -> void:
	await _load(HOUSE)
	await _start(true)
	await _until(&"pipe.keep", true)
	await _leave()
	await _city()
	assert_true(_visual().visible)
	await _start()
	await _until(&"bench.pipe")
	assert_eq(_hud.dialogue_session.entry.next_id, &"pipe.keep")
	await _until(&"pipe.keep", true)
	await _tap(KEY_E)
	await _finish()
	_assert_unique()


func test_house_memory_with_unread_page_resumes_journal_in_plaza() -> void:
	await _load(HOUSE)
	await _start(true)
	await _until(&"journal.origin")
	await _tap(KEY_ESCAPE)
	await _city()
	await _start()
	await _until(&"bench.pipe")
	assert_eq(_hud.dialogue_session.entry.next_id, &"journal.origin")
	await _until(&"pipe.keep", true)
	await _tap(KEY_E)
	await _finish()
	_assert_unique()


func test_house_partial_memory_checkpoint_is_shared_with_plaza() -> void:
	await _load(HOUSE)
	await _start(true)
	await _until(&"pipe.memory_origins")
	await _tap(KEY_ESCAPE)
	await _city()
	await _start()
	await _until(&"bench.pipe")
	assert_eq(_hud.dialogue_session.entry.next_id, &"pipe.memory_origins")
	assert_eq(WorldState.stage01.pistas_saci_lidas, 0)


func test_plaza_first_real_round_trip_never_recreates_pipe_in_house_or_city() -> void:
	await _city()
	await _start()
	await _until(&"pipe.keep", true)
	await _tap(KEY_E)
	await _finish()
	await _approach(Vector2(856,368), Vector2.UP)
	await _tap(KEY_E)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.DOOR_CONFIRM)
	await _tap(KEY_E)
	await _travel_finished()
	assert_eq(_level.scene_file_path, HOUSE.resource_path)
	var pipe: NarrativePipe = _level.get_node("YSortRoot/State_Organized/Pipe") as NarrativePipe
	assert_false(pipe.visible)
	assert_false(pipe.monitorable)
	assert_true(WorldState.scene_transition.travel_to(_level, _level.player, CITY.resource_path, &"FromHouseInterior"))
	await _travel_finished()
	assert_eq(_level.player.position, Vector2(856,368))
	assert_false(_visual().visible)
	await _empty_bench()
	_assert_unique()


func test_recovery_keeps_unclaimed_pipe_and_completed_memory_without_new_arrival() -> void:
	await _city()
	await _start()
	await _until(&"pipe.keep", true)
	await _leave()
	assert_true(WorldState.stage01.advance_to(&"scene_8_climax"))
	assert_true(WorldState.stage01.advance_to(&"incomplete_recovery"))
	await _load(CITY)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_true(_visual().visible)
	await _start()
	await _until(&"bench.pipe")
	assert_eq(_hud.dialogue_session.entry.next_id, &"pipe.keep")
	await _until(&"pipe.keep", true)
	await _tap(KEY_E)
	await _finish()
	await _load(CITY)
	assert_false(_visual().visible)
	await _empty_bench()
	_assert_unique()


func test_memory_effect_restores_on_cancel_preferences_reset_and_scene_exit() -> void:
	await _city()
	await _start()
	await _until(&"pipe.memory_bamboo")
	var light: CanvasModulate = _level.get_node("CityModulate") as CanvasModulate
	assert_eq(light.color, SantaTeresaMap.STREET_HUB * Color(0.86,0.89,0.96))
	AudioManager.preferences.reduced_effects = true
	AudioManager.refresh_preferences()
	assert_eq(light.color, SantaTeresaMap.STREET_HUB)
	var age: float = _visual().get("_age")
	await wait_process_frames(3)
	assert_eq(_visual().get("_age"), age)
	AudioManager.preferences.reduced_effects = false
	AudioManager.refresh_preferences()
	assert_ne(light.color, SantaTeresaMap.STREET_HUB)
	await _tap(KEY_ESCAPE)
	assert_eq(light.color, SantaTeresaMap.STREET_HUB)
	await _start()
	await _until(&"pipe.memory_bamboo")
	await _load(CITY)
	assert_eq((_level.get_node("CityModulate") as CanvasModulate).color, SantaTeresaMap.STREET_HUB)
	WorldState.reset()
	await wait_physics_frames(3)
	assert_false(_visual().visible)
	assert_false(_bench().monitorable)
	assert_eq((_level.get_node("CityModulate") as CanvasModulate).color, Color.WHITE)


func test_visual_and_area_follow_marker_and_early_city_has_no_pipe() -> void:
	await _load(CITY)
	assert_false(_visual().visible)
	assert_false(_bench().monitorable)
	await _city()
	var anchor: Marker2D = _level.get_node("PointsOfInterest/PlazaBench") as Marker2D
	anchor.position += Vector2(8,0)
	await wait_physics_frames(3)
	assert_eq(_visual().global_position, anchor.global_position + Vector2(-10,-18))
	assert_eq(_bench().global_position, anchor.global_position + Vector2(0,12))
	await _approach(Vector2(520,416), Vector2.UP)
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id, &"hub.plaza")
	assert_true(_feet_clear(Vector2(520,416)))


func _city() -> void:
	for phase: StringName in [&"scene_4_dialogue", &"scene_5_whirlwind", &"scene_6_house_chaos", &"scene_7_street_hub"]:
		WorldState.stage01.advance_to(phase)
	WorldState.stage01.record_event(&"intro_house_chaos")
	WorldState.stage01.record_event(&"intro_street_hub")
	await _load(CITY)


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


func _start(in_house: bool = false) -> void:
	var at: Vector2 = Vector2(380,410) if in_house else Vector2(512,416)
	assert_true(_feet_clear(at))
	await _approach(at, Vector2.UP)
	await _tap(KEY_E)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.STORY)
	assert_eq(_hud.dialogue_session.entry.id, &"clean.pipe" if in_house else &"hub.plaza")


func _empty_bench() -> void:
	await _start()
	assert_eq(_hud.dialogue_session.entry.next_id, &"")
	assert_true(_hud.dialogue_session.entry.text.contains("vazio"))
	assert_false(_hud.dialogue_session.entry.text.contains("fumaça"))
	assert_false(_hud.dialogue_session.entry.text.contains("apoiado"))
	await _finish()
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)


func _leave() -> void:
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id, &"pipe.left")
	await _finish()


func _assert_unique() -> void:
	assert_eq(WorldState.inventory.get_quantity(PIPE.id), 1)
	assert_eq(WorldState.stage01.get_read_clues().count(&"clue_origem_saci"), 1)
	assert_eq(WorldState.stage01.get_unlocked_clues().count(&"clue_origem_saci"), 1)
	assert_eq(WorldState.stage01.get_seen_events().count(&"pipe_memory"), 1)
	assert_eq(WorldState.stage01.get_seen_events().count(&"pipe_memory_bamboo"), 1)
	assert_eq(WorldState.stage01.pistas_saci_lidas, 1)


func _visual() -> BenchPipeVisual:
	return _level.get_node(VISUAL_PATH) as BenchPipeVisual


func _bench() -> PlazaBenchInvestigation:
	return _level.get_node("NarrativeInteractions/PlazaBench") as PlazaBenchInvestigation


func _approach(at: Vector2, facing: Vector2) -> void:
	_level.player.position = at
	_level.player.facing_direction = facing
	_level.player.call("_update_presentation", Vector2.ZERO)
	await wait_physics_frames(3)


func _until(id: StringName, choice: bool = false) -> void:
	for index: int in range(80):
		if _hud.dialogue_session.active and _hud.dialogue_session.entry.id == id \
			and (not choice or (_hud.dialogue_session.revealed and _hud.dialogue_session.is_decision())):
			return
		await _tap(KEY_E)
	assert_true(false, "Trecho esperado: " + String(id))


func _finish() -> void:
	for index: int in range(80):
		if not _hud.dialogue_session.active:
			return
		await _tap(KEY_E)
	assert_true(false, "Diálogo não terminou")


func _travel_finished() -> void:
	await wait_until(func() -> bool: return not WorldState.scene_transition.is_transitioning, 3.0)
	assert_false(WorldState.scene_transition.is_transitioning)
	_level = get_tree().current_scene as HouseLevel
	_hud = _level.get_node("GameplayHUD") as GameplayHUD
	await wait_physics_frames(3)


func _feet_clear(at: Vector2) -> bool:
	var collider: CollisionShape2D = _level.player.get_node("CollisionShape2D") as CollisionShape2D
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = collider.shape
	query.transform = Transform2D(0.0, at) * collider.transform
	query.collision_mask = 1
	return _level.get_world_2d().direct_space_state.intersect_shape(query).is_empty()


func _tap(key: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	await wait_process_frames(2)
	event = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	Input.parse_input_event(event)
	await wait_process_frames(2)
