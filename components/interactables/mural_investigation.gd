class_name MuralInvestigation
extends Node2D
## Composição local: áreas reais, catálogo, validação da arte e efeitos transientes.

@export var art: MuralArtCatalog
@export_node_path("Node2D") var wall_path: NodePath
@export_node_path("HubObservation") var overview_path: NodePath
@export_node_path("GameplayHUD") var hud_path: NodePath

var _panels: Array[MuralPanel] = []
var _overview: HubObservation
var _hud: GameplayHUD
var _narrative: Stage01Narrative


func _ready() -> void:
	# O grupo pertence ao muro; HUD/observação são irmãos posteriores na cena.
	_initialize.call_deferred()


func _initialize() -> void:
	var wall: Node2D = get_node(wall_path) as Node2D
	_overview = get_node(overview_path) as HubObservation
	_hud = get_node(hud_path) as GameplayHUD
	_narrative = MuralInvestigationScript.create()
	_overview.narrative = _narrative
	_overview.interacted.connect(_on_interacted)
	for child: Node in get_children():
		var panel: MuralPanel = child as MuralPanel
		if panel == null:
			continue
		_panels.append(panel)
		panel.configure(art, wall.get_node("Panel%02d" % panel.panel_index) as Node2D)
		panel.interacted.connect(_on_interacted)
		_hud.dialogue_context.conditions[MuralInvestigationScript.ready_condition(panel.panel_index)] = _can_read.bind(panel.panel_index)
		_hud.dialogue_context.transient_effects[StringName("mural.read_%d" % panel.panel_index)] = _read_panel.bind(panel.panel_index)
	for symbol: StringName in MuralArtCatalog.SYMBOLS:
		_hud.dialogue_context.conditions[StringName("mural.can_paint_%s" % symbol)] = _can_paint.bind(symbol)
		_hud.dialogue_context.transient_effects[StringName("mural.paint_%s" % symbol)] = _paint.bind(symbol)
	WorldState.stage01.changed.connect(_refresh)
	_hud.dialogue_finished.connect(_on_finished)
	_refresh()


func reload_art() -> void:
	for panel: MuralPanel in _panels:
		panel.reload_art(art)
	_refresh()


func _refresh() -> void:
	if not BackyardPuzzleScript.is_quest_phase(WorldState.stage01) \
		and _hud.dialogue_session != null and _hud.dialogue_session.active:
		var id: String = String(_hud.dialogue_session.entry.id)
		if id.begins_with("mural.") or id == "hub.mural":
			_hud.dialogue_session.abort("mural_unavailable")
	MuralInvestigationScript.refresh(_narrative, WorldState.stage01, art)
	var any_art: bool = false
	for panel: MuralPanel in _panels:
		panel.refresh_story_policy()
		any_art = any_art or panel.has_art()
	if not any_art or not BackyardPuzzleScript.is_quest_phase(WorldState.stage01):
		_narrative.find_entry(&"hub.mural").next_id = &""


func _can_read(index: int) -> bool:
	if not BackyardPuzzleScript.is_quest_phase(WorldState.stage01):
		return false
	for panel: MuralPanel in _panels:
		if panel.panel_index == index:
			return panel.has_art()
	return false


func _read_panel(index: int) -> bool:
	if not _can_read(index):
		return false
	return _hud.dialogue_context.apply_once(StringName("read_mural_panel:%d" % index), StringName("mural.panel_%d/0" % index))


func _can_paint(symbol: StringName) -> bool:
	return _can_read(6) and art.can_paint() and art.has_symbol(symbol) \
		and not WorldState.stage01.muro_pintado


func _paint(symbol: StringName) -> bool:
	return _can_paint(symbol) and WorldState.stage01.paint_mural(symbol)


func _on_interacted() -> void:
	for panel: MuralPanel in _panels:
		panel.reading = true


func _on_finished(_completed: bool, _reason: String) -> void:
	for panel: MuralPanel in _panels:
		panel.reading = false
