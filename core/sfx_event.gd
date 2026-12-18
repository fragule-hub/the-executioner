class_name SfxEvent
extends RefCounted
## 规则层产生的音效事件（由 `Game` 收集并交给 `Audio` 播放）。

var name: StringName = &""
var volume_mul: float = 1.0
## 音高倍率（1.0 为原调；连击音阶、多杀琶音、对象叠层用）。
var pitch_mul: float = 1.0


func _init(p_name: StringName = &"", p_volume_mul: float = 1.0, p_pitch_mul: float = 1.0) -> void:
	name = p_name
	volume_mul = p_volume_mul
	pitch_mul = p_pitch_mul
