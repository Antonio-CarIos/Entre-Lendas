class_name Stage01State
extends RefCounted
## Progresso narrativo da sessão. Portas, UI e mapas apenas consultam/consomem esta API.

signal changed()
signal phase_changed(new_phase: StringName)
signal ending_resolved(outcome: WorldStateLogic.Outcome)
signal quest_item_granted(item_id: StringName)

const BASE_CLUES: Array[StringName] = [
	&"clue_origem_saci", &"clue_poder_gorro_parede", &"clue_gorro_vermelho",
	&"clue_mural_origens", &"clue_inquerito_1917", &"clue_crina_cavalo", &"clue_bambu_rachado"
]
const BONUS_CLUE: StringName = &"clue_dia_do_saci_bonus"
const PHASES: Array[StringName] = [
	&"book_intro", &"scene_2_sunset", &"scene_3_house_clean", &"scene_4_dialogue",
	&"scene_5_whirlwind", &"scene_6_house_chaos", &"scene_7_street_hub", &"scene_8_climax",
	&"epilogue_capture", &"epilogue_friendship", &"incomplete_recovery", &"completed"
]
const NEXT_PHASES: Dictionary[StringName, StringName] = {
	&"book_intro": &"scene_2_sunset", &"scene_2_sunset": &"scene_3_house_clean",
	&"scene_3_house_clean": &"scene_4_dialogue", &"scene_4_dialogue": &"scene_5_whirlwind",
	&"scene_5_whirlwind": &"scene_6_house_chaos", &"scene_6_house_chaos": &"scene_7_street_hub",
	&"scene_7_street_hub": &"scene_8_climax", &"scene_8_climax": &"incomplete_recovery",
	&"incomplete_recovery": &"scene_7_street_hub",
	&"epilogue_capture": &"completed", &"epilogue_friendship": &"completed"
}

var active: bool:
	get: return _active
var phase: StringName:
	get: return _phase
var saci_empatico: bool:
	get: return _saci_empatico
var muro_pintado: bool:
	get: return _mural_symbol != &""
var muro_simbolo_escolhido: StringName:
	get: return _mural_symbol
var viu_muro_ou_bonde: bool:
	get: return _saw_wall_or_tram
var peneira_entregue: bool:
	get: return _claimed_items.has(&"peneira")
var gorro_obtido: bool:
	get: return _claimed_items.has(&"gorro_saci")
var cachimbo_memoria: bool:
	get: return _events.has(&"pipe_memory")
var garrafa_aberta: bool:
	get: return _events.has(&"bottle_opened")
var climax_attempts: int:
	get: return _climax_attempts
var final_outcome: WorldStateLogic.Outcome:
	get: return _outcome
var pistas_saci_lidas: int:
	get: return _read_clues.size() - int(_read_clues.has(BONUS_CLUE))
var objective: String:
	get:
		match _phase:
			&"book_intro": return "Ler Lendas do Brasil."
			&"scene_2_sunset": return "Entrar na casa."
			&"scene_3_house_clean": return "Investigar a casa e a garrafa."
			&"scene_4_dialogue": return "Ouvir o Saci."
			&"scene_5_whirlwind": return "O vento toma a casa."
			&"scene_6_house_chaos", &"scene_7_street_hub", &"incomplete_recovery":
				return "Descobrir o que aconteceu."
			&"scene_8_climax": return "Encontrar o Saci no alto da ladeira."
			&"completed": return "Fase do Saci concluída."
			_: return "Ver o que ficou depois do vento."

var _active: bool = false
var _phase: StringName = &"book_intro"
var _saci_empatico: bool = false
var _mural_symbol: StringName = &""
var _saw_wall_or_tram: bool = false
var _climax_attempts: int = 0
var _outcome: WorldStateLogic.Outcome = WorldStateLogic.Outcome.UNDECIDED
var _events: Dictionary[StringName, bool] = {}
var _claimed_items: Dictionary[StringName, bool] = {}
var _unlocked_clues: Array[StringName] = []
var _read_clues: Array[StringName] = []
var _mural_panels: Array[int] = []
## Relógio visual da investigação; não emite changed a cada frame.
var investigation_time: float:
	get:
		return _investigation_time

var _investigation_time: float = 0.0


func begin() -> bool:
	if _active:
		return false
	_active = true
	changed.emit()
	return true


func reset() -> void:
	var had_phase: bool = _phase != &"book_intro"
	var was_dirty: bool = _active or not _events.is_empty() or not _unlocked_clues.is_empty()
	_active = false
	_phase = &"book_intro"
	_saci_empatico = false
	_mural_symbol = &""
	_saw_wall_or_tram = false
	_climax_attempts = 0
	_outcome = WorldStateLogic.Outcome.UNDECIDED
	_events.clear()
	_claimed_items.clear()
	_unlocked_clues.clear()
	_read_clues.clear()
	_mural_panels.clear()
	_investigation_time = 0.0
	if had_phase:
		phase_changed.emit(_phase)
	if was_dirty or had_phase:
		changed.emit()


func advance_to(next_phase: StringName) -> bool:
	if not _active or NEXT_PHASES.get(_phase, &"") != next_phase or next_phase == &"":
		return false
	_phase = next_phase
	if next_phase == &"scene_4_dialogue":
		_events[&"bottle_opened"] = true
	elif next_phase == &"scene_8_climax":
		_climax_attempts += 1
	phase_changed.emit(_phase)
	changed.emit()
	return true


## Narração, memória e efeitos de uma vez; revisitar uma interação não os reaplica.
func record_event(event_id: StringName) -> bool:
	if not _active or event_id == &"" or _events.has(event_id) or event_id == &"bottle_opened":
		return false
	_events[event_id] = true
	changed.emit()
	return true


func has_event(event_id: StringName) -> bool:
	return _events.has(event_id)


func get_seen_events() -> Array[StringName]:
	var result: Array[StringName] = []
	result.assign(_events.keys())
	return result


func mark_empathy() -> bool:
	if _phase != &"scene_4_dialogue" or _saci_empatico:
		return false
	_saci_empatico = true
	changed.emit()
	return true


func paint_mural(symbol: StringName) -> bool:
	if _phase not in [&"scene_7_street_hub", &"incomplete_recovery"] or muro_pintado \
		or symbol not in [&"gorro", &"bambu", &"redemoinho"]:
		return false
	_mural_symbol = symbol
	changed.emit()
	return true


func mark_tram_seen() -> bool:
	if _phase not in [&"scene_7_street_hub", &"incomplete_recovery"] or _saw_wall_or_tram:
		return false
	_saw_wall_or_tram = true
	changed.emit()
	return true


## Chamar após terminar o texto do quadro, não apenas entrar na área.
func read_mural_panel(panel: int) -> bool:
	if _phase not in [&"scene_7_street_hub", &"incomplete_recovery"] \
		or panel < 1 or panel > 6 or panel in _mural_panels:
		return false
	_mural_panels.append(panel)
	_saw_wall_or_tram = true
	var complete: bool = true
	for index: int in range(1, 6):
		complete = complete and index in _mural_panels
	if complete and &"clue_mural_origens" not in _unlocked_clues:
		_unlocked_clues.append(&"clue_mural_origens")
	changed.emit()
	return true


func get_read_mural_panels() -> Array[int]:
	return _mural_panels.duplicate()


func advance_investigation_time(delta: float) -> void:
	if _active and _phase in [&"scene_7_street_hub", &"incomplete_recovery"] \
		and is_finite(delta) and delta > 0.0:
		_investigation_time += delta


func get_bamboo_resonance() -> float:
	return (1.0 - cos(fposmod(investigation_time, 4.0) * TAU / 4.0)) * 0.5


func unlock_clue(clue_id: StringName) -> bool:
	if not _active or clue_id not in BASE_CLUES or clue_id in _unlocked_clues:
		return false
	# A pista agregada exige os cinco quadros informativos, em qualquer ordem.
	if clue_id == &"clue_mural_origens":
		for panel: int in range(1, 6):
			if panel not in _mural_panels:
				return false
	_unlocked_clues.append(clue_id)
	changed.emit()
	return true


func mark_clue_read(clue_id: StringName) -> bool:
	if clue_id not in _unlocked_clues or clue_id in _read_clues:
		return false
	_read_clues.append(clue_id)
	if pistas_saci_lidas == BASE_CLUES.size() and BONUS_CLUE not in _unlocked_clues:
		_unlocked_clues.append(BONUS_CLUE)
	changed.emit()
	return true


func get_unlocked_clues() -> Array[StringName]:
	return _unlocked_clues.duplicate()


func get_read_clues() -> Array[StringName]:
	return _read_clues.duplicate()


func is_quest_item_claimed(item_id: StringName) -> bool:
	return _claimed_items.has(item_id)


func can_grant_quest_item(item_id: StringName, inventory: InventorySystem) -> bool:
	if not _active or inventory == null or is_quest_item_claimed(item_id) or inventory.has_item(item_id):
		return false
	var investigating: bool = _phase in [&"scene_7_street_hub", &"incomplete_recovery"]
	match item_id:
		&"cachimbo_fumo": return _phase == &"scene_3_house_clean" or investigating
		&"garrafa_vazia": return garrafa_aberta and (_phase == &"scene_6_house_chaos" or investigating)
		&"fita_vermelha", &"gorro_saci": return investigating
		&"peneira": return investigating and _saw_wall_or_tram
		_: return false


func grant_quest_item(item: ItemData, inventory: InventorySystem) -> bool:
	if item == null or not can_grant_quest_item(item.id, inventory):
		return false
	# Registrar antes do sinal de inventário impede uma segunda entrega reentrante.
	_claimed_items[item.id] = true
	if not inventory.add_item(item):
		_claimed_items.erase(item.id)
		return false
	quest_item_granted.emit(item.id)
	changed.emit()
	return true


func is_capture_prepared(inventory: InventorySystem) -> bool:
	return inventory != null and inventory.has_item(&"peneira_cruz") and inventory.has_item(&"garrafa_vazia")


func is_friendship_prepared(inventory: InventorySystem, pipe_offered: bool = false) -> bool:
	return inventory != null and (pipe_offered or inventory.has_item(&"cachimbo_fumo")) and pistas_saci_lidas >= 3


## O controlador fornece somente as reservas confirmadas. Consumo precede os sinais.
func resolve_ending(result: WorldStateLogic.Outcome, inventory: InventorySystem, calm_progress: int = 0,
		pipe_offered: bool = false, consumption: Dictionary[StringName, int] = {}) -> bool:
	if _phase != &"scene_8_climax" or _outcome != WorldStateLogic.Outcome.UNDECIDED:
		return false
	if inventory == null or not inventory.can_consume_items(consumption):
		return false
	var next_phase: StringName
	if result == WorldStateLogic.Outcome.CAPTURE:
		if not is_capture_prepared(inventory):
			return false
		next_phase = &"epilogue_capture"
	elif result == WorldStateLogic.Outcome.FRIENDSHIP:
		if calm_progress < 100 or not is_friendship_prepared(inventory, pipe_offered):
			return false
		next_phase = &"epilogue_friendship"
	else:
		return false
	_outcome = result
	_phase = next_phase
	if result == WorldStateLogic.Outcome.FRIENDSHIP:
		if consumption.has(&"cachimbo_fumo"):
			_events[&"ending_pipe_offered"] = true
		if consumption.has(&"gorro_saci"):
			_events[&"ending_hat_returned"] = true
	inventory.consume_items(consumption)
	# Novo Jogo disparado por um observador cancela a publicação do encontro antigo.
	if _outcome != result or _phase != next_phase or not _active:
		return false
	ending_resolved.emit(result)
	if _outcome != result or _phase != next_phase or not _active:
		return false
	phase_changed.emit(_phase)
	changed.emit()
	return true


## Consulta pura: carregar mapas nunca faz advance_to() nem reinicia progresso.
func get_map_visual_state(map_id: StringName) -> StringName:
	if map_id not in [&"house_interior", &"house_bedroom", &"house_backyard", &"santa_teresa_map", &"saci_climax"]:
		return &""
	if not _active:
		return &""
	if _outcome == WorldStateLogic.Outcome.CAPTURE:
		return &"epilogue_capture"
	if _outcome == WorldStateLogic.Outcome.FRIENDSHIP:
		return &"epilogue_friendship"
	if _phase == &"incomplete_recovery":
		return &"incomplete_recovery"
	var chaotic: bool = _phase in [&"scene_6_house_chaos", &"scene_7_street_hub", &"scene_8_climax"]
	if map_id == &"santa_teresa_map":
		return &"scene_7_street_hub" if chaotic else &"scene_2_sunset"
	return &"house_chaos" if chaotic else &"house_clean"


func checkpoint_data() -> Dictionary:
	return {
		"phase": String(_phase), "empathy": _saci_empatico, "symbol": String(_mural_symbol),
		"saw_wall_or_tram": _saw_wall_or_tram, "attempts": _climax_attempts, "outcome": int(_outcome),
		"events": get_seen_events().map(func(id: StringName) -> String: return String(id)),
		"claimed": _claimed_items.keys().map(func(id: StringName) -> String: return String(id)),
		"unlocked": _unlocked_clues.map(func(id: StringName) -> String: return String(id)),
		"read": _read_clues.map(func(id: StringName) -> String: return String(id)),
		"panels": _mural_panels.duplicate()
	}


## Restaura fatos já confirmados, sem reproduzir eventos ou resolver o encontro de novo.
func restore_checkpoint(data: Dictionary) -> bool:
	var phase_value: Variant = data.get("phase")
	var symbol: Variant = data.get("symbol")
	var attempts: Variant = data.get("attempts")
	var outcome: Variant = data.get("outcome")
	var empathy: Variant = data.get("empathy")
	var saw_wall: Variant = data.get("saw_wall_or_tram")
	if not phase_value is String or phase_value not in PHASES or not symbol is String \
		or symbol not in ["", "gorro", "bambu", "redemoinho"] \
		or not is_checkpoint_integer(attempts, 0, 2147483647) \
		or not is_checkpoint_integer(outcome, 0, 2) or not empathy is bool or not saw_wall is bool:
		return false
	if (phase_value == "completed" and outcome == 0) \
		or (phase_value == "epilogue_capture" and outcome != 1) \
		or (phase_value == "epilogue_friendship" and outcome != 2) \
		or (phase_value not in ["completed", "epilogue_capture", "epilogue_friendship"] and outcome != 0):
		return false
	var known_clues: Array[StringName] = BASE_CLUES.duplicate()
	known_clues.append(BONUS_CLUE)
	var unlocked: Array[StringName] = []
	var read: Array[StringName] = []
	var events: Array[StringName] = []
	var claimed: Array[StringName] = []
	var quest_items: Array[StringName] = [&"fita_vermelha", &"gorro_saci", &"peneira", &"cachimbo_fumo", &"garrafa_vazia"]
	if not decode_checkpoint_ids(data.get("unlocked"), unlocked, known_clues) \
		or not decode_checkpoint_ids(data.get("read"), read, known_clues) \
		or not decode_checkpoint_ids(data.get("events"), events) \
		or not decode_checkpoint_ids(data.get("claimed"), claimed, quest_items):
		return false
	for id: StringName in read:
		if id not in unlocked:
			return false
	if (BONUS_CLUE in unlocked) != (read.size() - int(BONUS_CLUE in read) == BASE_CLUES.size()):
		return false
	var raw_panels: Variant = data.get("panels")
	if not raw_panels is Array:
		return false
	var panels: Array[int] = []
	for panel: Variant in raw_panels:
		if not is_checkpoint_integer(panel, 1, 6) or int(panel) in panels:
			return false
		panels.append(int(panel))
	_active = true
	_phase = StringName(phase_value)
	_saci_empatico = empathy
	_mural_symbol = StringName(symbol)
	_saw_wall_or_tram = saw_wall
	_climax_attempts = int(attempts)
	_outcome = int(outcome) as WorldStateLogic.Outcome
	_events.clear()
	for id: StringName in events:
		_events[id] = true
	_claimed_items.clear()
	for id: StringName in claimed:
		_claimed_items[id] = true
	_unlocked_clues = unlocked
	_read_clues = read
	_mural_panels = panels
	_investigation_time = 0.0
	phase_changed.emit(_phase)
	changed.emit()
	return true


static func decode_checkpoint_ids(value: Variant, target: Array[StringName],
		allowed: Array[StringName] = []) -> bool:
	if not value is Array or value.size() > 4096:
		return false
	var pattern: RegEx = RegEx.create_from_string("^[a-zA-Z0-9_][a-zA-Z0-9_./:-]{0,127}$")
	for id: Variant in value:
		if not id is String or pattern.search(id) == null:
			return false
		var key: StringName = StringName(id)
		if key in target or (not allowed.is_empty() and key not in allowed):
			return false
		target.append(key)
	return true


static func is_checkpoint_integer(value: Variant, minimum: int, maximum: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) \
		and value >= minimum and value <= maximum and floorf(float(value)) == float(value)
