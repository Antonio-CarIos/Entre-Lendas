class_name SaciBattleEntry
extends Control
## Tela de encontro: apresentação e teclado separados do controlador puro.

const PLAZA: String = "res://stages/stage_01_saci/saci_climax.tscn"
const EPILOGUE: String = "res://stages/stage_01_saci/saci_epilogue.tscn"
const CITY: String = "res://stages/stage_01_saci/santa_teresa_map.tscn"
const LABELS: Dictionary[StringName, String] = {
	&"act":"Agir", &"items":"Item", &"confront":"Confrontar", &"retreat":"Recuar", &"spare":"Propor amizade",
	&"joke":"Piada / adivinha", &"play":"Entrar na brincadeira", &"origin":"Contar a origem", &"praise":"Elogiar travessuras",
	&"pipe":"Oferecer cachimbo", &"return_hat":"Devolver gorro", &"show_hat":"Mostrar gorro",
	&"sieve":"Usar peneira com cruz", &"bottle":"Usar garrafa vazia", &"back":"Voltar", &"yes":"Sim, voltar", &"no":"Continuar encontro",
	&"confirm":"Confirmar", &"cancel":"Ainda não"
}

@export var encounter: SaciEncounterData = preload("res://core/combat/saci_encounter.tres")
@export var battle_art: SaciBattleArt = preload("res://core/combat/saci_battle_art.tres")

var controller: SaciCombatController
var selected_id: StringName = &"act"
var menu: StringName = &"main"
var _options: Array[StringName] = []
var _main_selection: StringName = &"act"
var _started: bool = false
var _phase_reset: bool = false

@onready var _hud: GameplayHUD = $GameplayHUD
@onready var _actions: GridContainer = $Menu/Column/Actions
@onready var _help: Label = $Menu/Column/Help
@onready var _art: AnimatedSprite2D = $SaciArt
@onready var _background: AnimatedSprite2D = $Background/BackdropAnimation


func _ready() -> void:
	controller = SaciCombatController.new(WorldState.stage01, WorldState.inventory, encounter)
	AudioManager.set_scene_context(scene_file_path)
	_art.animation_finished.connect(_on_art_finished)
	_hud.dialogue_finished.connect(_on_dialogue_finished)
	WorldState.scene_transition.transition_finished.connect(_on_arrival)
	WorldState.stage01.changed.connect(_on_story_changed)
	AudioManager.preferences_changed.connect(_refresh_effects)
	resized.connect(_place_art)
	if battle_art != null:
		($Background/BackdropArt as TextureRect).texture = battle_art.background
		_background.sprite_frames = battle_art.background_frames
	_place_art()
	_play_art(battle_art.idle_animation if battle_art != null else &"idle")
	_try_opening.call_deferred()


func _exit_tree() -> void:
	if controller != null:
		controller.abort()


func _place_art() -> void:
	_art.position = (size * Vector2(0.5,0.49)).round()
	_background.position = (size / 2.0).round()
	if _background.sprite_frames != null and _background.sprite_frames.get_frame_count(&"default") > 0:
		var texture: Texture2D = _background.sprite_frames.get_frame_texture(&"default",0)
		if texture != null:
			_background.scale = Vector2.ONE * maxf(size.x / texture.get_width(),size.y / texture.get_height())


func _on_arrival(path: String) -> void:
	if path == scene_file_path:
		_try_opening()


func _try_opening() -> void:
	if _started or get_tree().current_scene != self or WorldState.scene_transition.is_transitioning:
		return
	_started = true
	if controller.is_available():
		_show_controller_text()
	else:
		_show_finished("O encontro ainda não começou. Volte à praça para continuar a história.")


func _input(event: InputEvent) -> void:
	if not _started or WorldState.scene_transition.is_transitioning or _hud.mode != GameplayHUD.ModalMode.NONE:
		return
	if not event.is_pressed():
		return
	if event.is_echo():
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_left"):
		_select(-1)
	elif event.is_action_pressed(&"ui_right"):
		_select(1)
	elif event.is_action_pressed(&"ui_up"):
		_select(-_actions.columns)
	elif event.is_action_pressed(&"ui_down"):
		_select(_actions.columns)
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		AudioManager.play_sfx(&"ui_confirm")
		_activate(selected_id)
	elif event.is_action_pressed(&"ui_cancel"):
		if menu in [&"act", &"items", &"retreat"]:
			_open_menu(&"main")
		elif menu == &"resolution" and controller.cancel_resolution():
			_open_menu(&"main", &"act")
		else:
			# A camada de pausa recebe Esc no menu principal e após o desfecho.
			return
	else:
		# Tab não pode abrir/combinar a mochila enquanto há reservas no encontro.
		if not event.is_action_pressed(&"open_inventory"):
			return
	get_viewport().set_input_as_handled()


func has_confirmed_result() -> bool:
	return controller != null and controller.phase == SaciCombatController.Phase.FINISHED and menu == &"finished"


func allows_pause() -> bool:
	return _started and menu in [&"main", &"finished"]


func _select(step: int) -> void:
	if _options.is_empty():
		return
	var index: int = _options.find(selected_id)
	selected_id = _options[posmod(index + step, _options.size())]
	if index != _options.find(selected_id):
		AudioManager.play_sfx(&"ui_move")
	_update_selection()


func _update_selection() -> void:
	for child: Node in _actions.get_children():
		var button: Button = child as Button
		if StringName(button.get_meta(&"action_id")) == selected_id:
			button.grab_focus()
	_help.text = "Setas: escolher · E/Enter: confirmar"
	if menu in [&"act", &"items", &"retreat"] or (menu == &"resolution" and &"cancel" in _options):
		_help.text += " · Esc: voltar"
	elif allows_pause() and WorldState.checkpoints_enabled:
		_help.text += " · Esc: pausar"


func _open_menu(next: StringName, preferred: StringName = &"") -> void:
	if menu == &"main" and selected_id in SaciCombatController.MAIN_ACTIONS:
		_main_selection = selected_id
	if next == &"main" and preferred == &"":
		preferred = _main_selection
	menu = next
	_actions.columns = 3 if menu == &"act" else 2
	($Menu as Control).show()
	_play_art(&"idle")
	for child: Node in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	match menu:
		&"main": _options = controller.get_main_actions()
		&"act":
			_options = [&"joke", &"play", &"origin", &"praise"]
			if controller.inventory.has_item(&"cachimbo_fumo"):
				_options.append(&"pipe")
			if controller.inventory.has_item(&"gorro_saci"):
				_options.append(&"return_hat")
			_options.append_array([&"spare", &"back"])
		&"items":
			_options = []
			for item: ItemData in controller.inventory.get_items():
				match item.id:
					&"peneira_cruz": _options.append(&"sieve")
					&"garrafa_vazia": _options.append(&"bottle")
					&"gorro_saci": _options.append(&"show_hat")
			_options.append(&"back")
		&"retreat": _options = [&"yes", &"no"]
		&"resolution":
			_options = [&"confirm"]
			if controller.result != SaciCombatController.Result.INCOMPLETE:
				_options.append(&"cancel")
		&"finished": _options = [&"back"]
	if preferred in _options:
		selected_id = preferred
	elif selected_id not in _options:
		selected_id = _options[0]
	for id: StringName in _options:
		var button: Button = Button.new()
		button.name = String(id)
		button.text = LABELS.get(id,String(id))
		if id == &"confront" and controller.capture_stage > 0:
			button.text = "Segurar peneira"
		if menu == &"finished":
			button.text = "Voltar à rua" if controller.result == SaciCombatController.Result.INCOMPLETE else "Ver desfecho" if controller.result in [SaciCombatController.Result.CAPTURE,SaciCombatController.Result.FRIENDSHIP] else "Voltar à praça"
		# Propor amizade pode ser tentado a qualquer momento; a resposta é narrativa.
		var blocked: bool = id != &"spare" and id in SaciCombatController.ACTIONS and not controller.unavailable_reason(id).is_empty()
		button.modulate = Color(.55,.55,.55) if blocked else Color.WHITE
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 28
		button.set_meta(&"action_id",id)
		_actions.add_child(button)
	_update_selection()


func _activate(id: StringName) -> void:
	if menu == &"finished":
		_return_to_map()
		return
	if menu == &"retreat":
		if id == &"yes":
			if _can_return() and controller.retreat():
				_return_to_map()
		else:
			_open_menu(&"main")
		return
	if menu == &"resolution":
		if id == &"cancel":
			controller.cancel_resolution()
			_open_menu(&"main", &"act")
		elif controller.confirm_resolution():
			var title: String = "O Saci foi capturado." if controller.result == SaciCombatController.Result.CAPTURE else "Você e o Saci fizeram amizade."
			if controller.result == SaciCombatController.Result.INCOMPLETE:
				title = "Ainda há histórias para descobrir. Seus objetos e pistas continuam com você."
			_show_finished(title)
		else:
			if not controller.is_available():
				_show_finished("A história mudou. Volte à praça para continuar.")
			else:
				_help.text = controller.message
		return
	if id == &"back":
		_open_menu(&"main", &"items" if menu == &"items" else &"act")
	elif id in [&"act", &"items"]:
		_open_menu(id)
	elif id == &"retreat":
		_request_retreat()
	elif controller.submit_action(id):
		_show_controller_text()


func _request_retreat() -> void:
	if controller.phase == SaciCombatController.Phase.PLAYER_TURN:
		_open_menu(&"retreat", &"no")
		_help.text = "Voltar à praça? Você levará seus objetos com você."


func _show_controller_text() -> void:
	($Menu as Control).hide()
	var script: Stage01Narrative = SaciBattleScript.create(controller.data,controller.text_ids,controller.message)
	if script.entries.is_empty():
		_on_dialogue_finished(true,"")
		return
	var response: bool = controller.phase == SaciCombatController.Phase.SACI_RESPONSE
	($GameplayHUD/Screen/Story as Control).modulate = Color(.75,1,.77) if response and not AudioManager.preferences.reduced_effects else Color.WHITE
	_play_art(controller.cue)
	if not _hud.start_dialogue(script,script.entries[0].id):
		_show_finished("O vento espera. Você pode voltar à praça e tentar novamente.")


func _on_dialogue_finished(completed: bool, _reason: String) -> void:
	if not completed or _phase_reset:
		return
	match controller.phase:
		SaciCombatController.Phase.OPENING:
			if controller.acknowledge_opening():
				# Conserva o foco por ID; a seleção inicial é Interagir.
				_open_menu(&"main", &"act")
		SaciCombatController.Phase.ACTION_TEXT:
			if controller.acknowledge_action():
				if controller.phase == SaciCombatController.Phase.RESOLUTION:
					_open_menu(&"resolution", &"cancel")
					_help.text = controller.message
				else:
					_show_controller_text.call_deferred()
		SaciCombatController.Phase.SACI_RESPONSE:
			if controller.acknowledge_response():
				if controller.phase == SaciCombatController.Phase.RESOLUTION:
					_show_controller_text.call_deferred()
				else:
					_open_menu(&"main")
		SaciCombatController.Phase.RESOLUTION:
			_open_menu(&"resolution", &"confirm")
			_help.text = "Voltar à investigação sem perder objetos ou pistas."


func _on_story_changed() -> void:
	if controller == null or _phase_reset or controller.is_available() or controller.phase == SaciCombatController.Phase.FINISHED:
		return
	_phase_reset = true
	controller.abort()
	if _hud.dialogue_session != null and _hud.dialogue_session.active:
		_hud.dialogue_session.abort("story_changed")
	_show_finished("A história mudou. Volte à praça para continuar.")


func _show_finished(text: String) -> void:
	_open_menu(&"finished", &"back")
	_help.text = text
	var cue: StringName = &"idle"
	match controller.result:
		SaciCombatController.Result.CAPTURE: cue = &"hurt"
		SaciCombatController.Result.FRIENDSHIP: cue = &"laugh"
	_play_art(cue)


func _can_return() -> bool:
	var path: String = CITY if controller.result == SaciCombatController.Result.INCOMPLETE else PLAZA
	var spawn: StringName = &"FromClimax" if path == CITY else &"FromBattle"
	if not WorldState.scene_transition.can_open_map(self,path,spawn):
		_help.text = "Não foi possível voltar agora. Tente novamente."
		return false
	return true


func _return_to_map() -> void:
	if controller.result in [SaciCombatController.Result.CAPTURE,SaciCombatController.Result.FRIENDSHIP] and WorldState.stage01.phase in [&"epilogue_capture",&"epilogue_friendship"]:
		if not WorldState.scene_transition.open_scene(self,EPILOGUE):
			_help.text = "Não foi possível ver o desfecho agora. Tente novamente."
		return
	if not _can_return():
		return
	var incomplete: bool = controller.result == SaciCombatController.Result.INCOMPLETE
	WorldState.scene_transition.open_map(self,CITY if incomplete else PLAZA,&"FromClimax" if incomplete else &"FromBattle")


func _play_art(cue: StringName) -> void:
	_refresh_effects()
	var frames: SpriteFrames = battle_art.frames if battle_art != null else null
	_art.sprite_frames = frames
	if frames == null:
		_art.hide()
		return
	var clip: StringName = cue
	var first: Texture2D = _first_frame(frames, clip)
	if first == null:
		clip = battle_art.idle_animation
		first = _first_frame(frames, clip)
	if first == null:
		_art.hide()
		return
	_art.offset = Vector2(0, -first.get_height() / 2.0)
	_art.show()
	_art.stop()
	_art.play(clip)


func _first_frame(frames: SpriteFrames, clip: StringName) -> Texture2D:
	if frames.has_animation(clip) and frames.get_frame_count(clip) > 0:
		return frames.get_frame_texture(clip, 0)
	return null


func _on_art_finished() -> void:
	# Reações são pontuais; idle é a pose padrão enquanto o texto continua.
	if battle_art != null and _art.animation != battle_art.idle_animation:
		_play_art(battle_art.idle_animation)


func _refresh_effects() -> void:
	if AudioManager.preferences.reduced_effects:
		_background.pause()
		_background.frame = 0
		($GameplayHUD/Screen/Story as Control).modulate = Color.WHITE
	elif _background.sprite_frames != null and _background.sprite_frames.has_animation(&"default") \
		and not _background.is_playing():
		_background.play(&"default")
