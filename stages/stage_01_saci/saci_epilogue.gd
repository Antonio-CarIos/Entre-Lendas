class_name SaciEpilogue
extends SaciClimax
## Sequência guiada na praça existente, com leitura retomável e conclusão por teclado.

const MENU: String = "res://ui/main_menu.tscn"
const INTRO: String = "res://stages/stage_01_saci/scene_01_book_intro.tscn"

var page: StringName = &"ending"
var selected_id: StringName = &"menu"
var _options: Array[StringName] = []
var _finishing: bool = false
var _catalog: Stage01Narrative

@onready var _completion: Control = $Completion/Screen
@onready var _buttons: VBoxContainer = $Completion/Screen/Panel/Content/Buttons
@onready var _title: Label = $Completion/Screen/Panel/Content/Title
@onready var _credits: RichTextLabel = $Completion/Screen/Panel/Content/Credits
@onready var _hint: Label = $Completion/Screen/Panel/Content/Hint
@onready var _tableau: EndingTableau = $YSortRoot/EndingTableau


func _ready() -> void:
	super._ready()
	_completion.hide()
	_hud.dialogue_context.conditions[&"ending.active"] = func() -> bool: return Stage01EndingScript.is_epilogue(WorldState.stage01)
	_hud.dialogue_finished.connect(_on_ending_finished)
	WorldState.stage01.changed.connect(_on_ending_state_changed)
	_resume.call_deferred()


func _process(_delta: float) -> void:
	if is_instance_valid(player):
		player.set_movement_enabled(false)
	if is_instance_valid(_hud) and _hud.dialogue_session != null and _hud.dialogue_session.active:
		_tableau.present(_hud.dialogue_session.entry.id)
	_resume()


func _apply_map_visual_state(_visual_state: StringName) -> void:
	super._apply_map_visual_state(WorldState.stage01.get_map_visual_state(&"saci_climax"))
	_hud.set_exploration_hint("")


func _on_transition_finished(_path: String) -> void:
	_resume()


func _resume() -> void:
	if _finishing or not is_instance_valid(_hud) or get_tree().current_scene != self \
		or WorldState.scene_transition.is_transitioning or _completion.visible:
		return
	var state: Stage01State = WorldState.stage01
	if state.active and state.phase == &"completed" and state.final_outcome != WorldStateLogic.Outcome.UNDECIDED:
		_show_completion()
		return
	if not Stage01EndingScript.is_epilogue(state):
		_show_invalid()
		return
	if _hud.mode != GameplayHUD.ModalMode.NONE:
		return
	_catalog = Stage01EndingScript.create(state)
	if _catalog.entries.is_empty():
		_finish_epilogue()
	elif _hud.start_dialogue(_catalog,_catalog.entries[0].id):
		_tableau.present(_catalog.entries[0].id)


func _on_ending_finished(completed: bool, _reason: String) -> void:
	if completed and not _finishing:
		_finish_epilogue()


func _finish_epilogue() -> void:
	_finishing = true
	var completed: bool = Stage01EndingScript.complete(WorldState.stage01)
	_finishing = false
	if completed or WorldState.stage01.phase == &"completed":
		_show_completion()


func _on_ending_state_changed() -> void:
	if not is_inside_tree() or WorldState.scene_transition.is_transitioning:
		return
	if _finishing or Stage01EndingScript.is_epilogue(WorldState.stage01) or WorldState.stage01.phase == &"completed":
		return
	_finishing = true
	if _hud.dialogue_session != null and _hud.dialogue_session.active:
		_hud.dialogue_session.abort("ending_unavailable")
	_finishing = false
	_show_invalid()


func _show_completion() -> void:
	_tableau.present(&"friendship.epilogue" if WorldState.stage01.final_outcome == WorldStateLogic.Outcome.FRIENDSHIP else &"capture.epilogue")
	_open_page(&"ending")


func _show_invalid() -> void:
	_tableau.hide()
	_open_page(&"unavailable")


func _open_page(next: StringName) -> void:
	page = next
	_completion.show()
	_hud.set(&"completion_active",true)
	player.set_movement_enabled(false)
	for child: Node in _buttons.get_children():
		_buttons.remove_child(child)
		child.queue_free()
	_credits.visible = page == &"credits"
	match page:
		&"ending":
			_title.text = "Fase do Saci concluída"
			_options = [&"menu",&"new_game",&"credits"]
			_hint.text = "O vento deixou uma história. A sua escolha permanece nesta partida."
		&"confirm_new_game":
			_title.text = "Substituir o progresso salvo?"
			_options = [&"cancel_new_game", &"confirm_new_game"]
			_hint.text = "Setas: escolher · E/Enter: confirmar · Esc: voltar"
		&"credits":
			_title.text = "Entre Lendas — Créditos"
			_options = [&"back"]
			_hint.text = "↑/↓: rolar os créditos · E/Esc: voltar"
		_:
			_title.text = "A história continua na praça"
			_options = [&"plaza",&"menu"]
			_hint.text = "Este desfecho ainda não foi alcançado nesta partida."
	selected_id = _options[0]
	var labels: Dictionary[StringName,String] = {&"menu":"Voltar ao menu",&"new_game":"Novo Jogo",&"credits":"Créditos",&"back":"Voltar",&"plaza":"Voltar à praça", &"cancel_new_game":"Ainda não", &"confirm_new_game":"Sim, Novo Jogo"}
	for id: StringName in _options:
		var button: Button = Button.new()
		button.text = labels[id]
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.custom_minimum_size.y = 32
		button.set_meta(&"action_id",id)
		_buttons.add_child(button)
	_focus()


func _input(event: InputEvent) -> void:
	if not is_instance_valid(_completion) or not _completion.visible or WorldState.scene_transition.is_transitioning:
		return
	if event.is_echo():
		get_viewport().set_input_as_handled()
		return
	if page == &"credits" and (event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"ui_down")):
		_credits.get_v_scroll_bar().value += -24 if event.is_action_pressed(&"ui_up") else 24
	elif event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"ui_left"):
		selected_id = _options[posmod(_options.find(selected_id)-1,_options.size())]
		_focus()
	elif event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"ui_right"):
		selected_id = _options[posmod(_options.find(selected_id)+1,_options.size())]
		_focus()
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		_activate()
	elif event.is_action_pressed(&"ui_cancel") and page in [&"credits", &"confirm_new_game"]:
		_open_page(&"ending")
	else:
		# O inventário não abre por trás dos créditos/conclusão.
		if not event.is_action_pressed(&"open_inventory"):
			return
	get_viewport().set_input_as_handled()


func _focus() -> void:
	for button: Node in _buttons.get_children():
		if StringName(button.get_meta(&"action_id")) == selected_id:
			(button as Button).grab_focus()


func _activate() -> void:
	match selected_id:
		&"credits": _open_page(&"credits")
		&"back": _open_page(&"ending")
		&"menu":
			WorldState.flush_play_time()
			if not WorldState.scene_transition.open_scene(self,MENU):
				_hint.text = "Não foi possível abrir o menu. Tente novamente."
		&"new_game":
			if WorldState.stage_save.read_checkpoint().is_empty():
				_start_new_game()
			else:
				_open_page(&"confirm_new_game")
		&"cancel_new_game": _open_page(&"ending")
		&"confirm_new_game": _start_new_game()
		&"plaza":
			WorldState.scene_transition.open_map(self,CITY,&"FromClimax")

func _start_new_game() -> void:
	if not WorldState.scene_transition.open_scene(self, INTRO, true):
		_hint.text = "Não foi possível iniciar uma nova partida. Tente novamente."
