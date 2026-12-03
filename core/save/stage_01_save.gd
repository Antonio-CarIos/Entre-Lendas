class_name Stage01Save
extends RefCounted
## O disco guarda dados JSON; caminhos e Resources vêm do catálogo do jogo.

const SLOT_COUNT: int = 3
const VERSION: int = 1
const DIRECTORY: String = "res://stages/stage_01_saci/"
const INTRO: String = DIRECTORY + "scene_01_book_intro.tscn"
const CITY: String = DIRECTORY + "santa_teresa_map.tscn"
const HOUSE: String = DIRECTORY + "house_interior.tscn"
const BEDROOM: String = DIRECTORY + "house_bedroom.tscn"
const BACKYARD: String = DIRECTORY + "house_backyard.tscn"
const CLIMAX: String = DIRECTORY + "saci_climax.tscn"
const BATTLE: String = DIRECTORY + "saci_turn_combat.tscn"
const EPILOGUE: String = DIRECTORY + "saci_epilogue.tscn"
const ITEMS: Dictionary[StringName, ItemData] = {
	&"cachimbo_fumo": preload("res://core/inventory/items/stage_01/cachimbo_fumo.tres"),
	&"fita_vermelha": preload("res://core/inventory/items/stage_01/fita_vermelha.tres"),
	&"garrafa_vazia": preload("res://core/inventory/items/stage_01/garrafa_vazia.tres"),
	&"gorro_saci": preload("res://core/inventory/items/stage_01/gorro_saci.tres"),
	&"peneira": preload("res://core/inventory/items/stage_01/peneira.tres"),
	&"peneira_cruz": preload("res://core/inventory/items/stage_01/peneira_cruz.tres"),
	&"pagina_diario": preload("res://core/inventory/items/stage_01/pagina_diario.tres"),
	&"pagina_livro": preload("res://core/inventory/items/stage_01/pagina_livro.tres")
}

var active_slot: int = 1
var file_path: String = "user://stage_01_checkpoint.json"


## Posição de retomada em marcadores do mapa, sem depender de uma posição em movimento.
static func checkpoint_spawn(phase: StringName, path: String) -> StringName:
	match phase:
		&"scene_2_sunset":
			return &"PlayerEntrySpawn" if path == CITY else &""
		&"scene_3_house_clean":
			return &"FromCity" if path == HOUSE else &""
		&"scene_6_house_chaos":
			return &"PlayerWakeUpSpawn" if path == HOUSE else &""
		&"scene_7_street_hub", &"incomplete_recovery":
			match path:
				CITY: return &"FromClimax" if phase == &"incomplete_recovery" else &"FromHouseInterior"
				HOUSE: return &"PlayerWakeUpSpawn"
				BEDROOM, BACKYARD: return &"FromHouseInterior"
		&"scene_8_climax":
			return &"FromBattle" if path == CLIMAX else &""
	return &""


static func make_checkpoint(state: Stage01State, inventory: InventorySystem,
		pickups: Array[String], path: String) -> Dictionary:
	var items: Dictionary = {}
	for item: ItemData in inventory.get_items():
		items[String(item.id)] = inventory.get_quantity(item.id)
	return {"version": VERSION, "stage": 1, "scene": path,
		"spawn": String(checkpoint_spawn(state.phase, path)), "story": state.checkpoint_data(),
		"inventory": items, "pickups": pickups}


func path_for_slot(slot: int) -> String:
	assert(slot >= 1 and slot <= SLOT_COUNT)
	# O checkpoint anterior já ocupa o primeiro slot, sem migração destrutiva.
	return file_path if slot == 1 else "%s_slot_%d.json" % [file_path.get_basename(), slot]


func read_checkpoint(slot: int = 0) -> Dictionary:
	var file: FileAccess = FileAccess.open(path_for_slot(active_slot if slot == 0 else slot), FileAccess.READ)
	if file == null or file.get_length() > 524288:
		return {}
	var parser: JSON = JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return {}
	var decoded: Variant = parser.data
	if not decoded is Dictionary or not is_valid(decoded):
		return {}
	return decoded


func write_checkpoint(data: Dictionary, slot: int = 0) -> Error:
	if not is_valid(data):
		return ERR_INVALID_DATA
	var path: String = path_for_slot(active_slot if slot == 0 else slot)
	var temporary: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data))
	file.flush()
	var result: Error = file.get_error()
	file.close()
	if result == OK:
		result = DirAccess.rename_absolute(temporary, path)
	if result != OK:
		DirAccess.remove_absolute(temporary)
	return result


func clear(slot: int = 0) -> Error:
	var path: String = path_for_slot(active_slot if slot == 0 else slot)
	return DirAccess.remove_absolute(path) if FileAccess.file_exists(path) else OK


static func is_valid(data: Dictionary) -> bool:
	if not Stage01State.is_checkpoint_integer(data.get("version"), VERSION, VERSION) \
		or not Stage01State.is_checkpoint_integer(data.get("stage"), 1, 1):
		return false
	var story: Variant = data.get("story")
	var path: Variant = data.get("scene")
	var spawn: Variant = data.get("spawn")
	var items: Variant = data.get("inventory")
	if not story is Dictionary or not path is String or not spawn is String or not items is Dictionary:
		return false
	var safe_state: Stage01State = Stage01State.new()
	if not safe_state.restore_checkpoint(story):
		return false
	if not Stage01State.is_checkpoint_integer(data.get("play_seconds", 0), 0, 2147483647):
		return false
	if path == INTRO:
		if safe_state.phase != &"book_intro" or spawn != "":
			return false
	elif path == EPILOGUE:
		if safe_state.phase not in [&"epilogue_capture", &"epilogue_friendship", &"completed"] or spawn != "":
			return false
	else:
		var expected: StringName = checkpoint_spawn(safe_state.phase, path)
		if expected == &"" or spawn != String(expected):
			return false
	for id: Variant in items:
		if not id is String or not ITEMS.has(StringName(id)) \
			or not Stage01State.is_checkpoint_integer(items[id], 1, 2147483647):
			return false
	var pickups: Array[StringName] = []
	return ResourceLoader.exists(path, "PackedScene") \
		and Stage01State.decode_checkpoint_ids(data.get("pickups"), pickups)
