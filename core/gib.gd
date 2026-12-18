class_name Gib
extends RefCounted
## 半身 gibs：目标精灵沿斩击线裁成两半飞散（或弑君飞出的王冠）。

var sheet: StringName = &""
var frame: int = 0
var frame_w: int = 0
var frame_h: int = 0
var sw: int = 0
var sh: int = 0
var flip: bool = false
var cx: float = 0.0
var cy: float = 0.0
var vx: float = 0.0
var vy: float = 0.0
var rot: float = 0.0
var rot_speed: float = 0.0
var life: float = 0.95
var max_life: float = 0.95
## 飞散侧：-1 / +1（王冠为 0）。
var side: float = 0.0
var lx1: float = 0.0
var ly1: float = 0.0
var lx2: float = 0.0
var ly2: float = 0.0
## 来源种类：normal / armored / noble / king / crown。
var kind: StringName = &"normal"
## 王冠等整张绘制、不做切线裁切。
var no_clip: bool = false
## 分离前先在原地黏住的时长（秒）：刀刚切进去时两半保持原位，延迟结束才飞散。
var delay: float = 0.0
## 滞空时长（秒）：期间重力与旋转大幅衰减（弑君王冠先悬停再落下）。
var float_time: float = 0.0
