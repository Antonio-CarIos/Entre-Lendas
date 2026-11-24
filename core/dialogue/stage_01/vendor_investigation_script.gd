class_name VendorInvestigationScript
extends RefCounted
## Roteiro local da quitandeira; entrega narrativa usa a identidade já existente.

const SOURCE: Stage01Narrative = preload("res://core/dialogue/stage_01/stage_01_script.tres")
const SIEVE: ItemData = preload("res://core/inventory/items/stage_01/peneira.tres")


static func create() -> Stage01Narrative:
	var catalog: Stage01Narrative = SOURCE.duplicate(true) as Stage01Narrative
	var observation: DialogueEntry = HubInvestigationScript.OBSERVATIONS.find_entry(&"hub.vendor").duplicate(true) as DialogueEntry
	# Conservar o registro do POI antes da conversa, sem repetir a saudação.
	observation.speaker = ""
	observation.text = "Por trás do balcão, a quitandeira espia a rua e faz um sinal para você se aproximar."
	observation.next_id = &"vendor.greeting"
	catalog.entries.append(observation)
	for choice: DialogueChoiceData in catalog.find_entry(&"vendor.recipe").choices:
		if choice.id == &"take":
			choice.condition_id = &"vendor.can_take_sieve"
			choice.effect_id = &""
	var give: DialogueEntry = catalog.find_entry(&"vendor.give")
	give.condition_id = &"vendor.can_take_sieve"
	give.effects.append("vendor.give_sieve")
	# A identidade também cobre a peneira combinada ou já consumida.
	catalog.find_entry(&"vendor.already_helped").condition_id = &""
	return catalog


static func refresh(catalog: Stage01Narrative, state: Stage01State, inventory: InventorySystem) -> void:
	var helped: bool = state.peneira_entregue or inventory.has_item(&"peneira") or inventory.has_item(&"peneira_cruz")
	for choice: DialogueChoiceData in catalog.find_entry(&"vendor.greeting").choices:
		if choice.id == &"how":
			choice.next_id = &"vendor.already_helped" if helped else &"vendor.recipe"
	var reminder: DialogueEntry = catalog.find_entry(&"vendor.already_helped")
	reminder.text = SOURCE.find_entry(&"vendor.already_helped").text
	if inventory.has_item(&"peneira_cruz"):
		reminder.text = "Você já amarrou a fita em cruz na peneira. Lembre do que minha avó dizia: redemoinho e garrafa bem tampada. Tome cuidado."
	elif helped and not inventory.has_item(&"peneira"):
		reminder.text = "A única peneira que eu tinha já foi entregue. Minha avó dizia: fita em cruz, redemoinho e garrafa bem tampada. Tome cuidado."
