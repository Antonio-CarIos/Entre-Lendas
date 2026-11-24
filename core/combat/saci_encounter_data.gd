class_name SaciEncounterData
extends Resource
## Valores ajustáveis; o roteiro de origem permanece imutável.

@export var narrative: Stage01Narrative
@export_range(0, 100) var joke_gain: int = 25
@export_range(0, 100) var play_gain: int = 25
@export_range(0, 100) var origin_gain: int = 35
@export_range(0, 100) var praise_gain: int = 15
@export_range(0, 100) var painted_praise_gain: int = 25
@export_range(0, 100) var pipe_gain: int = 40
@export_range(1, 10) var idle_turn_limit: int = 3
@export var trick_entries: Array[StringName] = [&"battle.trick_tangle", &"battle.trick_key", &"battle.trick_milk"]
