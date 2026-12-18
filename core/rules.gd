class_name Rules
extends RefCounted
## 规则公式（纯静态函数，便于单测）：连击倍率、一刀多杀、怒气衰减、铠甲档位、生成概率与间隔。

## 连击热度：`clamp((combo − start) / span, 0, 1)`，驱动刀光、粒子、震屏、时停与音高。
static func heat(combo_value: int, start: float, span: float) -> float:
	return clampf((float(combo_value) - start) / maxf(span, 0.001), 0.0, 1.0)


## 连击音高半音数：每 `step` 连 +`semitones`，封顶 `cap`；`extra` 为多杀琶音额外半音。
static func combo_semitones(combo_value: int, step: int, semitones: int, cap: int, extra: int = 0) -> int:
	var steps: int = floori(float(combo_value) / float(maxi(1, step)))
	return mini(cap, steps * semitones) + extra


## 连击倍率：每 `step` 连 +`mult_step`，封顶 `cap`（对应原型 `getMultiplier`）。
static func multiplier(combo: int, step: int, mult_step: float, cap: float) -> float:
	return minf(cap, 1.0 + mult_step * float(floori(float(combo) / float(step))))


## 一刀多杀系数：正确斩杀数 C ≥ 2 时为 `1 + step × (C − 1)`，否则 1。
static func multi_kill_multiplier(correct_count: int, step: float) -> float:
	if correct_count >= 2:
		return 1.0 + step * float(correct_count - 1)
	return 1.0


## 血怒衰减速率 D(t) = base × (1 + growth × t)（每秒）。
static func rage_decay_rate(t: float, base: float, growth: float) -> float:
	return base * (1.0 + growth * t)


## 血怒滴答音间隔：`clamp(numerator / rate, minimum, maximum)` 秒。
static func rage_tick_interval(rate: float, numerator: float, minimum: float, maximum: float) -> float:
	return clampf(numerator / rate, minimum, maximum)


## 铠甲受损档位：`clamp(ceil(dmg × (states − 1) / (max_hp − 1)), 1, states − 1)`。
static func armor_state_index(dmg: int, max_hp: int, state_count: int) -> int:
	var denom: int = maxi(1, max_hp - 1)
	var raw: float = float(dmg) * float(state_count - 1) / float(denom)
	return mini(state_count - 1, maxi(1, ceili(raw)))


## 档位速度倍率：`growth ^ tier`。
static func speed_multiplier(tier: int, growth: float) -> float:
	return pow(growth, float(tier))


## 常规铠甲概率：`min(cap, base + per_tier × tier)`。
static func armor_chance(tier: int, base: float, per_tier: float, cap: float) -> float:
	return minf(cap, base + per_tier * float(tier))


## 常规投掷基础间隔：`max(minimum, base × decay ^ tier)`。
static func spawn_interval(tier: int, base: float, decay: float, minimum: float) -> float:
	return maxf(minimum, base * pow(decay, float(tier)))
