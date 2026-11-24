extends GutTest
## Hub da Cena 7: sete observações livres, estado persistente e travessias reais.

const CITY: PackedScene = preload("res://stages/stage_01_saci/santa_teresa_map.tscn")
const YARD: PackedScene = preload("res://stages/stage_01_saci/house_backyard.tscn")
const HOUSE: PackedScene = preload("res://stages/stage_01_saci/house_interior.tscn")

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
	WorldState.start_new_game()
	for phase: StringName in [&"scene_2_sunset", &"scene_3_house_clean", &"scene_4_dialogue",
		&"scene_5_whirlwind", &"scene_6_house_chaos", &"scene_7_street_hub"]:
		WorldState.stage01.advance_to(phase)
	WorldState.stage01.record_event(&"intro_house_chaos")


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


func test_arrival_requires_final_acknowledgement_and_is_unique_on_revisit() -> void:
	await _load(CITY, false)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.STORY)
	assert_eq(_hud.dialogue_session.entry.id, &"hub.arrival")
	assert_false(_level.player.movement_enabled)
	assert_eq((_level.get_node("CityModulate") as CanvasModulate).color, Color("9eaab8"))
	await _tap(KEY_ESCAPE)
	await _tap(KEY_TAB)
	assert_false(WorldState.stage01.has_event(&"intro_street_hub"))
	assert_eq(_hud.mode, GameplayHUD.ModalMode.STORY)
	await _finish()
	assert_true(WorldState.stage01.has_event(&"intro_street_hub"))
	assert_true(_level.player.movement_enabled)
	assert_true((_hud.get_node("Screen/ExplorationHint") as Label).visible)
	await _load(CITY, false)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_true(_level.player.movement_enabled)


func test_interrupted_arrival_restarts_without_false_seen_event() -> void:
	await _load(CITY, false)
	await _tap(KEY_E)
	assert_false(WorldState.stage01.has_event(&"intro_street_hub"))
	await _load(CITY, false)
	assert_eq(_hud.dialogue_session.entry.id, &"hub.arrival")
	assert_eq(_hud.dialogue_session.page_index, 0)
	await _finish()
	assert_true(WorldState.stage01.has_event(&"intro_street_hub"))


func test_city_pois_work_west_to_east_without_requiring_items_or_readings() -> void:
	await _load(CITY)
	await _city_sites([&"tram", &"vendor", &"plaza", &"mural", &"bamboo"])


func test_city_pois_work_in_reverse_order_without_changing_the_story_phase() -> void:
	await _load(CITY)
	await _city_sites([&"bamboo", &"mural", &"plaza", &"vendor", &"tram"])


func test_old_sign_window_and_tram_change_to_investigative_versions() -> void:
	await _load(CITY)
	await _interact(Vector2(624,464), Vector2.UP, &"hub.sign")
	await _finish()
	await _interact(Vector2(792,370), Vector2.UP, &"hub.window")
	await _finish()
	await _interact(Vector2(176,336), Vector2.UP, &"hub.tram")
	await _finish()
	assert_null((_level as SantaTeresaMap).get("_window_tween"))
	assert_false(WorldState.stage01.viu_muro_ou_bonde, "Observar o entorno não substitui ler o conteúdo na Task 2.17")
	assert_eq(WorldState.stage01.pistas_saci_lidas, 0)


func test_observation_cancel_does_not_mark_seen_and_repeating_is_idempotent() -> void:
	await _load(CITY)
	await _interact(Vector2(512,416), Vector2.UP, &"hub.plaza")
	await _tap(KEY_ESCAPE)
	assert_false(WorldState.stage01.has_event(&"hub_observed_plaza"))
	for index: int in range(2):
		await _interact(Vector2(512,416), Vector2.UP, &"hub.plaza")
		await _finish()
	assert_eq(WorldState.stage01.get_seen_events().count(&"hub_observed_plaza"),1)
	assert_true(WorldState.inventory.get_items().is_empty())
	assert_true(WorldState.stage01.get_unlocked_clues().is_empty())


func test_backyard_supplies_two_other_pois_and_keeps_animals_and_door() -> void:
	await _load(YARD)
	assert_eq((_level.get_node("BackyardModulate") as CanvasModulate).color, Color("9eaab8"))
	await _interact(Vector2(84,578), Vector2.UP, &"clothes.arrival")
	await _finish()
	await _interact(Vector2(688,600), Vector2.RIGHT, &"yard.horse")
	await _finish()
	assert_true(WorldState.stage01.has_event(&"hub_observed_clothesline"))
	assert_true(WorldState.stage01.has_event(&"hub_observed_horse"))
	var horse: AnimatedSprite2D = _level.get_node("YSortRoot/Horse/AnimatedSprite2D") as AnimatedSprite2D
	assert_eq(horse.animation, &"eating")
	assert_true(horse.is_playing())
	assert_true(_level.has_node("YSortRoot/Chicken2"))
	await _approach(Vector2(140,320), Vector2.UP)
	await _tap(KEY_E)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.DOOR_CONFIRM)
	await _tap(KEY_ESCAPE)
	assert_true(_level.player.movement_enabled)
	assert_true(WorldState.inventory.get_items().is_empty())


func test_backyard_pois_work_horse_first_with_no_puzzle_rewards() -> void:
	await _load(YARD)
	await _interact(Vector2(688,600), Vector2.RIGHT, &"yard.horse")
	await _finish()
	await _interact(Vector2(84,578), Vector2.UP, &"clothes.arrival")
	await _finish()
	assert_false(WorldState.stage01.gorro_obtido)
	assert_false(WorldState.stage01.is_quest_item_claimed(&"fita_vermelha"))
	assert_true(&"clue_crina_cavalo" in WorldState.stage01.get_unlocked_clues())
	assert_eq(WorldState.stage01.pistas_saci_lidas,0)


func test_seven_pois_and_inventory_survive_city_house_backyard_round_trip() -> void:
	await _load(CITY)
	await _city_sites([&"plaza", &"mural", &"tram", &"bamboo", &"vendor"])
	assert_true(WorldState.stage01.grant_quest_item(load("res://core/inventory/items/stage_01/garrafa_vazia.tres") as ItemData, WorldState.inventory))
	await _approach(Vector2(856,368), Vector2.UP)
	await _tap(KEY_E)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.DOOR_CONFIRM)
	await _tap(KEY_E)
	await _travel_finished()
	assert_eq(_level.scene_file_path, HOUSE.resource_path)
	assert_eq(_level.player.position,Vector2(320,624))
	await _approach(Vector2(36,392), Vector2.UP)
	await _tap(KEY_E)
	await _tap(KEY_E)
	await _travel_finished()
	assert_eq(_level.scene_file_path, YARD.resource_path)
	await _interact(Vector2(84,578), Vector2.UP, &"clothes.arrival")
	await _finish()
	await _interact(Vector2(688,600), Vector2.RIGHT, &"yard.horse")
	await _finish()
	await _approach(Vector2(140,320), Vector2.UP)
	await _tap(KEY_E)
	await _tap(KEY_E)
	await _travel_finished()
	assert_eq(_level.scene_file_path, HOUSE.resource_path)
	assert_true(WorldState.scene_transition.travel_to(_level,_level.player,CITY.resource_path,&"FromHouseInterior"))
	await _travel_finished()
	assert_eq(_level.player.position, Vector2(856,368))
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_eq(WorldState.stage01.phase,&"scene_7_street_hub")
	assert_eq(WorldState.inventory.get_quantity(&"garrafa_vazia"),1)
	for id: StringName in [&"clothesline",&"horse",&"plaza",&"mural",&"tram",&"vendor",&"bamboo"]:
		assert_true(WorldState.stage01.has_event(StringName("hub_observed_"+String(id))))
	assert_true(WorldState.stage01.has_event(&"intro_street_hub"))
	assert_true(_level.player.movement_enabled)


func test_chaos_decoration_is_visual_only_and_reduced_effects_stop_bobbing() -> void:
	await _load(CITY)
	var group: Node2D = _level.get_node("YSortRoot/StreetChaos") as Node2D
	assert_true(group.visible)
	assert_eq(group.find_children("*","CollisionObject2D",true,false).size(),0)
	AudioManager.preferences.reduced_effects = true
	var prop: HubChaosVisual = group.get_node("FloatingPot") as HubChaosVisual
	await wait_process_frames(2)
	var at: Vector2 = prop.position
	assert_eq(at, Vector2(548,344))
	await wait_process_frames(5)
	assert_eq(prop.position,at)
	assert_eq((_level.get_node("YSortRoot/SharedProps/Quitanda/Quitandeira/AnimatedSprite2D") as AnimatedSprite2D).animation,&"idle_down")


func test_observations_and_visuals_follow_edited_markers() -> void:
	await _load(CITY)
	var anchor: Marker2D = _level.get_node("PointsOfInterest/PlazaBench") as Marker2D
	anchor.position += Vector2(16,0)
	await wait_process_frames(3)
	var area: HubObservation = _level.get_node("NarrativeInteractions/PlazaBench") as HubObservation
	assert_eq(area.global_position,anchor.global_position+Vector2(0,12))
	assert_eq((_level.get_node("YSortRoot/StreetChaos/FloatingPot") as Node2D).position.x,564.0)


func test_footprints_use_single_existing_foot_and_keep_safe_routes_to_pois_and_north() -> void:
	await _load(CITY)
	var group: Node2D = _level.get_node("Footprints") as Node2D
	assert_true(group.visible)
	var total: int = 0
	for trail: FootprintTrail2D in group.get_children():
		for stamp: Transform2D in trail.get_stamps():
			total += 1
			assert_true(_feet_clear(trail.to_global(stamp.origin)),"Rastro sobre passagem acessível: "+str(stamp.origin))
			assert_eq(stamp.origin,stamp.origin.round())
	assert_gt(total,40)
	assert_eq(FootprintTrail2D.TEXTURE.resource_path,"res://assets/art/tilesets/stage_01/forest/saci_footprints.png")
	var visited: Dictionary[Vector2i,bool] = {Vector2i(107,46):true}
	var queue: Array[Vector2i] = [Vector2i(107,46)]
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		for direction: Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next: Vector2i = cell+direction
			if visited.has(next) or not Rect2i(1,1,126,70).has_point(next):
				continue
			if _feet_clear(Vector2(next*8)):
				visited[next] = true
				queue.append(next)
	for target: Vector2i in [Vector2i(512,416),Vector2i(176,336),Vector2i(144,560),Vector2i(800,184),Vector2i(880,552),Vector2i(512,48)]:
		assert_true(visited.has(target/8),"Caminho físico até "+str(target))


func test_recovery_reload_keeps_hub_available_without_replaying_arrival() -> void:
	await _load(CITY)
	WorldState.stage01.record_event(&"hub_observed_plaza")
	assert_true(WorldState.stage01.advance_to(&"scene_8_climax"))
	assert_true(WorldState.stage01.advance_to(&"incomplete_recovery"))
	await _load(CITY, false)
	assert_eq(WorldState.stage01.phase, &"incomplete_recovery")
	assert_eq((_level.get_node("CityModulate") as CanvasModulate).color, Color("9eaab8"))
	assert_true((_level.get_node("YSortRoot/StreetChaos") as Node2D).visible)
	assert_true((_level.get_node("Footprints") as Node2D).visible)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_true(WorldState.stage01.has_event(&"hub_observed_plaza"))
	await _interact(Vector2(512,416), Vector2.UP, &"hub.plaza")
	await _finish()
	assert_eq(WorldState.stage01.get_seen_events().count(&"hub_observed_plaza"), 1)


func test_reset_and_f6_restore_original_preview_and_disable_investigation() -> void:
	await _load(CITY)
	WorldState.reset()
	await wait_physics_frames(3)
	assert_false((_level.get_node("YSortRoot/StreetChaos") as Node2D).visible)
	assert_false((_level.get_node("Footprints") as Node2D).visible)
	assert_eq((_level.get_node("CityModulate") as CanvasModulate).color,Color.WHITE)
	assert_false((_level.get_node("NarrativeInteractions/PlazaBench") as Area2D).monitorable)
	assert_false((_hud.get_node("Screen/ExplorationHint") as Label).visible)
	_load_scene(YARD)
	await wait_physics_frames(3)
	assert_eq((_level.get_node("BackyardModulate") as CanvasModulate).color,Color.WHITE)
	assert_false((_level.get_node("YSortRoot/HubChaos") as Node2D).visible)
	assert_false((_level.get_node("NarrativeInteractions/Horse") as Area2D).monitorable)


func test_hint_hides_during_dialogue_and_inventory_and_gives_no_recipe() -> void:
	await _load(CITY)
	var hint: Label = _hud.get_node("Screen/ExplorationHint") as Label
	assert_true(hint.visible)
	assert_true(hint.text.contains("quintal"))
	assert_false(hint.text.contains("peneira"))
	await _tap(KEY_TAB)
	assert_false(hint.visible)
	await _tap(KEY_TAB)
	assert_true(hint.visible)
	await _interact(Vector2(512,416),Vector2.UP,&"hub.plaza")
	assert_false(hint.visible)
	await _finish()
	assert_true(hint.visible)


func _city_sites(ids: Array[StringName]) -> void:
	var locations: Dictionary[StringName,Vector2] = {&"tram":Vector2(176,336),&"vendor":Vector2(144,560),
		&"plaza":Vector2(512,416),&"mural":Vector2(800,184),&"bamboo":Vector2(880,552)}
	for id: StringName in ids:
		await _interact(locations[id],Vector2.UP,StringName("hub."+String(id)))
		await _finish()
		assert_true(WorldState.stage01.has_event(StringName("hub_observed_"+String(id))))
	assert_true(WorldState.inventory.get_items().is_empty())
	assert_eq(WorldState.stage01.pistas_saci_lidas,0)
	assert_true(WorldState.stage01.get_unlocked_clues().is_empty())
	assert_eq(WorldState.stage01.phase,&"scene_7_street_hub")
	assert_true((_hud.get_node("Screen/ExplorationHint") as Label).text.contains("norte"))


func _load(scene: PackedScene, acknowledged: bool = true) -> void:
	if acknowledged:
		WorldState.stage01.record_event(&"intro_street_hub")
	_load_scene(scene)
	await wait_physics_frames(3)


func _load_scene(scene: PackedScene) -> void:
	var current: Node = get_tree().current_scene
	get_tree().current_scene = _previous
	if current != _previous and is_instance_valid(current):
		current.free()
	_level = scene.instantiate() as HouseLevel
	get_tree().root.add_child(_level)
	get_tree().current_scene = _level
	_hud = _level.get_node("GameplayHUD") as GameplayHUD


func _travel_finished() -> void:
	await wait_until(func() -> bool: return not WorldState.scene_transition.is_transitioning,3.0)
	assert_false(WorldState.scene_transition.is_transitioning)
	_level = get_tree().current_scene as HouseLevel
	_hud = _level.get_node("GameplayHUD") as GameplayHUD
	await wait_physics_frames(3)


func _interact(at: Vector2, facing: Vector2, id: StringName) -> void:
	assert_true(_feet_clear(at),"Pés livres em "+str(at))
	await _approach(at,facing)
	await _tap(KEY_E)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.STORY)
	if _hud.dialogue_session != null:
		assert_eq(_hud.dialogue_session.entry.id,id)


func _approach(at: Vector2,facing: Vector2) -> void:
	_level.player.position = at
	_level.player.facing_direction = facing
	_level.player.call("_update_presentation",Vector2.ZERO)
	await wait_physics_frames(3)


func _finish() -> void:
	for index: int in range(30):
		if not is_instance_valid(_hud) or not _hud.dialogue_session.active:
			return
		# Observação do hub; investigações completas têm suas próprias suítes.
		if _hud.dialogue_session.entry.id in [&"bench.pipe", &"tram.newspapers", &"bamboo.crack"]:
			await _tap(KEY_ESCAPE)
			return
		if _hud.dialogue_session.is_decision():
			await _tap(KEY_ESCAPE)
			return
		await _tap(KEY_E)
	assert_true(false,"Diálogo não terminou")


func _feet_clear(at: Vector2) -> bool:
	var collider: CollisionShape2D = _level.player.get_node("CollisionShape2D") as CollisionShape2D
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = collider.shape
	query.transform = Transform2D(0.0,at)*collider.transform
	query.collision_mask = 1
	return _level.get_world_2d().direct_space_state.intersect_shape(query).is_empty()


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
