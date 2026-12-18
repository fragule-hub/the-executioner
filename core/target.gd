class_name Target
extends RefCounted
## 场上目标（犯人 / 铠甲犯人含恶魔骑士 / 贵族 / 国王）。
## 静态定义来自 `def: UnitDefs.UnitDef`；运行时状态（位置、生命、动画帧、受击）存这里。
## 视图只读，规则只经 `Simulation` 修改。

var id: int = 0
## 单位定义（唯一身份）：`def.key` 为 `normal / armored / champion / noble / king`。
var def: UnitDefs.UnitDef = null
var x: float = 0.0
var y: float = 0.0
var vx: float = 0.0
var vy: float = 0.0
var alive: bool = true
var age: float = 0.0
var hit_flash: float = 0.0
var phase: float = 0.0
var hp: int = 1
var max_hp: int = 1
var r: float = 15.0
var flip: bool = false

# 精灵与动画（sheet 为当前显示的表/帧；glib 裁切按当前帧快照）
var sheet: StringName = &""
## 单帧在素材表里的像素尺寸（国王 48×48）。
var sheet_w: int = 0
var sheet_h: int = 0
## 显示尺寸（国王 96×96，其余等于单帧尺寸）。
var sw: int = 0
var sh: int = 0
var frame_count: int = 1
var frame_index: int = 0
## 0 表示静态帧（国王）。
var anim_fps: float = 0.0

# 铠甲 / 恶魔骑士
var variant_index: int = 0
var state_index: int = 0
## 各受损档位对应的素材表（普通铠甲 2 档、恶魔骑士 3 档）。
var states: Array[StringName] = []
## 受击后的滞空减重剩余时间（秒）：破甲与国王格挡共用，期间重力乘 `HitPhysDef.float_gravity_scale`。
var float_t: float = 0.0

# 国王
var speed_mult: float = 1.0
var king_hits: int = 0
var panic: bool = false
## 血怒首刀碎甲后为真：持续到国王回座（新一次上场恢复完好）；血怒中再次命中直接斩杀。
var armor_broken: bool = false
## 主界面待机抛入的装饰目标：开局后保留，斩中照常结算，自己落回底部时静默消失（不扣血、不弹 MISS）。
var attract: bool = false


## 序列帧循环：`frame = floor((time × fps + phase × 5) % frames)`（静态帧跳过）。
func advance_animation(time: float) -> void:
	if anim_fps > 0.0 and frame_count > 0:
		frame_index = int(floor(fposmod(time * anim_fps + phase * 5.0, float(frame_count))))


## 上下浮动偏移（px）：幅度与频率来自 `def.visual`，静态目标恒为 0。
func bob_offset(time: float) -> float:
	if def == null or def.visual.bob_amp <= 0.0:
		return 0.0
	return sin(time * def.visual.bob_freq + phase) * def.visual.bob_amp


## 当前帧在素材表中的源矩形（帧下标按帧数取正模，避免负下标越界）。
func frame_region() -> Rect2:
	var fi: int = frame_index
	if frame_count > 0:
		fi = posmod(fi, frame_count)
	return Rect2(float(fi * sheet_w), 0.0, float(sheet_w), float(sheet_h))
