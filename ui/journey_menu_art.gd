extends Control
## Apresentação do menu e do livro na grade original de 640 × 360.

const SIZE: Vector2 = Vector2(640, 360)
const PATH: String = "res://assets/art/menu/"
const FONT: FontFile = preload("res://assets/fonts/entre_lendas_pixel.fnt")
const DESK: Texture2D = preload(PATH + "menu_escrivaninha_fundo.png")
const INTERFACE: Texture2D = preload(PATH + "menu_escrivaninha_interface.png")
const LAMP: Texture2D = preload(PATH + "animacao_abajur/abajur_atlas.png")
const BOOK: Texture2D = preload(PATH + "tela_saves/livro_aberto.png")
const EMPTY: Texture2D = preload(PATH + "tela_saves/01_tres_vazios.png")
const FILLED: Texture2D = preload(PATH + "tela_saves/03_saci_lenda_urbana_rev04.png")
const HIGHLIGHT: Texture2D = preload(PATH + "tela_saves/foco_slot.png")
const DIALOG: Texture2D = preload(PATH + "tela_saves/moldura_confirmacao.png")
const RIBBONS: Array[Texture2D] = [
	preload(PATH + "tela_saves/marcador_verde.png"),
	preload(PATH + "tela_saves/marcador_azul.png"),
	preload(PATH + "tela_saves/marcador_amarelo.png")
]
const INK: Color = Color("#50301b")
const CREAM: Color = Color("#fff0d2")
const GOLD: Color = Color("#ebbd72")

var book_open: bool = false
var show_actions: bool = true
var action_index: int = 1
var continuing: bool = false
var can_continue: bool = false
var reduced_effects: bool = false
var selected_slot: int = 1
var confirm_replace: bool = false
var confirm_yes: bool = false
var message: String = ""
var corrupt_slots: Array[bool] = [false, false, false]
var slots: Array[Dictionary] = [{}, {}, {}]
var curtain: float = 0.0
var _preview_slot: int = 0
var _preview_alpha: float = 1.0
var _time: float = 0.0
var _ribbons: PackedFloat32Array = [0.0, 0.0, 0.0]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_time += delta
	if selected_slot != _preview_slot:
		_preview_alpha = 1.0 if reduced_effects or _preview_slot == 0 else 0.0
		_preview_slot = selected_slot
	_preview_alpha = move_toward(_preview_alpha, 1.0, delta / 0.15)
	for i: int in range(Stage01Save.SLOT_COUNT):
		_ribbons[i] = move_toward(_ribbons[i], 10.0 if selected_slot == i + 1 else 0.0, delta * 60.0)
	queue_redraw()


func _art_scale() -> float:
	return minf(size.x / SIZE.x, size.y / SIZE.y)


func _origin() -> Vector2:
	return (size - SIZE * _art_scale()) / 2.0


func art_position(point: Vector2) -> Vector2:
	return (point - _origin()) / maxf(_art_scale(), 0.001)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#100d16"))
	draw_set_transform(_origin(), 0.0, Vector2.ONE * _art_scale())
	if book_open:
		_draw_book()
	else:
		_draw_desk()
	if not message.is_empty():
		draw_rect(Rect2(72, 320, 496, 24), Color("#241717"))
		_center(message, Rect2(78, 320, 484, 24), 12, CREAM)
	if curtain > 0.0:
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.0, 0.0, 0.0, curtain))


func _draw_desk() -> void:
	var screen: Rect2 = Rect2(Vector2.ZERO, SIZE)
	if reduced_effects:
		draw_texture_rect(DESK, screen, false)
	else:
		var frame: int = int(_time * 10.0) % 24
		var origin: Vector2 = Vector2(frame % 4, floori(float(frame) / 4.0)) * SIZE
		draw_texture_rect_region(LAMP, screen, Rect2(origin, SIZE))
	if not show_actions:
		return
	_region(INTERFACE, Rect2(38, 34, 270, 65))
	for i: int in range(5):
		var rect: Rect2 = Rect2(59, 124 + i * 28, 165, 23)
		var tint: Color = Color(0.46, 0.46, 0.46) if i == 0 and not can_continue else Color.WHITE
		_region(INTERFACE, rect, tint)
	if action_index >= 0:
		draw_texture_rect_region(INTERFACE, Rect2(40, 124 + action_index * 28, 16, 23), Rect2(40, 124, 16, 23))


func _draw_book() -> void:
	draw_texture(BOOK, Vector2.ZERO)
	_region(EMPTY, Rect2(110, 58, 189, 30))
	for i: int in range(Stage01Save.SLOT_COUNT):
		var y: int = 102 + i * 50
		draw_texture(RIBBONS[i], Vector2(62 - roundi(_ribbons[i]), y + 12))
		# A parte da fita sobre a encadernação fica escondida sob o papel.
		_region(BOOK, Rect2(87, y + 11, 15, 22))
		if i + 1 == selected_slot:
			draw_texture(HIGHLIGHT, Vector2(108, y))
		var entry: Dictionary = slots[i]
		_label("Slot %d" % (i + 1), Vector2(127, y + 12), 12, INK)
		var title: String = "Saci Pererê" if not entry.is_empty() else "Save inválido" if corrupt_slots[i] else "Nova jornada"
		_label(title, Vector2(127, y + 33), 24, INK)
		if not entry.is_empty():
			var minutes: int = floori(float(entry.get("play_seconds", 0)) / 60.0)
			var duration: String = "%d h %02d min" % [floori(float(minutes) / 60.0), minutes % 60] if minutes >= 60 else "%d min" % minutes
			_label(duration, Vector2(127, y + 44), 12, INK)
	var ink: Color = Color(INK, _preview_alpha)
	var tint: Color = Color(1.0, 1.0, 1.0, _preview_alpha)
	if not slots[selected_slot - 1].is_empty():
		_region(FILLED, Rect2(342, 50, 226, 214), tint)
	elif corrupt_slots[selected_slot - 1]:
		_center("Save inválido", Rect2(343, 121, 220, 60), 24, ink)
	elif continuing:
		_center("Slot vazio", Rect2(343, 121, 220, 60), 24, ink)
	else:
		_region(EMPTY, Rect2(350, 112, 199, 82), tint)
	_region(EMPTY, Rect2(124, 320, 392, 24))
	if confirm_replace:
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0, 0, 0, 0.55))
		draw_texture(DIALOG, Vector2(149, 112))
		_center("Substituir jornada?", Rect2(154, 127, 332, 32), 24, CREAM)
		_center("O progresso deste slot será substituído.", Rect2(154, 158, 332, 24), 12, CREAM)
		var focus_x: int = 205 if not confirm_yes else 324
		draw_rect(Rect2(focus_x, 196, 102, 25), Color("#61402b"))
		draw_rect(Rect2(focus_x, 196, 102, 25), GOLD, false)
		_center("Cancelar", Rect2(205, 196, 102, 25), 12, CREAM)
		_center("Substituir", Rect2(324, 196, 102, 25), 12, CREAM)


func _region(texture: Texture2D, rect: Rect2, tint: Color = Color.WHITE) -> void:
	draw_texture_rect_region(texture, rect, rect, tint)


func _label(value: String, at: Vector2, font_size: int, color: Color) -> void:
	draw_string(FONT, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)


func _center(value: String, rect: Rect2, font_size: int, color: Color) -> void:
	var width: float = FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline: float = (rect.size.y - FONT.get_height(font_size)) / 2.0 + FONT.get_ascent(font_size)
	_label(value, rect.position + Vector2((rect.size.x - width) / 2.0, baseline).floor(), font_size, color)
