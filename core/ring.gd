class_name Ring
extends RefCounted
## 扩散环（国王格挡的金环）。

var x: float = 0.0
var y: float = 0.0
var r: float = 18.0
var max_r: float = 62.0
var life: float = 0.34
var max_life: float = 0.34
var color: Color = Color("ffe08a")
var width: float = 4.0
## 出现延迟（秒）：击杀拍 / 回复拍对齐用；> 0 时先倒数再扩散。
var delay: float = 0.0


func _init(p_x: float = 0.0, p_y: float = 0.0, p_r: float = 18.0, p_max_r: float = 62.0, p_life: float = 0.34, p_color: Color = Color("ffe08a"), p_width: float = 4.0, p_delay: float = 0.0) -> void:
	x = p_x
	y = p_y
	r = p_r
	max_r = p_max_r
	life = p_life
	max_life = p_life
	color = p_color
	width = p_width
	delay = p_delay
