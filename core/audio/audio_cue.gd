class_name AudioCue
extends Resource
## Um som com origem/licença rastreáveis. stream vazio é uma pendência explícita.

enum Kind { MUSIC, AMBIENCE, SFX }

@export var id: StringName = &""
@export var kind: Kind = Kind.SFX
@export var stream: AudioStream
## Ajuste de mixagem antes do volume escolhido pelo jogador.
@export_range(-60.0, 12.0, 0.1) var gain_db: float = 0.0
@export_range(0, 1000) var minimum_interval_ms: int = 0
@export var source: String = ""
@export var license: String = ""
