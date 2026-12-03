class_name StagePause
extends CanvasLayer
## Pausa a árvore e mantém a interface e o serviço de fade disponíveis.

const MENU: String = "res://ui/main_menu.tscn"
const THEME: Theme = preload("res://ui/themes/main_menu_theme.tres")

var _screen: Control
var _panel: CenterContainer
var _title: Label
var _buttons: Array[Button] = []
var _options: MainMenu
var _confirming_exit: bool = false
var _previous_focus: Control


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel") or event.is_echo() or get_tree().paused \
		or not WorldState.checkpoints_enabled or WorldState.scene_transition.is_transitioning \
		or WorldState.scene_transition.has_presentation():
		return
	var scene: Node = get_tree().current_scene
	if not is_instance_valid(scene) or (not scene is HouseLevel and not scene is SaciBattleEntry):
		return
	if scene is SaciBattleEntry and not (scene as SaciBattleEntry).allows_pause():
		return
	var hud: GameplayHUD = scene.get_node_or_null("GameplayHUD") as GameplayHUD
	if hud == null or hud.mode != GameplayHUD.ModalMode.NONE:
		return
	if scene is SaciEpilogue and bool(hud.get(&"completion_active")):
		return
	get_viewport().set_input_as_handled()
	_open()


func _input(event: InputEvent) -> void:
	if not is_instance_valid(_screen) or is_instance_valid(_options) or not event.is_pressed():
		return
	if event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		if _confirming_exit:
			_show_actions()
		else:
			_resume()
	elif event.is_action_pressed(&"ui_up", true) or event.is_action_pressed(&"ui_down", true):
		var direction: int = -1 if event.is_action_pressed(&"ui_up", true) else 1
		var index: int = _buttons.find(get_viewport().gui_get_focus_owner())
		_buttons[posmod(index + direction, _buttons.size())].grab_focus()
		AudioManager.play_sfx(&"ui_move")
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		var button: Button = get_viewport().gui_get_focus_owner() as Button
		if button in _buttons and not event.is_echo():
			AudioManager.play_sfx(&"ui_confirm")
			button.pressed.emit()
	get_viewport().set_input_as_handled()


func _open() -> void:
	AudioManager.play_sfx(&"ui_open")
	_previous_focus = get_viewport().gui_get_focus_owner()
	get_tree().paused = true
	_screen = ColorRect.new()
	(_screen as ColorRect).color = Color(0.03, 0.02, 0.04, 0.83)
	_screen.name = "PauseScreen"
	_screen.theme = THEME
	add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = CenterContainer.new()
	_screen.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_show_actions()


func _show_actions(confirm_exit: bool = false) -> void:
	_confirming_exit = confirm_exit
	for child: Node in _panel.get_children():
		_panel.remove_child(child)
		child.queue_free()
	_buttons.clear()
	var box: PanelContainer = PanelContainer.new()
	_panel.add_child(box)
	var content: VBoxContainer = VBoxContainer.new()
	content.custom_minimum_size.x = 268
	content.add_theme_constant_override(&"separation", 6)
	box.add_child(content)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.text = "Voltar ao menu?" if confirm_exit else "Jogo pausado"
	content.add_child(_title)
	if confirm_exit:
		_add_button(content, "Ficar no jogo", _show_actions)
		_add_button(content, "Voltar ao menu", _leave)
	else:
		_add_button(content, "Retomar", _resume)
		_add_button(content, "Opções", _show_options)
		_add_button(content, "Voltar ao menu", _show_actions.bind(true))
	_buttons[0].grab_focus()


func _add_button(parent: VBoxContainer, label: String, action: Callable) -> void:
	var button: Button = Button.new()
	button.text = label
	button.custom_minimum_size.y = 33
	button.pressed.connect(action)
	parent.add_child(button)
	_buttons.append(button)


func _show_options() -> void:
	var scene: PackedScene = load(MENU) as PackedScene
	_options = scene.instantiate() as MainMenu
	_options.embedded_options = true
	_options.options_closed.connect(_close_options, CONNECT_DEFERRED)
	_panel.hide()
	_screen.add_child(_options)
	_options.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _close_options() -> void:
	if not is_instance_valid(_options):
		return
	_screen.remove_child(_options)
	_options.queue_free()
	_options = null
	_panel.show()
	_buttons[1].grab_focus()


func _resume(restore_focus: bool = true) -> void:
	AudioManager.play_sfx(&"ui_close")
	remove_child(_screen)
	_screen.queue_free()
	_screen = null
	get_tree().paused = false
	if restore_focus and is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
		_previous_focus.grab_focus()
	_previous_focus = null


func _leave() -> void:
	WorldState.flush_play_time()
	if WorldState.scene_transition.open_scene(get_tree().current_scene, MENU):
		_resume(false)
	else:
		_title.text = "Não foi possível voltar ao menu."
