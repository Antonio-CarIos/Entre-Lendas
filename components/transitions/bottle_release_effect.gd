class_name BottleReleaseEffect
extends Node2D
## Cera, rolha e fumaça em geometria pixelada; nenhuma textura de item é alterada.

var _wax: Polygon2D
var _wax_color: Color
var _opening: Tween
var _smoke: Tween
var _cork: Polygon2D
var _puffs: Array[Polygon2D] = []
var _popped: bool = false


func begin_opening(bottle: Node2D) -> void:
	reset()
	global_position = bottle.global_position + Vector2(0, -26)
	_wax = bottle.get_node("RedWax") as Polygon2D
	_wax_color = _wax.modulate
	_cork = Polygon2D.new()
	_cork.polygon = PackedVector2Array([Vector2(-2,-2), Vector2(2,-2), Vector2(2,2), Vector2(-2,2)])
	_cork.color = Color("91684a")
	add_child(_cork)
	_opening = create_tween()
	_opening.tween_property(_wax, ^"modulate:a", 0.0, 0.22)
	_opening.tween_callback(_pop)
	_opening.tween_property(_cork, ^"position", Vector2(9,-14), 0.16)
	_opening.tween_property(_cork, ^"position", Vector2(17,8), 0.18)
	_opening.parallel().tween_property(_cork, ^"modulate:a", 0.0, 0.18)
	if AudioManager.preferences.reduced_effects:
		finish_opening()


func finish_opening() -> void:
	if _opening != null and _opening.is_valid():
		_opening.custom_step(10.0)
		_opening.kill()
	_opening = null
	_pop()


func show_smoke(target: Vector2) -> void:
	_clear_smoke()
	# Mantém a direção garrafa -> marcador sem ampliar ou reamostrar a arte do Saci.
	if AudioManager.preferences.reduced_effects:
		return
	_smoke = create_tween().set_parallel(true)
	for index: int in range(6):
		var puff: Polygon2D = Polygon2D.new()
		puff.polygon = PackedVector2Array([Vector2(-6,-3), Vector2(-3,-3), Vector2(-3,-6),
			Vector2(3,-6), Vector2(3,-3), Vector2(6,-3), Vector2(6,3),
			Vector2(3,3), Vector2(3,6), Vector2(-3,6), Vector2(-3,3), Vector2(-6,3)])
		puff.color = Color("f5ebd6") if index % 2 == 0 else Color("9eaab8")
		puff.position = Vector2((index % 3 - 1) * 4, -index * 3)
		add_child(puff)
		_puffs.append(puff)
		var end: Vector2 = to_local(target) + Vector2((index % 3 - 1) * 8, -20-index*5)
		_smoke.tween_property(puff, ^"position", end, 0.7 + index * 0.05)
		_smoke.tween_property(puff, ^"modulate:a", 0.0, 0.7 + index * 0.05)
	_smoke.chain().tween_callback(_clear_smoke)


func reset() -> void:
	if _opening != null and _opening.is_valid():
		_opening.kill()
	_opening = null
	if is_instance_valid(_wax):
		_wax.modulate = _wax_color
	_wax = null
	if is_instance_valid(_cork):
		_cork.queue_free()
	_cork = null
	_clear_smoke()
	_popped = false


func _exit_tree() -> void:
	reset()


func _pop() -> void:
	if not _popped:
		_popped = true
		AudioManager.play_sfx(&"cork_pop")


func _clear_smoke() -> void:
	if _smoke != null and _smoke.is_valid():
		_smoke.kill()
	_smoke = null
	for puff: Polygon2D in _puffs:
		if is_instance_valid(puff):
			puff.queue_free()
	_puffs.clear()
