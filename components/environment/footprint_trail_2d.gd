@tool
class_name FootprintTrail2D
extends Node2D
## Um mesmo pé, sem espelhamento/alternância; percurso desenhado pelos marcadores.

const TEXTURE: Texture2D = preload("res://assets/art/tilesets/stage_01/forest/saci_footprints.png")

@export var marker_paths: Array[NodePath] = []
@export_range(24.0, 96.0, 1.0) var spacing: float = 48.0

var _points: PackedVector2Array = []


func _ready() -> void:
	_sync_points()


func _process(_delta: float) -> void:
	_sync_points()


func get_stamps() -> Array[Transform2D]:
	var result: Array[Transform2D] = []
	var until_next: float = 12.0
	for index: int in range(1, _points.size()):
		var segment: Vector2 = _points[index] - _points[index - 1]
		var length: float = segment.length()
		if length < 0.01:
			continue
		var direction: Vector2 = segment / length
		while until_next < length:
			var at: Vector2 = (_points[index - 1] + direction * until_next).round()
			result.append(Transform2D(direction.angle() + PI * 0.5, at))
			until_next += spacing
		until_next -= length
	return result


func _sync_points() -> void:
	var current: PackedVector2Array = []
	for path: NodePath in marker_paths:
		var marker: Marker2D = get_node_or_null(path) as Marker2D
		if marker != null:
			current.append(to_local(marker.global_position))
	if current != _points:
		_points = current
		queue_redraw()


func _draw() -> void:
	for stamp: Transform2D in get_stamps():
		draw_set_transform(stamp.origin, stamp.get_rotation())
		draw_texture_rect(TEXTURE, Rect2(-8,-8,16,16), false, Color(1,1,1,0.66))
	draw_set_transform(Vector2.ZERO)
