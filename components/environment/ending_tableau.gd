class_name EndingTableau
extends Node2D
## Garrafa/rolha e redemoinho em pétalas. Arte original em escala nativa.

var _clock: float = 0.0
var _last_entry: StringName = &""
var _pop_played: bool = false
var _laugh_played: bool = false

@onready var _saci: Sprite2D = $Saci
@onready var _bottle: Sprite2D = $Bottle
@onready var _sieve: Sprite2D = $Sieve
@onready var _cork: Polygon2D = $Bottle/Cork
@onready var _wind: Node2D = $Wind
@onready var _petals: Node2D = $Petals


func present(entry_id: StringName) -> void:
	if entry_id == _last_entry:
		return
	_last_entry = entry_id
	if WorldState.stage01.final_outcome == WorldStateLogic.Outcome.CAPTURE:
		_saci.hide()
		_bottle.show()
		_sieve.show()
		_cork.show()
		_wind.hide()
		_petals.hide()
		if not _pop_played and entry_id == &"capture.bottle" and Stage01EndingScript.is_epilogue(WorldState.stage01) and WorldState.stage01.record_event(&"ending_fx_cork_pop"):
			_pop_played = true
			AudioManager.play_sfx(&"cork_pop")
	else:
		_bottle.hide()
		_sieve.hide()
		_cork.hide()
		var ended: bool = entry_id == &"friendship.epilogue" or WorldState.stage01.phase == &"completed"
		_saci.visible = not ended
		_wind.visible = not ended
		_petals.visible = ended
		if ended and not _laugh_played and Stage01EndingScript.is_epilogue(WorldState.stage01) and WorldState.stage01.record_event(&"ending_fx_petals_laugh"):
			_laugh_played = true
			AudioManager.play_sfx(&"petals")
			AudioManager.play_sfx(&"saci_laugh")


func _process(delta: float) -> void:
	if not AudioManager.preferences.reduced_effects and not WorldState.scene_transition.is_transitioning:
		_clock += delta
	for child: Node in _petals.get_children():
		var index: int = child.get_index()
		var angle: float = float(index)*TAU/12.0 + floorf(_clock*8.0)/8.0
		(child as Node2D).position = Vector2(roundf(cos(angle)*(22+index*2)),roundf(sin(angle)*18)-28)
	for child: Node in _wind.get_children():
		(child as Node2D).rotation = 0.0 if AudioManager.preferences.reduced_effects else sin(_clock*2.0)*0.05
