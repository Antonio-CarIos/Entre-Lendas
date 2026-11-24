class_name MuralArtCatalog
extends Resource
## Arte recebida via regiões de textura; aceita quadros completos ou decalques.

const SYMBOLS: Array[StringName] = [&"gorro", &"bambu", &"redemoinho"]

@export var panel_paths: PackedStringArray = []
@export var symbol_paths: PackedStringArray = []
@export var mischief_paths: PackedStringArray = []
## Também permite arrastar texturas no Inspector, sem renomear o arquivo recebido.
@export var panel_textures: Array[Texture2D] = []
@export var symbol_textures: Array[Texture2D] = []
@export var mischief_textures: Array[Texture2D] = []
## Variantes completas do quadro 6, na ordem de SYMBOLS, sem duplicar o muro.
@export var painted_panel_textures: Array[Texture2D] = []
@export var flower_panel_texture: Texture2D


func get_panel(index: int) -> Texture2D:
	return _texture(index - 1, panel_textures, panel_paths, Vector2i(40,48)) if index in range(1,7) else null


func get_symbol(symbol: StringName) -> Texture2D:
	return _texture(SYMBOLS.find(symbol), symbol_textures, symbol_paths, Vector2i(32,32))


func get_painted_panel(symbol: StringName) -> Texture2D:
	return _texture(SYMBOLS.find(symbol), painted_panel_textures, PackedStringArray(), Vector2i(40,48))


func has_symbol(symbol: StringName) -> bool:
	return get_painted_panel(symbol) != null or get_symbol(symbol) != null


func get_mischief_frames() -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	for index: int in range(6):
		var texture: Texture2D = _texture(index, mischief_textures, mischief_paths, Vector2i(40,48))
		if texture == null:
			return []
		frames.append(texture)
	return frames


func has_all_panels() -> bool:
	for index: int in range(1,7):
		if get_panel(index) == null:
			return false
	return true


func can_paint() -> bool:
	if get_panel(6) == null:
		return false
	for symbol: StringName in SYMBOLS:
		if not has_symbol(symbol):
			return false
	return true


func _texture(index: int, textures: Array[Texture2D], paths: PackedStringArray, size: Vector2i) -> Texture2D:
	if index < 0:
		return null
	var texture: Texture2D = textures[index] if index < textures.size() else null
	if texture == null and index < paths.size() and not paths[index].is_empty() \
		and ResourceLoader.exists(paths[index], "Texture2D"):
		texture = load(paths[index]) as Texture2D
	if texture is AtlasTexture:
		var region: AtlasTexture = texture as AtlasTexture
		if region.atlas == null or not region.region.has_area() \
			or not Rect2(Vector2.ZERO, region.atlas.get_size()).encloses(region.region):
			return null
	if texture == null or Vector2i(texture.get_size()) != size:
		return null
	var pixels: Image = texture.get_image()
	return texture if pixels != null and not pixels.is_invisible() else null
