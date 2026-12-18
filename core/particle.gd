class_name Particle
extends RefCounted
## 方形像素粒子（血滴 / 火花）。

var x: float = 0.0
var y: float = 0.0
var vx: float = 0.0
var vy: float = 0.0
var life: float = 0.5
var max_life: float = 0.5
var size: int = 1
var color: Color = Color.WHITE
var gravity: float = 520.0
var drag: float = 0.99
## 延迟出现（秒）：击杀第二拍才生效。
var delay: float = 0.0
## 追踪目标点：`homing_gain > 0` 时粒子加速飞向该点（格挡时怒气从血怒条飞向国王）。
var homing: Vector2 = Vector2.ZERO
var homing_gain: float = 0.0
