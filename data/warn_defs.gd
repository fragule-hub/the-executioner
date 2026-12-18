class_name WarnDefs
extends RefCounted
## 出场金光预警视觉表：贵族 / 国王在场地底部对应出场 x 处的径向光团规格
## （外晕 / 内芯尺寸与颜色、峰值透明度、脉冲频率与振幅、淡入 / 淡出、生长倍率、底沿亮带）。
## 只定义视觉；触发时机与锁定 x 在 `Simulation`，包络计算在 `core/spawn_warn.gd`（`SpawnWarn`），
## 绘制在 `scenes/glow_layer.gd`（`_draw_spawn_warnings()`）。


class WarnSpec:
	extends RefCounted
	## 外晕半轴（px）：柔边、负责位置可见。
	var outer_rx: float = 0.0
	var outer_ry: float = 0.0
	## 内芯半轴（px）：窄、亮、负责「有东西要出来」。
	var core_rx: float = 0.0
	var core_ry: float = 0.0
	## 底沿横向亮带（宽 × 高 px；0 = 不画）。
	var band_w: float = 0.0
	var band_h: float = 0.0
	var outer_color: Color = Palette.GOLD_BRIGHT
	var core_color: Color = Palette.GOLD_PALE
	var peak_alpha: float = 0.5
	var core_peak_alpha: float = 0.7
	## 呼吸频率（Hz）与振幅（作用于尺寸与透明度）。
	var pulse_hz: float = 1.6
	var pulse_amp: float = 0.06
	## 亮起 / 末段回落时长（秒）。
	var fade_in: float = 0.12
	var fade_out: float = 0.15
	## 尺寸随进度由 grow_from 放大到 grow_to。
	var grow_from: float = 0.88
	var grow_to: float = 1.0

	func _init(p_outer_rx: float, p_outer_ry: float, p_core_rx: float, p_core_ry: float,
			p_peak_alpha: float, p_core_peak_alpha: float, p_pulse_hz: float, p_pulse_amp: float,
			p_fade_in: float, p_fade_out: float, p_grow_from: float, p_grow_to: float,
			p_outer_color: Color, p_core_color: Color, p_band_w: float = 0.0, p_band_h: float = 0.0) -> void:
		outer_rx = p_outer_rx
		outer_ry = p_outer_ry
		core_rx = p_core_rx
		core_ry = p_core_ry
		peak_alpha = p_peak_alpha
		core_peak_alpha = p_core_peak_alpha
		pulse_hz = p_pulse_hz
		pulse_amp = p_pulse_amp
		fade_in = p_fade_in
		fade_out = p_fade_out
		grow_from = p_grow_from
		grow_to = p_grow_to
		outer_color = p_outer_color
		core_color = p_core_color
		band_w = p_band_w
		band_h = p_band_h


static var _specs: Dictionary[StringName, WarnSpec] = {}


static func specs() -> Dictionary[StringName, WarnSpec]:
	if _specs.is_empty():
		_specs = _build_specs()
	return _specs


## 只有贵族与国王有出场金光；其余单位返回 null。
static func spec(unit_key: StringName) -> WarnSpec:
	return specs().get(unit_key)


static func _build_specs() -> Dictionary[StringName, WarnSpec]:
	var out: Dictionary[StringName, WarnSpec] = {}
	out[UnitDefs.NOBLE] = WarnSpec.new(
		46.0, 50.0, 18.0, 20.0,
		0.50, 0.70, 1.6, 0.06,
		0.12, 0.15, 0.88, 1.0,
		Palette.GOLD_BRIGHT, Palette.GOLD_PALE)
	out[UnitDefs.KING] = WarnSpec.new(
		104.0, 112.0, 44.0, 48.0,
		0.80, 0.95, 2.2, 0.10,
		0.25, 0.25, 0.85, 1.08,
		Palette.GOLD, Palette.GOLD_PALE, 150.0, 3.0)
	return out
