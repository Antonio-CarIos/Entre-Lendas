class_name MuralPanel
extends DialogueInteractable
## Área junto ao muro e arte sobre o marcador, sem alterar a colisão física.

@export_range(1, 6, 1) var panel_index: int = 1

var reading: bool = false
var _anchor: Node2D
var _art: MuralArtCatalog
var _frames: Array[Texture2D] = []
var _base: Texture2D
var _animation_time: float = 0.0
var _faded: ShaderMaterial = ShaderMaterial.new()

@onready var _sprite: Sprite2D = $Art
@onready var _decal: Sprite2D = $Decal
@onready var _wind: Node2D = $MischiefWind


func configure(art: MuralArtCatalog, anchor: Node2D) -> void:
	_art = art
	_anchor = anchor
	narrative = MuralInvestigationScript.create()
	reload_art()


func reload_art(new_art: MuralArtCatalog = null) -> void:
	if new_art != null:
		_art = new_art
	_base = _art.get_panel(panel_index)
	_frames.clear()
	if panel_index == 5:
		_frames = _art.get_mischief_frames()
	_sprite.texture = _base
	refresh_story_policy()


func has_art() -> bool:
	return _art != null and _art.get_panel(panel_index) != null and is_instance_valid(_anchor)


func refresh_story_policy() -> void:
	var state: Stage01State = WorldState.stage01
	var enabled: bool = has_art() and BackyardPuzzleScript.is_quest_phase(state)
	visible = _base != null
	set_deferred(&"monitorable", enabled)
	entry_id = MuralInvestigationScript.refresh(narrative, state, _art, panel_index)
	var painted: Texture2D = _art.get_painted_panel(state.muro_simbolo_escolhido) \
		if panel_index == 6 and state.muro_pintado else null
	_sprite.texture = painted if painted != null else _base
	if state.final_outcome == WorldStateLogic.Outcome.FRIENDSHIP and panel_index == 6 and painted == null and _art.flower_panel_texture != null:
		_sprite.texture = _art.flower_panel_texture
	($EndingFlowers as Node2D).visible = state.final_outcome == WorldStateLogic.Outcome.FRIENDSHIP
	if _faded.shader == null:
		_faded.shader = preload("res://assets/shaders/mural_fade.gdshader")
	_sprite.material = _faded if state.final_outcome == WorldStateLogic.Outcome.CAPTURE else null
	_decal.texture = _art.get_symbol(state.muro_simbolo_escolhido) \
		if panel_index == 6 and state.muro_pintado and painted == null else null
	_decal.visible = _decal.texture != null and visible
	($PaintBrush as Node2D).visible = panel_index == 6 and visible and not state.muro_pintado and state.final_outcome == WorldStateLogic.Outcome.UNDECIDED
	_process(0.0)


func _process(delta: float) -> void:
	if is_instance_valid(_anchor):
		global_position = _anchor.to_global(Vector2(0,34))
	if _base == null:
		return
	var reduced: bool = AudioManager.preferences.reduced_effects
	if panel_index == 2:
		var glow: float = WorldState.stage01.get_bamboo_resonance() \
			if not reduced and BackyardPuzzleScript.is_quest_phase(WorldState.stage01) else 0.0
		_sprite.modulate = Color.WHITE.lerp(Color(1.22,1.14,0.94), glow)
	if panel_index == 5:
		var active: bool = BackyardPuzzleScript.is_quest_phase(WorldState.stage01)
		_wind.visible = active and not reduced and _frames.is_empty()
		if not reading and not reduced and active and not WorldState.scene_transition.is_transitioning:
			_animation_time = fposmod(_animation_time + delta, 0.75)
		if not _frames.is_empty():
			_sprite.texture = _base if reduced else _frames[int(_animation_time * 8.0) % _frames.size()]
		else:
			_update_wind()


func _update_wind() -> void:
	# Seis poses nativas a 8 FPS: o quadro original permanece imóvel e legível.
	var frame: int = int(_animation_time * 8.0)
	for index: int in range(_wind.get_child_count()):
		var stroke: Line2D = _wind.get_child(index) as Line2D
		var angle: float = TAU * (float(frame) / 6.0 + float(index) / 3.0)
		stroke.position = Vector2(roundf(cos(angle) * 11.0), roundf(sin(angle) * 6.0))
