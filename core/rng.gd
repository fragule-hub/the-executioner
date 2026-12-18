class_name Rng
extends RefCounted
## 注入式随机流（替代原型 `Math.random()`）。`seed = 0` 时随机化；非 0 时完全可复现。
## 规则随机与视觉随机分两个实例，规则测试不受视觉抖动影响。

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	if seed_value == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_value


## 重设种子；0 表示重新随机化。
func set_seed(seed_value: int) -> void:
	if seed_value == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_value


## 对应原型 `rand(a, b)`：`[a, b)` 均匀分布。
func rand(a: float, b: float) -> float:
	return a + _rng.randf() * (b - a)


## 对应原型 `randInt(a, b)`：闭区间 `[a, b]` 整数。
func rand_int(a: int, b: int) -> int:
	return _rng.randi_range(a, b)


## 对应原型 `chance(p)`：概率 p 命中。
func chance(p: float) -> bool:
	return _rng.randf() < p


## 对应原型 `pick(arr)` 的下标版本：`[0, n)` 整数。
func pick_index(n: int) -> int:
	return _rng.randi_range(0, n - 1)
