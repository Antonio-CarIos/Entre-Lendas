extends Node
## Fachada global do registro moral. A lógica pura permanece testável em isolamento.

signal entity_outcome_changed(entity_id: StringName, outcome: WorldStateLogic.Outcome)
signal nature_balance_changed(new_balance: int)
signal world_state_changed()

const Outcome: Dictionary = WorldStateLogic.Outcome

var inventory: InventorySystem = InventorySystem.new()
var stage01: Stage01State = Stage01State.new()
var journal: JournalSystem = JournalSystem.new(stage01)
var scene_transition: SceneTransition
var stage_save: Stage01Save = Stage01Save.new()
var checkpoints_enabled: bool = false

var _play_seconds: float = 0.0
var _checkpoint_pending: bool = false
var _last_checkpoint: Dictionary = {}

var nature_balance: int:
	get:
		return _state.nature_balance

var _state: WorldStateLogic = WorldStateLogic.new()
var _collected_pickups: Dictionary[StringName, bool] = {}


func _ready() -> void:
	scene_transition = SceneTransition.new()
	scene_transition.name = "SceneTransition"
	add_child(scene_transition)
	var pause_layer: StagePause = StagePause.new()
	pause_layer.name = "StagePause"
	add_child(pause_layer)
	scene_transition.transition_finished.connect(_queue_checkpoint)
	inventory.inventory_changed.connect(_queue_checkpoint)
	_state.entity_outcome_changed.connect(_on_entity_outcome_changed)
	_state.nature_balance_changed.connect(_on_nature_balance_changed)
	_state.world_state_changed.connect(_on_world_state_changed)
	stage01.changed.connect(_on_world_state_changed)
	stage01.ending_resolved.connect(_on_stage01_ending_resolved)


func _process(delta: float) -> void:
	if not get_tree().paused and not scene_transition.is_transitioning:
		stage01.advance_investigation_time(delta)
		var current: Node = get_tree().current_scene
		if checkpoints_enabled and stage01.active and current != null \
				and current.scene_file_path != "res://ui/main_menu.tscn":
			_play_seconds += delta
		if _checkpoint_pending and checkpoints_enabled:
			_save_when_stable()


func register_entity_outcome(entity_id: StringName, outcome: WorldStateLogic.Outcome) -> bool:
	return _state.register_entity_outcome(entity_id, outcome)


func get_entity_outcome(entity_id: StringName) -> WorldStateLogic.Outcome:
	return _state.get_entity_outcome(entity_id)


func get_entity_outcomes() -> Dictionary[StringName, WorldStateLogic.Outcome]:
	return _state.get_entity_outcomes()


func reset(preserve_morality: bool = false) -> void:
	checkpoints_enabled = false
	_play_seconds = 0.0
	_checkpoint_pending = false
	_last_checkpoint.clear()
	if not preserve_morality:
		_state.reset()
	inventory.clear()
	_collected_pickups.clear()
	stage01.reset()


func start_new_game(enable_checkpoints: bool = false) -> void:
	reset()
	checkpoints_enabled = enable_checkpoints
	stage01.begin()


func restore_saved_game(data: Dictionary) -> bool:
	if not Stage01Save.is_valid(data):
		return false
	reset(true)
	_play_seconds = float(data.get("play_seconds", 0))
	stage01.restore_checkpoint(data["story"])
	for id: String in data["inventory"]:
		inventory.add_item(Stage01Save.ITEMS[StringName(id)], int(data["inventory"][id]))
	for id: String in data["pickups"]:
		mark_pickup_collected(StringName(id))
	_state.restore_stage_01_outcome(stage01.final_outcome)
	checkpoints_enabled = true
	_queue_checkpoint()
	return true


func _queue_checkpoint(_path: String = "") -> void:
	_checkpoint_pending = true


func _save_when_stable() -> void:
	if not stage01.active or scene_transition.has_presentation():
		return
	var scene: Node = get_tree().current_scene
	if not is_instance_valid(scene):
		return
	var hud: GameplayHUD = scene.get_node_or_null("GameplayHUD") as GameplayHUD
	if not is_instance_valid(hud):
		return
	var path: String = scene.scene_file_path
	if hud.mode != GameplayHUD.ModalMode.NONE:
		# Cada trecho confirmado do epílogo é um ponto de retomada independente.
		if path != Stage01Save.EPILOGUE or hud.mode != GameplayHUD.ModalMode.STORY \
			or not _has_new_ending_receipt():
			return
	if stage01.phase == &"scene_2_sunset" and not stage01.has_event(&"intro_city"):
		return
	if scene is SaciBattleEntry:
		var battle: SaciBattleEntry = scene as SaciBattleEntry
		if not battle.has_confirmed_result() or stage01.phase == &"scene_8_climax":
			return
		path = Stage01Save.CITY if stage01.phase == &"incomplete_recovery" else Stage01Save.EPILOGUE
	elif path != Stage01Save.EPILOGUE and Stage01Save.checkpoint_spawn(stage01.phase, path) == &"":
		return
	_write_checkpoint(path)


func _has_new_ending_receipt() -> bool:
	var previous_story: Dictionary = _last_checkpoint.get("story", {})
	var saved_events: Array = previous_story.get("events", [])
	for id: StringName in Stage01EndingScript.get_entry_ids(stage01):
		var receipt: StringName = Stage01EndingScript.receipt(id)
		if stage01.has_event(receipt) and String(receipt) not in saved_events:
			return true
	return false


func checkpoint_before_battle() -> Error:
	if not checkpoints_enabled:
		return OK
	return _write_checkpoint(Stage01Save.CLIMAX, false)


func _write_checkpoint(path: String, notify_failure: bool = true) -> Error:
	var pickups: Array[String] = []
	for id: StringName in _collected_pickups:
		pickups.append(String(id))
	var data: Dictionary = Stage01Save.make_checkpoint(stage01, inventory, pickups, path)
	data["play_seconds"] = int(_play_seconds)
	_checkpoint_pending = false
	if data == _last_checkpoint:
		return OK
	var error: Error = stage_save.write_checkpoint(data)
	if error == OK:
		_last_checkpoint = data
	elif notify_failure:
		var current: Node = get_tree().current_scene
		var hud: GameplayHUD = current.get_node_or_null("GameplayHUD") as GameplayHUD if current != null else null
		if is_instance_valid(hud) and hud.mode == GameplayHUD.ModalMode.NONE:
			hud.show_notice("Não foi possível salvar o progresso. O último checkpoint foi preservado.")
	return error


## Atualiza a duração sem substituir o último ponto seguro de retomada.
func flush_play_time() -> void:
	if not checkpoints_enabled or not stage01.active:
		return
	var checkpoint: Dictionary = stage_save.read_checkpoint()
	if not checkpoint.is_empty() and int(_play_seconds) > int(checkpoint.get("play_seconds", 0)):
		checkpoint["play_seconds"] = int(_play_seconds)
		stage_save.write_checkpoint(checkpoint)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		flush_play_time()


func is_pickup_collected(pickup_id: StringName) -> bool:
	return _collected_pickups.has(pickup_id)


func mark_pickup_collected(pickup_id: StringName) -> void:
	if pickup_id != &"":
		_collected_pickups[pickup_id] = true
		_queue_checkpoint()


func _on_entity_outcome_changed(entity_id: StringName, outcome: WorldStateLogic.Outcome) -> void:
	entity_outcome_changed.emit(entity_id, outcome)
	EventBus.entity_outcome_changed.emit(entity_id, outcome)


func _on_stage01_ending_resolved(outcome: WorldStateLogic.Outcome) -> void:
	register_entity_outcome(&"saci", outcome)


func _on_nature_balance_changed(new_balance: int) -> void:
	nature_balance_changed.emit(new_balance)
	EventBus.nature_balance_changed.emit(new_balance)


func _on_world_state_changed() -> void:
	_queue_checkpoint()
	world_state_changed.emit()
	EventBus.world_state_changed.emit()
