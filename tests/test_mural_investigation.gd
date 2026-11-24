extends GutTest
## Artes reais no fluxo final; texturas em memória cobrem falhas e compatibilidade.

const CITY: PackedScene = preload("res://stages/stage_01_saci/santa_teresa_map.tscn")
const HOUSE: PackedScene = preload("res://stages/stage_01_saci/house_interior.tscn")
const PRODUCTION_ART: MuralArtCatalog = preload("res://core/dialogue/stage_01/mural_art.tres")
const ROOT_PATH: String = "YSortRoot/SharedProps/MuralWall/MuralInvestigation"

var _previous: Node
var _level: HouseLevel
var _hud: GameplayHUD
var _art: MuralArtCatalog
var _fade: float
var _reduced: bool


func before_each() -> void:
	_previous = get_tree().current_scene
	_fade = WorldState.scene_transition.fade_duration
	_reduced = AudioManager.preferences.reduced_effects
	WorldState.scene_transition.fade_duration = 0.05
	AudioManager.preferences.reduced_effects = false
	WorldState.start_new_game()
	for phase: StringName in [&"scene_2_sunset", &"scene_3_house_clean", &"scene_4_dialogue", &"scene_5_whirlwind", &"scene_6_house_chaos", &"scene_7_street_hub"]:
		WorldState.stage01.advance_to(phase)
	WorldState.stage01.record_event(&"intro_house_chaos")
	WorldState.stage01.record_event(&"intro_street_hub")
	_art = _make_art()
	await _load(CITY)


func after_each() -> void:
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right", &"interact", &"open_inventory"]:
		Input.action_release(action)
	get_tree().paused = false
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


func test_production_art_uses_received_pngs_without_granting_unread_clues() -> void:
	_use_production_art()
	await wait_physics_frames(2)
	assert_true(PRODUCTION_ART.has_all_panels())
	assert_true(PRODUCTION_ART.can_paint())
	assert_true(PRODUCTION_ART.get_mischief_frames().is_empty())
	for index: int in range(1,7):
		assert_true(_panel(index).visible)
		assert_true(_panel(index).monitorable)
		var texture: AtlasTexture = PRODUCTION_ART.get_panel(index) as AtlasTexture
		assert_not_null(texture)
		assert_true(texture.atlas.resource_path.begins_with("res://assets/art/props/stage_01/mural/muro_quadro_"))
		assert_eq(texture.get_size(), Vector2(40,48))
		assert_eq(texture.margin, Rect2(0,12,0,24))
		# get_image retorna somente a região; a margem é aplicada ao desenhar.
		assert_eq(texture.get_image().get_size(), Vector2i(40,24))
		assert_eq(texture.get_image().get_pixel(20,12), texture.atlas.get_image().get_pixel(32,37))
	assert_false(WorldState.stage01.has_event(&"intro_mural"))
	assert_true(WorldState.stage01.get_read_mural_panels().is_empty())
	assert_eq(WorldState.stage01.pistas_saci_lidas, 0)


func test_missing_catalog_still_keeps_blank_slots_hidden_and_disabled() -> void:
	_root().art = MuralArtCatalog.new()
	_root().reload_art()
	await wait_physics_frames(2)
	for index: int in range(1,7):
		assert_false(_panel(index).visible)
		assert_false(_panel(index).monitorable)
	assert_false(WorldState.stage01.has_event(&"intro_mural"))
	assert_true(WorldState.stage01.get_read_mural_panels().is_empty())


func test_catalog_round_trip_preserves_real_regions_and_all_painted_variants() -> void:
	var copy: MuralArtCatalog = PRODUCTION_ART.duplicate(true) as MuralArtCatalog
	var path: String = "user://mural_catalog_round_trip.tres"
	assert_eq(ResourceSaver.save(copy, path), OK)
	var restored: MuralArtCatalog = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MuralArtCatalog
	assert_true(restored.has_all_panels())
	assert_true(restored.can_paint())
	for index: int in range(1,7):
		var picture: AtlasTexture = restored.get_panel(index) as AtlasTexture
		assert_eq(picture.region, Rect2(12,25,40,24))
		assert_eq(picture.margin, Rect2(0,12,0,24))
	for symbol: StringName in MuralArtCatalog.SYMBOLS:
		var picture: AtlasTexture = restored.get_painted_panel(symbol) as AtlasTexture
		assert_not_null(picture)
		assert_true(picture.atlas.resource_path.begins_with("res://assets/art/props/stage_01/mural/"))
	assert_true(restored.get_mischief_frames().is_empty())
	assert_eq(DirAccess.remove_absolute(path), OK)


func test_catalog_validates_targets_preserves_source_and_includes_full_insights() -> void:
	var catalog: Stage01Narrative = MuralInvestigationScript.create()
	assert_true(catalog.get_validation_errors().is_empty())
	for index: int in [1,3,4]:
		var id: StringName = StringName("mural.panel_%d" % index)
		assert_true(catalog.find_entry(id).text.begins_with(MuralInvestigationScript.SOURCE.find_entry(id).text))
		assert_gt(catalog.find_entry(id).text.length(), MuralInvestigationScript.SOURCE.find_entry(id).text.length())
	assert_eq(MuralInvestigationScript.SOURCE.find_entry(&"mural.panel_1").effects, PackedStringArray(["read_mural_panel:1"]))
	assert_eq(MuralInvestigationScript.SOURCE.find_entry(&"mural.symbols").choices[0].effect_id, &"paint_gorro")
	assert_eq(HubInvestigationScript.OBSERVATIONS.find_entry(&"hub.mural").next_id, &"")


func test_art_validation_rejects_absent_wrong_size_transparent_and_partial_animation() -> void:
	var art: MuralArtCatalog = MuralArtCatalog.new()
	art.panel_paths = PackedStringArray(["res://assets/art/props/stage_01/street/mural/not_delivered.png"])
	assert_null(art.get_panel(1))
	art.panel_textures = [_texture(Vector2i(32,32), Color.RED)]
	assert_null(art.get_panel(1))
	art.panel_textures = [_texture(Vector2i(40,48), Color.TRANSPARENT)]
	assert_null(art.get_panel(1))
	var outside: AtlasTexture = AtlasTexture.new()
	outside.atlas = _texture(Vector2i(64,64), Color.RED)
	outside.region = Rect2(40,20,40,24)
	outside.margin = Rect2(0,12,0,24)
	art.panel_textures = [outside]
	assert_null(art.get_panel(1))
	assert_null(art.get_panel(0))
	assert_null(art.get_panel(7))
	assert_null(art.get_symbol(&"invalid"))
	art.mischief_textures = [_texture(Vector2i(40,48), Color.RED)]
	assert_true(art.get_mischief_frames().is_empty())
	assert_true(_art.has_all_panels())
	assert_true(_art.can_paint())
	assert_eq(_art.get_mischief_frames().size(), 6)


func test_all_six_panels_are_reachable_by_e_and_follow_real_markers() -> void:
	WorldState.stage01.record_event(&"intro_mural")
	for index: int in range(1,7):
		await _start(index)
		assert_eq(_hud.dialogue_session.entry.id, StringName("mural.panel_%d" % index))
		assert_false(_level.player.movement_enabled)
		await _tap(KEY_ESCAPE)
		assert_true(_level.player.movement_enabled)
	assert_true(WorldState.stage01.get_read_mural_panels().is_empty())
	var marker: Marker2D = _level.get_node("YSortRoot/SharedProps/MuralWall/Panel01") as Marker2D
	marker.position.x += 8
	await wait_physics_frames(3)
	assert_eq(_panel(1).global_position, marker.global_position + Vector2(0,34))
	assert_eq((_panel(1).get_node("Art") as Sprite2D).global_position, marker.global_position)


func test_arrival_is_confirmed_once_and_cancel_does_not_mark_it_seen() -> void:
	await _start(2)
	assert_eq(_hud.dialogue_session.entry.id, &"mural.arrival")
	assert_true(_hud.dialogue_session.entry.text.contains("tinta fresca"))
	await _tap(KEY_ESCAPE)
	assert_false(WorldState.stage01.has_event(&"intro_mural"))
	await _start(2)
	await _until(&"mural.panel_2")
	assert_true(WorldState.stage01.has_event(&"intro_mural"))
	assert_false(WorldState.stage01.viu_muro_ou_bonde)
	await _finish()
	assert_true(WorldState.stage01.viu_muro_ou_bonde)
	await _load(CITY)
	await _start(1)
	assert_eq(_hud.dialogue_session.entry.id, &"mural.panel_1")


func test_five_panels_in_reverse_order_unlock_exactly_one_read_clue() -> void:
	_use_production_art()
	WorldState.stage01.record_event(&"intro_mural")
	for index: int in [5,4,3,2]:
		await _start(index)
		await _finish()
		assert_true(WorldState.stage01.viu_muro_ou_bonde)
		assert_eq(WorldState.stage01.pistas_saci_lidas, 0)
		assert_false(&"clue_mural_origens" in WorldState.stage01.get_unlocked_clues())
	await _start(1)
	await _finish()
	assert_eq(WorldState.stage01.get_read_mural_panels().size(), 5)
	assert_eq(WorldState.stage01.get_unlocked_clues().count(&"clue_mural_origens"), 1)
	assert_eq(WorldState.stage01.pistas_saci_lidas, 1)
	await _start(1)
	await _finish()
	assert_eq(WorldState.stage01.pistas_saci_lidas, 1)
	assert_true(WorldState.inventory.get_items().is_empty())
	assert_true(WorldState.stage01.can_grant_quest_item(&"peneira", WorldState.inventory))
	assert_false(WorldState.stage01.peneira_entregue)


func test_partial_text_never_marks_a_panel_or_unlocks_vendor_trust() -> void:
	WorldState.stage01.record_event(&"intro_mural")
	await _start(1)
	await _tap(KEY_E)
	await _tap(KEY_ESCAPE)
	assert_false(WorldState.stage01.viu_muro_ou_bonde)
	assert_true(WorldState.stage01.get_read_mural_panels().is_empty())
	assert_false(WorldState.stage01.can_grant_quest_item(&"peneira", WorldState.inventory))


func test_panels_in_mixed_order_count_once_and_sixth_does_not_replace_a_missing_panel() -> void:
	WorldState.stage01.record_event(&"intro_mural")
	for index: int in [6,1,2,4,5,1]:
		await _start(index)
		await _finish()
	assert_eq(WorldState.stage01.pistas_saci_lidas, 0)
	assert_false(&"clue_mural_origens" in WorldState.stage01.get_unlocked_clues())
	await _start(3)
	await _finish()
	assert_eq(WorldState.stage01.get_read_mural_panels().size(), 6)
	assert_eq(WorldState.stage01.pistas_saci_lidas, 1)


func test_overview_menu_is_keyboard_driven_and_hides_missing_art() -> void:
	WorldState.stage01.record_event(&"intro_mural")
	_art.panel_textures[3] = null
	_root().reload_art()
	await _approach(Vector2(800,184))
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id, &"hub.mural")
	await _until(&"mural.menu", true)
	var ids: Array[StringName] = []
	for choice: DialogueChoiceData in _hud.dialogue_session.get_choices():
		ids.append(choice.id)
	assert_false(&"panel_4" in ids)
	assert_eq(ids.size(), 6)
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id, &"mural.panel_2")
	await _finish()
	assert_eq(WorldState.stage01.get_read_mural_panels(), [2])


func test_sixth_panel_can_be_left_then_painted_without_counting_six_base_clues() -> void:
	await _sixth_choice()
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id, &"mural.leave")
	await _finish()
	assert_false(WorldState.stage01.muro_pintado)
	assert_eq(WorldState.stage01.pistas_saci_lidas, 0)
	assert_eq(WorldState.stage01.get_read_mural_panels(), [6])
	assert_true((_panel(6).get_node("PaintBrush") as Node2D).visible)
	await _sixth_choice()
	await _tap(KEY_E)
	await _until(&"mural.symbols", true)
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	assert_eq(WorldState.stage01.muro_simbolo_escolhido, &"bambu")
	assert_same((_panel(6).get_node("Decal") as Sprite2D).texture, _art.get_symbol(&"bambu"))
	assert_false((_panel(6).get_node("PaintBrush") as Node2D).visible)
	await _finish()
	await _start(6)
	assert_true(_hud.dialogue_session.entry.text.contains("bambu"))
	assert_eq(_hud.dialogue_session.entry.next_id, &"")
	await _finish()
	assert_false(WorldState.stage01.paint_mural(&"gorro"))


func test_each_symbol_has_its_own_decal_and_future_saci_condition() -> void:
	await _paint_symbol(&"redemoinho")
	var context: DialogueContext = _hud.dialogue_context
	for symbol: StringName in MuralArtCatalog.SYMBOLS:
		assert_eq(context.allows(StringName("painted_%s" % symbol)), symbol == &"redemoinho")
		assert_eq(context.allows(MuralInvestigationScript.SOURCE.find_entry(StringName("friendship.paint_%s" % symbol)).condition_id), symbol == &"redemoinho")
	assert_same((_panel(6).get_node("Decal") as Sprite2D).texture, _art.get_symbol(&"redemoinho"))


func test_cancel_in_symbol_menu_does_not_paint_or_consume_items() -> void:
	await _sixth_choice()
	await _tap(KEY_E)
	await _until(&"mural.symbols", true)
	await _tap(KEY_ESCAPE)
	assert_false(WorldState.stage01.muro_pintado)
	assert_false((_panel(6).get_node("Decal") as Sprite2D).visible)
	assert_true(_level.player.movement_enabled)
	assert_true(WorldState.inventory.get_items().is_empty())
	await _paint_symbol(&"gorro")
	assert_eq(WorldState.stage01.muro_simbolo_escolhido, &"gorro")


func test_missing_symbols_do_not_offer_an_invisible_painting() -> void:
	_art.symbol_textures.clear()
	_root().reload_art()
	WorldState.stage01.record_event(&"intro_mural")
	await _start(6)
	assert_eq(_hud.dialogue_session.entry.next_id, &"")
	await _finish()
	assert_false(WorldState.stage01.muro_pintado)


func test_art_removed_mid_read_or_mid_choice_cannot_commit_progress() -> void:
	WorldState.stage01.record_event(&"intro_mural")
	await _start(1)
	_art.panel_textures[0] = null
	await _finish()
	assert_false(WorldState.stage01.viu_muro_ou_bonde)
	assert_true(WorldState.stage01.get_read_mural_panels().is_empty())
	await _sixth_choice()
	await _tap(KEY_E)
	await _until(&"mural.symbols", true)
	_art.symbol_textures.clear()
	assert_false(_hud.dialogue_session.choose(&"gorro"))
	assert_false(WorldState.stage01.muro_pintado)
	await _tap(KEY_ESCAPE)
	assert_true(_level.player.movement_enabled)


func test_painting_survives_real_house_trip_recovery_and_epilogue() -> void:
	_use_production_art()
	await _paint_symbol(&"gorro")
	var time_before: float = WorldState.stage01.investigation_time
	assert_true(WorldState.scene_transition.travel_to(_level, _level.player, HOUSE.resource_path, &"FromCity"))
	await _travel_finished()
	assert_eq(_level.scene_file_path, HOUSE.resource_path)
	assert_true(WorldState.scene_transition.travel_to(_level, _level.player, CITY.resource_path, &"FromHouseInterior"))
	await _travel_finished()
	assert_gte(WorldState.stage01.investigation_time, time_before)
	_root().art = _art
	_root().reload_art()
	assert_same((_panel(6).get_node("Art") as Sprite2D).texture, _art.get_painted_panel(&"gorro"))
	assert_false((_panel(6).get_node("Decal") as Sprite2D).visible)
	WorldState.stage01.advance_to(&"scene_8_climax")
	WorldState.stage01.advance_to(&"incomplete_recovery")
	await _load(CITY)
	await _start(1)
	await _finish()
	assert_true(1 in WorldState.stage01.get_read_mural_panels())
	WorldState.stage01.advance_to(&"scene_7_street_hub")
	WorldState.stage01.advance_to(&"scene_8_climax")
	var inventory: InventorySystem = WorldState.inventory
	inventory.add_item(load("res://core/inventory/items/stage_01/peneira_cruz.tres") as ItemData)
	inventory.add_item(load("res://core/inventory/items/stage_01/garrafa_vazia.tres") as ItemData)
	assert_true(WorldState.stage01.resolve_ending(WorldStateLogic.Outcome.CAPTURE, inventory))
	assert_same((_panel(6).get_node("Art") as Sprite2D).texture, _art.get_painted_panel(&"gorro"))
	assert_eq(WorldState.stage01.muro_simbolo_escolhido, &"gorro")
	await wait_physics_frames(2)
	assert_false(_panel(6).monitorable)


func test_shared_clock_and_resonance_are_pure_and_resettable() -> void:
	var state: Stage01State = Stage01State.new()
	state.advance_investigation_time(2.0)
	assert_eq(state.investigation_time, 0.0)
	state.begin()
	for phase: StringName in [&"scene_2_sunset", &"scene_3_house_clean", &"scene_4_dialogue", &"scene_5_whirlwind", &"scene_6_house_chaos", &"scene_7_street_hub"]:
		state.advance_to(phase)
	watch_signals(state)
	state.advance_investigation_time(2.0)
	assert_almost_eq(state.get_bamboo_resonance(), 1.0, 0.0001)
	state.advance_investigation_time(2.0)
	assert_almost_eq(state.get_bamboo_resonance(), 0.0, 0.0001)
	state.advance_investigation_time(NAN)
	state.advance_investigation_time(INF)
	state.advance_investigation_time(-3.0)
	assert_eq(state.investigation_time, 4.0)
	assert_signal_emit_count(state, &"changed", 0)
	var time_before: float = WorldState.stage01.investigation_time
	get_tree().paused = true
	WorldState._process(2.0)
	assert_eq(WorldState.stage01.investigation_time, time_before)
	get_tree().paused = false
	state.reset()
	assert_eq(state.investigation_time, 0.0)


func test_animation_freezes_during_reading_and_reduced_effects_disable_motion_and_glow() -> void:
	var fifth: MuralPanel = _panel(5)
	var sprite: Sprite2D = fifth.get_node("Art") as Sprite2D
	var samples: Dictionary[int,bool] = {}
	for index: int in range(6):
		fifth._process(0.125)
		samples[sprite.texture.get_instance_id()] = true
	assert_eq(samples.size(), 6)
	WorldState.stage01.record_event(&"intro_mural")
	await _start(1)
	var frozen: Texture2D = sprite.texture
	fifth._process(0.375)
	assert_same(sprite.texture, frozen)
	await _tap(KEY_ESCAPE)
	AudioManager.preferences.reduced_effects = true
	fifth._process(0.25)
	_panel(2)._process(0.0)
	assert_same(sprite.texture, _art.get_panel(5))
	assert_eq((_panel(2).get_node("Art") as Sprite2D).modulate, Color.WHITE)
	AudioManager.preferences.reduced_effects = false
	_panel(2)._process(0.0)
	assert_eq((_panel(2).get_node("Art") as Sprite2D).modulate, Color.WHITE.lerp(Color(1.22,1.14,0.94), WorldState.stage01.get_bamboo_resonance()))


func test_recovery_allows_first_paint_and_reset_clears_decal_and_interactions() -> void:
	WorldState.stage01.advance_to(&"scene_8_climax")
	WorldState.stage01.advance_to(&"incomplete_recovery")
	await _paint_symbol(&"gorro")
	assert_eq(WorldState.stage01.muro_simbolo_escolhido, &"gorro")
	WorldState.reset()
	await wait_physics_frames(3)
	assert_false((_panel(6).get_node("Decal") as Sprite2D).visible)
	for index: int in range(1,7):
		assert_false(_panel(index).monitorable)
	assert_eq(WorldState.stage01.investigation_time, 0.0)
	assert_true(WorldState.stage01.get_read_mural_panels().is_empty())


func test_new_game_during_symbol_choice_closes_modal_without_paint_or_stale_lock() -> void:
	await _sixth_choice()
	await _tap(KEY_E)
	await _until(&"mural.symbols", true)
	WorldState.start_new_game()
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_true(_level.player.movement_enabled)
	assert_false(WorldState.stage01.muro_pintado)
	assert_true(WorldState.stage01.get_read_mural_panels().is_empty())
	await wait_physics_frames(2)
	assert_false(_panel(6).monitorable)


func test_real_gorro_choice_replaces_complete_sixth_picture() -> void:
	await _assert_received_painting(&"gorro", "muro_quadro_6_gorro.png")


func test_real_bambu_choice_replaces_complete_sixth_picture() -> void:
	await _assert_received_painting(&"bambu", "muro_quadro_6_bambum.png")


func test_real_whirlwind_choice_replaces_complete_sixth_picture() -> void:
	await _assert_received_painting(&"redemoinho", "muro_quadro_6_redemoinho.png")


func test_native_wind_animates_received_picture_freezes_for_reading_and_respects_preferences() -> void:
	_use_production_art()
	var fifth: MuralPanel = _panel(5)
	fifth.set_process(false)
	var wind: Node2D = fifth.get_node("MischiefWind") as Node2D
	var stroke: Line2D = wind.get_node("UpperStroke") as Line2D
	var samples: Dictionary[Vector2,bool] = {}
	for frame: int in range(6):
		fifth._process(0.125)
		samples[stroke.position] = true
	assert_eq(samples.size(), 6)
	assert_true(wind.visible)
	assert_same((fifth.get_node("Art") as Sprite2D).texture, PRODUCTION_ART.get_panel(5))
	for index: int in [1,2,3,4,6]:
		assert_false((_panel(index).get_node("MischiefWind") as Node2D).visible)
	WorldState.stage01.record_event(&"intro_mural")
	await _start(1)
	var frozen: Vector2 = stroke.position
	fifth._process(0.375)
	assert_eq(stroke.position, frozen)
	await _tap(KEY_ESCAPE)
	fifth._process(0.125)
	assert_ne(stroke.position, frozen)
	AudioManager.preferences.reduced_effects = true
	fifth._process(0.125)
	assert_false(wind.visible)
	AudioManager.preferences.reduced_effects = false
	fifth._process(0.0)
	assert_true(wind.visible)
	WorldState.reset()
	fifth._process(0.0)
	assert_false(wind.visible)


func test_removed_received_variant_cannot_commit_painting_and_cancel_preserves_blank() -> void:
	_art = PRODUCTION_ART.duplicate(true) as MuralArtCatalog
	_root().art = _art
	_root().reload_art()
	await _sixth_choice()
	await _tap(KEY_E)
	await _until(&"mural.symbols", true)
	_art.painted_panel_textures[1] = null
	assert_false(_hud.dialogue_session.choose(&"bambu"))
	assert_false(WorldState.stage01.muro_pintado)
	await _tap(KEY_ESCAPE)
	assert_same((_panel(6).get_node("Art") as Sprite2D).texture, _art.get_panel(6))
	assert_true(_level.player.movement_enabled)


func _use_production_art() -> void:
	_art = PRODUCTION_ART
	_root().art = _art
	_root().reload_art()


func _assert_received_painting(symbol: StringName, file: String) -> void:
	_use_production_art()
	await _paint_symbol(symbol)
	var picture: AtlasTexture = (_panel(6).get_node("Art") as Sprite2D).texture as AtlasTexture
	assert_same(picture, PRODUCTION_ART.get_painted_panel(symbol))
	assert_true(picture.atlas.resource_path.ends_with(file))
	assert_false((_panel(6).get_node("Decal") as Sprite2D).visible)
	assert_false((_panel(6).get_node("PaintBrush") as Node2D).visible)
	assert_eq(WorldState.stage01.muro_simbolo_escolhido, symbol)
	assert_true(WorldState.inventory.get_items().is_empty())
	await _load(CITY)
	assert_same((_panel(6).get_node("Art") as Sprite2D).texture, PRODUCTION_ART.get_painted_panel(symbol))
	assert_true(_hud.dialogue_context.allows(StringName("painted_%s" % symbol)))
	WorldState.start_new_game()
	assert_same((_panel(6).get_node("Art") as Sprite2D).texture, PRODUCTION_ART.get_panel(6))
	assert_false(WorldState.stage01.muro_pintado)


func _make_art() -> MuralArtCatalog:
	var art: MuralArtCatalog = MuralArtCatalog.new()
	for index: int in range(6):
		art.panel_textures.append(_texture(Vector2i(40,48), Color.from_hsv(float(index) / 6.0,0.5,0.6)))
		art.mischief_textures.append(_texture(Vector2i(40,48), Color.from_hsv(float(index) / 6.0,0.6,0.7)))
	for index: int in range(3):
		art.symbol_textures.append(_texture(Vector2i(32,32), Color.from_hsv(float(index) / 3.0,0.8,0.8)))
	return art


func _texture(size: Vector2i, color: Color) -> ImageTexture:
	var pixels: Image = Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
	pixels.fill(color)
	return ImageTexture.create_from_image(pixels)


func _root() -> MuralInvestigation:
	return _level.get_node(ROOT_PATH) as MuralInvestigation


func _panel(index: int) -> MuralPanel:
	return _root().get_node("Panel%02d" % index) as MuralPanel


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
	if scene == CITY:
		_root().art = _art
		_root().reload_art()
		await wait_physics_frames(2)


func _start(index: int) -> void:
	await _approach(Vector2(608 + 36 + (index - 1) * 56,184))
	await _tap(KEY_E)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.STORY)


func _sixth_choice() -> void:
	await _start(6)
	await _until(&"mural.paint_choice", true)


func _paint_symbol(symbol: StringName) -> void:
	await _sixth_choice()
	await _tap(KEY_E)
	await _until(&"mural.symbols", true)
	for index: int in range(MuralArtCatalog.SYMBOLS.find(symbol)):
		await _tap(KEY_DOWN)
	await _tap(KEY_E)
	await _finish()


func _approach(at: Vector2) -> void:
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
		if _hud.dialogue_session.is_decision():
			await _tap(KEY_ESCAPE)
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
