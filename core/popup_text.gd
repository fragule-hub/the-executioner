class_name PopupText
extends RefCounted
## 弹出文字（主文字 + 可选副文案），向上飘并淡出。类名避开引擎内置的 Popup 节点。
## 三层反馈共用本结构：`layer` 决定绘制坐标系（世界 / HUD），`anchor` / `channel` / `slot` 决定锚点与顶替合并。

var text: String = ""
var x: float = 0.0
var y: float = 0.0
var color: Color = Color.WHITE
var size: float = 13.0
var life: float = 0.8
var max_life: float = 0.8
var vy: float = -34.0
var sub: String = ""
var sub_color: Color = Color("ffe08a")
## 出现延迟（秒）：击杀第三拍才 pop-in。
var delay: float = 0.0
## 出现后的已展示时长与 pop-in 时长（缩放/上浮进场）。
var pop_t: float = 0.0
var pop_time: float = 0.08
## 反馈层 / 语义角色 / 锚点 / 通道 / 优先级（来自 `FeedbackDefs.Spec`）。
var layer: FeedbackDefs.Layer = FeedbackDefs.Layer.TARGET
var role: FeedbackDefs.Role = FeedbackDefs.Role.SCORE
var anchor: StringName = &""
var channel: StringName = &""
var priority: int = 0
## 同槽标识（目标层为 `t:<id>`，击杀得分合并字为 `kill_avg`；账本层为空 = 按锚点）。
var slot: StringName = &""
## 创建时的模拟帧号（同帧合并 / 错位 / 通道互斥判定）。
var born_frame: int = 0
## 已被新字顶替、正在快速淡出。
var dismissed: bool = false


## 快速淡出（被顶替时调用）：在 `fade_time` 秒内线性淡到 0；仍在延迟中的直接作废。
func dismiss(fade_time: float = FeedbackDefs.REPLACE_FADE) -> void:
	if dismissed:
		return
	dismissed = true
	if delay > 0.0:
		# 尚未出现的直接移除（下一帧 update_visuals 按 life <= 0 清理）
		delay = 0.0
		life = 0.0
		return
	if fade_time <= 0.0:
		life = 0.0
		max_life = 1.0
		return
	if life > fade_time:
		life = fade_time
		max_life = fade_time * 2.2
