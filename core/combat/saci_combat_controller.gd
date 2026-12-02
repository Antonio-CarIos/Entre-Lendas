class_name SaciCombatController
extends RefCounted
## Regras puras, sem Nodes, input ou Autoloads. Itens permanecem na mochila até A/B.

enum Phase { OPENING, PLAYER_TURN, ACTION_TEXT, SACI_RESPONSE, RESOLUTION, FINISHED }
enum Result { NONE, CAPTURE, FRIENDSHIP, INCOMPLETE, RETREAT }

const DEFAULT_DATA: SaciEncounterData = preload("res://core/combat/saci_encounter.tres")
const MAIN_ACTIONS: Array[StringName] = [&"act", &"items", &"confront", &"retreat"]
const FRIEND_ACTIONS: Array[StringName] = [&"joke", &"play", &"origin", &"praise", &"pipe", &"return_hat"]
const ACTIONS: Array[StringName] = [&"joke", &"play", &"origin", &"praise", &"pipe", &"return_hat", &"sieve", &"show_hat", &"bottle", &"confront", &"spare"]

var phase: Phase = Phase.OPENING
var result: Result = Result.NONE
var calm: int = 0
var capture_stage: int = 0
var idle_turns: int = 0
var turns: int = 0
var pipe_offered: bool = false
var hat_returned: bool = false
var shuffled: bool = false
var text_ids: Array[StringName] = [&"battle.opening"]
var message: String = ""
var cue: StringName = &"idle"
var state: Stage01State
var inventory: InventorySystem
var data: SaciEncounterData

var _used: Array[StringName] = []
var _reserved: Dictionary[StringName, int] = {}
var _progressed: bool = false
var _committing: bool = false


func _init(stage: Stage01State, bag: InventorySystem, encounter: SaciEncounterData = DEFAULT_DATA) -> void:
	state = stage
	inventory = bag
	data = encounter


func is_available() -> bool:
	return state != null and inventory != null and data != null and data.narrative != null \
		and state.active and state.phase == &"scene_8_climax"


func acknowledge_opening() -> bool:
	if phase != Phase.OPENING or not is_available():
		return false
	phase = Phase.PLAYER_TURN
	return true


func get_main_actions() -> Array[StringName]:
	var actions: Array[StringName] = MAIN_ACTIONS.duplicate()
	if shuffled:
		actions = [&"confront", &"act", &"items", &"retreat"]
	return actions


func get_reservations() -> Dictionary[StringName, int]:
	return _reserved.duplicate()


func unavailable_reason(action: StringName) -> String:
	match action:
		&"origin":
			if state.pistas_saci_lidas < 3:
				return "Você tenta contar a história do Saci, mas as lembranças se confundem. Talvez as páginas do diário ajudem a entender sua origem."
		&"pipe":
			if not inventory.has_item(&"cachimbo_fumo"):
				return "Você precisa encontrar o cachimbo e o fumo."
		&"return_hat", &"show_hat":
			if not inventory.has_item(&"gorro_saci"):
				return "Você ainda não encontrou o gorro verdadeiro."
			if action == &"show_hat" and capture_stage != 1:
				return "Mostre o gorro depois de conter o redemoinho com a peneira."
		&"sieve":
			if not inventory.has_item(&"peneira_cruz"):
				return "Combine a fita vermelha com a peneira antes de usá-la."
			if capture_stage != 0:
				return "A peneira já contém o redemoinho. Agora mantenha-a firme."
		&"bottle":
			if not inventory.has_item(&"garrafa_vazia"):
				return "Você precisa da garrafa vazia para concluir a captura."
			if capture_stage != 2:
				return "Primeiro use a peneira com cruz e mantenha o Saci contido."
		&"spare":
			if calm < 100:
				return "Você estende a mão, mas o Saci escapa num rodopio. Ele ainda quer brincar antes de confiar em você."
			if not state.is_friendship_prepared(inventory, pipe_offered):
				return "O Saci hesita. O cheiro de fumo lhe faz falta, e ainda há histórias dele que você não conhece. O cachimbo e as páginas do diário podem aproximar vocês."
	return ""


func submit_action(action: StringName) -> bool:
	if phase != Phase.PLAYER_TURN or not is_available() or action not in ACTIONS:
		return false
	# Publicar o bloqueio antes de qualquer mutação impede confirmação duplicada.
	phase = Phase.ACTION_TEXT
	text_ids.clear()
	message = unavailable_reason(action)
	cue = &"idle"
	_progressed = false
	if not message.is_empty():
		return true
	if action in FRIEND_ACTIONS:
		if capture_stage > 0:
			text_ids.append_array([&"friendship.lower_tools", &"friendship.surprise"])
			capture_stage = 0
			_reserved.erase(&"peneira_cruz")
			_reserved.erase(&"garrafa_vazia")
		_apply_friendship(action)
	else:
		_apply_capture(action)
	return true


func _apply_friendship(action: StringName) -> void:
	var previous: int = calm
	cue = &"laugh"
	if action in _used:
		message = "O Saci já conhece essa brincadeira. Ele sorri, mas espera algo diferente."
		return
	_used.append(action)
	match action:
		&"joke":
			text_ids.append(&"battle.joke")
			calm += data.joke_gain
		&"play":
			text_ids.append(&"battle.play")
			calm += data.play_gain
		&"origin":
			text_ids.append_array([&"friendship.origin", &"friendship.remembered"])
			calm += data.origin_gain
		&"praise":
			text_ids.append(&"battle.praise")
			calm += data.painted_praise_gain if state.muro_pintado else data.praise_gain
		&"pipe":
			text_ids.append_array([&"friendship.offer_pipe", &"friendship.pipe_memory"])
			calm += data.pipe_gain
			pipe_offered = true
			_reserved[&"cachimbo_fumo"] = 1
		&"return_hat":
			text_ids.append_array([&"friendship.return_hat", &"friendship.hat_power", &"friendship.hat_reply"])
			calm = 100
			hat_returned = true
			_reserved[&"gorro_saci"] = 1
	calm = clampi(calm, 0, 100)
	_progressed = calm > previous
	if action == &"return_hat" and not state.is_friendship_prepared(inventory, pipe_offered):
		message = "O vento se acalmou, mas ainda falta conhecer melhor o Saci. O cachimbo e as histórias do diário podem aproximar vocês."
	elif previous < 100 and calm == 100 and state.is_friendship_prepared(inventory, pipe_offered):
		message = "O redemoinho abranda. O Saci se aproxima e espera, sorrindo. Talvez agora ele aceite sua amizade."
	elif _progressed:
		message = "Entre uma risada e outra, o vento perde a pressa. O Saci parece mais à vontade com você."


func _apply_capture(action: StringName) -> void:
	cue = &"hurt"
	match action:
		&"sieve":
			capture_stage = 1
			_reserved[&"peneira_cruz"] = 1
			text_ids.append(&"capture.sieve")
			cue = &"hurt"
			_progressed = true
		&"show_hat":
			capture_stage = 2
			text_ids.append(&"capture.hold")
			cue = &"hurt"
			_progressed = true
		&"confront":
			if capture_stage == 1 and inventory.has_item(&"peneira_cruz"):
				capture_stage = 2
				text_ids.append(&"capture.hold")
				cue = &"hurt"
				_progressed = true
			elif capture_stage == 0:
				text_ids.append(&"battle.confront")
			else:
				message = "A peneira está firme. Use a garrafa vazia para concluir, ou deixe a captura de lado."
		&"bottle":
			if not inventory.has_item(&"peneira_cruz"):
				message = "A peneira não está mais na mochila. Você pode recuar sem perder seus recursos."
				return
			capture_stage = 3
			_reserved[&"garrafa_vazia"] = 1
			result = Result.CAPTURE
			text_ids.append(&"capture.plea")
			cue = &"hurt"
		&"spare":
			capture_stage = 0
			_reserved.erase(&"peneira_cruz")
			_reserved.erase(&"garrafa_vazia")
			result = Result.FRIENDSHIP
			message = "Você estende a mão. O Saci deixa o vento diminuir."
			cue = &"laugh"


func acknowledge_action() -> bool:
	if phase != Phase.ACTION_TEXT or not is_available():
		return false
	if result in [Result.CAPTURE, Result.FRIENDSHIP]:
		phase = Phase.RESOLUTION
		text_ids.clear()
		message = "Confirmar captura?" if result == Result.CAPTURE else "Confirmar amizade?"
		return true
	phase = Phase.SACI_RESPONSE
	text_ids.clear()
	message = ""
	var trick: int = turns % maxi(1, data.trick_entries.size())
	if not data.trick_entries.is_empty():
		text_ids.append(data.trick_entries[trick])
	shuffled = trick == 0
	if shuffled:
		message = "A travessura embaralhou as opções por um turno. Leia os nomes antes de escolher."
	cue = &"attack"
	return true


func acknowledge_response() -> bool:
	if phase != Phase.SACI_RESPONSE or not is_available():
		return false
	turns += 1
	idle_turns = 0 if _progressed else idle_turns + 1
	if idle_turns >= data.idle_turn_limit and not state.is_capture_prepared(inventory) \
		and not state.is_friendship_prepared(inventory, pipe_offered):
		result = Result.INCOMPLETE
		phase = Phase.RESOLUTION
		text_ids = [&"incomplete.arrival", &"incomplete.bored"]
		message = "Você pode voltar à rua e continuar investigando. Seus objetos e pistas serão preservados."
		cue = &"idle"
	else:
		phase = Phase.PLAYER_TURN
		text_ids.clear()
		message = ""
	return true


func cancel_resolution() -> bool:
	if phase != Phase.RESOLUTION or result not in [Result.CAPTURE, Result.FRIENDSHIP]:
		return false
	if result == Result.CAPTURE:
		capture_stage = 2
		_reserved.erase(&"garrafa_vazia")
	result = Result.NONE
	phase = Phase.PLAYER_TURN
	return true


func confirm_resolution() -> bool:
	if phase != Phase.RESOLUTION or _committing or not is_available():
		return false
	_committing = true
	var spent: Dictionary[StringName, int] = {}
	var outcome: WorldStateLogic.Outcome = WorldStateLogic.Outcome.UNDECIDED
	if result == Result.CAPTURE and capture_stage == 3 and state.is_capture_prepared(inventory):
		spent = {&"peneira_cruz":1, &"garrafa_vazia":1}
		outcome = WorldStateLogic.Outcome.CAPTURE
	elif result == Result.FRIENDSHIP and calm == 100 and state.is_friendship_prepared(inventory, pipe_offered):
		for id: StringName in [&"cachimbo_fumo", &"gorro_saci"]:
			if _reserved.has(id):
				spent[id] = 1
		outcome = WorldStateLogic.Outcome.FRIENDSHIP
	elif result == Result.INCOMPLETE:
		phase = Phase.FINISHED
		state.record_event(StringName("incomplete_attempt:%d" % state.climax_attempts))
		if state.advance_to(&"incomplete_recovery"):
			_reserved.clear()
			phase = Phase.FINISHED
			return true
		phase = Phase.RESOLUTION
	if outcome == WorldStateLogic.Outcome.UNDECIDED or not inventory.can_consume_items(spent):
		_committing = false
		message = "A preparação mudou. Volte à investigação sem perder seus recursos."
		return false
	# O estado valida recursos ainda presentes. O bloqueio antecede os sinais morais.
	phase = Phase.FINISHED
	if not state.resolve_ending(outcome, inventory, calm, pipe_offered, spent):
		_committing = false
		if not is_available():
			abort()
		else:
			phase = Phase.RESOLUTION
		return false
	_reserved.clear()
	return true


func retreat() -> bool:
	if phase not in [Phase.PLAYER_TURN, Phase.RESOLUTION] or _committing:
		return false
	_reserved.clear()
	result = Result.RETREAT
	phase = Phase.FINISHED
	return true


func abort() -> void:
	_reserved.clear()
	phase = Phase.FINISHED
