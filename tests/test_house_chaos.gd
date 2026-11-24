extends GutTest
## Cena 6 real: input, identidade de quest, bloqueio unilateral e rotas físicas.

const HOUSE: PackedScene = preload("res://stages/stage_01_saci/house_interior.tscn")
const BEDROOM: PackedScene = preload("res://stages/stage_01_saci/house_bedroom.tscn")
const CITY: String = "res://stages/stage_01_saci/santa_teresa_map.tscn"
const BACKYARD: String = "res://stages/stage_01_saci/house_backyard.tscn"

var _previous: Node
var _fade: float
var _house: HouseInvestigation
var _hud: GameplayHUD


func before_each() -> void:
	_previous = get_tree().current_scene
	_fade = WorldState.scene_transition.fade_duration
	WorldState.scene_transition.fade_duration = 0.05
	WorldState.start_new_game()
	for phase: StringName in [&"scene_2_sunset", &"scene_3_house_clean", &"scene_4_dialogue",
		&"scene_5_whirlwind", &"scene_6_house_chaos"]:
		WorldState.stage01.advance_to(phase)
	WorldState.stage01.record_event(&"intro_house_clean")
	WorldState.stage01.record_event(&"whirlwind_departed")


func after_each() -> void:
	for action: StringName in [&"move_up", &"move_down", &"interact", &"open_inventory"]:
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


func test_wake_narration_requires_acknowledgement_and_does_not_replay_on_reload() -> void:
	await _load_house(false)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.STORY)
	assert_eq(_hud.dialogue_session.entry.id, &"chaos.arrival")
	assert_false(_house.player.movement_enabled)
	await _tap(KEY_ESCAPE)
	await _tap(KEY_TAB)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.STORY)
	assert_false(WorldState.stage01.has_event(&"intro_house_chaos"))
	await _finish()
	assert_true(WorldState.stage01.has_event(&"intro_house_chaos"))
	assert_true(_house.player.movement_enabled)
	await _load_house(false)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_eq((_house.get_node("HouseModulate") as CanvasModulate).color, Color("9eaab8"))
	assert_eq((_hud.get_node("Screen/Objective") as Label).text, "Objetivo: Descobrir o que aconteceu.")


func test_empty_bottle_can_be_refused_then_confirmed_with_e_without_duplication() -> void:
	await _load_house()
	await _interact(Vector2(587,417), Vector2.UP, &"chaos.bottle")
	await _ready_choice()
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	assert_false(WorldState.inventory.has_item(&"garrafa_vazia"))
	assert_true(_bottle().visible)
	assert_true(_house.player.movement_enabled)
	await _interact(Vector2(587,417), Vector2.UP, &"chaos.bottle")
	await _ready_choice()
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id, &"chaos.bottle_taken")
	assert_eq(WorldState.inventory.get_quantity(&"garrafa_vazia"), 1)
	await wait_physics_frames(2)
	assert_false(_bottle().visible)
	assert_false(_bottle().monitorable)
	assert_true(WorldState.stage01.is_quest_item_claimed(&"garrafa_vazia"))
	await _finish()
	assert_true(WorldState.inventory.remove_item(&"garrafa_vazia"))
	await _load_house()
	assert_false(_bottle().visible)
	assert_false(_bottle().monitorable)
	assert_eq(WorldState.inventory.get_quantity(&"garrafa_vazia"), 0)


func test_bottle_glows_only_on_map_and_never_appears_in_organized_house() -> void:
	await _load_house()
	var bottle_sprite: Sprite2D = _bottle().get_node("Sprite2D") as Sprite2D
	assert_true(bottle_sprite.material is ShaderMaterial)
	assert_eq(bottle_sprite.scale, Vector2(0.5,0.5))
	WorldState.reset()
	await wait_physics_frames(2)
	assert_false(_bottle().visible)
	assert_false(_bottle().monitorable)
	assert_false((_house.get_node("YSortRoot/State_Chaotic") as Node2D).visible)
	assert_true((_house.get_node("YSortRoot/State_Organized") as Node2D).visible)


func test_graffiti_unlocks_after_full_text_without_marking_journal_read() -> void:
	await _load_house()
	await _interact(Vector2(608,388), Vector2.UP, &"chaos.wall")
	assert_true(_hud.dialogue_session.entry.text.contains("Quem perde o gorro perde o rumo"))
	assert_true(_hud.dialogue_session.entry.text.contains("redemoinho"))
	await _tap(KEY_ESCAPE)
	assert_false(&"clue_poder_gorro_parede" in WorldState.stage01.get_unlocked_clues())
	await _interact(Vector2(608,388), Vector2.UP, &"chaos.wall")
	await _finish()
	assert_true(&"clue_poder_gorro_parede" in WorldState.stage01.get_unlocked_clues())
	assert_eq(WorldState.stage01.pistas_saci_lidas, 0)
	await _interact(Vector2(608,388), Vector2.UP, &"chaos.wall")
	await _finish()
	assert_eq(WorldState.stage01.get_unlocked_clues().count(&"clue_poder_gorro_parede"), 1)
	assert_eq(WorldState.stage01.pistas_saci_lidas, 0)


func test_sofa_clock_milk_shelf_and_knot_use_chaotic_descriptions() -> void:
	await _load_house()
	for sample: Array in [[Vector2(416,416), Vector2.UP, &"chaos.sofa"],
		[Vector2(496,400), Vector2.UP, &"chaos.clock"],
		[Vector2(192,544), Vector2.LEFT, &"chaos.milk"],
		[Vector2(560,394), Vector2.UP, &"chaos.shelf"],
		[Vector2(496,614), Vector2.UP, &"chaos.bed"]]:
		await _interact(sample[0], sample[1], sample[2])
		await _finish()
	assert_true(_house.narrative.find_entry(&"chaos.shelf").text.contains("Obrigado pela rolha"))
	assert_true(_house.narrative.find_entry(&"chaos.bed").text.contains("travesseiro"))
	var hands: Node2D = _house.get_node("YSortRoot/State_Chaotic/Clock/Hands") as Node2D
	var before: float = hands.rotation
	await wait_process_frames(3)
	assert_lt(hands.rotation, before)
	assert_true(_house.has_node("YSortRoot/State_Chaotic/Chandelier/Cushion"))
	assert_true(_house.has_node("YSortRoot/State_Chaotic/ChaosDetails/SpilledMilk/Face2/Smile"))


func test_stair_knot_blocks_walking_up_but_keeps_return_spawn_clear() -> void:
	await _load_house()
	assert_false(_feet_clear(Vector2(496,564)))
	assert_true(_feet_clear(Vector2(496,608)))
	_house.player.position = Vector2(496,608)
	Input.action_press(&"move_up")
	await wait_physics_frames(45)
	Input.action_release(&"move_up")
	assert_eq(get_tree().current_scene, _house)
	assert_gte(_house.player.position.y, 576.0)
	assert_false(WorldState.scene_transition.is_transitioning)
	_house.call("_on_transition_requested", _house.player, BEDROOM.resource_path, &"FromHouseInterior")
	assert_eq(_hud.dialogue_session.entry.id, &"chaos.bed")
	await _finish()
	WorldState.reset()
	await wait_physics_frames(3)
	assert_true(_feet_clear(Vector2(496,564)), "Crina invisível não deixa colisão")


func test_player_already_upstairs_can_descend_after_state_reapplication() -> void:
	_load(BEDROOM)
	await wait_physics_frames(3)
	_house.apply_story_state()
	_house.player.position = Vector2(496,360)
	_house.player.facing_direction = Vector2.DOWN
	Input.action_press(&"move_down")
	await wait_until(func() -> bool: return WorldState.scene_transition.is_transitioning, 2.0)
	Input.action_release(&"move_down")
	assert_true(WorldState.scene_transition.is_transitioning)
	await _travel_finished()
	assert_eq(_house.scene_file_path, HOUSE.resource_path)
	assert_eq(_house.player.position, Vector2(496,608))
	await _finish()
	assert_true(_house.player.movement_enabled)
	assert_true(_feet_clear(_house.player.position))
	assert_eq(WorldState.stage01.phase, &"scene_6_house_chaos")


func test_chaotic_routes_reach_all_clues_pickup_and_exits_with_real_feet() -> void:
	await _load_house()
	var visited: Dictionary[Vector2i,bool] = {Vector2i(20,28):true}
	var queue: Array[Vector2i] = [Vector2i(20,28)]
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next: Vector2i = cell + direction
			if visited.has(next) or not Rect2i(0,15,40,27).has_point(next):
				continue
			if _feet_clear(Vector2(next * 16)):
				visited[next] = true
				queue.append(next)
	for target: Vector2i in [Vector2i(320,624), Vector2i(496,608), Vector2i(32,400),
		Vector2i(416,416), Vector2i(496,400), Vector2i(192,544), Vector2i(560,400),
		Vector2i(608,400), Vector2i(592,416)]:
		assert_true(visited.has(target / 16), "Rota com pés até " + str(target))
	for marker: Marker2D in _house.get_node("SpawnPoints").get_children():
		if marker.name in [&"FromCity", &"FromBackyard", &"FromBedroom", &"PlayerEntrySpawn", &"PlayerWakeUpSpawn"]:
			assert_true(_feet_clear(marker.position), String(marker.name))


func test_first_exit_refusal_then_confirmation_advances_under_fade_and_revisit_preserves_progress() -> void:
	await _load_house()
	await _ask_exit()
	await _until(&"chaos.exit_choice")
	await _ready_choice()
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	assert_eq(WorldState.stage01.phase, &"scene_6_house_chaos")
	assert_false(WorldState.scene_transition.is_transitioning)
	await _ask_exit()
	await _until(&"chaos.exit_choice")
	await _ready_choice()
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id, &"chaos.leave")
	assert_eq(WorldState.stage01.phase, &"scene_6_house_chaos")
	var phases_at_fade: Array[StringName] = []
	WorldState.scene_transition.transition_started.connect(func(_path: String) -> void: phases_at_fade.append(WorldState.stage01.phase), CONNECT_ONE_SHOT)
	await _finish()
	assert_eq(phases_at_fade, [&"scene_6_house_chaos"])
	await _travel_finished()
	var city: HouseLevel = get_tree().current_scene as HouseLevel
	assert_eq(city.scene_file_path, CITY)
	assert_eq(city.player.position, Vector2(856,368))
	assert_eq(WorldState.stage01.phase, &"scene_7_street_hub")
	assert_true(WorldState.stage01.has_event(&"chaotic_house_exited"))
	_hud = city.get_node("GameplayHUD") as GameplayHUD
	assert_eq(_hud.dialogue_session.entry.id, &"hub.arrival")
	await _finish()
	assert_true(WorldState.scene_transition.travel_to(city, city.player, HOUSE.resource_path, &"FromCity"))
	await _travel_finished()
	assert_eq(_house.player.position, Vector2(320,624))
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	await _ask_exit()
	await _until(&"chaos.exit_choice")
	await _ready_choice()
	await _tap(KEY_E)
	await _finish()
	await _travel_finished()
	assert_eq(WorldState.stage01.phase, &"scene_7_street_hub")
	assert_true((get_tree().current_scene as HouseLevel).player.movement_enabled)


func test_kitchen_e_confirmation_and_backyard_return_preserve_chaos_and_bottle_claim() -> void:
	await _load_house()
	assert_true(WorldState.stage01.grant_quest_item(load("res://core/inventory/items/stage_01/garrafa_vazia.tres") as ItemData, WorldState.inventory))
	await _approach(Vector2(36,392), Vector2.UP)
	await _tap(KEY_E)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.DOOR_CONFIRM)
	await _tap(KEY_E)
	await _travel_finished()
	var backyard: HouseLevel = get_tree().current_scene as HouseLevel
	assert_eq(backyard.scene_file_path, BACKYARD)
	assert_true(backyard.player.movement_enabled)
	assert_true(WorldState.scene_transition.travel_to(backyard, backyard.player, HOUSE.resource_path, &"FromBackyard"))
	await _travel_finished()
	assert_eq(_house.player.position, Vector2(36,392))
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_eq(WorldState.stage01.phase, &"scene_6_house_chaos")
	assert_false(_bottle().visible)
	assert_eq(WorldState.inventory.get_quantity(&"garrafa_vazia"), 1)


func test_bad_exit_destination_does_not_advance_or_leave_player_locked() -> void:
	await _load_house()
	var door: SceneDoor = _house.get_node("Transitions/FrontDoorToCity") as SceneDoor
	door.target_spawn = &"MissingSpawn"
	await _ask_exit()
	await _until(&"chaos.exit_choice")
	await _ready_choice()
	await _tap(KEY_E)
	assert_eq(WorldState.stage01.phase, &"scene_6_house_chaos")
	assert_false(WorldState.scene_transition.is_transitioning)
	assert_false(WorldState.stage01.has_event(&"chaotic_house_exited"))
	await _tap(KEY_ESCAPE)
	assert_true(_house.player.movement_enabled)


func test_local_chaos_catalog_is_valid_and_source_remains_unchanged() -> void:
	var local: Stage01Narrative = HouseInvestigationScript.create()
	assert_true(local.get_validation_errors().is_empty())
	assert_eq(local.find_entry(&"chaos.wall").effects, PackedStringArray(["clue:clue_poder_gorro_parede"]))
	assert_true(HouseInvestigationScript.SOURCE.find_entry(&"chaos.wall").effects.is_empty())
	assert_eq(HouseInvestigationScript.SOURCE.find_entry(&"chaos.exit").next_id, &"")
	assert_null(HouseInvestigationScript.SOURCE.find_entry(&"chaos.exit_choice"))


func _load_house(acknowledged: bool = true) -> void:
	if acknowledged:
		WorldState.stage01.record_event(&"intro_house_chaos")
	_load(HOUSE)
	await wait_physics_frames(3)


func _load(scene: PackedScene) -> void:
	var current: Node = get_tree().current_scene
	get_tree().current_scene = _previous
	if current != _previous and is_instance_valid(current):
		current.free()
	_house = scene.instantiate() as HouseInvestigation
	get_tree().root.add_child(_house)
	get_tree().current_scene = _house
	_hud = _house.get_node("GameplayHUD") as GameplayHUD


func _travel_finished() -> void:
	await wait_until(func() -> bool: return not WorldState.scene_transition.is_transitioning, 3.0)
	assert_false(WorldState.scene_transition.is_transitioning)
	_house = get_tree().current_scene as HouseInvestigation
	if _house != null:
		_hud = _house.get_node("GameplayHUD") as GameplayHUD
	await wait_physics_frames(3)


func _bottle() -> DialogueInteractable:
	return _house.get_node("YSortRoot/ChaoticInteractions/EmptyBottle") as DialogueInteractable


func _ask_exit() -> void:
	await _approach(Vector2(320,624), Vector2.DOWN)
	await _tap(KEY_E)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.STORY)
	assert_eq(_hud.dialogue_session.entry.id, &"chaos.exit")


func _interact(at: Vector2, facing: Vector2, id: StringName) -> void:
	assert_true(_feet_clear(at), "Pés livres na aproximação " + str(at))
	await _approach(at, facing)
	await _tap(KEY_E)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.STORY)
	if _hud.dialogue_session != null:
		assert_eq(_hud.dialogue_session.entry.id, id)


func _approach(at: Vector2, facing: Vector2) -> void:
	_house.player.position = at
	_house.player.facing_direction = facing
	_house.player.call("_update_presentation", Vector2.ZERO)
	await wait_physics_frames(3)


func _ready_choice() -> void:
	for index: int in range(20):
		if _hud.dialogue_session.revealed and _hud.dialogue_session.is_decision():
			return
		await _tap(KEY_E)
	assert_true(false, "Escolha não apareceu")


func _until(id: StringName) -> void:
	for index: int in range(30):
		if _hud.dialogue_session.active and _hud.dialogue_session.entry.id == id:
			return
		await _tap(KEY_E)
	assert_true(false, "Trecho esperado: " + String(id))


func _finish() -> void:
	for index: int in range(30):
		if not is_instance_valid(_hud) or WorldState.scene_transition.is_transitioning or _hud.dialogue_session == null or not _hud.dialogue_session.active:
			return
		await _tap(KEY_E)
	assert_true(false, "Diálogo não terminou")


func _feet_clear(at: Vector2) -> bool:
	var collider: CollisionShape2D = _house.player.get_node("CollisionShape2D") as CollisionShape2D
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = collider.shape
	query.transform = Transform2D(0.0,at) * collider.transform
	query.collision_mask = 1
	return _house.get_world_2d().direct_space_state.intersect_shape(query).is_empty()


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
