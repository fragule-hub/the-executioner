class_name FeedbackDefs
extends RefCounted
## 文字反馈事件表（唯一事实来源）：每个事件属于哪一层、什么语义角色、锚在哪、走哪个通道、优先级与拍点。
## 三层模型：目标层（结果贴目标）/ 账本层（资源变化贴 HUD）/ 全局播报层（阶段变化走中上单通道）。
## 视觉样式（字号/寿命/颜色/坐标）在 `data/popup_defs.gd`；词法拼接在 `core/feedback_text.gd`；
## 模拟层统一经 `Simulation.emit_feedback(event, ctx)` 发弹字。

enum Layer { TARGET, LEDGER, ANNOUNCE }
enum Role { SCORE, HIT_WORD, COST, DEFLECT, LEDGER_GAIN, LEDGER_LOSS, LEDGER_STATUS, ANNOUNCE, ANNOUNCE_MAJOR, HINT }

# —— 锚点 ——
## 击杀均位上方（目标层）。
const ANCHOR_KILL := &"kill"
## 目标上方 / 目标位置（目标层）。
const ANCHOR_TARGET := &"target"
## 右上连击区下方（账本层，HUD 坐标系）。
const ANCHOR_HUD_COMBO := &"hud_combo"
## 顶部血怒条右端下方（账本层，HUD 坐标系）。
const ANCHOR_HUD_RAGE := &"hud_rage"
## 左上生命区下方（账本层，HUD 坐标系）。
const ANCHOR_HUD_HP := &"hud_hp"
## 屏幕中上播报位（全局播报层）。
const ANCHOR_TOP := &"top"

# —— 固定名词表（词法唯一来源；`core/feedback_text.gd` 只负责拼接；显示时 `Loc.t`） ——
const LABEL_COMBO_KEY: StringName = &"feedback.combo"
const LABEL_RAGE_KEY: StringName = &"feedback.rage"
const LABEL_HP_KEY: StringName = &"feedback.hp"
const MISS_WORD_KEY: StringName = &"feedback.miss"
const STATUS_COMBO_BREAK_KEY: StringName = &"feedback.combo_break"
const STATUS_RAGE_EMPTY_KEY: StringName = &"feedback.rage_empty"

# —— 通道 ——
const CHANNEL_ANNOUNCE := &"announce"
const CHANNEL_TARGET := &"target"

# —— 拍点 ——
const BEAT_NOW := &""
const BEAT_KILL := &"kill"

## 账本层 HUD 锚点（HUD 坐标系：不随震屏位移，不夹世界安全区）。
const HUD_ANCHORS: Dictionary[StringName, Vector2] = {
	ANCHOR_HUD_HP: Vector2(71.0, 80.0),
	ANCHOR_HUD_RAGE: Vector2(446.0, 80.0),
	ANCHOR_HUD_COMBO: Vector2(560.0, 80.0),
}

## 目标层：同帧相近目标（x 间距小于 STAGGER_X 且 y 相近）后发弹字上移 STAGGER_Y。
const STAGGER_X := 40.0
const STAGGER_Y := 16.0
const STAGGER_Y_RANGE := 30.0
## 目标层 / 账本层同槽顶替：旧字淡出时长（秒）与旧字额外上移像素。
const REPLACE_FADE := 0.10
const REPLACE_RISE := 12.0
## 全局播报层单通道：被更高优先级顶替时旧字淡出时长；当前剩余不足该值时不排队直接丢弃。
const ANNOUNCE_REPLACE_FADE := 0.12
const ANNOUNCE_QUEUE_MIN_LEFT := 0.20


## 单个反馈事件的行为规格。`text_key` 为固定主字的文案 key（空 = 由调用方在 ctx 里给）。
class Spec:
	extends RefCounted
	var event: StringName = &""
	var layer: Layer = Layer.TARGET
	var role: Role = Role.SCORE
	var anchor: StringName = &""
	var channel: StringName = &""
	## 全局播报层优先级（数值越大越优先）。
	var priority: int = 0
	## 拍点：BEAT_NOW 即时；BEAT_KILL 走击杀三拍（延迟 `balance.kill_popup_delay`）。
	var beat: StringName = BEAT_NOW
	## 固定主字 key；空表示由 ctx.text 提供。
	var text_key: StringName = &""
	## 样式由单位定义（BreakDef）提供，不查 PopupDefs。
	var unit_styled: bool = false

	func _init(p_event: StringName, p_layer: Layer, p_role: Role, p_anchor: StringName,
			p_channel: StringName = &"", p_priority: int = 0, p_beat: StringName = BEAT_NOW,
			p_text_key: StringName = &"", p_unit_styled: bool = false) -> void:
		event = p_event
		layer = p_layer
		role = p_role
		anchor = p_anchor
		channel = p_channel
		priority = p_priority
		beat = p_beat
		text_key = p_text_key
		unit_styled = p_unit_styled


static var _specs: Dictionary[StringName, Spec] = {}


static func specs() -> Dictionary[StringName, Spec]:
	if _specs.is_empty():
		_specs = _build_specs()
	return _specs


static func spec(event: StringName) -> Spec:
	return specs().get(event)


static func _build_specs() -> Dictionary[StringName, Spec]:
	var out: Dictionary[StringName, Spec] = {}
	# —— 目标层：这一刀打在它身上发生了什么 ——
	out[&"kill_score"] = Spec.new(&"kill_score", Layer.TARGET, Role.SCORE, ANCHOR_KILL, CHANNEL_TARGET, 0, BEAT_KILL)
	out[&"kill_score_multi"] = Spec.new(&"kill_score_multi", Layer.TARGET, Role.SCORE, ANCHOR_KILL, CHANNEL_TARGET, 0, BEAT_KILL)
	out[&"break_word"] = Spec.new(&"break_word", Layer.TARGET, Role.HIT_WORD, ANCHOR_TARGET, CHANNEL_TARGET, 0, BEAT_NOW, "", true)
	out[&"king_block"] = Spec.new(&"king_block", Layer.TARGET, Role.DEFLECT, ANCHOR_TARGET, CHANNEL_TARGET)
	out[&"king_break"] = Spec.new(&"king_break", Layer.TARGET, Role.HIT_WORD, ANCHOR_TARGET, CHANNEL_TARGET)
	out[&"noble_kill"] = Spec.new(&"noble_kill", Layer.TARGET, Role.COST, ANCHOR_TARGET, CHANNEL_TARGET)
	out[&"ledger_hp_gain"] = Spec.new(&"ledger_hp_gain", Layer.LEDGER, Role.LEDGER_GAIN, ANCHOR_HUD_HP)
	out[&"ledger_hp_loss"] = Spec.new(&"ledger_hp_loss", Layer.LEDGER, Role.LEDGER_LOSS, ANCHOR_HUD_HP)
	out[&"miss"] = Spec.new(&"miss", Layer.TARGET, Role.COST, ANCHOR_TARGET, CHANNEL_TARGET, 0, BEAT_NOW, MISS_WORD_KEY)
	# —— 账本层：我的连击、怒气变了多少 ——
	out[&"ledger_rage_gain"] = Spec.new(&"ledger_rage_gain", Layer.LEDGER, Role.LEDGER_GAIN, ANCHOR_HUD_RAGE)
	out[&"ledger_rage_loss"] = Spec.new(&"ledger_rage_loss", Layer.LEDGER, Role.LEDGER_LOSS, ANCHOR_HUD_RAGE)
	out[&"ledger_combo_gain"] = Spec.new(&"ledger_combo_gain", Layer.LEDGER, Role.LEDGER_GAIN, ANCHOR_HUD_COMBO)
	out[&"ledger_combo_mult"] = Spec.new(&"ledger_combo_mult", Layer.LEDGER, Role.LEDGER_GAIN, ANCHOR_HUD_COMBO)
	out[&"ledger_combo_break"] = Spec.new(&"ledger_combo_break", Layer.LEDGER, Role.LEDGER_STATUS, ANCHOR_HUD_COMBO, &"", 0, BEAT_NOW, STATUS_COMBO_BREAK_KEY)
	# —— 全局播报层：战场阶段变化（中上单通道，按优先级互斥）——
	out[&"king_slay"] = Spec.new(&"king_slay", Layer.ANNOUNCE, Role.ANNOUNCE_MAJOR, ANCHOR_TOP, CHANNEL_ANNOUNCE, 100, BEAT_NOW, &"feedback.king_slay")
	out[&"rage"] = Spec.new(&"rage", Layer.ANNOUNCE, Role.ANNOUNCE_MAJOR, ANCHOR_TOP, CHANNEL_ANNOUNCE, 90, BEAT_NOW, &"feedback.rage_on")
	out[&"tier_up"] = Spec.new(&"tier_up", Layer.ANNOUNCE, Role.ANNOUNCE, ANCHOR_TOP, CHANNEL_ANNOUNCE, 60, BEAT_NOW, &"feedback.tier_up")
	out[&"rage_end"] = Spec.new(&"rage_end", Layer.ANNOUNCE, Role.ANNOUNCE, ANCHOR_TOP, CHANNEL_ANNOUNCE, 50, BEAT_NOW, &"feedback.rage_end")
	return out
