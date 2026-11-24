extends Node2D
## Flores nativas nas bordas: o símbolo pintado continua visível no centro.


func _draw() -> void:
	for origin: Vector2 in [Vector2(-17,6),Vector2(17,6),Vector2(-14,14),Vector2(14,14)]:
		draw_rect(Rect2(origin+Vector2(-1,1),Vector2(2,5)),Color("78893d"))
		for offset: Vector2 in [Vector2(-2,0),Vector2(2,0),Vector2(0,-2),Vector2(0,2)]:
			draw_rect(Rect2(origin+offset,Vector2(2,2)),Color("f5c0c0"))
		draw_rect(Rect2(origin,Vector2(2,2)),Color("e0a846"))
