class_name GameMath
extends RefCounted
## 纯数学与几何工具（对应原型 `core.js` 的常量与 `segCircle`）。无副作用、不依赖场景树。

## 逻辑分辨率（640×360，与 `project.godot` 视口一致）。
const W := 640.0
const H := 360.0
## 全局重力（px/s²）。
const GRAV := 620.0


## 线段与圆相交：返回最近交点参数 t（0..1），不相交返回 -1。
static func seg_circle(x1: float, y1: float, x2: float, y2: float, cx: float, cy: float, r: float) -> float:
	var dx: float = x2 - x1
	var dy: float = y2 - y1
	var fx: float = x1 - cx
	var fy: float = y1 - cy
	var a: float = dx * dx + dy * dy
	if a < 1e-6:
		return 0.0 if dist2(x1, y1, cx, cy) <= r * r else -1.0
	var b: float = 2.0 * (fx * dx + fy * dy)
	var c: float = fx * fx + fy * fy - r * r
	var disc: float = b * b - 4.0 * a * c
	if disc < 0.0:
		return -1.0
	disc = sqrt(disc)
	var t1: float = (-b - disc) / (2.0 * a)
	var t2: float = (-b + disc) / (2.0 * a)
	if t1 >= 0.0 and t1 <= 1.0:
		return t1
	if t2 >= 0.0 and t2 <= 1.0:
		return t2
	return -1.0


## 两点距离平方。
static func dist2(x1: float, y1: float, x2: float, y2: float) -> float:
	var dx: float = x2 - x1
	var dy: float = y2 - y1
	return dx * dx + dy * dy


## JS 风格数字文本：整数不带小数点，其余最多两位小数（弹字里的怒气/倍率）。
static func fmt_num(v: float) -> String:
	if absf(v - roundf(v)) < 1e-9:
		return str(int(roundf(v)))
	var s: String = "%.2f" % v
	while s.ends_with("0"):
		s = s.substr(0, s.length() - 1)
	if s.ends_with("."):
		s = s.substr(0, s.length() - 1)
	return s


## 半身裁切多边形：以过 (lx1,ly1)-(lx2,ly2) 的直线为界，取 side 指定的一侧（±1），
## 与精灵矩形 [0,sw]×[0,sh] 求交；返回凸多边形（最多 8 点，精灵局部坐标）。
static func half_plane_rect_polygon(lx1: float, ly1: float, lx2: float, ly2: float, side: float, sw: float, sh: float) -> PackedVector2Array:
	var dx: float = lx2 - lx1
	var dy: float = ly2 - ly1
	var length: float = sqrt(dx * dx + dy * dy)
	if length < 1e-6:
		return PackedVector2Array()
	var ux: float = dx / length
	var uy: float = dy / length
	var nx: float = -uy * side
	var ny: float = ux * side
	var ext: float = 220.0
	var poly := PackedVector2Array([
		Vector2(lx1 - ux * ext, ly1 - uy * ext),
		Vector2(lx1 + ux * ext, ly1 + uy * ext),
		Vector2(lx2 + ux * ext + nx * ext, ly2 + uy * ext + ny * ext),
		Vector2(lx2 - ux * ext + nx * ext, ly2 - uy * ext + ny * ext),
	])
	poly = _clip_axis(poly, 0, 0.0, true)
	poly = _clip_axis(poly, 0, sw, false)
	poly = _clip_axis(poly, 1, 0.0, true)
	poly = _clip_axis(poly, 1, sh, false)
	return poly


static func _clip_axis(poly: PackedVector2Array, axis: int, limit: float, keep_greater: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = poly.size()
	if n == 0:
		return out
	for i: int in range(n):
		var cur: Vector2 = poly[i]
		var prev: Vector2 = poly[(i - 1 + n) % n]
		var cur_value: float = cur.x if axis == 0 else cur.y
		var prev_value: float = prev.x if axis == 0 else prev.y
		var cur_in: bool = (cur_value >= limit) if keep_greater else (cur_value <= limit)
		var prev_in: bool = (prev_value >= limit) if keep_greater else (prev_value <= limit)
		if cur_in != prev_in:
			var denom: float = cur_value - prev_value
			var t: float = 0.0 if absf(denom) < 1e-9 else (limit - prev_value) / denom
			out.append(prev.lerp(cur, clampf(t, 0.0, 1.0)))
		if cur_in:
			out.append(cur)
	return out
