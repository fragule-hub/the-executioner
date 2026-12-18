class_name FlashLine
extends RefCounted
## 命中闪线（红底白芯，0.14s 淡出）。

var x1: float = 0.0
var y1: float = 0.0
var x2: float = 0.0
var y2: float = 0.0
var life: float = 0.14
var max_life: float = 0.14


func _init(p_x1: float = 0.0, p_y1: float = 0.0, p_x2: float = 0.0, p_y2: float = 0.0, p_life: float = 0.14) -> void:
	x1 = p_x1
	y1 = p_y1
	x2 = p_x2
	y2 = p_y2
	life = p_life
	max_life = p_life
