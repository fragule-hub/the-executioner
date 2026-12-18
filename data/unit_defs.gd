class_name UnitDefs
extends RefCounted
## 单位定义表（唯一来源）：5 种目标的生命、判定、得分、怒气、出生、受击/击杀反馈与视觉标记。
## 全局规则与手感（怒气系统、连击计分、生成节奏、时停/震屏/慢放、刀光等）在 `core/balance.gd`。
## 加一种单位：在这里加一个 `UnitDef` 并登记到 `_build_units()`；结算与视图按字段读取。

const NORMAL := &"normal"
const ARMORED := &"armored"
const CHAMPION := &"champion"
const NOBLE := &"noble"
const KING := &"king"


## 出生轨迹：横坐标与落点区间、向上初速区间（正值取负）、横向抖动、出生点离底边高度。
class SpawnDef:
	extends RefCounted
	var x_min: float = 0.0
	var x_max: float = 0.0
	var target_x_min: float = 0.0
	var target_x_max: float = 0.0
	var vy_min: float = 0.0
	var vy_max: float = 0.0
	var vx_jitter_min: float = 1.0
	var vx_jitter_max: float = 1.0
	var y_offset: float = 0.0
	## 初速是否乘档位速度倍率（普通犯人）。
	var scales_with_tier: bool = false
	## 是否随机左右翻转。
	var random_flip: bool = false


## 铠甲素材变体：判定半径 + 各受损档位素材表（普通铠甲 2 档，恶魔骑士 3 档）。
class ArmorVariant:
	extends RefCounted
	var radius: float = 24.0
	var states: Array[StringName] = []

	func _init(p_radius: float, p_states: Array[StringName]) -> void:
		radius = p_radius
		states = p_states


## 序列帧特效条目。
class FxSpec:
	extends RefCounted
	var kind: StringName
	var scale: float = 1.0
	var dur: float = 0.34
	var alpha: float = 1.0
	## 是否沿斩击方向旋转（否则不旋转）。
	var follow_dir: bool = false

	func _init(p_kind: StringName, p_scale: float, p_dur: float, p_alpha: float = 1.0, p_follow_dir: bool = false) -> void:
		kind = p_kind
		scale = p_scale
		dur = p_dur
		alpha = p_alpha
		follow_dir = p_follow_dir


## 扩散环条目（击杀 shockwave 等）：起始半径 / 最大半径 / 时长 / 颜色 / 线宽。
class RingSpec:
	extends RefCounted
	var radius_min: float = 10.0
	var radius_max: float = 60.0
	var dur: float = 0.34
	var color: Color = Palette.GOLD
	var width: float = 3.0

	func _init(p_radius_min: float, p_radius_max: float, p_dur: float, p_color: Color, p_width: float = 3.0) -> void:
		radius_min = p_radius_min
		radius_max = p_radius_max
		dur = p_dur
		color = p_color
		width = p_width


## 音效层条目：音量、音高倍率；可选「会心时专用音量 / 音高」。
class SfxSpec:
	extends RefCounted
	var name: StringName
	var vol: float = 1.0
	var pitch: float = 1.0
	## 会心时的音量（0 = 不区分）。
	var precise_vol: float = 0.0
	## 会心时音高是否再乘 `balance.precise_pitch_mul`。
	var precise_pitch: bool = false

	func _init(p_name: StringName, p_vol: float = 1.0, p_pitch: float = 1.0) -> void:
		name = p_name
		vol = p_vol
		pitch = p_pitch


## 脚下光环：半径 / 透明度各自呼吸。
class HaloDef:
	extends RefCounted
	var radius: float = 26.0
	var radius_amp: float = 0.0
	var radius_freq: float = 4.0
	var color: Color = Palette.WHITE
	var alpha_base: float = 0.1
	var alpha_amp: float = 0.0
	var alpha_freq: float = 4.0
	## 透明度呼吸是否带目标相位（同屏多个目标错开）。
	var use_phase: bool = true
	## 仅在目标恐慌时出现（国王血怒）。
	var panic_only: bool = false


## 头顶耐久格（铠甲 / 恶魔骑士）。
class HpBarDef:
	extends RefCounted
	var width: float = 6.0
	var gap: float = 2.0
	var y_offset: float = 8.0
	var alive_color: Color = Palette.STEEL_LIGHT
	var empty_color: Color = Palette.HP_BAR_EMPTY
	var back_color: Color = Palette.HP_BAR_BACK


## 视图标记：浮动幅度、光环、耐久格、贵族金冠、恐慌标记。
class VisualDef:
	extends RefCounted
	## 上下浮动幅度（px）与频率；0 = 不浮动（国王）。
	var bob_amp: float = 1.1
	var bob_freq: float = 6.0
	var halo: HaloDef = null
	var hp_bar: HpBarDef = null
	var crown_marker: bool = false
	var panic_mark: String = ""


## 受击击飞物理：所有可承受非致命命中的单位共用一套结构与算法（`core/knockback.gd` 的 `Knockback.apply`）。
## 横向推力（朝场外折减、靠左右边界衰减）+ 纵向冲量（向上挑更强）+ 固定上挑 + 滞空减重 + 速度上限。
class HitPhysDef:
	extends RefCounted
	## 命中后保留的原速度倍率（0–1）。
	var damp: float = 0.45
	## 横向推力基准（乘 `dir.x`）。
	var push: float = 85.0
	## 朝场外（远离中线）时横向推力的倍率。
	var outward_factor: float = 0.5
	## 左右边界危险区起算的内缩距离（px）：距边 `edge_offset` 内开始衰减横向推力。
	var edge_offset: float = 110.0
	## 边界衰减区宽度（px）。
	var edge_zone: float = 80.0
	## 贴边时横向推力的最低保留倍率。
	var edge_min_factor: float = 0.2
	## 向上斩击（`dir.y < 0`）的纵向冲量（乘 `|dir.y|`）。
	var up_impulse: float = 170.0
	## 平斩 / 向下斩击的纵向冲量（乘 `|dir.y|`，正值向下）。
	var down_impulse: float = 20.0
	## 每次受击附加的固定上挑速度（负值向上，恒生效）。
	var lift: float = -60.0
	## 受击后的滞空减重时长（秒，0 = 无）；期间重力乘 `float_gravity_scale`，可被再次命中刷新。
	var float_time: float = 0.0
	## 滞空期间的重力倍率。
	var float_gravity_scale: float = 0.5
	## 受击后速度上限（px/s），也是该单位后续每帧的速度上限。
	var speed_cap: float = 420.0


## 破甲阶段（铠甲 / 恶魔骑士）：非血怒且剩余生命 > 1 时命中的受击反馈与控场物理。
class BreakDef:
	extends RefCounted
	var hitstop: float = 0.028
	var shake: float = 1.6
	var hit_flash: float = 0.14
	var impact_scale: float = 1.15
	var impact_dur: float = 0.26
	var spark_count: float = 10.0
	var spark_colors: Array[Color] = []
	var sfx: SfxSpec = SfxSpec.new(&"clang")
	## 每损 1 点生命，受击音高上调的倍率增量。
	var pitch_step: float = 0.07
	## 受击词阶梯：ratio 达到 thresholds[i] 时取 texts[i]（阈值升序、首项 0；存文案 key，显示时 `Loc.t`）。
	var word_keys: Array[StringName] = []
	var word_thresholds: Array[float] = []
	var word_color_low: Color = Palette.HIT_WORD_LOW
	var word_color_high: Color = Palette.HIT_WORD_HIGH
	var word_size_base: float = 12.0
	var word_size_gain: float = 3.0
	var word_life: float = 0.45
	var word_y_offset: float = 14.0


## 国王：非血怒格挡（免伤、加速、击飞、扣怒）、血怒碎甲（向上弹跳 / 特效 / 出界惩罚）、恐慌、情绪计时与王冠滞空。
class KingDef:
	extends RefCounted
	var hit_flash: float = 0.22
	var speed_mult_step: float = 1.08
	var speed_mult_cap: float = 2.5
	var hit_rage_cost: float = 1.0
	var hitstop: float = 0.04
	var shake: float = 3.6
	var block_fx: Array[FxSpec] = []
	var block_sfx: Array[SfxSpec] = []
	var block_ring_radius: float = 18.0
	var block_ring_max_radius: float = 62.0
	var block_ring_dur: float = 0.34
	var block_ring_color: Color = Palette.GOLD
	var block_spark_count: float = 20.0
	var block_spark_colors: Array[Color] = []
	var block_word_key: StringName = &"unit.clang"
	var block_word_y_offset: float = 22.0
	var rage_mote_count: int = 6
	var panic_push_x: float = 70.0
	var panic_push_y: float = 30.0
	var mood_return: float = 0.9
	var mood_miss: float = 1.1
	var mood_noble: float = 1.6
	var crown_float_time: float = 0.45
	# —— 血怒碎甲（第一刀破甲，第二刀弑君） ——
	## 碎甲瞬间的受击白闪时长（秒）。
	var break_flash: float = 0.30
	var break_fx: Array[FxSpec] = []
	var break_sfx: Array[SfxSpec] = []
	var break_rings: Array[RingSpec] = []
	var break_spark_count: float = 30.0
	var break_spark_colors: Array[Color] = []
	var break_hitstop: float = 0.085
	var break_shake: float = 7.0
	var break_slowmo: float = 0.16
	var break_slowmo_scale: float = 0.45
	var break_white_flash: float = 0.30
	var break_word_key: StringName = &"unit.king_break"
	var break_word_y_offset: float = 26.0
	## 碎甲后国王的固定向上弹跳速度（px/s，正值表示大小）：按命中时 y 从 `break_bounce_top`（y=0）线性增到 `break_bounce_bottom`（y=H）。
	var break_bounce_top: float = 220.0
	var break_bounce_bottom: float = 520.0
	## 碎甲后国王出界回座时扣除的玩家生命（上限 3 心，扣满即吊死）。
	var break_exit_hp_cost: int = 3


## 一种单位的完整定义。
class UnitDef:
	extends RefCounted
	# —— 身份与规则 ——
	var key: StringName = &""
	var display_name: String = ""
	var max_hp: int = 1
	var radius: float = 16.0
	var score: int = 0
	## 斩杀时获得的怒气。
	var rage_on_kill: float = 0.0
	## 破甲（未斩杀）时获得的怒气；0 = 无破甲阶段。
	var rage_on_break: float = 0.0
	## 被斩杀时玩家扣的血（贵族 1，其余 0）。
	var hp_cost_on_kill: int = 0
	## 被斩杀时玩家回复的血（恶魔骑士 1，其余 0；结算不超过上限）。
	var hp_gain_on_kill: int = 0
	## 未血怒命中只格挡（国王）；血怒中首次命中碎甲、再次命中进入结局。
	var immune_until_rage: bool = false
	## 出界是否判 miss（贵族与国王不扣血）。
	var causes_miss: bool = true

	# —— 生成与动画 ——
	var spawn: SpawnDef = SpawnDef.new()
	## 随机素材表（普通犯人与贵族）。
	var sheets: Array[StringName] = []
	## 素材变体（铠甲与恶魔骑士）。
	var armor_variants: Array[ArmorVariant] = []
	var anim_fps: float = 0.0
	## 显示尺寸覆盖（0 = 用素材单帧原始尺寸）。
	var draw_size: float = 0.0
	## 出场震屏幅度（0 = 无）。
	var spawn_shake: float = 0.0

	# —— 击杀表现 ——
	var kill_fx: Array[FxSpec] = []
	var kill_blood_count: float = 0.0
	var kill_blood_colors: Array[Color] = []
	var kill_spark_count: float = 0.0
	var kill_spark_colors: Array[Color] = []
	## 会心时追加的火花数（普通犯人）。
	var kill_crit_spark_count: float = 0.0
	var kill_confetti: float = 0.0
	var kill_sfx: Array[SfxSpec] = []
	## 血怒中一刀斩杀破甲单位（铠甲 / 恶魔骑士）时的替代音效层（空 = 沿用 `kill_sfx`）。
	var rage_kill_sfx: Array[SfxSpec] = []
	## 击杀扩散环（恶魔骑士：金 + 赤红双层冲击环）。
	var kill_rings: Array[RingSpec] = []
	var kill_hitstop: float = 0.042
	var kill_shake: float = 2.4
	var kill_gib_life: float = 0.95
	## 击杀专属慢动作（贵族 80ms ×0.5）。
	var kill_slowmo: float = 0.0
	var kill_slowmo_scale: float = 0.5
	## 血怒中击杀是否追加微慢动作。
	var rage_kill_slowmo: bool = false
	## 击杀红闪与扣血红闪（贵族）。
	var kill_red_flash: float = 0.0
	var kill_red_flash_drain: float = 0.0
	## 弑君王冠 gib。
	var crown_gib: bool = false

	# —— 受击击飞物理（破甲与国王格挡共用同一套结构与解算）——
	var hit_phys: HitPhysDef = null

	# —— 阶段定义 ——
	var break_def: BreakDef = null
	var king: KingDef = null

	# —— 视觉标记 ——
	var visual: VisualDef = VisualDef.new()

	## 有破甲阶段：非血怒且剩余生命 > 1 时命中先破甲而不是斩杀。
	func has_break_stage() -> bool:
		return break_def != null


## 国王上场同批 3 个随从：x / targetX / vy。
const KING_WAVE: Array[Vector3] = [
	Vector3(110.0, 180.0, -560.0),
	Vector3(250.0, 320.0, -600.0),
	Vector3(390.0, 430.0, -550.0),
]

static var _units: Dictionary[StringName, UnitDef] = {}


static func units() -> Dictionary[StringName, UnitDef]:
	if _units.is_empty():
		_units = _build_units()
	return _units


static func unit(key: StringName) -> UnitDef:
	return units().get(key)


static func _build_units() -> Dictionary[StringName, UnitDef]:
	var out: Dictionary[StringName, UnitDef] = {}
	out[NORMAL] = _build_normal()
	out[ARMORED] = _build_armored()
	out[CHAMPION] = _build_champion()
	out[NOBLE] = _build_noble()
	out[KING] = _build_king()
	return out


static func _prisoner_spawn() -> SpawnDef:
	return _spawn(92.0, 492.0, 130.0, 490.0, 520.0, 610.0, 0.82, 1.14, 28.0, true, true)


## 生成轨迹工厂：横坐标与落点区间、向上初速区间、横向抖动、离底高度；`scales_with_tier` / `random_flip` 仅普通犯人开启。
static func _spawn(x_min: float, x_max: float, target_x_min: float, target_x_max: float,
		vy_min: float, vy_max: float, vx_jitter_min: float, vx_jitter_max: float, y_offset: float,
		scales_with_tier: bool = false, random_flip: bool = false) -> SpawnDef:
	var sp := SpawnDef.new()
	sp.x_min = x_min
	sp.x_max = x_max
	sp.target_x_min = target_x_min
	sp.target_x_max = target_x_max
	sp.vy_min = vy_min
	sp.vy_max = vy_max
	sp.vx_jitter_min = vx_jitter_min
	sp.vx_jitter_max = vx_jitter_max
	sp.y_offset = y_offset
	sp.scales_with_tier = scales_with_tier
	sp.random_flip = random_flip
	return sp


## 受击击飞物理工厂：只有各单位的差异项作参数，其余共用 `HitPhysDef` 默认值（平斩推力、向上 / 向下冲量等）。
static func _hit_phys(damp: float, lift: float, float_time: float, float_gravity_scale: float,
		push: float = 85.0, edge_offset: float = 110.0, edge_zone: float = 80.0, edge_min_factor: float = 0.2,
		speed_cap: float = 420.0) -> HitPhysDef:
	var phys := HitPhysDef.new()
	phys.damp = damp
	phys.push = push
	phys.edge_offset = edge_offset
	phys.edge_zone = edge_zone
	phys.edge_min_factor = edge_min_factor
	phys.lift = lift
	phys.float_time = float_time
	phys.float_gravity_scale = float_gravity_scale
	phys.speed_cap = speed_cap
	return phys


## 破甲阶段工厂：受击词阶梯 + 破甲火花；字号与寿命按单位区分（其余取 `BreakDef` 默认值）。
static func _armor_break_def(word_size_base: float, word_size_gain: float, word_life: float) -> BreakDef:
	var br := BreakDef.new()
	br.spark_colors = Palette.armor_hit_sparks()
	_break_words(br)
	br.word_size_base = word_size_base
	br.word_size_gain = word_size_gain
	br.word_life = word_life
	return br


## 头顶耐久格工厂：尺寸与空槽 / 底框颜色共用默认值，仅存活格颜色按单位区分。
static func _hp_bar(alive_color: Color = Palette.STEEL_LIGHT) -> HpBarDef:
	var bar := HpBarDef.new()
	bar.alive_color = alive_color
	return bar


## 脚下光环工厂：半径 / 透明度各自呼吸；`use_phase` 控制多目标错相，`panic_only` 仅国王血怒时显示。
static func _halo(radius: float, radius_amp: float, radius_freq: float, color: Color,
		alpha_base: float, alpha_amp: float, alpha_freq: float, use_phase: bool, panic_only: bool = false) -> HaloDef:
	var halo := HaloDef.new()
	halo.radius = radius
	halo.radius_amp = radius_amp
	halo.radius_freq = radius_freq
	halo.color = color
	halo.alpha_base = alpha_base
	halo.alpha_amp = alpha_amp
	halo.alpha_freq = alpha_freq
	halo.use_phase = use_phase
	halo.panic_only = panic_only
	return halo


static func _break_words(br: BreakDef) -> void:
	br.word_keys = [&"unit.clang", &"unit.crack", &"unit.crash"]
	br.word_thresholds = [0.0, 0.55, 0.99]


static func _build_normal() -> UnitDef:
	var d := UnitDef.new()
	d.key = NORMAL
	d.display_name = "Prisoner"
	d.max_hp = 1
	d.radius = 16.0
	d.score = 100
	d.rage_on_kill = 10.0
	d.spawn = _prisoner_spawn()
	d.sheets.assign(SpriteDefs.PRISONER_SHEETS)
	d.anim_fps = 7.0
	d.kill_fx = [
		FxSpec.new(&"splatter", 1.45, 0.30, 1.0, true),
		FxSpec.new(&"burst_red", 0.85, 0.34),
	]
	d.kill_blood_count = 14.0
	d.kill_blood_colors = Palette.blood_colors()
	d.kill_crit_spark_count = 5.0
	d.kill_spark_colors = Palette.crit_spark_colors()
	d.kill_sfx = [SfxSpec.new(&"hit", 1.0, 1.0)]
	d.kill_sfx[0].precise_vol = 1.08
	d.kill_hitstop = 0.042
	d.kill_shake = 2.4
	d.kill_gib_life = 0.95
	d.rage_kill_slowmo = true
	d.visual.halo = _halo(26.0, 0.0, 4.0, Palette.HALO_NORMAL, 0.09, 0.025, 4.0, true)
	return d


static func _build_armored() -> UnitDef:
	var d := UnitDef.new()
	d.key = ARMORED
	d.display_name = "Armored Prisoner"
	d.max_hp = 2
	d.radius = 24.0
	d.score = 200
	d.rage_on_kill = 15.0
	d.rage_on_break = 5.0
	d.spawn = _prisoner_spawn()
	d.armor_variants = [
		ArmorVariant.new(24.0, [&"armored_knight3_0", &"armored_knight3_1"]),
		ArmorVariant.new(20.0, [&"armored_knight2_0", &"armored_knight2_1"]),
	]
	d.anim_fps = 10.0
	d.kill_fx = [
		FxSpec.new(&"splatter", 1.6, 0.32, 1.0, true),
		FxSpec.new(&"burst_red", 1.15, 0.36),
		FxSpec.new(&"impact_white", 1.1, 0.26, 1.0, true),
	]
	d.kill_blood_count = 16.0
	d.kill_blood_colors = Palette.blood_armor_colors()
	d.kill_spark_count = 9.0
	d.kill_spark_colors = Palette.steel_spark_colors()
	d.kill_sfx = [SfxSpec.new(&"hit", 1.0, 1.0), SfxSpec.new(&"clang", 1.0, 1.0)]
	d.rage_kill_sfx = [
		SfxSpec.new(&"hit", 1.0, 0.82),
		SfxSpec.new(&"clang", 1.0, 0.68),
		SfxSpec.new(&"critical", 0.85, 1.12),
	]
	d.kill_hitstop = 0.046
	d.kill_shake = 3.2
	d.kill_gib_life = 0.95
	d.rage_kill_slowmo = true
	d.break_def = _armor_break_def(16.0, 0.0, 0.5)
	d.hit_phys = _hit_phys(0.45, -60.0, 0.0, 0.5)
	d.visual.hp_bar = _hp_bar()
	return d


static func _build_champion() -> UnitDef:
	var d := UnitDef.new()
	d.key = CHAMPION
	d.display_name = "Demon Knight"
	d.max_hp = 5
	d.radius = 27.0
	d.score = 400
	d.rage_on_kill = 25.0
	d.rage_on_break = 8.0
	d.hp_gain_on_kill = 1
	d.spawn = _prisoner_spawn()
	d.armor_variants = [
		ArmorVariant.new(27.0, [&"armored_knight4_0", &"armored_knight4_1", &"armored_knight4_2"]),
	]
	d.anim_fps = 10.0
	d.spawn_shake = 1.6
	d.kill_fx = [
		FxSpec.new(&"splatter", 1.9, 0.32, 1.0, true),
		FxSpec.new(&"burst_red", 1.45, 0.36),
		FxSpec.new(&"impact_white", 1.4, 0.26, 1.0, true),
	]
	d.kill_blood_count = 22.0
	d.kill_blood_colors = Palette.blood_armor_colors()
	d.kill_spark_count = 14.0
	d.kill_spark_colors = Palette.champion_spark_colors()
	d.kill_sfx = [SfxSpec.new(&"hit", 1.0, 0.92), SfxSpec.new(&"clang", 1.0, 0.84)]
	d.rage_kill_sfx = [
		SfxSpec.new(&"hit", 1.0, 0.74),
		SfxSpec.new(&"clang", 1.0, 0.56),
		SfxSpec.new(&"critical", 0.9, 1.02),
	]
	d.kill_rings = [
		RingSpec.new(14.0, 98.0, 0.36, Palette.GOLD_BRIGHT, 4.5),
		RingSpec.new(8.0, 64.0, 0.28, Palette.BLOOD_MID, 3.0),
	]
	d.kill_hitstop = 0.068
	d.kill_shake = 4.5
	d.kill_gib_life = 0.95
	d.kill_slowmo = 0.10
	d.kill_slowmo_scale = 0.55
	d.rage_kill_slowmo = true
	d.break_def = _armor_break_def(12.0, 3.0, 0.45)
	d.hit_phys = _hit_phys(0.32, -110.0, 0.6, 0.5)
	d.visual.hp_bar = _hp_bar(Palette.GOLD_BRIGHT)
	return d


static func _build_noble() -> UnitDef:
	var d := UnitDef.new()
	d.key = NOBLE
	d.display_name = "Noble"
	d.max_hp = 1
	d.radius = 20.0
	d.score = 0
	d.rage_on_kill = 12.0
	d.hp_cost_on_kill = 1
	d.causes_miss = false
	d.spawn = _spawn(130.0, 470.0, 170.0, 470.0, 460.0, 540.0, 0.8, 1.1, 32.0)
	d.sheets.assign(SpriteDefs.NOBLE_SHEETS)
	d.anim_fps = 6.0
	d.kill_fx = [
		FxSpec.new(&"burst_violet", 1.5, 0.42),
		FxSpec.new(&"impact_yellow", 0.9, 0.3),
	]
	d.kill_blood_count = 16.0
	d.kill_blood_colors = Palette.noble_blood_colors()
	d.kill_spark_count = 8.0
	d.kill_spark_colors = Palette.noble_spark_colors()
	d.kill_confetti = 12.0
	d.kill_sfx = [
		SfxSpec.new(&"noble", 1.0, 1.15),
		SfxSpec.new(&"clang", 0.45, 1.5),
		SfxSpec.new(&"hit", 0.9, 1.0),
	]
	d.kill_hitstop = 0.055
	d.kill_shake = 5.0
	d.kill_gib_life = 0.95
	d.kill_slowmo = 0.08
	d.kill_slowmo_scale = 0.5
	d.rage_kill_slowmo = true
	d.kill_red_flash = 0.5
	d.kill_red_flash_drain = 0.55
	d.visual.halo = _halo(26.0, 2.0, 5.0, Palette.HALO_NOBLE, 0.15, 0.05, 5.0, true)
	d.visual.crown_marker = true
	return d


static func _build_king() -> UnitDef:
	var d := UnitDef.new()
	d.key = KING
	d.display_name = "King"
	d.max_hp = 999
	d.radius = 34.0
	d.score = 0
	d.immune_until_rage = true
	d.causes_miss = false
	d.spawn = _spawn(520.0, 520.0, 330.0, 330.0, 575.0, 575.0, 1.0, 1.0, 34.0)
	d.sheets = [SpriteDefs.KING_SHEET]
	d.anim_fps = 0.0
	d.draw_size = 96.0
	d.spawn_shake = 2.0
	d.kill_fx = [
		FxSpec.new(&"burst_red", 2.6, 0.5),
		FxSpec.new(&"splatter", 2.0, 0.42, 1.0, true),
		FxSpec.new(&"impact_yellow", 2.0, 0.4),
	]
	d.kill_blood_count = 34.0
	d.kill_blood_colors = Palette.king_blood_colors()
	d.kill_spark_count = 20.0
	d.kill_spark_colors = Palette.king_spark_colors()
	d.kill_sfx = [SfxSpec.new(&"hit", 1.0, 0.72), SfxSpec.new(&"critical", 0.7, 0.8)]
	d.kill_hitstop = 0.13
	d.kill_shake = 9.0
	d.kill_gib_life = 1.5
	d.rage_kill_slowmo = false
	d.crown_gib = true
	# 受击击飞：横向推力小、靠近左右边界骤减（不易从两侧出界）；上挑与滞空减重使其更易被击向空中。
	d.hit_phys = _hit_phys(0.55, -140.0, 0.6, 0.45, 60.0, 130.0, 130.0, 0.05, 520.0)
	var kd := KingDef.new()
	kd.hit_flash = 0.22
	kd.speed_mult_step = 1.08
	kd.speed_mult_cap = 2.5
	kd.hit_rage_cost = 1.0
	kd.hitstop = 0.04
	kd.shake = 3.6
	kd.block_fx = [
		FxSpec.new(&"impact_yellow", 1.7, 0.34),
		FxSpec.new(&"impact_white", 1.05, 0.22, 0.85, true),
	]
	var hit_sfx := SfxSpec.new(&"hit", 0.75, 0.72)
	hit_sfx.precise_pitch = true
	kd.block_sfx = [SfxSpec.new(&"kingHit", 1.0, 0.8), hit_sfx]
	kd.block_ring_radius = 18.0
	kd.block_ring_max_radius = 62.0
	kd.block_ring_dur = 0.34
	kd.block_ring_color = Palette.GOLD
	kd.block_spark_count = 20.0
	kd.block_spark_colors = Palette.king_block_spark_colors()
	kd.block_word_key = &"unit.clang"
	kd.block_word_y_offset = 22.0
	kd.rage_mote_count = 6
	kd.panic_push_x = 70.0
	kd.panic_push_y = 30.0
	kd.mood_return = 0.9
	kd.mood_miss = 1.1
	kd.mood_noble = 1.6
	kd.crown_float_time = 0.45
	# 血怒碎甲：大号金白 + 赤红冲击、双扩散环、30 颗金白赤火花、白闪、震屏、停顿与短慢放
	kd.break_flash = 0.30
	kd.break_fx = [
		FxSpec.new(&"impact_white", 2.4, 0.30, 1.0, true),
		FxSpec.new(&"impact_yellow", 2.3, 0.38),
		FxSpec.new(&"burst_red", 1.9, 0.34, 0.9),
	]
	kd.break_sfx = [
		SfxSpec.new(&"clang", 0.95, 0.62),
		SfxSpec.new(&"kingHit", 1.0, 0.56),
		SfxSpec.new(&"critical", 0.9, 0.88),
	]
	kd.break_rings = [
		RingSpec.new(24.0, 152.0, 0.42, Palette.GOLD_BRIGHT, 5.0),
		RingSpec.new(10.0, 96.0, 0.30, Palette.ALERT, 3.5),
	]
	kd.break_spark_count = 30.0
	kd.break_spark_colors = Palette.king_break_spark_colors()
	kd.break_hitstop = 0.085
	kd.break_shake = 7.0
	kd.break_slowmo = 0.16
	kd.break_slowmo_scale = 0.45
	kd.break_white_flash = 0.30
	kd.break_word_key = &"unit.king_break"
	kd.break_word_y_offset = 26.0
	kd.break_bounce_top = 220.0
	kd.break_bounce_bottom = 520.0
	kd.break_exit_hp_cost = 3
	d.king = kd
	d.visual.halo = _halo(32.0, 3.0, 12.0, Palette.HALO_KING_PANIC, 0.18, 0.06, 16.0, false, true)
	d.visual.bob_amp = 0.0
	d.visual.panic_mark = "!!"
	return d
