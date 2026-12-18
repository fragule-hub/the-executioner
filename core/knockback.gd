class_name Knockback
extends RefCounted
## 受击击飞的统一解算（纯函数）：按 `UnitDefs.HitPhysDef` 把原速度、斩击方向与受击位置换算成新的速度。
## 破甲受击与国王格挡共用这一处算法：横向推力朝场外折减、靠左右边界骤减；纵向向上挑更强、平斩 / 向下较小；
## 附加固定上挑并封顶速度。滞空时长由调用方写入 `Target.float_t`（`HitPhysDef.float_time`）。


## 返回命中后的速度。`vx / vy` 为命中前速度，`dir` 为单位斩击方向，`x` 为受击目标中心横坐标；`phys` 为空时原样返回。
static func apply(vx: float, vy: float, dir: Vector2, phys: UnitDefs.HitPhysDef, x: float) -> Vector2:
	if phys == null:
		return Vector2(vx, vy)
	var ix: float = dir.x * phys.push
	# 朝场外（远离中线）的横向推力打折
	var inward: float = 1.0 if x < GameMath.W * 0.5 else -1.0
	if ix * inward < 0.0:
		ix *= phys.outward_factor
	# 靠近左右边界时横向推力再衰减，避免被一刀送出画面
	if phys.edge_zone > 0.0:
		var edge: float = minf(x - phys.edge_offset, (GameMath.W - phys.edge_offset) - x)
		if edge < phys.edge_zone:
			var k: float = clampf(phys.edge_min_factor + (edge / phys.edge_zone) * (1.0 - phys.edge_min_factor), phys.edge_min_factor, 1.0)
			ix *= k
	var iy: float = dir.y * phys.up_impulse if dir.y < 0.0 else dir.y * phys.down_impulse
	var out := Vector2(vx * phys.damp + ix, vy * phys.damp + iy - absf(phys.lift))
	var sp: float = sqrt(out.x * out.x + out.y * out.y)
	if sp > phys.speed_cap and sp > 0.0:
		out = out / sp * phys.speed_cap
	return out
