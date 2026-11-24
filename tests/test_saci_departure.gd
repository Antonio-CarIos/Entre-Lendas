extends GutTest
## Cena 5 real: preto durante commit, skip/cancel/reset e retomada estável.

const HOUSE: PackedScene = preload("res://stages/stage_01_saci/house_interior.tscn")

var _previous: Node
var _house: HouseInvestigation
var _departure: SaciDeparture
var _hud: GameplayHUD
var _actor: SaciActor
var _reduced: bool
var _gain: float
var _checkpoint: Dictionary = {}


func before_each() -> void:
	_previous = get_tree().current_scene
	_reduced = AudioManager.preferences.reduced_effects
	_gain = AudioManager.ambience_gain
	WorldState.start_new_game()
	WorldState.stage01.advance_to(&"scene_2_sunset")
	WorldState.stage01.advance_to(&"scene_3_house_clean")
	WorldState.stage01.record_event(&"intro_house_clean")
	_load_house()
	_checkpoint = {}
	await wait_physics_frames(3)


func after_each() -> void:
	Input.action_release(&"move_right")
	get_tree().current_scene = _previous
	if is_instance_valid(_house):
		_house.free()
	WorldState.reset()
	AudioManager.preferences.reduced_effects = _reduced
	AudioManager.set_ambience_gain(_gain)
	AudioManager.refresh_preferences()
	await wait_process_frames(2)


func test_normal_departure_commits_under_black_and_reveals_safe_chaotic_house() -> void:
	_departure.checkpoint_committed.connect(_capture_checkpoint)
	watch_signals(_departure)
	await _prime()
	var position_before: Vector2 = _house.player.position
	Input.action_press(&"move_right")
	await wait_process_frames(20)
	Input.action_release(&"move_right")
	assert_eq(_house.player.position, position_before)
	assert_eq(_house.player.camera.offset,_house.player.camera.offset.round())
	assert_false(_house.player.movement_enabled)
	assert_eq(_actor.collision_layer, 0)
	assert_eq(_actor.form, &"whirlwind")
	await _complete()
	_assert_checkpoint()
	await _ack_wake()
	_assert_released()
	assert_signal_emit_count(_departure, &"checkpoint_committed", 1)
	assert_signal_emitted_with_parameters(_departure, &"finished", [true, ""])
	assert_eq(_house.player.position, Vector2(320,440))
	assert_eq((_house.get_node("HouseModulate") as CanvasModulate).color, Color("9eaab8"))
	assert_false(_departure.start(_actor,_hud,_house))


func test_skip_all_visuals_preserves_commit_once_and_cleans_overlay() -> void:
	_departure.checkpoint_committed.connect(_capture_checkpoint)
	watch_signals(_departure)
	await _prime()
	_departure.request_skip()
	_departure.request_skip()
	await _complete()
	_assert_checkpoint()
	await _ack_wake()
	_assert_released()
	assert_signal_emit_count(_departure, &"checkpoint_committed", 1)
	assert_true(WorldState.stage01.garrafa_aberta)
	assert_false(WorldState.inventory.has_item(&"garrafa_vazia"))


func test_reduced_effects_preserve_camera_and_outcome() -> void:
	AudioManager.preferences.reduced_effects = true
	_house.player.camera.offset = Vector2(3,-2)
	await _prime()
	await wait_process_frames(20)
	assert_eq(_house.player.camera.offset, Vector2(3,-2))
	_departure.request_skip()
	await _complete()
	assert_eq(_house.player.camera.offset, Vector2(3,-2))
	_assert_released()


func test_cancel_before_commit_restores_effects_and_reload_resumes_without_conversation() -> void:
	_house.player.camera.offset = Vector2(2,1)
	await _prime()
	_departure.cancel()
	await wait_process_frames(3)
	assert_false(_departure.running)
	assert_eq(WorldState.stage01.phase, &"scene_5_whirlwind")
	assert_false(WorldState.stage01.has_event(&"whirlwind_departed"))
	assert_true(_house.player.movement_enabled)
	assert_eq(_house.player.camera.offset, Vector2(2,1))
	assert_false(WorldState.scene_transition.has_presentation())
	assert_eq(AudioManager.ambience_gain,_gain)
	get_tree().current_scene = _previous
	_house.free()
	_load_house()
	await wait_process_frames(3)
	assert_true(_departure.running)
	assert_false((_house.get_node("SaciConversation") as SaciConversation).running)
	assert_eq(_house.find_children("*","SaciActor",true,false).size(),1)
	_departure.request_skip()
	await _complete()
	_assert_released()


func test_cancel_after_world_switch_keeps_stable_checkpoint_and_releases_controls() -> void:
	_departure.checkpoint_committed.connect(_capture_checkpoint)
	await _prime()
	await wait_until(func() -> bool: return _departure.committed, 5.0)
	assert_true(_departure.committed)
	assert_eq(_curtain().color.a, 1.0)
	_departure.cancel()
	await wait_physics_frames(3)
	_assert_checkpoint()
	await _ack_wake()
	_assert_released()


func test_reset_during_wind_restores_organized_state_and_manual_collision_policy() -> void:
	var original_policy: int = (_house.get_node("YSortRoot/State_Organized/ChairDown") as CollisionObject2D).disable_mode
	await _prime()
	WorldState.reset()
	await wait_physics_frames(3)
	assert_false(_departure.running)
	assert_eq(_hud.mode, GameplayHUD.ModalMode.NONE)
	assert_true(_house.player.movement_enabled)
	assert_false(WorldState.scene_transition.has_presentation())
	assert_true((_house.get_node("YSortRoot/State_Organized") as Node2D).visible)
	assert_false((_house.get_node("YSortRoot/State_Chaotic") as Node2D).visible)
	assert_eq((_house.get_node("YSortRoot/State_Organized/ChairDown") as CollisionObject2D).disable_mode,
		original_policy)
	assert_eq(AudioManager.ambience_gain,_gain)


func test_invalid_wake_marker_never_starts_or_advances_and_leaves_control_available() -> void:
	(_house.get_node("SpawnPoints/PlayerWakeUpSpawn") as Marker2D).position = Vector2(320,384)
	WorldState.stage01.advance_to(&"scene_4_dialogue")
	WorldState.stage01.advance_to(&"scene_5_whirlwind")
	await wait_process_frames(3)
	assert_false(_departure.running)
	assert_eq(WorldState.stage01.phase, &"scene_5_whirlwind")
	assert_true(_house.player.movement_enabled)
	assert_false(WorldState.scene_transition.has_presentation())
	assert_false(_departure.can_start(_actor,_hud,_house))


func test_actor_removed_during_wind_releases_camera_audio_and_player() -> void:
	await _prime()
	_actor.free()
	await wait_process_frames(3)
	assert_false(_departure.running)
	assert_true(_house.player.movement_enabled)
	assert_false(WorldState.scene_transition.has_presentation())
	assert_eq(_house.player.camera.offset,Vector2.ZERO)
	assert_eq(AudioManager.ambience_gain,_gain)


func test_hud_or_controller_removed_during_wind_releases_the_presentation() -> void:
	await _prime()
	_hud.free()
	assert_false(_departure.running)
	assert_true(_house.player.movement_enabled)
	assert_false(WorldState.scene_transition.has_presentation())
	assert_eq(AudioManager.ambience_gain,_gain)


func test_controller_removed_during_wind_releases_the_player() -> void:
	await _prime()
	_departure.free()
	await wait_process_frames(2)
	assert_true(_house.player.movement_enabled)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	assert_false(WorldState.scene_transition.has_presentation())
	assert_eq(_actor.form,&"hidden")


func test_revisit_after_departure_never_shows_organized_house_or_replays_saci() -> void:
	await _prime()
	_departure.request_skip()
	await _complete()
	get_tree().current_scene = _previous
	_house.free()
	_load_house()
	await wait_physics_frames(3)
	assert_false(_departure.running)
	assert_eq(_actor.form,&"hidden")
	assert_false((_house.get_node("YSortRoot/State_Organized") as Node2D).visible)
	assert_true((_house.get_node("YSortRoot/State_Chaotic") as Node2D).visible)
	assert_true(WorldState.stage01.has_event(&"whirlwind_departed"))
	assert_true(_house.player.movement_enabled)
	assert_true(_feet_clear(_house.player.position))


func test_new_chaotic_obstacle_at_wake_uses_nearest_clear_position_before_reveal() -> void:
	var obstacle: StaticBody2D = StaticBody2D.new()
	obstacle.position = Vector2(320,432)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = Vector2(32,24)
	shape.shape = rectangle
	obstacle.add_child(shape)
	_house.get_node("YSortRoot/State_Chaotic").add_child(obstacle)
	_departure.checkpoint_committed.connect(_capture_checkpoint)
	await _prime()
	_departure.request_skip()
	await _complete()
	_assert_checkpoint()
	assert_ne(_house.player.position,Vector2(320,440))
	assert_true(_feet_clear(_house.player.position))
	_assert_released()


func test_existing_movement_lock_is_preserved_after_completion() -> void:
	_house.player.set_movement_enabled(false)
	await _prime()
	_departure.request_skip()
	await _complete()
	assert_false(_house.player.movement_enabled)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	assert_false(WorldState.scene_transition.has_presentation())


func test_chaotic_foundation_preserves_routes_to_active_arrival_points() -> void:
	await _prime()
	_departure.request_skip()
	await _complete()
	await wait_physics_frames(3)
	var queue: Array[Vector2i] = [Vector2i(20,28)]
	var visited: Dictionary[Vector2i,bool] = {Vector2i(20,28):true}
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		for direction: Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next: Vector2i = cell+direction
			if visited.has(next) or not Rect2i(0,15,40,27).has_point(next):
				continue
			if _feet_clear(Vector2(next*16)):
				visited[next] = true
				queue.append(next)
	for target: Vector2i in [Vector2i(20,39),Vector2i(31,38),Vector2i(2,25)]:
		assert_true(visited.has(target),str(target))


func _prime() -> void:
	WorldState.stage01.advance_to(&"scene_4_dialogue")
	WorldState.stage01.mark_empathy()
	WorldState.stage01.advance_to(&"scene_5_whirlwind")
	await wait_process_frames(3)
	assert_true(_departure.running)
	assert_false(_departure.start(_actor,_hud,_house))


func _complete() -> void:
	await wait_until(func() -> bool: return not _departure.running, 6.0)
	assert_false(_departure.running)
	await wait_physics_frames(2)
	await _ack_wake()


func _ack_wake() -> void:
	if _hud.mode == GameplayHUD.ModalMode.STORY and _hud.dialogue_session.entry.id == &"chaos.arrival":
		assert_false(_house.player.movement_enabled)
		for index: int in range(12):
			if not _hud.dialogue_session.active:
				break
			_hud.dialogue_session.reveal()
			_hud.dialogue_session.advance()
		await wait_process_frames(2)


func _assert_released() -> void:
	assert_eq(WorldState.stage01.phase,&"scene_6_house_chaos")
	assert_true(WorldState.stage01.saci_empatico)
	assert_true(WorldState.stage01.has_event(&"whirlwind_departed"))
	assert_true(_house.player.movement_enabled)
	assert_eq(_hud.mode,GameplayHUD.ModalMode.NONE)
	assert_false(WorldState.scene_transition.has_presentation())
	assert_false(_curtain().visible)
	assert_eq(_actor.form,&"hidden")
	assert_eq(_house.player.camera.position,Vector2(0,-16))
	assert_eq(AudioManager.ambience_gain,_gain)
	assert_true(_hud.dialogue_context.transient_effects.has(&"open_bottle"))
	assert_eq(_hud.dialogue_context.transient_effects.size(),2)


func _capture_checkpoint() -> void:
	_checkpoint = {"alpha":_curtain().color.a,"phase":WorldState.stage01.phase,
		"organized":(_house.get_node("YSortRoot/State_Organized") as Node2D).visible,
		"chaotic":(_house.get_node("YSortRoot/State_Chaotic") as Node2D).visible,
		"movement":_house.player.movement_enabled,"feet_clear":_feet_clear(_house.player.position),
		"offset":_house.player.camera.offset}


func _assert_checkpoint() -> void:
	assert_false(_checkpoint.is_empty())
	if _checkpoint.is_empty():
		return
	assert_eq(_checkpoint["alpha"],1.0)
	assert_eq(_checkpoint["phase"],&"scene_6_house_chaos")
	assert_false(_checkpoint["organized"])
	assert_true(_checkpoint["chaotic"])
	assert_false(_checkpoint["movement"])
	assert_true(_checkpoint["feet_clear"])


func _feet_clear(at: Vector2) -> bool:
	var feet: CollisionShape2D = _house.player.get_node("CollisionShape2D") as CollisionShape2D
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = feet.shape
	query.transform = Transform2D(0.0,at)*feet.transform
	query.collision_mask = 1
	return _house.get_world_2d().direct_space_state.intersect_shape(query).is_empty()


func _curtain() -> ColorRect:
	return WorldState.scene_transition.get_node("Fade") as ColorRect


func _load_house() -> void:
	_house = HOUSE.instantiate() as HouseInvestigation
	get_tree().root.add_child(_house)
	get_tree().current_scene = _house
	_hud = _house.get_node("GameplayHUD") as GameplayHUD
	_departure = _house.get_node("SaciDeparture") as SaciDeparture
	_actor = _house.get_node("YSortRoot/Saci") as SaciActor
