extends GutTest
## POIs 4/7 reais: duas páginas, confiança pelo bonde e apresentação sincronizada.

const CITY: PackedScene = preload("res://stages/stage_01_saci/santa_teresa_map.tscn")
const HOUSE: PackedScene = preload("res://stages/stage_01_saci/house_interior.tscn")
const NEWSPAPERS: String = "YSortRoot/SharedProps/Tram/Newspapers"
const BAMBOO: String = "YSortRoot/CrackedBamboo"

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
	_reach_hub()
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
	AudioManager.preferences.reduced_effects = _reduced
	AudioManager.refresh_preferences()
	await wait_process_frames(2)


func test_catalog_validates_routes_preserves_source_and_retains_complete_odt_text() -> void:
	var catalog: Stage01Narrative = StreetCluesScript.create()
	assert_true(catalog.get_validation_errors().is_empty())
	assert_eq(catalog.find_entry(&"tram.newspapers").text, StreetCluesScript.SOURCE.find_entry(&"tram.newspapers").text)
	assert_eq(catalog.find_entry(&"bamboo.crack").text, StreetCluesScript.SOURCE.find_entry(&"bamboo.crack").text)
	assert_eq(catalog.find_entry(&"journal.inquiry").text, WorldState.journal.find_entry(&"clue_inquerito_1917").text)
	assert_eq(catalog.find_entry(&"journal.bamboo").text, WorldState.journal.find_entry(&"clue_bambu_rachado").text)
	assert_true(StreetCluesScript.SOURCE.find_entry(&"tram.newspapers").effects.is_empty())
	assert_eq(StreetCluesScript.SOURCE.find_entry(&"bamboo.crack").next_id, &"")
	assert_eq(HubInvestigationScript.OBSERVATIONS.find_entry(&"hub.tram").next_id, &"")
	assert_eq(StreetCluesScript.MENUS.find_entry(&"street.inquiry_page").choices[0].label, "Ler")


func test_tram_unlocks_trust_and_page_only_after_full_description_then_reads_separately() -> void:
	await _start(false)
	await _until(&"tram.newspapers")
	assert_true(_hud.dialogue_session.entry.text.contains("1917"))
	assert_true(_hud.dialogue_session.entry.text.contains("Brasil inteiro"))
	assert_false(WorldState.stage01.viu_muro_ou_bonde)
	assert_false(WorldState.stage01.has_event(&"tram_inquiry_seen"))
	await _until(&"street.inquiry_page", true)
	assert_true(WorldState.stage01.viu_muro_ou_bonde)
	assert_true(WorldState.stage01.has_event(&"tram_inquiry_seen"))
	assert_true(&"clue_inquerito_1917" in WorldState.stage01.get_unlocked_clues())
	assert_eq(WorldState.stage01.pistas_saci_lidas, 0)
	assert_true(WorldState.stage01.get_read_mural_panels().is_empty())
	assert_true(WorldState.stage01.can_grant_quest_item(&"peneira", WorldState.inventory))
	assert_false(WorldState.stage01.peneira_entregue)
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id, &"journal.inquiry")
	assert_true(_hud.dialogue_session.entry.text.contains("Monteiro Lobato"))
	await _finish()
	assert_eq(WorldState.stage01.pistas_saci_lidas, 1)
	assert_true(_level.player.movement_enabled)
	assert_true(WorldState.inventory.get_items().is_empty())


func test_bamboo_unlocks_its_own_page_and_does_not_give_vendor_trust() -> void:
	await _start(true)
	assert_true((_level.get_node(BAMBOO + "/Wind") as Node2D).visible)
	await _until(&"bamboo.crack")
	assert_true(_hud.dialogue_session.entry.text.contains("mãozinha"))
	assert_true(_hud.dialogue_session.entry.text.contains("risadinha"))
	await _until(&"street.bamboo_page", true)
	assert_true(&"clue_bambu_rachado" in WorldState.stage01.get_unlocked_clues())
	assert_false(WorldState.stage01.viu_muro_ou_bonde)
	assert_eq(WorldState.stage01.pistas_saci_lidas, 0)
	await _tap(KEY_E)
	assert_true(_hud.dialogue_session.entry.text.contains("sete anos"))
	await _finish()
	assert_eq(WorldState.stage01.pistas_saci_lidas, 1)
	assert_false(WorldState.stage01.can_grant_quest_item(&"peneira", WorldState.inventory))


func test_cancelled_descriptions_do_not_unlock_pages_or_trust() -> void:
	for bamboo: bool in [false,true]:
		await _start(bamboo)
		await _until(&"bamboo.crack" if bamboo else &"tram.newspapers")
		await _tap(KEY_E)
		await _tap(KEY_ESCAPE)
		assert_true(_level.player.movement_enabled)
	assert_true(WorldState.stage01.get_unlocked_clues().is_empty())
	assert_false(WorldState.stage01.viu_muro_ou_bonde)
	assert_false(WorldState.stage01.has_event(&"tram_inquiry_seen"))


func test_later_and_cancelled_journal_keep_page_new_and_can_resume_from_map() -> void:
	await _start(false)
	await _until(&"street.inquiry_page", true)
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_eq(WorldState.journal.get_new_count(), 1)
	await _start(false)
	await _until(&"tram.newspapers")
	assert_true(_hud.dialogue_session.entry.text.contains("ainda por ler"))
	await _until(&"street.inquiry_page", true)
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id, &"journal.inquiry")
	await _tap(KEY_ESCAPE)
	assert_false(WorldState.journal.is_read(&"clue_inquerito_1917"))
	await _load(CITY)
	await _read(false)
	assert_true(WorldState.journal.is_read(&"clue_inquerito_1917"))
	assert_eq(WorldState.journal.get_new_count(), 0)


func test_tram_then_bamboo_produce_two_unique_pages_without_items() -> void:
	await _read(false)
	await _read(true)
	_assert_two_pages()


func test_bamboo_then_tram_produce_two_unique_pages_without_mural() -> void:
	await _read(true)
	assert_false(WorldState.stage01.viu_muro_ou_bonde)
	await _read(false)
	_assert_two_pages()


func test_revisits_offer_reread_and_never_duplicate_pages_or_quantity() -> void:
	await _read(false)
	await _read(true)
	await _load(CITY)
	for bamboo: bool in [true,false]:
		await _start(bamboo)
		await _until(&"bamboo.crack" if bamboo else &"tram.newspapers")
		assert_true(_hud.dialogue_session.entry.text.contains("já registrou"))
		await _until(&"street.bamboo_page" if bamboo else &"street.inquiry_page", true)
		assert_eq(_hud.dialogue_session.get_choices()[0].label, "Reler")
		await _tap(KEY_E)
		await _finish()
	_assert_two_pages()
	assert_eq(WorldState.stage01.get_seen_events().count(&"tram_inquiry_seen"), 1)


func test_recovery_allows_both_clues_and_tram_trust_without_regressing_phase() -> void:
	WorldState.stage01.advance_to(&"scene_8_climax")
	WorldState.stage01.advance_to(&"incomplete_recovery")
	await _load(CITY)
	await _read(true)
	assert_false(WorldState.stage01.viu_muro_ou_bonde)
	await _read(false)
	assert_true(WorldState.stage01.viu_muro_ou_bonde)
	assert_eq(WorldState.stage01.phase, &"incomplete_recovery")
	_assert_two_pages()


func test_city_house_round_trip_preserves_pages_native_props_and_safe_arrival() -> void:
	await _read(true)
	await _read(false)
	assert_true(WorldState.scene_transition.travel_to(_level,_level.player,HOUSE.resource_path,&"FromCity"))
	await _travel_finished()
	assert_eq(_level.scene_file_path, HOUSE.resource_path)
	assert_true(WorldState.scene_transition.travel_to(_level,_level.player,CITY.resource_path,&"FromHouseInterior"))
	await _travel_finished()
	assert_eq(_level.player.position, Vector2(856,368))
	assert_true((_level.get_node(NEWSPAPERS) as Node2D).visible)
	assert_true((_level.get_node(BAMBOO) as Node2D).visible)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	_assert_two_pages()


func test_native_props_have_no_body_and_do_not_change_tram_or_bamboo_collisions() -> void:
	for path: String in [NEWSPAPERS,BAMBOO]:
		var prop: Node2D = _level.get_node(path) as Node2D
		assert_true(prop.visible)
		assert_true(prop.find_children("*","CollisionObject2D",true,false).is_empty())
	assert_true(_level.has_node(BAMBOO + "/Art/HandprintPalm"))
	assert_true(_level.has_node(BAMBOO + "/Art/LeftShell"))
	assert_eq((_level.get_node(NEWSPAPERS) as Node2D).global_position, Vector2(176,265))
	assert_eq((_level.get_node(BAMBOO) as Node2D).global_position, Vector2(872,548))
	assert_eq((_level.get_node("YSortRoot/SharedProps/Tram") as Node2D).position, Vector2(176,316))
	assert_eq((_level.get_node("YSortRoot/SharedProps/BambooGrove/Bamboo01") as Node2D).position, Vector2(816,544))
	assert_true(_feet_clear(Vector2(880,552)))
	assert_true(_feet_clear(Vector2(880,528)))


func test_edited_markers_move_visuals_and_interaction_areas() -> void:
	var marker: Marker2D = _level.get_node("PointsOfInterest/Tram") as Marker2D
	marker.position.x += 8
	var bamboo: Marker2D = _level.get_node("YSortRoot/SharedProps/BambooGrove/CrackedBambooSpawn") as Marker2D
	bamboo.position.x += 8
	await wait_physics_frames(3)
	assert_eq((_level.get_node(NEWSPAPERS) as Node2D).global_position, Vector2(184,265))
	assert_eq((_level.get_node("NarrativeInteractions/Tram") as Area2D).global_position, Vector2(184,322))
	assert_eq((_level.get_node(BAMBOO) as Node2D).global_position, Vector2(880,548))


func test_bamboo_and_second_mural_panel_follow_same_clock_and_reduced_effects() -> void:
	var art: MuralArtCatalog = load("res://core/dialogue/stage_01/mural_art.tres") as MuralArtCatalog
	assert_not_null(art.get_panel(2))
	var mural: MuralInvestigation = _level.get_node("YSortRoot/SharedProps/MuralWall/MuralInvestigation") as MuralInvestigation
	mural.art = art
	mural.reload_art()
	var panel: MuralPanel = mural.get_node("Panel02") as MuralPanel
	var bamboo: StreetClueVisual = _level.get_node(BAMBOO) as StreetClueVisual
	for delta: float in [0.5,0.5,1.0,1.0]:
		WorldState.stage01.advance_investigation_time(delta)
		panel._process(0.0)
		bamboo._process(0.0)
		assert_eq((panel.get_node("Art") as Sprite2D).modulate, (bamboo.get_node("Art") as Node2D).modulate)
	var clock: float = WorldState.stage01.investigation_time
	await _load(CITY)
	assert_gte(WorldState.stage01.investigation_time, clock)
	bamboo = _level.get_node(BAMBOO) as StreetClueVisual
	AudioManager.preferences.reduced_effects = true
	AudioManager.refresh_preferences()
	bamboo.start_wind()
	bamboo._process(0.0)
	assert_eq((bamboo.get_node("Art") as Node2D).modulate, Color.WHITE)
	assert_false((bamboo.get_node("Wind") as Node2D).visible)
	await _read(true)
	assert_true(WorldState.journal.is_read(&"clue_bambu_rachado"))


func test_early_city_keeps_empty_tram_intro_and_has_no_quest_props_or_pages() -> void:
	WorldState.start_new_game()
	WorldState.stage01.advance_to(&"scene_2_sunset")
	WorldState.stage01.record_event(&"intro_city")
	await _load(CITY)
	assert_false((_level.get_node(NEWSPAPERS) as Node2D).visible)
	assert_false((_level.get_node(BAMBOO) as Node2D).visible)
	assert_false((_level.get_node("NarrativeInteractions/BambooGrove") as Area2D).monitorable)
	await _approach(Vector2(176,336))
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id, &"city.tram")
	await _finish()
	assert_true(WorldState.stage01.get_unlocked_clues().is_empty())
	assert_false(WorldState.stage01.viu_muro_ou_bonde)


func test_inactive_f6_keeps_native_props_hidden_and_rewards_disabled() -> void:
	WorldState.reset()
	await _load(CITY)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_false((_level.get_node(NEWSPAPERS) as Node2D).visible)
	assert_false((_level.get_node(BAMBOO) as Node2D).visible)
	assert_false((_level.get_node("NarrativeInteractions/Tram") as Area2D).monitorable)
	assert_false((_level.get_node("NarrativeInteractions/BambooGrove") as Area2D).monitorable)
	assert_true(WorldState.journal.get_entries().is_empty())


func test_new_game_during_page_restores_control_and_clears_pages_wind_and_trust() -> void:
	await _start(true)
	await _until(&"street.bamboo_page", true)
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id, &"journal.bamboo")
	WorldState.start_new_game()
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_true(_level.player.movement_enabled)
	await wait_physics_frames(2)
	assert_false((_level.get_node(BAMBOO) as Node2D).visible)
	assert_false((_level.get_node(BAMBOO + "/Wind") as Node2D).visible)
	assert_false(WorldState.stage01.viu_muro_ou_bonde)
	assert_true(WorldState.journal.get_entries().is_empty())


func _reach_hub() -> void:
	for phase: StringName in [&"scene_2_sunset", &"scene_3_house_clean", &"scene_4_dialogue", &"scene_5_whirlwind", &"scene_6_house_chaos", &"scene_7_street_hub"]:
		WorldState.stage01.advance_to(phase)
	WorldState.stage01.record_event(&"intro_street_hub")
	WorldState.stage01.record_event(&"intro_house_chaos")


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


func _start(bamboo: bool) -> void:
	await _approach(Vector2(880,552) if bamboo else Vector2(176,336))
	await _tap(KEY_E)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.STORY)
	assert_eq(_hud.dialogue_session.entry.id, &"hub.bamboo" if bamboo else &"hub.tram")


func _read(bamboo: bool) -> void:
	await _start(bamboo)
	await _until(&"street.bamboo_page" if bamboo else &"street.inquiry_page", true)
	await _tap(KEY_E)
	await _finish()


func _assert_two_pages() -> void:
	assert_eq(WorldState.stage01.pistas_saci_lidas, 2)
	assert_eq(WorldState.journal.get_entries().size(), 2)
	for clue: StringName in [&"clue_inquerito_1917", &"clue_bambu_rachado"]:
		assert_eq(WorldState.stage01.get_unlocked_clues().count(clue), 1)
		assert_eq(WorldState.stage01.get_read_clues().count(clue), 1)
	assert_true(WorldState.stage01.get_read_mural_panels().is_empty())
	assert_false(&"clue_mural_origens" in WorldState.stage01.get_unlocked_clues())
	assert_true(WorldState.inventory.get_items().is_empty())


func _feet_clear(at: Vector2) -> bool:
	var collider: CollisionShape2D = _level.player.get_node("CollisionShape2D") as CollisionShape2D
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = collider.shape
	query.transform = Transform2D(0.0,at) * collider.transform
	query.collision_mask = 1
	return _level.player.get_world_2d().direct_space_state.intersect_shape(query).is_empty()


func _approach(at: Vector2) -> void:
	assert_true(_feet_clear(at), "Pés livres em " + str(at))
	_level.player.position = at
	_level.player.facing_direction = Vector2.UP
	_level.player.call("_update_presentation",Vector2.ZERO)
	await wait_physics_frames(3)


func _until(id: StringName, choice: bool = false) -> void:
	for index: int in range(100):
		if _hud.dialogue_session.active and _hud.dialogue_session.entry.id == id \
			and (not choice or (_hud.dialogue_session.revealed and _hud.dialogue_session.is_decision())):
			return
		await _tap(KEY_E)
	assert_true(false, "Trecho esperado: " + String(id))


func _finish() -> void:
	for index: int in range(100):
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
