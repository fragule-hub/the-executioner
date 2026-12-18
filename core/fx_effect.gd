class_name FxEffect
extends RefCounted
## 序列帧特效实例（splatter / burst_red / burst_violet / impact_white / impact_yellow）。

var kind: StringName = &""
var x: float = 0.0
var y: float = 0.0
var t: float = 0.0
var dur: float = 0.34
var rot: float = 0.0
var scale: float = 1.0
var alpha: float = 1.0
## 出现延迟（秒）：击杀第二拍的血雾/冲击特效。
var delay: float = 0.0
