class_name Segment
extends RefCounted
## 斩击线段（拖拽相邻采样点，或调试/自动演示的直线斩击）；用于命中判定与半身裁切。

var x1: float = 0.0
var y1: float = 0.0
var x2: float = 0.0
var y2: float = 0.0


func _init(p_x1: float = 0.0, p_y1: float = 0.0, p_x2: float = 0.0, p_y2: float = 0.0) -> void:
	x1 = p_x1
	y1 = p_y1
	x2 = p_x2
	y2 = p_y2
