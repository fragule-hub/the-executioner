class_name SpawnWarn
extends RefCounted
## 出场金光预警的包络与脉冲纯函数：只读 `WarnDefs.WarnSpec`、剩余 / 总时长与模拟时间。
## 视图把返回的透明度与尺寸倍率直接乘到基础半径上；`remaining <= 0` 或 `total <= 0` 时一律返回 0。


## 亮度包络 0..1：前 `fade_in` 升起，中段保持 1，末 `fade_out` 回落到 35%（衔接目标自身标记）。
static func envelope(spec: WarnDefs.WarnSpec, remaining: float, total: float) -> float:
	if spec == null or total <= 0.0 or remaining <= 0.0:
		return 0.0
	var elapsed: float = clampf(total - remaining, 0.0, total)
	var fade_in_k: float = smoothstep(0.0, spec.fade_in, elapsed) if spec.fade_in > 0.0 else 1.0
	var fade_out_k: float = 1.0
	if spec.fade_out > 0.0:
		fade_out_k = 1.0 - 0.65 * smoothstep(total - spec.fade_out, total, elapsed)
	return fade_in_k * fade_out_k


## 呼吸脉冲倍率：1 ± pulse_amp。
static func pulse(spec: WarnDefs.WarnSpec, time: float) -> float:
	if spec == null:
		return 1.0
	return 1.0 + spec.pulse_amp * sin(TAU * spec.pulse_hz * time)


## 外晕透明度（柔边、位置可见）。
static func outer_alpha(spec: WarnDefs.WarnSpec, remaining: float, total: float, time: float) -> float:
	if spec == null or total <= 0.0 or remaining <= 0.0:
		return 0.0
	return spec.peak_alpha * envelope(spec, remaining, total) * (0.80 + 0.20 * pulse(spec, time))


## 内芯透明度（窄亮、提示即将出场）。
static func core_alpha(spec: WarnDefs.WarnSpec, remaining: float, total: float, time: float) -> float:
	if spec == null or total <= 0.0 or remaining <= 0.0:
		return 0.0
	return spec.core_peak_alpha * envelope(spec, remaining, total) * (0.85 + 0.15 * pulse(spec, time))


## 尺寸倍率：随进度由 `grow_from` 放大到 `grow_to`，并叠加呼吸。
static func scale(spec: WarnDefs.WarnSpec, remaining: float, total: float, time: float) -> float:
	if spec == null or total <= 0.0 or remaining <= 0.0:
		return 0.0
	var u: float = clampf((total - remaining) / total, 0.0, 1.0)
	return (spec.grow_from + (spec.grow_to - spec.grow_from) * u) * pulse(spec, time)
