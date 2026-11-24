class_name SaciDeparture
extends Node
## Cena 5: coreografia sem colisão, commit sob preto e limpeza em qualquer saída.

signal finished(completed: bool, reason: String)
signal checkpoint_committed()

var running: bool = false
var committed: bool = false
var _house: HouseLevel
var _actor: SaciActor
var _hud: GameplayHUD
var _state: Stage01State
var _coordinator: CutsceneCoordinator
var _visual: WhirlwindPresentation
var _motion: Tween
var _camera_position: Vector2
var _camera_offset: Vector2
var _actor_position: Vector2
var _wake_position: Vector2
var _elapsed: float = 0.0
var _spinning: bool = false
var _spin_direction: int = -1
var _committing: bool = false
var _ambience: StringName
var _ambience_gain: float = 1.0
var _voice: AudioStreamPlayer
var _effects: Array[StringName] = []


func can_start(actor: SaciActor, hud: GameplayHUD, house: HouseLevel) -> bool:
	if running or not is_inside_tree() or not is_instance_valid(actor) \
		or not is_instance_valid(hud) or not is_instance_valid(house):
		return false
	if not actor.is_inside_tree() or not house.is_inside_tree() or not hud.is_inside_tree() \
		or house != get_tree().current_scene or hud.dialogue_context == null:
		return false
	var state: Stage01State = hud.dialogue_context.state
	if not state.active or state.phase != &"scene_5_whirlwind" or state.has_event(&"whirlwind_departed"):
		return false
	if actor.visuals == null or not actor.visuals.has_directional_action(&"whirlwind", &"idle") \
		or not actor.visuals.has_directional_action(&"whirlwind", &"walk"):
		return false
	if not house.story_variants_ready or not is_instance_valid(house.player) \
		or not is_instance_valid(house.player.camera) or not house.player.camera.is_inside_tree():
		return false
	for path: String in ["SpawnPoints/PlayerWakeUpSpawn", "SpawnPoints/SaciDepartureTurn",
		"SpawnPoints/SaciDepartureExit", "SpawnPoints/FromCity"]:
		var marker: Marker2D = house.get_node_or_null(path) as Marker2D
		if marker == null or not marker.global_position.is_finite():
			return false
	return _point_clear(house, (house.get_node("SpawnPoints/PlayerWakeUpSpawn") as Marker2D).global_position)


func start(actor: SaciActor, hud: GameplayHUD, house: HouseLevel) -> bool:
	if not can_start(actor, hud, house):
		return false
	_house = house
	_actor = actor
	_hud = hud
	_state = hud.dialogue_context.state
	_actor_position = actor.global_position
	_camera_position = house.player.camera.position
	_camera_offset = house.player.camera.offset
	_wake_position = (house.get_node("SpawnPoints/PlayerWakeUpSpawn") as Marker2D).global_position
	_ambience = AudioManager.ambience_id
	_ambience_gain = AudioManager.ambience_gain
	_elapsed = 0.0
	committed = false
	_coordinator = CutsceneCoordinator.new()
	add_child(_coordinator)
	_coordinator.finished.connect(_on_finished)
	_coordinator.finishing.connect(_before_finish)
	var sequence: CutsceneSequence = _sequence()
	if not _coordinator.start(sequence, hud, self):
		_clear_callbacks()
		_coordinator.queue_free()
		return false
	running = true
	_actor.show_form(&"whirlwind")
	_actor.set_body_solid(false)
	_visual = WhirlwindPresentation.new()
	_house.add_child(_visual)
	_state.changed.connect(_on_state_changed)
	_actor.tree_exiting.connect(cancel)
	_house.tree_exiting.connect(cancel)
	_house.player.tree_exiting.connect(cancel)
	_house.player.camera.tree_exiting.connect(cancel)
	return true


func request_skip() -> void:
	if is_instance_valid(_coordinator):
		_coordinator.request_skip()


func cancel() -> void:
	if is_instance_valid(_coordinator) and _coordinator.running:
		_coordinator.cancel()


func _exit_tree() -> void:
	cancel()


func _process(delta: float) -> void:
	if not running or committed or not is_instance_valid(_actor):
		return
	_elapsed += delta
	var reduced: bool = AudioManager.preferences.reduced_effects
	var strength: float = minf(1.0, _elapsed / 1.7)
	_visual.present(_actor.global_position, _elapsed, strength, reduced)
	AudioManager.set_ambience_gain(lerpf(0.15, 1.0, strength))
	var camera: Camera2D = _house.player.camera
	if reduced:
		camera.offset = _camera_offset
	else:
		camera.offset = _camera_offset + (Vector2(sin(_elapsed*39),cos(_elapsed*31))*2*strength).round()
	if _spinning:
		var direction: int = int(_elapsed / 0.12) % 4
		if direction != _spin_direction:
			_spin_direction = direction
			var facings: Array[Vector2] = [Vector2.DOWN,Vector2.LEFT,Vector2.UP,Vector2.RIGHT]
			_actor.play_action(&"idle", facings[direction])


func _sequence() -> CutsceneSequence:
	var sequence: CutsceneSequence = CutsceneSequence.new()
	sequence.id = &"saci_departure"
	sequence.steps = [_effect(&"wind", _begin_wind), _wait(0.65),
		_effect(&"travel", _begin_travel), _wait(1.5), _fade(1.0,0.55),
		_effect(&"black_commit", _commit_under_black), _wait(0.12,false),
		_effect(&"checkpoint", _settle_checkpoint), _fade(0.0,0.45)]
	return sequence


func _effect(id: StringName, callback: Callable) -> CutsceneStep:
	var step: CutsceneStep = CutsceneStep.new()
	step.kind = CutsceneStep.Kind.EFFECT
	step.effect_id = StringName("departure_%d_%s" % [get_instance_id(),id])
	_hud.dialogue_context.transient_effects[step.effect_id] = callback
	_effects.append(step.effect_id)
	return step


func _wait(duration: float, skippable: bool = true) -> CutsceneStep:
	var step: CutsceneStep = CutsceneStep.new()
	step.duration = duration
	step.skippable = skippable
	return step


func _fade(alpha: float, duration: float) -> CutsceneStep:
	var step: CutsceneStep = CutsceneStep.new()
	step.kind = CutsceneStep.Kind.FADE
	step.fade_alpha = alpha
	step.duration = duration
	return step


func _begin_wind() -> bool:
	_spinning = true
	_spin_direction = -1
	AudioManager.set_ambience(&"bamboo_wind")
	AudioManager.set_ambience_gain(0.15)
	_voice = AudioManager.play_sfx(&"furniture_move")
	return true


func _begin_travel() -> bool:
	_spinning = false
	_motion = create_tween()
	var from: Vector2 = _actor.global_position
	var points: Array[Vector2] = [
		(_house.get_node("SpawnPoints/SaciDepartureTurn") as Marker2D).global_position,
		(_house.get_node("SpawnPoints/FromCity") as Marker2D).global_position,
		(_house.get_node("SpawnPoints/SaciDepartureExit") as Marker2D).global_position]
	var durations: Array[float] = [0.45,0.7,0.35]
	for index: int in range(points.size()):
		_motion.tween_callback(_walk.bind(points[index]-from))
		_motion.tween_property(_actor, ^"global_position", points[index], durations[index])
		from = points[index]
	return true


func _walk(direction: Vector2) -> void:
	if is_instance_valid(_actor) and not _actor.play_action(&"walk", direction):
		cancel()


func _commit_under_black() -> bool:
	var curtain: ColorRect = WorldState.scene_transition.get_node("Fade") as ColorRect
	if curtain.color.a < 0.999 or not _state.active or _state.phase != &"scene_5_whirlwind" \
		or not _point_clear(_house, _wake_position):
		return false
	if _motion != null and _motion.is_valid():
		_motion.custom_step(10.0)
		_motion.kill()
	_motion = null
	_actor.hide_actor()
	_visual.reset()
	_committing = true
	committed = _state.advance_to(&"scene_6_house_chaos")
	_committing = false
	if committed:
		_house.player.global_position = _wake_position
		_house.player.facing_direction = Vector2.DOWN
		_house.player.set_movement_enabled(false)
		_restore_camera()
	return committed


func _settle_checkpoint() -> bool:
	if not committed or not _state.active or _state.phase != &"scene_6_house_chaos":
		return false
	# Consultar a física novamente depois de trocar os grupos e remover corpos inativos.
	if not _point_clear(_house, _house.player.global_position):
		var safe: Vector2 = _find_safe_point()
		if not safe.is_finite():
			return false
		_house.player.global_position = safe
	_restore_camera()
	if not _state.has_event(&"whirlwind_departed"):
		if (WorldState.scene_transition.get_node("Fade") as ColorRect).color.a < 0.999:
			return false
		_state.record_event(&"whirlwind_departed")
		checkpoint_committed.emit()
	return true


func _find_safe_point() -> Vector2:
	for radius: int in range(1,13):
		for x: int in range(-radius,radius+1):
			for y: int in range(-radius,radius+1):
				if maxi(absi(x),absi(y)) != radius:
					continue
				var point: Vector2 = _wake_position + Vector2(x,y)*16
				if _point_clear(_house,point):
					return point
	return Vector2.INF


func _point_clear(house: HouseLevel, point: Vector2) -> bool:
	if not point.is_finite():
		return false
	var floor_layer: TileMapLayer = house.get_node("FloorLayer") as TileMapLayer
	if floor_layer.get_cell_source_id(floor_layer.local_to_map(floor_layer.to_local(point+Vector2(0,-8)))) < 0:
		return false
	var feet: CollisionShape2D = house.player.get_node("CollisionShape2D") as CollisionShape2D
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = feet.shape
	query.transform = Transform2D(0.0,point)*feet.transform
	query.collision_mask = 1
	return house.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()


func _on_state_changed() -> void:
	var expected: StringName = &"scene_6_house_chaos" if committed else &"scene_5_whirlwind"
	if not _committing and (not _state.active or _state.phase != expected):
		cancel()


func _restore_camera() -> void:
	if is_instance_valid(_house) and is_instance_valid(_house.player) \
		and is_instance_valid(_house.player.camera) and _house.player.camera.is_inside_tree():
		_house.player.camera.position = _camera_position
		_house.player.camera.offset = _camera_offset
		_house.player.camera.reset_smoothing()
		_house.player.camera.force_update_scroll()


func _on_finished(completed: bool, reason: String) -> void:
	running = false
	_spinning = false
	if _motion != null and _motion.is_valid():
		_motion.kill()
	_motion = null
	_restore_camera()
	if is_instance_valid(_actor):
		_actor.hide_actor()
		_actor.global_position = _actor_position
	if is_instance_valid(_visual):
		_visual.reset()
		_visual.queue_free()
	if is_instance_valid(_voice):
		_voice.stop()
		_voice.queue_free()
	AudioManager.set_ambience_gain(_ambience_gain)
	if is_instance_valid(_house):
		AudioManager.set_scene_context(_house.scene_file_path)
		if not committed:
			AudioManager.set_ambience(_ambience)
	_clear_callbacks()
	if is_instance_valid(_coordinator):
		_coordinator.queue_free()
	finished.emit(completed,reason)


func _before_finish(_completed: bool, _reason: String) -> void:
	if committed and _state.active and _state.phase == &"scene_6_house_chaos" \
		and is_instance_valid(_house) and _house.is_inside_tree() \
		and is_instance_valid(_house.player) and _house.player.is_inside_tree():
		_settle_checkpoint()


func _clear_callbacks() -> void:
	if is_instance_valid(_hud) and _hud.dialogue_context != null:
		for effect: StringName in _effects:
			_hud.dialogue_context.transient_effects.erase(effect)
	_effects.clear()
	if _state != null and _state.changed.is_connected(_on_state_changed):
		_state.changed.disconnect(_on_state_changed)
	for dependency: Node in [_actor,_house]:
		if is_instance_valid(dependency) and dependency.tree_exiting.is_connected(cancel):
			dependency.tree_exiting.disconnect(cancel)
	if is_instance_valid(_house) and is_instance_valid(_house.player):
		for dependency: Node in [_house.player,_house.player.camera]:
			if is_instance_valid(dependency) and dependency.tree_exiting.is_connected(cancel):
				dependency.tree_exiting.disconnect(cancel)
