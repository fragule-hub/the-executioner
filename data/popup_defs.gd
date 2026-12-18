class_name PopupDefs
extends RefCounted
## 弹字样式表：字号 / 寿命 / 颜色 / 副字色 / 固定坐标 / 相对锚点的上移像素，键与 `data/feedback_defs.gd` 的事件键一一对应
## （破甲受击词 `break_word` 的样式随单位损血阶梯变化，由 `data/unit_defs.gd` 的 `BreakDef` 提供）。
## 行为（层、锚点、通道、优先级、拍点）在 `FeedbackDefs`；调用统一走 `Simulation.emit_feedback()`。

class Style:
	extends RefCounted
	var size: float = 13.0
	var life: float = 0.8
	var color: Color = Palette.GOLD
	var sub_color: Color = Palette.GOLD
	var vy: float = -34.0
	## 固定屏幕坐标（NAN = 用锚点 / 调用方传入的坐标；账本层由 `FeedbackDefs.HUD_ANCHORS` 决定）。
	var x: float = NAN
	var y: float = NAN
	## 弹字相对锚点的上移像素。
	var y_offset: float = 0.0

	func _init(p_size: float, p_life: float, p_color: Color, p_sub_color: Color = Palette.GOLD, p_x: float = NAN, p_y: float = NAN, p_y_offset: float = 0.0) -> void:
		size = p_size
		life = p_life
		color = p_color
		sub_color = p_sub_color
		x = p_x
		y = p_y
		y_offset = p_y_offset


static var _styles: Dictionary[StringName, Style] = {}


static func styles() -> Dictionary[StringName, Style]:
	if _styles.is_empty():
		_styles = _build_styles()
	return _styles


static func style(key: StringName) -> Style:
	return styles().get(key)


static func _build_styles() -> Dictionary[StringName, Style]:
	var out: Dictionary[StringName, Style] = {}
	# —— 全局播报层（屏幕中上固定位，x 居中 320）——
	out[&"rage"] = Style.new(30.0, 1.0, Palette.RAGE_TEXT, Palette.GOLD_BRIGHT, NAN, 122.0)
	out[&"rage_end"] = Style.new(16.0, 0.7, Palette.RAGE_END, Palette.GOLD, NAN, 122.0)
	out[&"tier_up"] = Style.new(18.0, 0.95, Palette.TIER_UP, Palette.GOLD, NAN, 98.0)
	out[&"king_slay"] = Style.new(34.0, 1.5, Palette.GOLD, Palette.KING_SLAY_SUB, NAN, 126.0)
	# —— 目标层 ——
	out[&"kill_score"] = Style.new(13.0, 0.8, Palette.GOLD, Palette.GOLD, NAN, NAN, 10.0)
	out[&"kill_score_multi"] = Style.new(16.0, 0.8, Palette.GOLD, Palette.GOLD, NAN, NAN, 10.0)
	out[&"king_block"] = Style.new(16.0, 0.5, Palette.ALERT, Palette.LEDGER_LOSS)
	out[&"king_break"] = Style.new(22.0, 0.85, Palette.GOLD_BRIGHT, Palette.ALERT, NAN, NAN, 26.0)
	out[&"noble_kill"] = Style.new(16.0, 1.0, Palette.ALERT, Palette.GOLD_BRIGHT, NAN, NAN, 18.0)
	out[&"miss"] = Style.new(20.0, 1.05, Palette.ALERT, Palette.MISS_SUB)
	# —— 账本层（HUD 锚点由 FeedbackDefs.HUD_ANCHORS 决定）——
	out[&"ledger_hp_gain"] = Style.new(15.0, 1.0, Palette.HP_GAIN)
	out[&"ledger_hp_loss"] = Style.new(15.0, 1.0, Palette.LEDGER_LOSS)
	out[&"ledger_rage_gain"] = Style.new(12.0, 0.7, Palette.GOLD_BRIGHT)
	out[&"ledger_rage_loss"] = Style.new(12.0, 0.8, Palette.LEDGER_LOSS)
	out[&"ledger_combo_gain"] = Style.new(12.0, 0.7, Palette.GOLD_BRIGHT)
	out[&"ledger_combo_mult"] = Style.new(18.0, 0.9, Palette.GOLD)
	out[&"ledger_combo_break"] = Style.new(14.0, 0.9, Palette.LEDGER_LOSS)
	return out
