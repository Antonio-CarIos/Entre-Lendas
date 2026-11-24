extends GutTest
## POIs 1/5 reais: input, sete gorros, recompensas únicas e retorno seguro.

const YARD: PackedScene = preload("res://stages/stage_01_saci/house_backyard.tscn")
const HOUSE: PackedScene = preload("res://stages/stage_01_saci/house_interior.tscn")

var _previous: Node
var _yard: BackyardInvestigation
var _hud: GameplayHUD
var _fade: float
var _reduced: bool


func before_each() -> void:
	_previous = get_tree().current_scene
	_fade = WorldState.scene_transition.fade_duration
	_reduced = AudioManager.preferences.reduced_effects
	WorldState.scene_transition.fade_duration = 0.05
	WorldState.start_new_game()
	for phase: StringName in [&"scene_2_sunset", &"scene_3_house_clean", &"scene_4_dialogue", &"scene_5_whirlwind", &"scene_6_house_chaos", &"scene_7_street_hub"]:
		WorldState.stage01.advance_to(phase)
	WorldState.stage01.record_event(&"intro_house_chaos")
	_load()
	await wait_physics_frames(3)


func after_each() -> void:
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right", &"interact", &"open_inventory"]:
		Input.action_release(action)
	if WorldState.scene_transition.is_transitioning:
		await wait_for_signal(WorldState.scene_transition.transition_finished,3.0)
	var current: Node = get_tree().current_scene
	get_tree().current_scene = _previous
	if current != _previous and is_instance_valid(current):
		current.free()
	WorldState.reset()
	WorldState.scene_transition.fade_duration = _fade
	AudioManager.preferences.reduced_effects = _reduced
	AudioManager.refresh_preferences()
	await wait_process_frames(2)


func test_local_catalog_keeps_source_immutable_and_validates_all_targets() -> void:
	var catalog: Stage01Narrative = BackyardPuzzleScript.create()
	assert_true(catalog.get_validation_errors().is_empty())
	assert_eq(catalog.find_entry(&"clothes.cap_taken").next_id,&"journal.cap")
	assert_eq(BackyardPuzzleScript.SOURCE.find_entry(&"clothes.cap_taken").next_id,&"")
	assert_true(BackyardPuzzleScript.SOURCE.find_entry(&"yard.horse").effects.is_empty())
	assert_eq(catalog.find_entry(&"yard.caps_menu").choices.size(),8)


func test_six_false_caps_are_reachable_by_e_without_rewards() -> void:
	for index: int in [1,2,3,5,6,7]:
		await _cap(index)
		assert_eq(_hud.dialogue_session.entry.id,&"clothes.false_cap")
		assert_true(_hud.dialogue_session.entry.text.contains("Frio. Mole."))
		assert_true(_hud.dialogue_session.entry.text.contains("Hihihi"))
		await _finish()
	assert_true(WorldState.inventory.get_items().is_empty())
	assert_true(WorldState.stage01.get_unlocked_clues().is_empty())
	assert_false(AudioManager.director.silenced)


func test_true_cap_stays_still_and_false_caps_sway_without_moving_their_areas() -> void:
	var real: BackyardPuzzlePoint = _point("Cap04")
	var fake: BackyardPuzzlePoint = _point("Cap01")
	var real_at: Vector2 = (real.get_node("Art") as Node2D).position
	var area_at: Vector2 = fake.position
	var samples: Dictionary[float,bool] = {}
	for index: int in range(40):
		samples[(fake.get_node("Art") as Node2D).position.x] = true
		assert_eq((real.get_node("Art") as Node2D).position,real_at)
		await wait_physics_frames(1)
	assert_gt(samples.size(),1)
	assert_eq(fake.position,area_at)
	assert_eq((_point("Cap04").get_node("Art/Sprite2D") as Sprite2D).scale,Vector2(0.5,0.5))


func test_true_cap_can_be_left_and_inspected_again_without_a_reward_or_effect() -> void:
	await _cap(4)
	assert_eq(_hud.dialogue_session.entry.id,&"clothes.true_cap")
	assert_true(_hud.dialogue_session.entry.text.contains("quente"))
	assert_true(_hud.dialogue_session.entry.text.contains("fumo"))
	await _until(&"clothes.cap_choice",true)
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id,&"clothes.cap_left")
	await _finish()
	assert_true(_point("Cap04").visible)
	assert_false(WorldState.stage01.gorro_obtido)
	assert_false(_micro().running)
	assert_false(AudioManager.director.silenced)
	await _cap(4)
	assert_eq(_hud.dialogue_session.entry.id,&"clothes.true_cap")
	await _tap(KEY_ESCAPE)
	assert_true(_yard.player.movement_enabled)


func test_taking_true_cap_grants_once_unlocks_page_and_starts_one_micro_whirlwind() -> void:
	watch_signals(_micro())
	await _take_cap()
	assert_eq(_hud.dialogue_session.entry.id,&"clothes.cap_taken")
	assert_true(WorldState.stage01.gorro_obtido)
	assert_eq(WorldState.inventory.get_quantity(&"gorro_saci"),1)
	assert_true(&"clue_gorro_vermelho" in WorldState.stage01.get_unlocked_clues())
	assert_eq(WorldState.stage01.pistas_saci_lidas,0)
	assert_false(_point("Cap04").visible)
	assert_true(_micro().running)
	assert_signal_emit_count(_micro(),&"started",1)
	assert_true(AudioManager.director.silenced)
	assert_true(WorldState.stage01.has_event(&"hat_audio_started"))
	await _until(&"journal.cap")
	assert_eq(WorldState.stage01.pistas_saci_lidas,0)
	await _tap(KEY_ESCAPE)
	assert_true(_yard.player.movement_enabled)
	await wait_seconds(1.1)
	assert_false(_micro().running)
	assert_signal_emit_count(_micro(),&"finished",1)
	await wait_physics_frames(2)
	assert_false(_point("Cap04").monitorable)


func test_page_interruption_and_explicit_rereading_keep_collection_and_reading_separate() -> void:
	await _take_cap()
	await _until(&"journal.cap")
	await _tap(KEY_ESCAPE)
	assert_false(WorldState.journal.is_read(&"clue_gorro_vermelho"))
	assert_eq(WorldState.inventory.get_quantity(&"gorro_saci"),1)
	assert_true(_hud.start_dialogue(WorldState.journal.make_dialogue(&"clue_gorro_vermelho"),&"journal.cap"))
	await _finish()
	assert_eq(WorldState.stage01.pistas_saci_lidas,1)
	assert_true(WorldState.journal.is_read(&"clue_gorro_vermelho"))
	assert_true(_hud.start_dialogue(WorldState.journal.make_dialogue(&"clue_gorro_vermelho"),&"journal.cap"))
	await _finish()
	assert_eq(WorldState.stage01.pistas_saci_lidas,1)


func test_keyboard_post_menu_examines_all_garments_and_selects_a_cap_without_mouse() -> void:
	await _interact(Vector2(84,578),Vector2.UP,&"clothes.arrival")
	assert_true(_hud.dialogue_session.entry.text.contains("pingando"))
	await _until(&"yard.clothes_menu",true)
	assert_true(WorldState.stage01.has_event(&"intro_clothesline"))
	for id: StringName in [&"socks",&"shirt",&"dress",&"note"]:
		assert_true(_hud.dialogue_session.choose(id))
		assert_eq(_hud.dialogue_session.entry.id,StringName("clothes."+String(id)))
		await _until(&"yard.clothes_menu",true)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	await _until(&"yard.caps_menu",true)
	for index: int in range(3):
		await _tap(KEY_DOWN)
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id,&"clothes.true_cap")
	await _tap(KEY_ESCAPE)
	await _interact(Vector2(84,578),Vector2.UP,&"yard.clothes_menu")
	await _tap(KEY_ESCAPE)
	assert_false(WorldState.stage01.gorro_obtido)


func test_horse_unlocks_animal_clue_but_reading_requires_a_separate_choice() -> void:
	await _interact(Vector2(688,600),Vector2.RIGHT,&"yard.horse")
	assert_true(_hud.dialogue_session.entry.text.contains("crina trançada"))
	assert_true(_hud.dialogue_session.entry.text.contains("cansado"))
	await _until(&"yard.horse_page",true)
	assert_true(&"clue_crina_cavalo" in WorldState.stage01.get_unlocked_clues())
	assert_eq(WorldState.stage01.pistas_saci_lidas,0)
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	assert_true(_yard.player.movement_enabled)
	await _interact(Vector2(688,600),Vector2.RIGHT,&"yard.horse")
	await _until(&"yard.horse_page",true)
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id,&"journal.horse")
	await _finish()
	assert_eq(WorldState.stage01.pistas_saci_lidas,1)
	assert_eq(WorldState.stage01.get_unlocked_clues().count(&"clue_crina_cavalo"),1)
	assert_eq((_yard.get_node("YSortRoot/Horse/AnimatedSprite2D") as AnimatedSprite2D).animation,&"eating")
	assert_true((_yard.get_node("YSortRoot/Chicken/AnimatedSprite2D") as AnimatedSprite2D).is_playing())
	assert_true((_yard.get_node("YSortRoot/Chicken2/AnimatedSprite2D") as AnimatedSprite2D).is_playing())


func test_ribbon_refusal_then_confirmation_collects_once_and_preserves_clean_icon() -> void:
	await _ribbon()
	await _ready_choice()
	await _tap(KEY_DOWN)
	await _tap(KEY_E)
	assert_false(WorldState.inventory.has_item(&"fita_vermelha"))
	assert_true(_point("Ribbon").visible)
	await _ribbon()
	await _ready_choice()
	await _tap(KEY_E)
	assert_eq(_hud.dialogue_session.entry.id,&"yard.ribbon_taken")
	assert_eq(WorldState.inventory.get_quantity(&"fita_vermelha"),1)
	assert_false(_point("Ribbon").visible)
	assert_eq((_point("Ribbon").get_node("Art/Sprite2D") as Sprite2D).texture,
		(load("res://core/inventory/items/stage_01/fita_vermelha.tres") as ItemData).icon)
	assert_is((_point("Ribbon").get_node("Art/Sprite2D") as Sprite2D).material,ShaderMaterial)
	await _finish()
	await wait_physics_frames(2)
	assert_false(_point("Ribbon").monitorable)
	assert_eq(_yard.get_node("Transitions").get_child_count(),0)


func test_ribbon_cannot_respawn_after_combining_or_revisiting() -> void:
	await _ribbon()
	await _ready_choice()
	await _tap(KEY_E)
	await _finish()
	WorldState.stage01.mark_tram_seen()
	assert_true(WorldState.stage01.grant_quest_item(load("res://core/inventory/items/stage_01/peneira.tres") as ItemData,WorldState.inventory))
	assert_true(WorldState.inventory.combine_items(&"fita_vermelha",&"peneira"))
	_load()
	await wait_physics_frames(3)
	assert_false(_point("Ribbon").visible)
	assert_false(_point("Ribbon").monitorable)
	assert_false(WorldState.inventory.has_item(&"fita_vermelha"))
	assert_eq(WorldState.inventory.get_quantity(&"peneira_cruz"),1)


func test_consumed_cap_revisit_never_replays_reward_page_or_micro_whirlwind() -> void:
	await _take_cap()
	await _until(&"journal.cap")
	await _tap(KEY_ESCAPE)
	assert_true(WorldState.inventory.remove_item(&"gorro_saci"))
	_load()
	await wait_physics_frames(3)
	assert_false(_point("Cap04").visible)
	assert_false(_micro().running)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	assert_true(&"clue_gorro_vermelho" in WorldState.stage01.get_unlocked_clues())
	assert_eq(WorldState.stage01.pistas_saci_lidas,0)
	assert_eq(WorldState.stage01.get_seen_events().count(&"hat_micro_whirlwind_started"),1)
	await _interact(Vector2(84,578),Vector2.UP,&"clothes.arrival")
	await _until(&"yard.clothes_menu",true)
	assert_true(_hud.dialogue_session.choose(&"caps"))
	await _until(&"yard.caps_menu",true)
	assert_eq(_hud.dialogue_session.get_choices().size(),7)
	assert_false(_hud.dialogue_session.choose(&"cap_4"))
	await _tap(KEY_ESCAPE)


func test_audio_silence_lasts_three_seconds_and_returns_lower_without_locking_exploration() -> void:
	await _take_cap()
	await _until(&"journal.cap")
	await _tap(KEY_ESCAPE)
	assert_true(AudioManager.director.silenced)
	assert_lte(AudioManager.director.silence_remaining,3.0)
	assert_true(_yard.player.movement_enabled)
	await _tap(KEY_TAB)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.INVENTORY)
	await _tap(KEY_TAB)
	await wait_seconds(3.1)
	assert_false(AudioManager.director.silenced)
	assert_eq(AudioManager.director.return_pitch,0.85)
	assert_true(WorldState.stage01.has_event(&"hat_audio_started"))
	assert_true(_yard.player.movement_enabled)


func test_door_round_trip_preserves_cap_ribbon_pages_and_spawn_without_replaying_effects() -> void:
	await _take_cap()
	await _until(&"journal.cap")
	await _tap(KEY_ESCAPE)
	await _ribbon()
	await _ready_choice()
	await _tap(KEY_E)
	await _finish()
	await _approach(Vector2(140,320),Vector2.UP)
	await _tap(KEY_E)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.DOOR_CONFIRM)
	await _tap(KEY_E)
	await _travel_finished()
	var house: HouseLevel = get_tree().current_scene as HouseLevel
	assert_eq(house.scene_file_path,HOUSE.resource_path)
	assert_eq(house.player.position,Vector2(36,392))
	assert_true(WorldState.scene_transition.travel_to(house,house.player,YARD.resource_path,&"FromHouseInterior"))
	await _travel_finished()
	_yard = get_tree().current_scene as BackyardInvestigation
	_hud = _yard.get_node("GameplayHUD") as GameplayHUD
	assert_eq(_yard.player.position,Vector2(140,320))
	assert_true(_yard.player.movement_enabled)
	assert_false(_point("Cap04").visible)
	assert_false(_point("Ribbon").visible)
	assert_false(_micro().running)
	assert_eq(WorldState.inventory.get_quantity(&"gorro_saci"),1)
	assert_eq(WorldState.inventory.get_quantity(&"fita_vermelha"),1)
	assert_eq(WorldState.stage01.phase,&"scene_7_street_hub")


func test_reduced_effects_keep_false_caps_still_and_do_not_remove_puzzle_or_rewards() -> void:
	AudioManager.preferences.reduced_effects = true
	await wait_physics_frames(3)
	var fake_art: Node2D = _point("Cap01").get_node("Art") as Node2D
	var at: Vector2 = fake_art.position
	await wait_physics_frames(5)
	assert_eq(fake_art.position,at)
	await _take_cap()
	assert_true(_micro().running)
	assert_true(AudioManager.director.silenced)
	assert_eq(WorldState.inventory.get_quantity(&"gorro_saci"),1)
	await _until(&"journal.cap")
	await _tap(KEY_ESCAPE)


func test_pre_hub_and_f6_do_not_offer_quest_items_and_reset_cleans_micro_effect() -> void:
	WorldState.start_new_game()
	for phase: StringName in [&"scene_2_sunset",&"scene_3_house_clean",&"scene_4_dialogue",&"scene_5_whirlwind",&"scene_6_house_chaos"]:
		WorldState.stage01.advance_to(phase)
	await wait_physics_frames(3)
	assert_false(_point("Cap04").visible)
	assert_false(_point("Ribbon").monitorable)
	WorldState.stage01.advance_to(&"scene_7_street_hub")
	await wait_physics_frames(3)
	await _take_cap()
	WorldState.reset()
	await wait_physics_frames(3)
	assert_false(_micro().running)
	assert_false(AudioManager.director.silenced)
	assert_false(_point("Cap04").visible)
	assert_false(_point("Ribbon").visible)
	assert_false((_yard.get_node("YSortRoot/BackyardPuzzleDetails") as Node2D).visible)
	assert_true(WorldState.inventory.get_items().is_empty())


func test_routes_to_all_caps_horse_gate_and_kitchen_use_real_foot_collision() -> void:
	var visited: Dictionary[Vector2i,bool] = {Vector2i(18,40):true}
	var queue: Array[Vector2i] = [Vector2i(18,40)]
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		for direction: Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next: Vector2i = cell+direction
			if visited.has(next) or not Rect2i(1,1,98,82).has_point(next):
				continue
			if _feet_clear(Vector2(next*8)):
				visited[next] = true
				queue.append(next)
	for index: int in range(7):
		assert_true(visited.has(Vector2i(104+index*32,568)/8),"Rota ao gorro "+str(index+1))
	for at: Vector2i in [Vector2i(84,576),Vector2i(688,600),Vector2i(416,608),Vector2i(144,320)]:
		assert_true(visited.has(at/8),"Rota a "+str(at))
	assert_eq(_yard.get_node("YSortRoot/BackyardPuzzle").find_children("*","StaticBody2D",true,false).size(),0)


func _cap(index: int) -> void:
	await _interact(Vector2(104+(index-1)*32,566),Vector2.UP,&"clothes.true_cap" if index == 4 else &"clothes.false_cap")


func _take_cap() -> void:
	await _cap(4)
	await _until(&"clothes.cap_choice",true)
	await _tap(KEY_E)


func _ribbon() -> void:
	await _interact(Vector2(416,608),Vector2.DOWN,&"yard.ribbon")


func _point(name_value: String) -> BackyardPuzzlePoint:
	return _yard.get_node("YSortRoot/BackyardPuzzle/"+name_value) as BackyardPuzzlePoint


func _micro() -> HatMicroWhirlwind:
	return _yard.get_node("YSortRoot/HatMicroWhirlwind") as HatMicroWhirlwind


func _load() -> void:
	var current: Node = get_tree().current_scene
	get_tree().current_scene = _previous
	if current != _previous and is_instance_valid(current):
		current.free()
	_yard = YARD.instantiate() as BackyardInvestigation
	get_tree().root.add_child(_yard)
	get_tree().current_scene = _yard
	_hud = _yard.get_node("GameplayHUD") as GameplayHUD


func _travel_finished() -> void:
	await wait_until(func() -> bool: return not WorldState.scene_transition.is_transitioning,3.0)
	assert_false(WorldState.scene_transition.is_transitioning)
	await wait_physics_frames(3)


func _interact(at: Vector2,facing: Vector2,id: StringName) -> void:
	assert_true(_feet_clear(at),"Pés livres em "+str(at))
	await _approach(at,facing)
	await _tap(KEY_E)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.STORY)
	if _hud.dialogue_session != null:
		assert_eq(_hud.dialogue_session.entry.id,id)


func _approach(at: Vector2,facing: Vector2) -> void:
	_yard.player.position = at
	_yard.player.facing_direction = facing
	_yard.player.call("_update_presentation",Vector2.ZERO)
	await wait_physics_frames(3)


func _until(id: StringName,choice: bool = false) -> void:
	for index: int in range(80):
		if _hud.dialogue_session.active and _hud.dialogue_session.entry.id == id:
			if not choice or (_hud.dialogue_session.revealed and _hud.dialogue_session.is_decision()):
				return
		await _tap(KEY_E)
	assert_true(false,"Trecho esperado: "+String(id))


func _ready_choice() -> void:
	for index: int in range(20):
		if _hud.dialogue_session.revealed and _hud.dialogue_session.is_decision():
			return
		await _tap(KEY_E)
	assert_true(false,"Escolha não apareceu")


func _finish() -> void:
	for index: int in range(40):
		if not _hud.dialogue_session.active:
			return
		await _tap(KEY_E)
	assert_true(false,"Diálogo não terminou")


func _feet_clear(at: Vector2) -> bool:
	var collider: CollisionShape2D = _yard.player.get_node("CollisionShape2D") as CollisionShape2D
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = collider.shape
	query.transform = Transform2D(0.0,at)*collider.transform
	query.collision_mask = 1
	return _yard.get_world_2d().direct_space_state.intersect_shape(query).is_empty()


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
