class_name HouseInvestigationScript
extends RefCounted
## Adaptação de encenação das Cenas 3 e 6; o roteiro-fonte compartilhado fica imutável.

const RECOVERY: Stage01Narrative = preload("res://core/dialogue/stage_01/recovery_house.tres")
const CHAOS: Stage01Narrative = preload("res://core/dialogue/stage_01/house_chaos_additions.tres")
const SOURCE: Stage01Narrative = preload("res://core/dialogue/stage_01/stage_01_script.tres")


static func create() -> Stage01Narrative:
	var catalog: Stage01Narrative = SOURCE.duplicate(true) as Stage01Narrative
	# Só a confirmação do trecho registra o checkpoint compartilhado casa/praça.
	catalog.find_entry(&"pipe.memory_bamboo").effects.append("flag:pipe_memory_bamboo")
	var memory: DialogueEntry = catalog.find_entry(&"pipe.memory_origins")
	memory.effects.append("clue:clue_origem_saci")
	memory.next_id = &"journal.origin"
	var origin: DialogueEntry = catalog.find_entry(&"journal.origin")
	origin.speaker = "Diário — Origem do Saci"
	origin.next_id = &"pipe.keep"
	catalog.find_entry(&"clean.arrival").cancel_allowed = false
	# A conversa é encenada pelo controlador após o Pop, sem percorrer o roteiro aqui.
	var opening: DialogueEntry = catalog.find_entry(&"bottle.open")
	opening.next_id = &""
	opening.cancel_allowed = false
	for entry: DialogueEntry in CHAOS.entries:
		catalog.entries.append(entry.duplicate(true) as DialogueEntry)
	catalog.find_entry(&"chaos.arrival").cancel_allowed = false
	catalog.find_entry(&"chaos.wall").text = "Um desenho a carvão: um gorro sobre um pequeno redemoinho, rindo. Ao lado, uma frase torta:\n“Quem perde o gorro perde o rumo.”"
	catalog.find_entry(&"chaos.wall").effects.append("clue:clue_poder_gorro_parede")
	catalog.find_entry(&"chaos.exit").next_id = &"chaos.exit_choice"
	for entry: DialogueEntry in RECOVERY.entries:
		catalog.entries.append(entry.duplicate(true) as DialogueEntry)
	return catalog
