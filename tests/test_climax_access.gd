extends GutTest
## Ladeira real, preparação, estados, rotas físicas e ida/volta de tela Control.

const CITY: PackedScene = preload("res://stages/stage_01_saci/santa_teresa_map.tscn")
const PLAZA: PackedScene = preload("res://stages/stage_01_saci/saci_climax.tscn")
const BATTLE_PATH: String = "res://stages/stage_01_saci/saci_turn_combat.tscn"

var _previous: Node
var _level: HouseLevel
var _hud: GameplayHUD
var _fade: float
var _reduced: bool


func before_each() -> void:
	_previous = get_tree().current_scene
	_fade = WorldState.scene_transition.fade_duration
	_reduced = AudioManager.preferences.reduced_effects
	WorldState.scene_transition.fade_duration = 0.06
	AudioManager.preferences.reduced_effects = false
	_quest()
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
	AudioManager.set_ambience_gain(1.0)
	await wait_process_frames(2)


func test_catalog_preserves_source_complete_text_and_official_whirlwind() -> void:
	var data: Stage01Narrative = ClimaxInvestigationScript.create()
	assert_true(data.get_validation_errors().is_empty())
	assert_eq(data.find_entry(&"climax.warning").text, "O vento diz que ainda tem coisa para ver. Subir assim mesmo?")
	assert_eq(data.find_entry(&"climax.warning").choices[0].effect_id, &"")
	assert_eq(ClimaxInvestigationScript.SOURCE.find_entry(&"climax.warning").choices[0].effect_id, &"enter_climax")
	assert_true(data.find_entry(&"climax.arrival").text.contains("redemoinho"))
	assert_false(data.find_entry(&"climax.arrival").text.contains("perna só"))
	assert_eq(data.find_entry(&"climax.arrival").source_paragraphs, PackedInt32Array([311,312]))
	assert_eq(data.find_entry(&"battle.opening").text, ClimaxInvestigationScript.SOURCE.find_entry(&"battle.opening").text)
	assert_eq(data.find_entry(&"battle.opening").next_id, &"")
	assert_eq(ClimaxInvestigationScript.SOURCE.find_entry(&"battle.opening").next_id, &"battle.question")


func test_map_has_editable_layers_valid_regions_props_and_camera_without_void() -> void:
	await _load(PLAZA)
	var floor: TileMapLayer = _level.get_node("FloorLayer") as TileMapLayer
	assert_eq(floor.get_used_rect(), Rect2i(0,0,32,40))
	assert_eq(floor.get_used_cells().size(), 1280)
	for name: String in ["FloorDetailsLayer","GardenDetailsLayer","WallsAndStairsLayer"]:
		assert_is(_level.get_node(name), TileMapLayer)
	for node: Node in _level.find_children("*","TileMapLayer",true,false):
		var layer: TileMapLayer = node as TileMapLayer
		for cell: Vector2i in layer.get_used_cells():
			var atlas: TileSetAtlasSource = layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
			assert_true(Rect2i(Vector2i.ZERO,Vector2i(atlas.texture.get_size())).encloses(atlas.get_tile_texture_region(layer.get_cell_atlas_coords(cell))))
			assert_false(atlas.texture.resource_path.contains("_inspirations"))
	for name: String in ["SlopeHouseWest","SlopeHouseEast","NorthParapet","FrontParapetWest","LowerWestGarden","Bench320"]:
		assert_is(_level.get_node("YSortRoot/SharedProps/"+name), StaticBody2D)
	assert_eq((_level.get_node("YSortRoot/SharedProps/SlopeHouseWest") as Node2D).find_children("*","TileMapLayer",true,false).size(), 2)
	assert_eq(_level.player.camera.limit_right,1024)
	assert_eq(_level.player.camera.limit_bottom,1280)
	assert_true((_level.get_node("YSortRoot") as Node2D).y_sort_enabled)
	assert_true((_level.get_node("YSortRoot/SharedProps") as Node2D).y_sort_enabled)
	assert_eq(WorldState.stage01.phase, &"scene_7_street_hub")
	assert_eq(WorldState.stage01.climax_attempts,0)
	for at: Vector2 in [Vector2(512,1200),Vector2(512,464),Vector2(512,80)]:
		_level.player.position = at
		_level.player.camera.force_update_scroll()
		await wait_process_frames(2)
		var view_size: Vector2 = _level.get_viewport_rect().size / _level.player.camera.zoom
		var view: Rect2 = Rect2(_level.player.camera.get_screen_center_position()-view_size*.5,view_size)
		assert_true(Rect2(0,0,1024,1280).encloses(view),"Câmera inteiramente sobre o piso em "+str(at))


func test_real_player_can_walk_both_flights_landing_plaza_and_return_without_blockers() -> void:
	await _load(PLAZA)
	_level.player.set_movement_enabled(false)
	var queue: Array[Vector2i] = [Vector2i(32,75)]
	var visited: Dictionary[Vector2i,bool] = {queue[0]:true}
	var head: int = 0
	while head < queue.size():
		var current: Vector2i = queue[head]
		head += 1
		for direction: Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next: Vector2i = current+direction
			if visited.has(next) or not Rect2i(1,2,62,77).has_point(next):
				continue
			if _clear(Vector2(next*16)) and not _level.player.test_move(Transform2D(0,Vector2(current*16)),Vector2(direction*16)):
				visited[next] = true
				queue.append(next)
	for at: Vector2i in [Vector2i(512,1200),Vector2i(512,1040),Vector2i(512,928),Vector2i(512,768),Vector2i(512,576),Vector2i(512,464),Vector2i(320,160),Vector2i(704,160),Vector2i(208,400),Vector2i(816,400)]:
		assert_true(visited.has(at/16),"Percurso livre até "+str(at))
	for direction: Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		assert_true(_level.player.test_move(Transform2D(0,Vector2(512,464)),direction*5000))
	for name: String in ["FromCity","FromBattle"]:
		assert_true(_clear((_level.get_node("SpawnPoints/"+name) as Marker2D).position))


func test_clean_and_chaotic_states_follow_story_without_loading_advancing_it() -> void:
	WorldState.start_new_game()
	WorldState.stage01.advance_to(&"scene_2_sunset")
	await _load(PLAZA)
	assert_true((_level.get_node("YSortRoot/State_Organized") as Node2D).visible)
	assert_false((_level.get_node("YSortRoot/State_Chaotic") as Node2D).visible)
	assert_false((_level.get_node("Footprints") as Node2D).visible)
	assert_eq(WorldState.stage01.climax_attempts,0)
	assert_eq(AudioManager.ambience_id,&"city_wind")
	for phase: StringName in [&"scene_3_house_clean",&"scene_4_dialogue",&"scene_5_whirlwind",&"scene_6_house_chaos",&"scene_7_street_hub",&"scene_8_climax"]:
		WorldState.stage01.advance_to(phase)
	await wait_physics_frames(3)
	assert_false((_level.get_node("YSortRoot/State_Organized") as Node2D).visible)
	assert_true((_level.get_node("YSortRoot/State_Chaotic") as Node2D).visible)
	assert_true((_level.get_node("Footprints") as FootprintTrail2D).get_stamps().size()>10)
	assert_false((_level.get_node("SummitBarrier/CollisionShape2D") as CollisionShape2D).disabled)
	assert_eq(WorldState.stage01.climax_attempts,1)


func test_f6_inactive_keeps_clean_preview_without_reward_or_narration() -> void:
	WorldState.reset()
	await _load(PLAZA)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_false(WorldState.stage01.active)
	assert_eq(WorldState.stage01.climax_attempts,0)
	assert_false((_level.get_node("Footprints") as Node2D).visible)
	assert_true((_level.get_node("SummitBarrier/CollisionShape2D") as CollisionShape2D).disabled)
	assert_true(WorldState.inventory.get_items().is_empty())


func test_unprepared_warning_cancel_is_latched_until_player_leaves_area() -> void:
	await _approach_gate()
	assert_eq(_hud.dialogue_session.entry.id,&"climax.warning")
	await _until(&"climax.warning",true)
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	assert_true(_level.player.movement_enabled)
	await wait_physics_frames(6)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	assert_true((_level.get_node("Transitions/ClimbGate") as ClimaxGate).requested)
	await _leave_gate()
	assert_false((_level.get_node("Transitions/ClimbGate") as ClimaxGate).requested)
	await _approach_gate()
	assert_eq(_hud.dialogue_session.entry.id,&"climax.warning")
	await _tap(KEY_ESCAPE)
	assert_eq(WorldState.stage01.phase,&"scene_7_street_hub")
	assert_eq(WorldState.stage01.climax_attempts,0)


func test_unprepared_can_insist_and_phase_commits_only_after_valid_travel() -> void:
	await _approach_gate()
	await _until(&"climax.warning",true)
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id,&"climax.climb")
	assert_eq(WorldState.stage01.phase,&"scene_7_street_hub")
	assert_false(WorldState.stage01.has_event(&"intro_climb"))
	await _finish()
	await _travel()
	assert_eq(_level.scene_file_path,PLAZA.resource_path)
	assert_eq(WorldState.stage01.phase,&"scene_8_climax")
	assert_eq(WorldState.stage01.climax_attempts,1)
	assert_true(WorldState.stage01.has_event(&"intro_climb"))
	assert_eq(_level.player.position,Vector2(512,1200))
	assert_true(_level.player.movement_enabled)
	assert_true(_clear(_level.player.position))


func test_capture_preparation_skips_warning_without_consuming_items() -> void:
	_add("peneira_cruz")
	_add("garrafa_vazia")
	await _approach_gate()
	assert_eq(_hud.dialogue_session.entry.id,&"climax.climb")
	await _finish()
	await _travel()
	assert_eq(WorldState.stage01.phase,&"scene_8_climax")
	assert_eq(WorldState.inventory.get_quantity(&"peneira_cruz"),1)
	assert_eq(WorldState.inventory.get_quantity(&"garrafa_vazia"),1)


func test_friendship_preparation_alone_skips_warning_and_keeps_pipe_and_readings() -> void:
	_add("cachimbo_fumo")
	_read_three()
	assert_false(WorldState.stage01.is_capture_prepared(WorldState.inventory))
	await _approach_gate()
	assert_eq(_hud.dialogue_session.entry.id,&"climax.climb")
	await _finish()
	await _travel()
	assert_eq(WorldState.stage01.phase,&"scene_8_climax")
	assert_eq(WorldState.inventory.get_quantity(&"cachimbo_fumo"),1)
	assert_eq(WorldState.stage01.pistas_saci_lidas,3)


func test_incomplete_capture_and_readings_without_pipe_still_warn() -> void:
	_add("peneira_cruz")
	_read_three()
	await _approach_gate()
	assert_eq(_hud.dialogue_session.entry.id,&"climax.warning")
	await _tap(KEY_ESCAPE)
	assert_eq(WorldState.stage01.climax_attempts,0)


func test_pre_saci_clean_visit_and_return_preserve_early_phase() -> void:
	WorldState.start_new_game()
	WorldState.stage01.advance_to(&"scene_2_sunset")
	WorldState.stage01.record_event(&"intro_city")
	await _load(CITY)
	await _approach_gate()
	await _travel()
	assert_eq(_level.scene_file_path,PLAZA.resource_path)
	assert_eq(WorldState.stage01.phase,&"scene_2_sunset")
	assert_eq(WorldState.stage01.climax_attempts,0)
	assert_false((_level.get_node("YSortRoot/State_Chaotic") as Node2D).visible)
	await _return_city()
	assert_eq(WorldState.stage01.phase,&"scene_2_sunset")
	assert_eq(_level.player.position,Vector2(512,144))
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)


func test_return_to_investigate_and_reentry_follow_legal_recovery_edges_once() -> void:
	_add("peneira_cruz")
	_add("garrafa_vazia")
	_read_three()
	WorldState.stage01.paint_mural(&"bambu")
	await _approach_gate()
	await _finish()
	await _travel()
	await _return_city()
	assert_eq(WorldState.stage01.phase,&"incomplete_recovery")
	assert_eq(WorldState.stage01.climax_attempts,1)
	assert_eq(_level.player.position,Vector2(512,144))
	assert_true(_clear(_level.player.position))
	await wait_physics_frames(6)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	await _approach_gate()
	await _travel()
	assert_eq(WorldState.stage01.phase,&"scene_8_climax")
	assert_eq(WorldState.stage01.climax_attempts,2)
	assert_eq(WorldState.stage01.pistas_saci_lidas,3)
	assert_eq(WorldState.stage01.muro_simbolo_escolhido,&"bambu")
	assert_eq(WorldState.inventory.get_quantity(&"garrafa_vazia"),1)


func test_walking_triggers_narration_then_encounter_at_a_second_point() -> void:
	WorldState.stage01.advance_to(&"scene_8_climax")
	await _load(PLAZA)
	_level.player.position = Vector2(512, 504)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	await _walk_until_dialogue()
	assert_eq(_hud.dialogue_session.entry.id,&"climax.arrival")
	assert_false(WorldState.stage01.has_event(&"intro_climax"))
	assert_true(_hud.dialogue_session.entry.text.contains("furacão"))
	await _finish()
	assert_true(WorldState.stage01.has_event(&"intro_climax"))
	await wait_physics_frames(8)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	await _tap(KEY_E)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	await _walk_until_dialogue()
	assert_eq(_hud.dialogue_session.entry.id, &"climax.encounter")
	assert_true(_level.player.position.y <= SaciClimax.ENCOUNTER_Y)
	await _load(PLAZA)
	_level.player.position = Vector2(512,480)
	await wait_process_frames(3)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)


func test_walking_to_saci_enters_control_opening_then_returns_to_free_spawn_without_consumption() -> void:
	WorldState.stage01.advance_to(&"scene_8_climax")
	WorldState.stage01.record_event(&"intro_climax")
	_add("cachimbo_fumo")
	await _load(PLAZA)
	_level.player.position = Vector2(512, 464)
	await _walk_until_dialogue()
	assert_eq(_hud.dialogue_session.entry.id,&"climax.encounter")
	await _until(&"climax.encounter",true)
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id,&"climax.begin_battle")
	await _finish()
	await wait_until(func() -> bool: return not WorldState.scene_transition.is_transitioning,3.0)
	var screen: Control = get_tree().current_scene as Control
	assert_not_null(screen)
	assert_eq(screen.scene_file_path,BATTLE_PATH)
	_hud = screen.get_node("GameplayHUD") as GameplayHUD
	await wait_process_frames(3)
	assert_eq(_hud.dialogue_session.entry.id,&"battle.opening")
	assert_true((screen.get_node("SaciArt") as AnimatedSprite2D).visible)
	assert_false(screen.has_node("SaciVisual"))
	assert_eq(WorldState.inventory.get_quantity(&"cachimbo_fumo"),1)
	assert_eq(WorldState.stage01.climax_attempts,1)
	await _finish()
	await _tap(KEY_LEFT)
	assert_eq((screen as SaciBattleEntry).selected_id, &"retreat")
	await _tap(KEY_E)
	await _tap(KEY_LEFT)
	await _tap(KEY_E)
	await _travel()
	assert_eq(_level.scene_file_path,PLAZA.resource_path)
	assert_eq(_level.player.position,Vector2(512,464))
	assert_true(_clear(_level.player.position))
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_eq(WorldState.stage01.phase,&"scene_8_climax")
	assert_eq(WorldState.inventory.get_quantity(&"cachimbo_fumo"),1)


func test_refusal_walks_back_and_held_up_does_not_loop() -> void:
	WorldState.stage01.advance_to(&"scene_8_climax")
	WorldState.stage01.record_event(&"intro_climax")
	await _load(PLAZA)
	_level.player.position = Vector2(512, 464)
	await _walk_until_dialogue()
	await _until(&"climax.encounter",true)
	var encounter: DialogueSession = _hud.dialogue_session
	var approach_y: float = _level.player.position.y
	Input.action_press(&"move_up")
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	await wait_until(func() -> bool: return not _level.player.is_walking_scripted(), 1.0)
	assert_gt(_level.player.position.y, approach_y + 28.0)
	await wait_physics_frames(42)
	assert_eq(_hud.dialogue_session, encounter)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	Input.action_release(&"move_up")
	await wait_process_frames(3)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	await _walk_until_dialogue()
	assert_ne(_hud.dialogue_session, encounter)
	assert_eq(_hud.dialogue_session.entry.id, &"climax.encounter")


func test_missing_battle_destination_can_cancel_and_retreat_without_lock_or_spend() -> void:
	WorldState.stage01.advance_to(&"scene_8_climax")
	WorldState.stage01.record_event(&"intro_climax")
	await _load(PLAZA)
	(_level as SaciClimax).battle_scene = "res://missing_battle.tscn"
	_level.player.position = Vector2(512, 464)
	await _walk_until_dialogue()
	await _until(&"climax.encounter",true)
	var choices: Array[DialogueChoiceData] = _hud.dialogue_session.get_choices()
	assert_eq(choices.size(),1)
	assert_eq(choices[0].id,&"back")
	assert_false(_hud.dialogue_session.choose(&"battle"))
	var approach_y: float = _level.player.position.y
	await _tap(KEY_ESCAPE)
	await wait_until(func() -> bool: return not _level.player.is_walking_scripted(), 1.0)
	assert_gt(_level.player.position.y, approach_y + 28.0)
	assert_true(_level.player.movement_enabled)
	assert_eq(WorldState.stage01.climax_attempts,1)


func test_summit_is_blocked_on_both_sides_and_in_the_center_only_with_saci() -> void:
	WorldState.start_new_game()
	WorldState.stage01.advance_to(&"scene_2_sunset")
	await _load(PLAZA)
	_assert_summit_routes(false)
	_quest()
	WorldState.stage01.advance_to(&"scene_8_climax")
	WorldState.stage01.record_event(&"intro_climax")
	await wait_physics_frames(3)
	_assert_summit_routes(true)
	for x: float in [208.0, 816.0]:
		await _load(PLAZA)
		_level.player.position = Vector2(x, 452)
		await _walk_until_dialogue()
		assert_eq(_hud.dialogue_session.entry.id, &"climax.encounter")


func test_capture_and_friendship_reopen_summit_and_allow_return_from_city() -> void:
	for outcome: WorldStateLogic.Outcome in [WorldStateLogic.Outcome.CAPTURE, WorldStateLogic.Outcome.FRIENDSHIP]:
		_quest()
		WorldState.stage01.advance_to(&"scene_8_climax")
		_add("cachimbo_fumo")
		_add("peneira_cruz")
		_add("garrafa_vazia")
		_read_three()
		await _load(PLAZA)
		assert_true(WorldState.stage01.resolve_ending(outcome, WorldState.inventory, 100))
		await wait_physics_frames(3)
		assert_false((_level.get_node("YSortRoot/State_Chaotic/Furacao") as Node2D).is_visible_in_tree())
		_assert_summit_routes(false)
		await _load(CITY)
		await _approach_gate()
		await _travel()
		assert_eq(_level.scene_file_path, PLAZA.resource_path)
		assert_eq(WorldState.stage01.final_outcome, outcome)
		_assert_summit_routes(false)


func test_bad_slope_destination_fails_before_story_or_phase_and_can_retry_after_repair() -> void:
	(_level as SantaTeresaMap).climax_scene = "res://missing_slope.tscn"
	await _approach_gate()
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NOTICE)
	assert_eq(WorldState.stage01.phase,&"scene_7_street_hub")
	assert_eq(WorldState.stage01.climax_attempts,0)
	assert_false(WorldState.stage01.has_event(&"intro_climb"))
	await _tap(KEY_E)
	await _leave_gate()
	(_level as SantaTeresaMap).climax_scene = PLAZA.resource_path
	await _approach_gate()
	assert_eq(_hud.dialogue_session.entry.id,&"climax.warning")
	await _tap(KEY_ESCAPE)


func test_new_game_during_warning_releases_movement_without_stale_travel() -> void:
	await _approach_gate()
	WorldState.start_new_game()
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	assert_true(_level.player.movement_enabled)
	assert_eq(WorldState.stage01.phase,&"book_intro")
	assert_eq(WorldState.stage01.climax_attempts,0)
	assert_false(WorldState.scene_transition.is_transitioning)


func test_native_wind_has_no_damage_body_and_reduced_effects_keep_static_art() -> void:
	WorldState.stage01.advance_to(&"scene_8_climax")
	await _load(PLAZA)
	var storm: ClimaxWhirlwind = _level.get_node("YSortRoot/State_Chaotic/Furacao") as ClimaxWhirlwind
	storm.set_process(false)
	assert_true(storm.find_children("*","PhysicsBody2D",true,false).is_empty())
	var first: Node2D = storm.get_node("OrbitingObjects/Bench") as Node2D
	storm._process(.25)
	var initial: Vector2 = first.position
	storm._process(.25)
	assert_ne(first.position,initial)
	AudioManager.preferences.reduced_effects = true
	storm._process(0)
	initial = first.position
	storm._process(1)
	assert_eq(first.position,initial)
	assert_eq(first.rotation,0.0)
	assert_true((storm.get_node("Saci") as Sprite2D).texture.resource_path.ends_with("saci/idle/down.png"))
	assert_false(storm.has_node("InteractionArea"))
	_level.player.position = Vector2(512,1200)
	(_level as SaciClimax)._process(0)
	var low: float = AudioManager.ambience_gain
	WorldState.stage01.record_event(&"intro_climax")
	_level.player.position = Vector2(512,464)
	(_level as SaciClimax)._process(0)
	assert_gt(AudioManager.ambience_gain,low)


func test_packed_round_trip_preserves_floor_camera_and_both_spawns() -> void:
	var instance: Node = PLAZA.instantiate()
	var packed: PackedScene = PackedScene.new()
	assert_eq(packed.pack(instance),OK)
	instance.free()
	var restored: Node = packed.instantiate()
	var camera: Camera2D = restored.get_node("YSortRoot/Player/Camera2D") as Camera2D
	assert_eq(camera.limit_bottom,1280)
	assert_eq(camera.position,Vector2(0,-96))
	assert_eq(camera.get("floor_layer_path"),NodePath("../../../FloorLayer"))
	assert_is(restored.get_node("SpawnPoints/FromCity"),Marker2D)
	assert_is(restored.get_node("SpawnPoints/FromBattle"),Marker2D)
	restored.free()


func _quest() -> void:
	WorldState.start_new_game()
	for phase: StringName in [&"scene_2_sunset",&"scene_3_house_clean",&"scene_4_dialogue",&"scene_5_whirlwind",&"scene_6_house_chaos",&"scene_7_street_hub"]:
		WorldState.stage01.advance_to(phase)
	WorldState.stage01.record_event(&"intro_street_hub")
	WorldState.stage01.record_event(&"intro_house_chaos")


func _add(id: String) -> void:
	WorldState.inventory.add_item(load("res://core/inventory/items/stage_01/%s.tres"%id) as ItemData)


func _read_three() -> void:
	for id: StringName in [&"clue_origem_saci",&"clue_poder_gorro_parede",&"clue_gorro_vermelho"]:
		WorldState.stage01.unlock_clue(id)
		WorldState.stage01.mark_clue_read(id)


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


func _approach_gate() -> void:
	_level.player.position = Vector2(512,144)
	await wait_physics_frames(3)
	Input.action_press(&"move_up")
	await wait_until(func() -> bool: return _hud.mode != GameplayHUD.ModalMode.NONE or WorldState.scene_transition.is_transitioning,1.5)
	Input.action_release(&"move_up")
	await wait_process_frames(2)


func _walk_until_dialogue() -> void:
	Input.action_press(&"move_up")
	await wait_until(func() -> bool: return _hud.mode == GameplayHUD.ModalMode.STORY, 1.5)
	Input.action_release(&"move_up")
	assert_eq(_hud.mode, GameplayHUD.ModalMode.STORY)


func _assert_summit_routes(blocked: bool) -> void:
	for x: float in [208.0, 512.0, 816.0]:
		var start: Transform2D = Transform2D(0, Vector2(x, 432))
		assert_eq(_level.player.test_move(start, Vector2.UP * 48.0), blocked, "Faixa em x=%s" % x)


func _leave_gate() -> void:
	_level.player.position = Vector2(512,144)
	await wait_physics_frames(3)


func _return_city() -> void:
	await _interact(Vector2(512,1208),Vector2.DOWN)
	await _until(&"climax.return",true)
	await _tap(KEY_E)
	await _finish()
	await _travel()


func _interact(at: Vector2, facing: Vector2) -> void:
	assert_true(_clear(at),"Pés livres para interação em "+str(at))
	_level.player.position = at
	_level.player.facing_direction = facing
	_level.player.call("_update_presentation",Vector2.ZERO)
	await wait_physics_frames(3)
	await _tap(KEY_E)


func _clear(at: Vector2) -> bool:
	var collider: CollisionShape2D = _level.player.get_node("CollisionShape2D") as CollisionShape2D
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = collider.shape
	query.transform = Transform2D(0,at) * collider.transform
	query.collision_mask = 1
	return _level.player.get_world_2d().direct_space_state.intersect_shape(query).is_empty()


func _until(id: StringName, decision: bool = false) -> void:
	for index: int in range(100):
		if _hud.dialogue_session.active and _hud.dialogue_session.entry.id == id \
			and (not decision or (_hud.dialogue_session.revealed and _hud.dialogue_session.is_decision())):
			return
		await _tap(KEY_E)
	assert_true(false,"Trecho esperado: "+String(id))


func _finish() -> void:
	for index: int in range(100):
		if not is_instance_valid(_hud) or not _hud.dialogue_session.active or WorldState.scene_transition.is_transitioning:
			return
		if _hud.dialogue_session.is_decision():
			await _tap(KEY_ESCAPE)
			return
		await _tap(KEY_E)
	assert_true(false,"Diálogo não terminou")


func _travel() -> void:
	await wait_until(func() -> bool: return not WorldState.scene_transition.is_transitioning,3.0)
	assert_false(WorldState.scene_transition.is_transitioning)
	_level = get_tree().current_scene as HouseLevel
	assert_not_null(_level)
	if _level != null:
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
