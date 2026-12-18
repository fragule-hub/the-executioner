class_name TrailPoint
extends RefCounted
## 刀光拖尾采样点。

var x: float = 0.0
var y: float = 0.0
var t: float = 0.0
## 剩余寿命（秒）：按划动速度在慢/快之间插值，快划拖尾更长。
var ttl: float = 0.2
## 采样时划动速度（px/s）与归一化速度 0–1（决定刀光宽度、亮度与颜色）。
var speed: float = 0.0
var fast: float = 0.0


func _init(p_x: float = 0.0, p_y: float = 0.0, p_t: float = 0.0) -> void:
	x = p_x
	y = p_y
	t = p_t
