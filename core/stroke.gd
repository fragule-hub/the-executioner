class_name Stroke
extends RefCounted
## 当前这一笔划痕：记录已命中目标 id（同一笔穿过一次只结算一次）与上一采样点。

var id: int = 0
## 已命中目标 id 集合（用 Dictionary 作集合：id → true）。
var hits: Dictionary[int, bool] = {}
var last_x: float = 0.0
var last_y: float = 0.0
## 上一次采样点的模拟时间（估算划动速度，映射刀光条带与挥砍音）。
var last_t: float = 0.0
## 本笔是否已经发出过“首次移动”的挥砍声。
var moved_sound: bool = false
