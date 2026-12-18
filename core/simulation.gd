class_name Simulation
extends RefCounted
## 一局《刽子手》的全部规则与状态（对应原型 `game.js` + `main.js` 的 `G` 与 `update`）。
## 纯逻辑：不引用 Node、场景树、autoload、时钟、全局随机（随机经注入的 `Rng`）。
## 视图只读字段；输入经公开命令方法（start_run / start_stroke / move_stroke / …）进入。

enum State { MENU, INTRO, PLAYING, HANGING, GAMEOVER, ENDING }

## 命中候选项：目标 + 线段交点参数 t（用于同刀按先后排序）+ 命中点离圆心的归一化偏移（0 正中，1 边缘）。
class HitInfo:
	extends RefCounted
	var target: Target
	var t: float
	var offset: float

	func _init(p_target: Target, p_t: float, p_offset: float = 1.0) -> void:
		target = p_target
		t = p_t
		offset = p_offset


## 账本层累加桶：同锚点的资源变化在帧内求和，延迟到拍点（T0 / 击杀三拍）再发出一条。
class LedgerBeat:
	extends RefCounted
	var anchor: StringName = &""
	var delay: float = 0.0
	var combo_add: int = 0
	var combo_break: bool = false
	## > 0 表示跨过连击档位（用「连击 ×M」替换「连击 +K」）。
	var combo_mult: float = 0.0
	var rage_add: float = 0.0
	var rage_lost: float = 0.0
	## > 0 表示本刀实际回复的生命（不超过上限的部分）。
	var hp_add: int = 0


## 震屏速度上限 = shake_impulse_gain × 该系数（防止一刀多杀叠加出过度位移）。
const SHAKE_SPEED_CAP_FACTOR := 12.0

# —— 状态机与时间 ——
var state: State = State.MENU
var time: float = 0.0
var elapsed: float = 0.0
var hang_t: float = 0.0
var ending_t: float = 0.0
var gameover_t: float = 0.0
var menu_t: float = 0.0
## 走入转场计时（`State.INTRO`）。
var intro_t: float = 0.0
## 走入来源：`true` = 主界面开局（菜单文字淡出 / 看台国王从右侧滑入）；`false` = 结算或结局重开（不显示主界面文字；看台国王留在右下角就位）。
var intro_from_menu: bool = false
## HUD 入场剩余时长（`INTRO → PLAYING` 时置 `FlowDefs.HUD_REVEAL_TIME`，重开为 0 即直接显示）。
var hud_reveal_t: float = 0.0

# —— 玩家资源 ——
var hp: int = 3
var max_hp: int = 3
var score: int = 0
var combo: int = 0
var max_combo: int = 0
var kills: int = 0
var prisoners_killed: int = 0
var nobles_killed: int = 0
var rage: float = 0.0
var in_rage: bool = false
var rage_t: float = 0.0
var rage_tick: float = 0.0
## 本局处刑结束是否由「已碎甲国王出界回座扣血至 0」直接导致：结算屏左按钮据此显示「开始新游戏」而非「重新开始」。
var king_escape_death: bool = false

# —— 实体（视图只读） ——
var targets: Array[Target] = []
var gibs: Array[Gib] = []
var fx: Array[FxEffect] = []
var rings: Array[Ring] = []
var particles: Array[Particle] = []
var popups: Array[PopupText] = []
var flash_lines: Array[FlashLine] = []
var cut_flashes: Array[CutFlash] = []
var trail: Array[TrailPoint] = []
var king: Target = null
var king_phase: bool = false
var king_cooldown: float = 20.0
var king_warning: float = 0.0
## 国王预警锁定的出场 x（预警启动瞬间由国王生成定义决定；视图据此画底部大金光）。
var king_warn_x: float = 0.0
var king_mood: StringName = &"idle"
var king_mood_t: float = 0.0

# —— 生成与难度 ——
var spawn_timer: float = 0.9
var noble_timer: float = 12.0
## 贵族预警剩余秒（0 = 无；`noble_timer` 进入最后 `noble_warning_duration` 且场上无存活贵族时启动）。
var noble_warning: float = 0.0
## 贵族预警锁定的出场 x（启动瞬间抽签；到点在 x 处生成贵族）。
var noble_warn_x: float = 0.0
var armored_pending: bool = true
var tier: int = 0
var tier_timer: float = 0.0

# —— 手感与演出 ——
## 最近一次重击的幅度包络（缓慢衰减，供调试/断言）；实际位移由方向性弹簧给出。
var shake: float = 0.0
var shake_offset: Vector2 = Vector2.ZERO
var shake_vel: Vector2 = Vector2.ZERO
var hitstop: float = 0.0
var slowmo: float = 0.0
## 当前慢动作的倍率（普通慢放 / 血怒斩杀微慢放 / 贵族微慢放各自不同）。
var slowmo_scale_cur: float = 0.35
var red_flash: float = 0.0
var white_flash: float = 0.0
## 结局收尾金闪（0–0.6）。
var gold_flash: float = 0.0
## 处刑者姿态动画状态机（待机 / 起手 / 命中定格 / 收招；见 `ExecAnim`）。
var exec_anim: ExecAnim = ExecAnim.new()
var stroke: Stroke = null
var hint_t: float = 8.0
var tier_banner_t: float = 0.0
## 国王格挡后血怒条抖动剩余时间。
var rage_bar_t: float = 0.0
## 实际回复生命后的 HUD 回血强调：击杀拍延迟与剩余时长（秒；时长取 `ledger_hp_gain` 弹字寿命）。
var hp_gain_delay: float = 0.0
var hp_gain_t: float = 0.0
var _ending_gold_done: bool = false

# —— 杂项 ——
var next_id: int = 1
var last_slash_sound: float = -1.0
var autoplay: bool = false
var ai_timer: float = 0.0

# —— 依赖（数据与随机流） ——
var balance: BalanceConfig
var rule_rng: Rng
var visual_rng: Rng

var _sfx_queue: Array[SfxEvent] = []
var _shake_rng: RandomNumberGenerator = RandomNumberGenerator.new()
## 账本层帧内累加桶（每锚点一条，在 `update_visuals` 帧末按拍点结算；见 `flush_ledger`）。
var _ledger: Array[LedgerBeat] = []
## 全局播报层当前占用与最多 1 条排队。
var _announce_cur: PopupText = null
var _announce_queue_event: StringName = &""
var _announce_queue_ctx: Dictionary = {}
## 反馈帧号：每次 `update()` 结束时 +1，使「本帧输入结算 + 本帧 update」归为同一帧。
var _feedback_frame: int = 0
## 主界面待机刷怪计时（独立于战斗刷怪，不写 `elapsed / tier / spawn_timer`）。
var _menu_spawn_timer: float = FlowDefs.ATTRACT_FIRST_DELAY
## 走入期间脚步音已播的次数；国王落座笑声是否已触发。
var _intro_step_index: int = 0
var _intro_king_landed: bool = false


func _init(p_balance: BalanceConfig = null, rule_seed: int = 0, visual_seed: int = 0) -> void:
	balance = p_balance if p_balance != null else _load_default_balance()
	rule_rng = Rng.new(rule_seed)
	visual_rng = Rng.new(visual_seed if visual_seed != 0 else (rule_seed + 7919 if rule_seed != 0 else 0))
	_shake_rng.randomize()
	max_hp = balance.max_hp
	hp = max_hp
	slowmo_scale_cur = balance.slowmo_scale
	king_cooldown = balance.king_cooldown_initial
	king_warn_x = 0.0
	spawn_timer = balance.spawn_timer_initial
	noble_timer = balance.noble_timer_initial
	noble_warning = 0.0
	noble_warn_x = 0.0
	hint_t = balance.hint_time


static func _load_default_balance() -> BalanceConfig:
	var res: Resource = load("res://data/balance.tres")
	if res is BalanceConfig:
		return res as BalanceConfig
	return BalanceConfig.new()


## 固定随机种子（测试/调试用）：规则流与视觉流独立。
func set_seed(rule_seed: int, visual_seed: int = 0) -> void:
	rule_rng.set_seed(rule_seed)
	visual_rng.set_seed(visual_seed if visual_seed != 0 else (rule_seed + 7919 if rule_seed != 0 else 0))


## 取走并清空本帧产生的音效事件（`Game` 交给 `Audio`）。
func take_sfx() -> Array[SfxEvent]:
	var out: Array[SfxEvent] = _sfx_queue.duplicate()
	_sfx_queue.clear()
	return out


func _emit_sfx(name: StringName, vol_mul: float = 1.0, pitch_mul: float = 1.0) -> void:
	_sfx_queue.append(SfxEvent.new(name, vol_mul, pitch_mul))


## 连击热度 0–1（combo 5→30 线性），驱动刀光、粒子、震屏、时停与音高。
func combo_heat() -> float:
	return Rules.heat(combo, balance.heat_combo_start, balance.heat_combo_span)


## 连击音高倍率（每 combo_step 连 +1 半音，封顶 +12；`extra_semitones` 为多杀琶音额外半音）。
func _pitch_mul(extra_semitones: int = 0) -> float:
	var b: BalanceConfig = balance
	var semis: int = Rules.combo_semitones(combo, b.combo_step, b.combo_pitch_semitones_per_step, b.combo_pitch_cap_semitones, extra_semitones)
	return pow(2.0, float(semis) / 12.0)


## 触发慢动作（只有更长的慢动作会覆盖当前倍率）。
func _trigger_slowmo(dur: float, scale_v: float) -> void:
	if dur > slowmo:
		slowmo = dur
		slowmo_scale_cur = scale_v


## 追加一个刀光采样点：按速度决定宽度系数（fast）与拖尾寿命（ttl）。
func _trail_add(x: float, y: float, speed: float) -> void:
	var b: BalanceConfig = balance
	var tp := TrailPoint.new(x, y, time)
	tp.speed = speed
	tp.fast = clampf(speed / b.trail_speed_ref, 0.0, 1.0)
	tp.ttl = b.trail_lifetime * lerpf(b.trail_slow_ttl_scale, b.trail_fast_ttl_scale, tp.fast)
	trail.append(tp)


## 在目标身上沿斩击线生成一段白热切口高亮（T0 拍）。
func _cut_flash_for(t: Target, seg: Segment, delay: float = 0.0) -> void:
	var b: BalanceConfig = balance
	var dx: float = seg.x2 - seg.x1
	var dy: float = seg.y2 - seg.y1
	var len2: float = dx * dx + dy * dy
	if len2 < 0.0001:
		return
	var u: float = clampf(((t.x - seg.x1) * dx + (t.y - seg.y1) * dy) / len2, 0.0, 1.0)
	var px: float = seg.x1 + dx * u
	var py: float = seg.y1 + dy * u
	var ex: float = px - t.x
	var ey: float = py - t.y
	var rr: float = t.r + b.hit_radius_bonus
	var dist: float = sqrt(ex * ex + ey * ey)
	if dist >= rr:
		return
	var half: float = sqrt(rr * rr - dist * dist) + 1.5
	var inv: float = 1.0 / sqrt(len2)
	var nx: float = dx * inv
	var ny: float = dy * inv
	var c := CutFlash.new()
	c.x1 = px - nx * half
	c.y1 = py - ny * half
	c.x2 = px + nx * half
	c.y2 = py + ny * half
	c.life = b.cut_flash_life
	c.max_life = b.cut_flash_life
	c.delay = delay
	cut_flashes.append(c)


## 当前状态的小写键名：`menu / intro / playing / hanging / gameover / ending`。
func state_key() -> StringName:
	match state:
		State.MENU:
			return &"menu"
		State.INTRO:
			return &"intro"
		State.PLAYING:
			return &"playing"
		State.HANGING:
			return &"hanging"
		State.GAMEOVER:
			return &"gameover"
		State.ENDING:
			return &"ending"
	return &"menu"


## 当前 BGM 场景：menu / battle / rage / ending / none（走入期间沿用 menu，进入对局才切 battle）。
func mood() -> StringName:
	match state:
		State.MENU, State.INTRO:
			return &"menu"
		State.PLAYING:
			return &"rage" if in_rage else &"battle"
		State.ENDING:
			return &"ending"
	return &"none"


# ============================================================
# 开局与状态切换
# ============================================================

## 新开一局：重置全部局内状态（保留全局 `time`），播音效 `start`（对应 `freshRun` + `startRun`）。
func start_run() -> void:
	fresh_run()
	_emit_sfx(&"start")


## 重置局内数值与规则计时（开局 / 走入结束时用；不碰场上目标、特效与视觉演出）。
func _reset_stats() -> void:
	elapsed = 0.0
	max_hp = balance.max_hp
	hp = max_hp
	score = 0
	combo = 0
	max_combo = 0
	kills = 0
	prisoners_killed = 0
	nobles_killed = 0
	rage = 0.0
	in_rage = false
	rage_t = 0.0
	rage_tick = 0.0
	king_escape_death = false
	spawn_timer = balance.spawn_timer_initial
	noble_timer = balance.noble_timer_initial
	noble_warning = 0.0
	noble_warn_x = 0.0
	king_warn_x = 0.0
	armored_pending = true
	tier = 0
	tier_timer = 0.0
	hint_t = balance.hint_time


## 重置世界实体与演出（清场；目标、特效、弹字、震屏、姿态与流程计时全部归零）。
func _reset_world() -> void:
	targets.clear()
	gibs.clear()
	fx.clear()
	rings.clear()
	particles.clear()
	popups.clear()
	_reset_feedback_state()
	flash_lines.clear()
	cut_flashes.clear()
	trail.clear()
	king = null
	king_phase = false
	king_cooldown = balance.king_cooldown_initial
	king_warning = 0.0
	king_warn_x = 0.0
	noble_warning = 0.0
	noble_warn_x = 0.0
	king_mood = &"idle"
	king_mood_t = 0.0
	shake = 0.0
	shake_offset = Vector2.ZERO
	shake_vel = Vector2.ZERO
	hitstop = 0.0
	slowmo = 0.0
	slowmo_scale_cur = balance.slowmo_scale
	red_flash = 0.0
	white_flash = 0.0
	gold_flash = 0.0
	_ending_gold_done = false
	exec_anim.reset()
	rage_bar_t = 0.0
	hp_gain_delay = 0.0
	hp_gain_t = 0.0
	stroke = null
	hang_t = 0.0
	ending_t = 0.0
	gameover_t = 0.0
	menu_t = 0.0
	intro_t = 0.0
	intro_from_menu = false
	hud_reveal_t = 0.0
	tier_banner_t = 0.0
	next_id = 1
	last_slash_sound = -1.0
	ai_timer = 0.5
	_menu_spawn_timer = FlowDefs.ATTRACT_FIRST_DELAY
	_intro_step_index = 0
	_intro_king_landed = false


## 重置局内状态并进入 `playing`（对应原型 `freshRun`；重开 / 自动演示 / 调试用，不经走入）。
func fresh_run() -> void:
	var prev_time: float = time
	state = State.PLAYING
	_reset_world()
	_reset_stats()
	time = prev_time


## 进入主界面实景待机：清空世界并重置数值，随后只跑环境动画与待机抛掷。
func enter_menu() -> void:
	var prev_time: float = time
	state = State.MENU
	_reset_world()
	_reset_stats()
	time = prev_time


## 主界面 → 走入转场（仅 `MENU` 可调）：停止待机抛掷，已抛出的犯人继续飞行。
## 走入期间即可拖动斩击，因此在这里先清空数值，走入期间打出的分 / 连击 / 怒气直接带入对局。
func begin_from_menu() -> bool:
	if state != State.MENU:
		return false
	_reset_stats()
	state = State.INTRO
	intro_t = 0.0
	intro_from_menu = true
	_intro_step_index = 0
	_intro_king_landed = false
	_emit_sfx(&"tick", 0.8, 1.1)
	return true


## 结算 / 结局「重新开始」：清场重置后从两侧走入，再正式开始（与主界面开局同走入场动画，不显示主界面文字）。
func begin_restart_intro() -> bool:
	if state != State.GAMEOVER and state != State.ENDING:
		return false
	var prev_time: float = time
	_reset_world()
	_reset_stats()
	time = prev_time
	state = State.INTRO
	intro_t = 0.0
	_emit_sfx(&"tick", 0.8, 1.1)
	return true


## 走入结束 → 正式开局：保留走入期间已累计的数值与场上目标；未被拖动消耗的开局提示恢复满时长，HUD 入场、BGM 切战斗。
func _finish_intro() -> void:
	if hint_t > 1.0:
		hint_t = balance.hint_time
	state = State.PLAYING
	hud_reveal_t = FlowDefs.HUD_REVEAL_TIME
	_emit_sfx(&"start")


## 点击 / 空格 / 回车（对应原型 `handleAction`）。
func handle_action() -> void:
	match state:
		State.MENU:
			begin_from_menu()
		State.GAMEOVER:
			begin_restart_intro()
		State.ENDING:
			if ending_t > balance.ending_restart_delay:
				begin_restart_intro()
		State.HANGING:
			if hang_t > balance.hang_skip_delay:
				to_game_over()
		_:
			pass


## 吊死动画结束 → 结算（对应 `toGameOver`）。
func to_game_over() -> void:
	state = State.GAMEOVER
	gameover_t = 0.0


# ============================================================
# 主更新（对应原型 `update(dt)`）
# ============================================================

func update(dt: float) -> void:
	time += dt
	_advance_shake(dt)
	match state:
		State.PLAYING:
			if hitstop > 0.0:
				# 命中停顿只冻结玩法（刷怪、目标物理、怒气流逝），视觉时钟按 `hitstop_visual_scale` 慢走：
				# 轨迹、粒子、弹字仍缓慢推进，观感是画面凝滞一拍，而不是整帧卡死。
				# 击杀三拍的延迟按真实时间走，停顿结束后半身与弹字准时接上。
				hitstop = maxf(0.0, hitstop - dt)
				update_visuals(dt * balance.hitstop_visual_scale, dt)
			else:
				var sdt: float = dt
				if slowmo > 0.0:
					sdt *= slowmo_scale_cur
					slowmo -= dt
				update_playing(sdt)
				if autoplay:
					Autoplay.update(self, sdt)
				update_visuals(sdt, dt)
		State.HANGING:
			hang_t += dt
			update_visuals(dt)
			if hang_t > balance.hang_auto_gameover:
				to_game_over()
		State.ENDING:
			ending_t += dt
			var b: BalanceConfig = balance
			white_flash = maxf(0.0, white_flash - b.ending_white_flash_decay * dt)
			red_flash = maxf(0.0, red_flash - b.red_flash_decay * dt)
			# 收尾金闪：慢动作结束的那一刻补一次
			if not _ending_gold_done and ending_t >= b.ending_slowmo_time:
				_ending_gold_done = true
				gold_flash = maxf(gold_flash, b.ending_gold_flash)
			gold_flash = maxf(0.0, gold_flash - b.ending_gold_flash_decay * dt)
			var vdt: float = dt * balance.ending_slowmo_scale if ending_t < balance.ending_slowmo_time else dt
			update_visuals(vdt, dt)
		State.GAMEOVER:
			gameover_t += dt
			update_visuals(dt)
		State.MENU:
			menu_t += dt
			_update_attract_spawner(dt)
			_update_targets(dt, false)
			update_visuals(dt)
		State.INTRO:
			_update_intro(dt)
	_feedback_frame += 1


## 主界面待机刷怪：只抛普通 / 铠甲犯人，标记 `attract`；不写战斗计时与数值。
func _update_attract_spawner(dt: float) -> void:
	_menu_spawn_timer -= dt
	if _menu_spawn_timer > 0.0:
		return
	_menu_spawn_timer = rule_rng.rand(FlowDefs.ATTRACT_INTERVAL_MIN, FlowDefs.ATTRACT_INTERVAL_MAX)
	var alive_count: int = 0
	for t: Target in targets:
		if t.alive:
			alive_count += 1
	if alive_count >= FlowDefs.ATTRACT_MAX_ALIVE:
		return
	var kind: StringName = &"armored" if rule_rng.chance(FlowDefs.ATTRACT_ARMOR_CHANCE) else &"normal"
	var t: Target = spawn_prisoner(kind)
	t.attract = true


## 走入转场推进：脚步按 `FlowDefs` 时序触发；主界面开局时国王落座笑声按拍触发；目标无判罚物理；到时进入对局。
func _update_intro(dt: float) -> void:
	var prev: float = intro_t
	intro_t += dt
	while _intro_step_index < FlowDefs.INTRO_EXEC_STEPS:
		var step_t: float = FlowDefs.INTRO_EXEC_DELAY + float(_intro_step_index) * FlowDefs.INTRO_EXEC_STEP_INTERVAL
		if prev < step_t and intro_t >= step_t:
			_emit_sfx(&"tick", 0.10, 0.7)
			_intro_step_index += 1
		else:
			break
	if intro_from_menu:
		var land_t: float = FlowDefs.INTRO_KING_DELAY + FlowDefs.INTRO_KING_TIME
		if not _intro_king_landed and intro_t >= land_t:
			_intro_king_landed = true
			king_mood = &"laugh"
			king_mood_t = FlowDefs.KING_ARRIVE_LAUGH
			_emit_sfx(&"laugh", 0.8)
	_update_targets(dt, false)
	update_visuals(dt)
	if intro_t >= FlowDefs.INTRO_TOTAL:
		_finish_intro()


func update_playing(dt: float) -> void:
	elapsed += dt
	update_spawner(dt)
	if state != State.PLAYING:
		return
	update_targets(dt)
	if state != State.PLAYING:
		return
	update_rage(dt)
	if state != State.PLAYING:
		return
	update_king_mood(dt)


# ============================================================
# 连击与弹出文字
# ============================================================

## 当前连击对应的倍率（每 5 连 +0.5，封顶 4.0）。
func combo_multiplier(combo_value: int) -> float:
	return Rules.multiplier(combo_value, balance.combo_step, balance.combo_multiplier_step, balance.combo_multiplier_cap)


## 统一文字反馈入口：按事件表（`FeedbackDefs.spec`）决定层、锚点、通道与拍点，并按层做同槽顶替 / 单通道互斥。
## ctx 可含：`text` / `sub` / `x` / `y` / `y_offset` / `target` / `slot` / `size` / `color` / `life`。
func emit_feedback(event: StringName, ctx: Dictionary = {}) -> PopupText:
	var spec: FeedbackDefs.Spec = FeedbackDefs.spec(event)
	if spec == null:
		push_error("未知反馈事件：%s" % String(event))
		return null
	if spec.channel == FeedbackDefs.CHANNEL_ANNOUNCE:
		return _emit_announce(event, spec, ctx)
	var p: PopupText = _build_popup(event, spec, ctx)
	if p == null:
		return null
	if spec.layer == FeedbackDefs.Layer.TARGET:
		_place_target_popup(p)
	popups.append(p)
	return p


## 构造弹字（不裁决通道、不处理同槽）：样式取 `PopupDefs`（或单位样式），坐标按锚点解析。
func _build_popup(event: StringName, spec: FeedbackDefs.Spec, ctx: Dictionary) -> PopupText:
	var st: PopupDefs.Style = null if spec.unit_styled else PopupDefs.style(event)
	if st == null and not spec.unit_styled:
		push_error("弹字缺少样式：%s" % String(event))
		return null
	var p := PopupText.new()
	p.layer = spec.layer
	p.role = spec.role
	p.anchor = spec.anchor
	p.channel = spec.channel
	p.priority = spec.priority
	p.born_frame = _feedback_frame
	p.pop_time = balance.popup_pop_time
	p.text = String(ctx.get("text", Loc.t(spec.text_key)))
	p.sub = String(ctx.get("sub", ""))
	if st != null:
		p.color = st.color
		p.size = st.size
		p.life = st.life
		p.sub_color = st.sub_color
		p.vy = st.vy
	else:
		p.color = ctx.get("color", Palette.GOLD)
		p.size = float(ctx.get("size", 13.0))
		p.life = float(ctx.get("life", 0.8))
		p.sub_color = Palette.GOLD
		p.vy = -34.0
	p.max_life = p.life
	# 坐标：账本层用 HUD 锚点；其余优先样式固定坐标，再退回 ctx，再退回屏幕中上
	var px: float = float(ctx.get("x", NAN))
	var py: float = float(ctx.get("y", NAN))
	if FeedbackDefs.HUD_ANCHORS.has(spec.anchor):
		var hud: Vector2 = FeedbackDefs.HUD_ANCHORS[spec.anchor]
		px = hud.x
		py = hud.y
	elif st != null:
		if not is_nan(st.x):
			px = st.x
		elif is_nan(px):
			px = GameMath.W * 0.5
		if not is_nan(st.y):
			py = st.y
	var y_off: float = float(ctx.get("y_offset", st.y_offset if st != null else 0.0))
	if not is_nan(py):
		py -= y_off
	if spec.layer != FeedbackDefs.Layer.LEDGER:
		px = clampf(px, 46.0, GameMath.W - 46.0)
		py = clampf(py, 30.0, GameMath.H - 26.0)
	p.x = px
	p.y = py
	# 槽位：目标层按目标 id（或调用方显式 slot），击杀得分合并字用 kill_avg
	if ctx.has("slot"):
		p.slot = ctx["slot"]
	elif ctx.has("target") and ctx["target"] != null:
		var t: Target = ctx["target"] as Target
		p.slot = StringName("t:%d" % t.id)
	elif spec.layer == FeedbackDefs.Layer.TARGET:
		p.slot = &"kill_avg"
	if spec.beat == FeedbackDefs.BEAT_KILL:
		p.delay = balance.kill_popup_delay
	return p


## 目标层：同槽新字顶替旧字（旧字淡出并上移），同帧相近目标后发弹字上移错开。
func _place_target_popup(p: PopupText) -> void:
	if p.slot != &"":
		for old: PopupText in popups:
			if old == p or old.dismissed or old.layer != FeedbackDefs.Layer.TARGET:
				continue
			if old.slot == p.slot:
				old.dismiss(FeedbackDefs.REPLACE_FADE)
				old.vy = -FeedbackDefs.REPLACE_RISE / FeedbackDefs.REPLACE_FADE
	var stagger: int = 0
	for other: PopupText in popups:
		if other == p or other.dismissed or other.layer != FeedbackDefs.Layer.TARGET:
			continue
		if p.slot != &"" and other.slot == p.slot:
			continue
		if other.born_frame == p.born_frame and absf(other.x - p.x) < FeedbackDefs.STAGGER_X and absf(other.y - p.y) < FeedbackDefs.STAGGER_Y_RANGE:
			stagger += 1
	if stagger > 0:
		p.y -= FeedbackDefs.STAGGER_Y * float(stagger)


## 全局播报层单通道：同帧只留优先级最高的一条；跨帧新 ≥ 旧则顶替（旧字快速淡出），
## 否则旧字剩余 > 0.2s 时排队（最多 1 条），不足则丢弃。
func _emit_announce(event: StringName, spec: FeedbackDefs.Spec, ctx: Dictionary) -> PopupText:
	if _announce_cur != null and not popups.has(_announce_cur):
		_announce_cur = null
	if _announce_cur != null:
		if _announce_cur.born_frame == _feedback_frame:
			if spec.priority <= _announce_cur.priority:
				return null
			# 同帧出现更高优先级：低优先级那条直接作废
			popups.erase(_announce_cur)
			_announce_cur = null
		elif spec.priority >= _announce_cur.priority:
			_announce_cur.dismiss(FeedbackDefs.ANNOUNCE_REPLACE_FADE)
			_announce_cur = null
		elif _announce_cur.life > FeedbackDefs.ANNOUNCE_QUEUE_MIN_LEFT:
			if _announce_queue_event == &"" or spec.priority > FeedbackDefs.spec(_announce_queue_event).priority:
				_announce_queue_event = event
				_announce_queue_ctx = ctx.duplicate()
			return null
		else:
			return null
	var p: PopupText = _build_popup(event, spec, ctx)
	if p == null:
		return null
	popups.append(p)
	_announce_cur = p
	return p


## 播报通道结算：当前播报结束后，把排队中的一条（最多 1 条）发出。
func _update_announce_channel() -> void:
	if _announce_cur != null and not popups.has(_announce_cur):
		_announce_cur = null
	if _announce_cur != null or _announce_queue_event == &"":
		return
	var event: StringName = _announce_queue_event
	var queued: Dictionary = _announce_queue_ctx
	_announce_queue_event = &""
	_announce_queue_ctx = {}
	var spec: FeedbackDefs.Spec = FeedbackDefs.spec(event)
	var p: PopupText = _build_popup(event, spec, queued)
	if p == null:
		return
	popups.append(p)
	_announce_cur = p


## 清空文字反馈的运行时状态（开局 / 弑君清屏时调用）。
func _reset_feedback_state() -> void:
	_ledger.clear()
	_announce_cur = null
	_announce_queue_event = &""
	_announce_queue_ctx = {}


# —— 账本层：同帧同锚点求和，按拍点延迟结算 ——

func _ledger_beat(anchor: StringName, delay: float) -> LedgerBeat:
	for b: LedgerBeat in _ledger:
		if b.anchor == anchor:
			b.delay = minf(b.delay, delay)
			return b
	var nb := LedgerBeat.new()
	nb.anchor = anchor
	nb.delay = delay
	_ledger.append(nb)
	return nb


func _ledger_add_combo(delay: float, gain: int, milestone: float = 0.0) -> void:
	if gain <= 0 and milestone <= 0.0:
		return
	var b: LedgerBeat = _ledger_beat(FeedbackDefs.ANCHOR_HUD_COMBO, delay)
	b.combo_add += gain
	b.combo_mult = maxf(b.combo_mult, milestone)


func _ledger_add_rage(delay: float, gain: float) -> void:
	if gain <= 0.0:
		return
	_ledger_beat(FeedbackDefs.ANCHOR_HUD_RAGE, delay).rage_add += gain


func _ledger_lose_rage(delay: float, lost: float) -> void:
	if lost <= 0.0:
		return
	_ledger_beat(FeedbackDefs.ANCHOR_HUD_RAGE, delay).rage_lost += lost


func _ledger_combo_break(delay: float) -> void:
	_ledger_beat(FeedbackDefs.ANCHOR_HUD_COMBO, delay).combo_break = true


func _ledger_add_hp(delay: float, gain: int) -> void:
	if gain <= 0:
		return
	_ledger_beat(FeedbackDefs.ANCHOR_HUD_HP, delay).hp_add += gain


## 帧末结算账本层：递减拍点延迟，到点的每个锚点发一条（同锚点新字顶替旧字）。
## `rdt` 为真实帧时长（与击杀三拍同样不受时停/慢动作影响）；非 `playing` 直接清空。
func flush_ledger(rdt: float = 0.0) -> void:
	if _ledger.is_empty():
		return
	if state != State.PLAYING:
		_ledger.clear()
		return
	var i: int = 0
	while i < _ledger.size():
		var b: LedgerBeat = _ledger[i]
		b.delay -= rdt
		if b.delay > 0.0:
			i += 1
			continue
		_ledger.remove_at(i)
		_emit_ledger_beat(b)


func _emit_ledger_beat(b: LedgerBeat) -> void:
	if b.anchor == FeedbackDefs.ANCHOR_HUD_COMBO:
		if b.combo_break:
			_emit_ledger(&"ledger_combo_break", Loc.t(FeedbackDefs.STATUS_COMBO_BREAK_KEY))
		elif b.combo_mult > 0.0:
			_emit_ledger(&"ledger_combo_mult", FeedbackText.mult(Loc.t(FeedbackDefs.LABEL_COMBO_KEY), b.combo_mult))
		elif b.combo_add > 0:
			_emit_ledger(&"ledger_combo_gain", FeedbackText.gain(Loc.t(FeedbackDefs.LABEL_COMBO_KEY), b.combo_add))
	elif b.anchor == FeedbackDefs.ANCHOR_HUD_RAGE:
		if b.rage_lost > 0.0:
			_emit_ledger(&"ledger_rage_loss", FeedbackText.loss_num(Loc.t(FeedbackDefs.LABEL_RAGE_KEY), b.rage_lost))
		elif b.rage_add > 0.0:
			_emit_ledger(&"ledger_rage_gain", FeedbackText.gain_num(Loc.t(FeedbackDefs.LABEL_RAGE_KEY), b.rage_add))
	elif b.anchor == FeedbackDefs.ANCHOR_HUD_HP:
		if b.hp_add > 0:
			_emit_ledger(&"ledger_hp_gain", FeedbackText.gain(Loc.t(FeedbackDefs.LABEL_HP_KEY), b.hp_add))


func _emit_ledger(event: StringName, text: String) -> void:
	var spec: FeedbackDefs.Spec = FeedbackDefs.spec(event)
	var p: PopupText = _build_popup(event, spec, {"text": text})
	if p == null:
		return
	for old: PopupText in popups:
		if old == p or old.dismissed or old.layer != FeedbackDefs.Layer.LEDGER:
			continue
		if old.anchor == spec.anchor:
			old.dismiss(FeedbackDefs.REPLACE_FADE)
			old.vy = -FeedbackDefs.REPLACE_RISE / FeedbackDefs.REPLACE_FADE
	popups.append(p)


## 叠加震屏冲量：`n` 为峰值幅度，`dir` 为撞击方向（零向量取随机方向）。
## 冲量进入方向性弹簧（`shake_offset` / `shake_vel`），由 `_advance_shake` 回弹衰减。
func add_shake(n: float, dir: Vector2 = Vector2.ZERO) -> void:
	shake = maxf(shake, n)
	var d: Vector2 = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.from_angle(_shake_rng.randf() * TAU)
	shake_vel += d * n * balance.shake_impulse_gain
	var cap: float = balance.shake_impulse_gain * SHAKE_SPEED_CAP_FACTOR
	if shake_vel.length() > cap:
		shake_vel = shake_vel.normalized() * cap


## 弹簧阻尼积分（半隐式欧拉，小步长保持大步长下的稳定）：命中时沿冲量方向顶出再回弹。
func _advance_shake(dt: float) -> void:
	var b: BalanceConfig = balance
	shake = maxf(0.0, shake - b.shake_decay * dt)
	if dt <= 0.0:
		return
	var steps: int = clampi(int(ceilf(dt / 0.008)), 1, 16)
	var h: float = dt / float(steps)
	for i: int in range(steps):
		var acc: Vector2 = -b.shake_stiffness * shake_offset - b.shake_damping * shake_vel
		shake_vel += acc * h
		shake_offset += shake_vel * h
	if shake_offset.length_squared() < 0.0001 and shake_vel.length_squared() < 0.01:
		shake_offset = Vector2.ZERO
		shake_vel = Vector2.ZERO


func spawn_blood(x: float, y: float, dir: Vector2, count: int, colors: Array[Color], delay: float = 0.0) -> void:
	var base_angle: float = atan2(dir.y, dir.x)
	for i: int in range(count):
		var a: float = base_angle + visual_rng.rand(-0.95, 0.95)
		var sp: float = visual_rng.rand(50.0, 260.0)
		var p := Particle.new()
		p.x = x + visual_rng.rand(-5.0, 5.0)
		p.y = y + visual_rng.rand(-5.0, 5.0)
		p.vx = cos(a) * sp + visual_rng.rand(-40.0, 40.0)
		p.vy = sin(a) * sp + visual_rng.rand(-80.0, 30.0)
		p.life = visual_rng.rand(0.35, 0.8)
		p.max_life = 0.8
		p.size = visual_rng.rand_int(1, 3)
		p.color = colors[visual_rng.pick_index(colors.size())]
		p.gravity = 520.0
		p.drag = 0.99
		p.delay = delay
		particles.append(p)


func spawn_sparks(x: float, y: float, count: int, colors: Array[Color], delay: float = 0.0) -> void:
	for i: int in range(count):
		var a: float = visual_rng.rand(0.0, TAU)
		var sp: float = visual_rng.rand(50.0, 240.0)
		var p := Particle.new()
		p.x = x
		p.y = y
		p.vx = cos(a) * sp
		p.vy = sin(a) * sp - 30.0
		p.life = visual_rng.rand(0.18, 0.42)
		p.max_life = 0.42
		p.size = visual_rng.rand_int(1, 2)
		p.color = colors[visual_rng.pick_index(colors.size())]
		p.gravity = 260.0
		p.drag = 0.97
		p.delay = delay
		particles.append(p)


## 金色纸屑（贵族击杀）：慢速飘落的金/白/紫碎片。
func spawn_confetti(x: float, y: float, count: int, delay: float = 0.0) -> void:
	var colors: Array[Color] = Palette.confetti_colors()
	for i: int in range(count):
		var a: float = visual_rng.rand(-PI, 0.0)
		var sp: float = visual_rng.rand(40.0, 170.0)
		var p := Particle.new()
		p.x = x + visual_rng.rand(-8.0, 8.0)
		p.y = y + visual_rng.rand(-8.0, 8.0)
		p.vx = cos(a) * sp
		p.vy = sin(a) * sp - 30.0
		p.life = visual_rng.rand(0.45, 0.9)
		p.max_life = 0.9
		p.size = visual_rng.rand_int(1, 3)
		p.color = colors[visual_rng.pick_index(colors.size())]
		p.gravity = 120.0
		p.drag = 0.965
		p.delay = delay
		particles.append(p)


## 序列帧特效（splatter / burst_red / burst_violet / impact_white / impact_yellow）。
func spawn_fx(kind: StringName, x: float, y: float, rot: float = 0.0, scale: float = 1.0, dur: float = 0.34, alpha: float = 1.0, delay: float = 0.0) -> FxEffect:
	var f := FxEffect.new()
	f.kind = kind
	f.x = x
	f.y = y
	f.t = 0.0
	f.dur = dur
	f.rot = rot
	f.scale = scale
	f.alpha = alpha
	f.delay = delay
	fx.append(f)
	return f


# ============================================================
# 目标生成
# ============================================================

## 抛出犯人。`kind`: normal / armored / champion；`x_opt/target_x_opt/vy_opt` 传 NAN 表示随机（国王同批随从用固定值）。
func spawn_prisoner(kind: StringName = &"normal", x_opt: float = NAN, target_x_opt: float = NAN, vy_opt: float = NAN) -> Target:
	var def: UnitDefs.UnitDef = UnitDefs.unit(kind)
	if def == null:
		def = UnitDefs.unit(UnitDefs.NORMAL)
	return spawn_unit(def, x_opt, target_x_opt, vy_opt)


## 按单位定义生成目标：出生轨迹、生命、判定半径、素材与帧率统一由 `UnitDefs` 驱动。
func spawn_unit(def: UnitDefs.UnitDef, x_opt: float = NAN, target_x_opt: float = NAN, vy_opt: float = NAN) -> Target:
	var b: BalanceConfig = balance
	var sp: UnitDefs.SpawnDef = def.spawn
	var speed_mul: float = Rules.speed_multiplier(tier, b.tier_speed_growth) if sp.scales_with_tier else 1.0
	var x: float = x_opt if not is_nan(x_opt) else rule_rng.rand(sp.x_min, sp.x_max)
	var target_x: float = target_x_opt if not is_nan(target_x_opt) else rule_rng.rand(sp.target_x_min, sp.target_x_max)
	var base_vy: float = vy_opt if not is_nan(vy_opt) else -rule_rng.rand(sp.vy_min, sp.vy_max)
	var vy: float = base_vy * speed_mul
	var t_apex: float = absf(vy) / GameMath.GRAV
	var vx: float = ((target_x - x) / t_apex) * rule_rng.rand(sp.vx_jitter_min, sp.vx_jitter_max)
	var t := Target.new()
	t.id = next_id
	next_id += 1
	t.def = def
	t.x = x
	t.y = GameMath.H + sp.y_offset
	t.vx = vx
	t.vy = vy
	t.alive = true
	t.max_hp = def.max_hp
	t.hp = def.max_hp
	t.r = def.radius
	t.frame_index = 0
	t.anim_fps = def.anim_fps
	# 素材：铠甲 / 骑士按变体取受损档位；其余从素材表随机选一张
	if not def.armor_variants.is_empty():
		var vi: int = rule_rng.pick_index(def.armor_variants.size())
		var variant: UnitDefs.ArmorVariant = def.armor_variants[vi]
		t.variant_index = vi
		t.states.assign(variant.states)
		t.state_index = 0
		t.sheet = variant.states[0]
		t.r = variant.radius
	elif not def.sheets.is_empty():
		t.sheet = def.sheets[rule_rng.pick_index(def.sheets.size())]
	var meta: Vector3i = SpriteDefs.sheet_meta(t.sheet)
	t.sheet_w = meta.x
	t.sheet_h = meta.y
	t.sw = int(def.draw_size) if def.draw_size > 0.0 else meta.x
	t.sh = int(def.draw_size) if def.draw_size > 0.0 else meta.y
	t.frame_count = meta.z
	t.flip = rule_rng.chance(0.5) if sp.random_flip else false
	t.phase = rule_rng.rand(0.0, 5.0) if def.anim_fps > 0.0 else 0.0
	targets.append(t)
	if def.spawn_shake > 0.0:
		add_shake(def.spawn_shake)
	return t


## 抛出贵族（1 血、扣 1 HP 但 +1 连击 +12 怒 0 分）；`x_opt` 非 NAN 时在指定 x 出场（预警锁定）。
func spawn_noble(x_opt: float = NAN) -> Target:
	return spawn_unit(UnitDefs.unit(UnitDefs.NOBLE), x_opt)


## 国王上场：3 个随从（每个 35% 铠甲，走恶魔骑士稀有规则）+ 国王本体从右下抛出；`x_opt` 非 NAN 时在指定 x 出场。
func spawn_king(x_opt: float = NAN) -> void:
	var b: BalanceConfig = balance
	king_phase = true
	king_warning = 0.0
	king_mood = &"none"
	for entry: Vector3 in UnitDefs.KING_WAVE:
		var wave_kind: StringName = pick_armored_kind() if rule_rng.chance(b.king_phase_armor_chance) else &"normal"
		spawn_prisoner(wave_kind, entry.x, entry.y, entry.z)
	var k: Target = spawn_unit(UnitDefs.unit(UnitDefs.KING), x_opt)
	king = k
	spawn_timer = b.king_phase_spawn_timer_reset
	_emit_sfx(&"laugh")


## 国王回座：移除国王、重置冷却、角落国王大笑（不判 miss）。
## 若国王已碎甲后出界：回到王座的当场扣除玩家 `break_exit_hp_cost`（3）点生命（可能直接吊死）。
func king_return(silent: bool = false) -> void:
	if king == null:
		return
	var b: BalanceConfig = balance
	var k: Target = king
	var was_broken: bool = k.armor_broken
	k.alive = false
	king = null
	king_phase = false
	king_warning = 0.0
	king_warn_x = 0.0
	king_cooldown = rule_rng.rand(b.king_cooldown_return_min, b.king_cooldown_return_max)
	king_mood = &"laugh"
	king_mood_t = k.def.king.mood_return
	if not silent:
		spawn_sparks(566.0, 300.0, 8, Palette.king_return_spark_colors())
	if was_broken:
		_apply_king_escape_penalty()


## 碎甲后的国王出界回座：扣除玩家 3 点生命（账本层生命区 `HP -3`），归零则吊死。
func _apply_king_escape_penalty() -> void:
	if state != State.PLAYING:
		return
	var kd: UnitDefs.KingDef = UnitDefs.unit(UnitDefs.KING).king
	var cost: int = kd.break_exit_hp_cost
	hp = maxi(0, hp - cost)
	red_flash = maxf(red_flash, balance.red_flash_death)
	_emit_ledger(&"ledger_hp_loss", FeedbackText.loss(Loc.t(FeedbackDefs.LABEL_HP_KEY), cost))
	if hp <= 0:
		king_escape_death = true
		trigger_death()


# ============================================================
# 血怒
# ============================================================

## 进入血怒（怒气满 100）。
func enter_rage() -> void:
	if in_rage:
		return
	var b: BalanceConfig = balance
	in_rage = true
	rage = b.rage_max
	rage_t = 0.0
	rage_tick = b.rage_tick_initial
	_emit_sfx(&"rage", 0.9)
	_emit_sfx(&"critical", 0.6)
	add_shake(b.shake_rage)
	red_flash = maxf(red_flash, b.red_flash_rage)
	hitstop = maxf(hitstop, b.hitstop_rage)
	var king_on_field: bool = king != null and king.alive
	emit_feedback(&"rage")
	king_mood = &"watch"
	king_mood_t = 0.0
	spawn_fx(&"burst_red", GameMath.W * 0.5, GameMath.H * 0.5 + 12.0, 0.0, 3.2, 0.5, 0.8)
	if king_on_field:
		var kd: UnitDefs.KingDef = king.def.king
		king.panic = true
		king.frame_index = SpriteDefs.KING_FRAME_PANIC
		king.hit_flash = 0.2
		_trigger_slowmo(b.rage_panic_slowmo, b.slowmo_scale)
		king.vx += (-1.0 if king.x < GameMath.W * 0.5 else 1.0) * kd.panic_push_x
		king.vy -= kd.panic_push_y


## 结束血怒（怒气归零 / miss 静默结束）。
func end_rage(_reason: StringName = &"timeout", silent: bool = false) -> void:
	if not in_rage:
		return
	in_rage = false
	rage = 0.0
	rage_t = 0.0
	if king != null and king.alive:
		king.panic = false
		king.frame_index = SpriteDefs.KING_FRAME_IDLE_0
	if not silent:
		emit_feedback(&"rage_end")


func add_rage(n: float) -> void:
	var b: BalanceConfig = balance
	if in_rage:
		rage = minf(b.rage_max, rage + n)
		return
	rage += n
	if rage >= b.rage_max:
		rage = b.rage_max
		enter_rage()


## 扣怒（下限 0）；返回实际扣掉的怒气值。
func drain_rage(n: float) -> float:
	var before: float = rage
	rage = maxf(0.0, rage - n)
	return before - rage


# ============================================================
# 作弊（设置隐藏项「作弊模式」开启后由 1 / 2 触发；仅对局中）
# ============================================================

## 一键满怒：未血怒时直接进入血怒；已血怒则补满怒气。返回是否生效。
func cheat_fill_rage() -> bool:
	if state != State.PLAYING:
		return false
	add_rage(balance.rage_max)
	return true


## 回满生命：返回是否实际回血（满血不动作）。
func cheat_heal() -> bool:
	if state != State.PLAYING or hp >= max_hp:
		return false
	hp = max_hp
	return true


## 怒气衰减：非血怒 1.0/s；血怒 D(t) = 8×(1+0.15t)/s，并触发越来越快的滴答音。
func update_rage(dt: float) -> void:
	var b: BalanceConfig = balance
	if not in_rage:
		if rage > 0.0:
			rage = maxf(0.0, rage - b.rage_idle_decay * dt)
		return
	rage_t += dt
	var decay: float = Rules.rage_decay_rate(rage_t, b.rage_decay_base, b.rage_decay_growth)
	rage -= decay * dt
	rage_tick -= dt
	if rage_tick <= 0.0:
		_emit_sfx(&"tick")
		rage_tick = Rules.rage_tick_interval(decay, b.rage_tick_numerator, b.rage_tick_min, b.rage_tick_max)
	if rage <= 0.0:
		rage = 0.0
		end_rage(&"timeout")


# ============================================================
# 划痕与命中结算
# ============================================================

## 按下开始一笔划痕（对应 `startStroke`）：记录起点、刀光首点、起手音与出刃闪。
func start_stroke(x: float, y: float) -> void:
	if state != State.PLAYING and state != State.INTRO:
		return
	var b: BalanceConfig = balance
	var s := Stroke.new()
	s.id = next_id
	next_id += 1
	s.last_x = x
	s.last_y = y
	s.last_t = time
	stroke = s
	exec_anim.on_activity()
	_trail_add(x, y, 0.0)
	# 出刃闪：按下瞬间的小白环
	rings.append(Ring.new(x, y, 2.0, b.blade_flash_radius, b.blade_flash_life, Palette.WARM_WHITE, 2.0))
	if time - last_slash_sound > b.slash_sound_stroke_gap:
		_emit_sfx(&"slash", 0.75, 0.9)
		last_slash_sound = time


## 玩家第一次拖动鼠标：开局操作提示开始淡出（沿用 `hint_t` 最后 1 秒的淡出曲线，约 1 秒隐去）。
func dismiss_hint() -> void:
	if hint_t > 1.0:
		hint_t = 1.0


## 拖动采样点（对应 `moveStroke`）：按步长节流、维护命中锁、记录刀光速度并结算线段。
func move_stroke(x: float, y: float) -> void:
	if (state != State.PLAYING and state != State.INTRO) or stroke == null:
		return
	dismiss_hint()
	# 任何拖动事件都算「鼠标在动」：刷新收招计时，停稳超时则由姿态状态机自行收招
	exec_anim.on_activity()
	var s: Stroke = stroke
	var b: BalanceConfig = balance
	var dx: float = x - s.last_x
	var dy: float = y - s.last_y
	var length: float = sqrt(dx * dx + dy * dy)
	if length < b.stroke_min_step:
		return
	# 同一笔里“离开再进入”即可再次命中：笔尖上一采样点离开判定圈（r + 14）时解除命中锁。
	if not s.hits.is_empty():
		var ids: Array = s.hits.keys()
		for id_v: Variant in ids:
			var id: int = int(id_v)
			var t: Target = _find_target(id)
			if t == null or not t.alive:
				s.hits.erase(id)
			else:
				var ddx: float = s.last_x - t.x
				var ddy: float = s.last_y - t.y
				if sqrt(ddx * ddx + ddy * ddy) > t.r + b.hit_lock_release_margin:
					s.hits.erase(id)
	var dt_ev: float = clampf(time - s.last_t, 0.008, 0.05)
	var speed: float = length / dt_ev
	var fast: float = clampf(speed / b.trail_speed_ref, 0.0, 1.0)
	_trail_add(x, y, speed)
	# 首次有效移动：按速度映射音高/音量的挥砍声
	if not s.moved_sound and length >= b.slash_speed_sound_min_step:
		s.moved_sound = true
		_emit_sfx(&"slash", lerpf(b.slash_speed_vol_min, b.slash_speed_vol_max, fast), lerpf(b.slash_speed_pitch_min, b.slash_speed_pitch_max, fast))
	s.last_t = time
	if length >= b.stroke_min_segment:
		var dir: Vector2 = Vector2(dx / length, dy / length)
		process_slash_segment(s.last_x, s.last_y, x, y, s, dir)
		# 结算可能把本局带到结局/吊死并清空 stroke：此时本笔不再续写
		if (state != State.PLAYING and state != State.INTRO) or stroke != s:
			return
	s.last_x = x
	s.last_y = y


## 松开或失焦结束一笔：空挥给更轻更闷的收刀音（有命中则略亮）。
func end_stroke() -> void:
	if stroke == null:
		return
	exec_anim.on_stop()
	var had_hit: bool = not stroke.hits.is_empty()
	stroke = null
	if had_hit:
		_emit_sfx(&"slash", 0.5, 1.02)
	else:
		_emit_sfx(&"slash", 0.4, 0.8)


func _find_target(id: int) -> Target:
	for t: Target in targets:
		if t.id == id:
			return t
	return null


## 一段划痕对所有存活目标做线段 vs 圆判定，命中按交点先后排序后统一结算。
## 同时记录命中点离圆心的归一化偏移（0 正中 → 会心）。
func process_slash_segment(x1: float, y1: float, x2: float, y2: float, p_stroke: Stroke, dir: Vector2) -> void:
	if state != State.PLAYING and state != State.INTRO:
		return
	var b: BalanceConfig = balance
	var abx: float = x2 - x1
	var aby: float = y2 - y1
	var ab2: float = abx * abx + aby * aby
	var hits: Array[HitInfo] = []
	for t: Target in targets:
		if not t.alive or p_stroke.hits.has(t.id):
			continue
		var hit_r: float = t.r + b.hit_radius_bonus
		var hit_t: float = GameMath.seg_circle(x1, y1, x2, y2, t.x, t.y, hit_r)
		if hit_t >= 0.0:
			p_stroke.hits[t.id] = true
			var offset: float = 1.0
			if ab2 > 0.000001:
				var u: float = clampf(((t.x - x1) * abx + (t.y - y1) * aby) / ab2, 0.0, 1.0)
				var qx: float = x1 + abx * u
				var qy: float = y1 + aby * u
				offset = sqrt((t.x - qx) * (t.x - qx) + (t.y - qy) * (t.y - qy)) / maxf(1.0, hit_r)
			hits.append(HitInfo.new(t, hit_t, offset))
	if hits.is_empty():
		return
	hits.sort_custom(func(a: HitInfo, b_info: HitInfo) -> bool: return a.t < b_info.t)
	flash_lines.append(FlashLine.new(x1, y1, x2, y2, b.flash_line_life))
	resolve_hits(hits, dir, Segment.new(x1, y1, x2, y2))


## 破甲（未斩杀）受击：HP-1、换受损档位帧、击飞、+1 连击 +怒气。
## 恶魔骑士五格：受击词（铛/裂/崩）、音高与叠色随损血档位递增；阶梯在 `t.def.break_def`，击飞物理在 `t.def.hit_phys`（与国王格挡共用 `Knockback.apply`）。
func armor_non_lethal_hit(t: Target, dir: Vector2, precision: float = 1.0, seg: Segment = null) -> void:
	var b: BalanceConfig = balance
	var br: UnitDefs.BreakDef = t.def.break_def
	var phys: UnitDefs.HitPhysDef = t.def.hit_phys
	t.hp -= 1
	t.hit_flash = br.hit_flash
	var dmg: int = t.max_hp - t.hp
	var n_st: int = t.states.size()
	var st: int = Rules.armor_state_index(dmg, t.max_hp, n_st)
	t.state_index = st
	t.sheet = t.states[st]
	t.frame_index = 0
	var precise: bool = precision <= b.precise_hit_ratio
	# 控场式击飞：大幅阻尼 + 边界抑制的横向推力 + 向上挑收益最高
	var nv: Vector2 = Knockback.apply(t.vx, t.vy, dir, phys, t.x)
	t.vx = nv.x
	t.vy = nv.y
	if phys != null and phys.float_time > 0.0:
		t.float_t = phys.float_time
	# 受击词 / 叠色 / 字号随损血比例递增（银 → 橙红，音高逐级爬升）
	var ratio: float = clampf(float(dmg - 1) / float(maxi(1, t.max_hp - 2)), 0.0, 1.0)
	var word_key: StringName = br.word_keys[0]
	for i: int in range(br.word_thresholds.size()):
		if ratio >= br.word_thresholds[i]:
			word_key = br.word_keys[mini(i, br.word_keys.size() - 1)]
	var word: String = Loc.t(word_key)
	var pcol: Color = br.word_color_low.lerp(br.word_color_high, ratio)
	var psize: float = br.word_size_base + br.word_size_gain * ratio
	var pitch: float = (1.0 + br.pitch_step * float(dmg - 1)) * (b.precise_pitch_mul if precise else 1.0)
	_emit_sfx(br.sfx.name, br.sfx.vol, pitch * br.sfx.pitch)
	spawn_fx(&"impact_white", t.x, t.y, atan2(dir.y, dir.x), br.impact_scale, br.impact_dur)
	spawn_sparks(t.x, t.y, roundi(br.spark_count * (b.precise_spark_mult if precise else 1.0)), br.spark_colors)
	if seg != null:
		_cut_flash_for(t, seg)
	add_shake(br.shake, dir)
	hitstop = maxf(hitstop, br.hitstop)
	emit_feedback(&"break_word", {
		"text": word, "x": t.x, "y": t.y - float(t.sh) * 0.5, "y_offset": br.word_y_offset,
		"size": psize, "color": pcol, "life": br.word_life, "target": t})


## 逐层播放音效表：`pitch_mul` 为统一音高倍率；会心时按条目 `precise_pitch` 再乘 `balance.precise_pitch_mul`。
func _emit_sfx_specs(specs: Array[UnitDefs.SfxSpec], pitch_mul: float, precise: bool) -> void:
	for spec: UnitDefs.SfxSpec in specs:
		var pitch_m: float = pitch_mul * spec.pitch * (balance.precise_pitch_mul if (precise and spec.precise_pitch) else 1.0)
		_emit_sfx(spec.name, spec.vol, pitch_m)


## 按特效表在 `(x, y)` 生成序列帧特效；`follow_dir` 的条目沿斩击方向旋转。
func _spawn_fx_specs(specs: Array[UnitDefs.FxSpec], x: float, y: float, ang: float, delay: float = 0.0) -> void:
	for spec: UnitDefs.FxSpec in specs:
		spawn_fx(spec.kind, x, y, ang if spec.follow_dir else 0.0, spec.scale, spec.dur, spec.alpha, delay)


## 按扩散环表在 `(x, y)` 生成扩散环。
func _spawn_rings(specs: Array[UnitDefs.RingSpec], x: float, y: float, delay: float = 0.0) -> void:
	for rs: UnitDefs.RingSpec in specs:
		rings.append(Ring.new(x, y, rs.radius_min, rs.radius_max, rs.dur, rs.color, rs.width, delay))


## 血怒中首次命中国王：碎甲（不致死），并给予固定向上弹跳——越靠下弹得越高，保证国王留在屏幕上方便接第二刀。
## 碎甲瞬间出大号金白 / 赤红冲击、双扩散环、30 颗火花、白闪、震屏、停顿与短慢放，目标层弹「碎甲!」。
func king_armor_break(t: Target, dir: Vector2, precision: float = 1.0, seg: Segment = null) -> void:
	var b: BalanceConfig = balance
	var kd: UnitDefs.KingDef = t.def.king
	t.armor_broken = true
	t.king_hits += 1
	t.hit_flash = kd.break_flash
	# 固定向上弹跳：vx 清零，vy 按命中时 y 从顶部到底部线性增大（越往下力越大）；不带滞空减重
	t.vx = 0.0
	var y_ratio: float = clampf(t.y / GameMath.H, 0.0, 1.0)
	t.vy = -lerpf(kd.break_bounce_top, kd.break_bounce_bottom, y_ratio)
	t.float_t = 0.0
	var ang: float = atan2(dir.y, dir.x)
	var precise: bool = precision <= b.precise_hit_ratio
	_emit_sfx_specs(kd.break_sfx, 1.0, precise)
	_spawn_fx_specs(kd.break_fx, t.x, t.y, ang)
	if seg != null:
		_cut_flash_for(t, seg)
	_spawn_rings(kd.break_rings, t.x, t.y)
	spawn_sparks(t.x, t.y, roundi(kd.break_spark_count * (b.precise_spark_mult if precise else 1.0)), kd.break_spark_colors)
	add_shake(kd.break_shake, dir)
	hitstop = maxf(hitstop, kd.break_hitstop)
	_trigger_slowmo(kd.break_slowmo, kd.break_slowmo_scale)
	white_flash = maxf(white_flash, kd.break_white_flash)
	emit_feedback(&"king_break", {
		"text": Loc.t(kd.break_word_key), "x": t.x, "y": t.y - float(t.sh) * 0.5,
		"y_offset": kd.break_word_y_offset, "target": t})


## 非血怒命中国王：免伤、加速、击飞、掉怒、格挡特效（怒气粒子从血怒条飞向国王、怒气条抖动）。
## 击飞与破甲共用 `t.def.hit_phys` + `Knockback.apply`（横向小推力 + 边界骤减，向上挑与滞空减重）。
func king_non_lethal_hit(t: Target, dir: Vector2, precision: float = 1.0, seg: Segment = null) -> void:
	var b: BalanceConfig = balance
	var kd: UnitDefs.KingDef = t.def.king
	var phys: UnitDefs.HitPhysDef = t.def.hit_phys
	t.hit_flash = kd.hit_flash
	t.king_hits += 1
	var before: float = t.speed_mult
	t.speed_mult = minf(kd.speed_mult_cap, t.speed_mult * kd.speed_mult_step)
	if before < kd.speed_mult_cap:
		t.vx *= kd.speed_mult_step
		t.vy *= kd.speed_mult_step
	var nv: Vector2 = Knockback.apply(t.vx, t.vy, dir, phys, t.x)
	t.vx = nv.x
	t.vy = nv.y
	if phys != null and phys.float_time > 0.0:
		t.float_t = phys.float_time
	var ang: float = atan2(dir.y, dir.x)
	var precise: bool = precision <= b.precise_hit_ratio
	# 低频冲击叠层 + 命中音
	_emit_sfx_specs(kd.block_sfx, 1.0, precise)
	_spawn_fx_specs(kd.block_fx, t.x, t.y, ang)
	if seg != null:
		_cut_flash_for(t, seg)
	rings.append(Ring.new(t.x, t.y, kd.block_ring_radius, kd.block_ring_max_radius, kd.block_ring_dur, kd.block_ring_color, 4.0))
	spawn_sparks(t.x, t.y, roundi(kd.block_spark_count * (b.precise_spark_mult if precise else 1.0)), kd.block_spark_colors)
	add_shake(kd.shake, dir)
	hitstop = maxf(hitstop, kd.hitstop)
	var lost: float = drain_rage(kd.hit_rage_cost)
	if lost > 0.0:
		# 怒气从血怒条飞向国王 + 血怒条抖一下；扣怒数值进账本层
		_spawn_rage_motes(t, kd.rage_mote_count)
		rage_bar_t = maxf(rage_bar_t, b.rage_bar_shake_time)
		_ledger_lose_rage(0.0, lost)
	emit_feedback(&"king_block", {
		"text": Loc.t(kd.block_word_key), "x": t.x, "y": t.y - float(t.sh) * 0.5,
		"y_offset": kd.block_word_y_offset, "sub": "" if lost > 0.0 else Loc.t(FeedbackDefs.STATUS_RAGE_EMPTY_KEY), "target": t})


## 国王格挡时怒气被“夺走”：从血怒条飞向国王的追踪粒子。
func _spawn_rage_motes(t: Target, count: int) -> void:
	var b: BalanceConfig = balance
	var frac: float = clampf(rage / b.rage_max, 0.0, 1.0)
	var colors: Array[Color] = Palette.rage_mote_colors()
	# 血怒条在 HUD 中的槽位：x 234 起、内宽 156，y ≈ 23
	for i: int in range(count):
		var p := Particle.new()
		p.x = 237.0 + 156.0 * frac * visual_rng.rand(0.15, 1.0)
		p.y = 23.0 + visual_rng.rand(-2.0, 2.0)
		p.vx = visual_rng.rand(-24.0, 24.0)
		p.vy = visual_rng.rand(-70.0, -24.0)
		p.life = visual_rng.rand(0.32, 0.5)
		p.max_life = 0.5
		p.size = visual_rng.rand_int(2, 3)
		p.color = colors[visual_rng.pick_index(colors.size())]
		p.gravity = 0.0
		p.drag = 1.0
		p.homing = Vector2(t.x, t.y)
		p.homing_gain = 26.0
		particles.append(p)


## 实际回复生命的回血反馈：击杀点扩散薄荷绿环 + 12 颗追踪光点飞向生命区（与账本层 `HP +1` 同拍点出现）。
func _spawn_heal_fx(source_x: float, source_y: float, delay: float) -> void:
	rings.append(Ring.new(source_x, source_y, 12.0, 58.0, 0.34, Palette.HP_GAIN, 3.0, delay))
	var colors: Array[Color] = Palette.heal_mote_colors()
	var anchor: Vector2 = FeedbackDefs.HUD_ANCHORS.get(FeedbackDefs.ANCHOR_HUD_HP, Vector2(71.0, 80.0))
	for i: int in range(12):
		var p := Particle.new()
		p.x = source_x + visual_rng.rand(-12.0, 12.0)
		p.y = source_y + visual_rng.rand(-12.0, 12.0)
		p.vx = visual_rng.rand(-60.0, 60.0)
		p.vy = visual_rng.rand(-90.0, -20.0)
		p.life = visual_rng.rand(0.55, 0.72)
		p.max_life = 0.72
		p.size = visual_rng.rand_int(2, 3)
		p.color = colors[visual_rng.pick_index(colors.size())]
		p.gravity = 0.0
		p.drag = 0.985
		p.delay = delay
		p.homing = anchor + Vector2(visual_rng.rand(-16.0, 16.0), visual_rng.rand(-5.0, 5.0))
		p.homing_gain = visual_rng.rand(14.0, 20.0)
		particles.append(p)
	spawn_sparks(source_x, source_y, 6, colors, delay)


## 同刀结算（顺序见 `docs/DESIGN.md` §3.8）。
func resolve_hits(hits: Array[HitInfo], dir: Vector2, seg: Segment) -> void:
	var b: BalanceConfig = balance
	var correct: Array[Target] = []
	var nobles: Array[Target] = []
	var armor_hits: Array[Target] = []
	var king_hit: Target = null
	var offsets: Dictionary[int, float] = {}
	for h: HitInfo in hits:
		var t: Target = h.target
		offsets[t.id] = h.offset
		if not t.alive:
			continue
		if t.def.immune_until_rage:
			king_hit = t
		elif t.def.hp_cost_on_kill > 0:
			nobles.append(t)
		elif t.def.has_break_stage() and not (in_rage or t.hp <= 1):
			armor_hits.append(t)
		else:
			correct.append(t)

	var base: int = 0
	var rage_gain: float = 0.0
	# 账本层拍点：本刀有正确斩杀 → 随击杀三拍；只有破甲 / 贵族 → T0
	var ledger_beat: float = b.kill_popup_delay if not correct.is_empty() else 0.0
	for t: Target in armor_hits:
		armor_non_lethal_hit(t, dir, float(offsets.get(t.id, 1.0)), seg)
		rage_gain += t.def.rage_on_break
	var kill_pitch_step: int = 0
	var heal_hp: int = 0
	var heal_sources: Array[Target] = []
	for t: Target in correct:
		base += t.def.score
		rage_gain += t.def.rage_on_kill
		heal_hp += t.def.hp_gain_on_kill
		if t.def.hp_gain_on_kill > 0:
			heal_sources.append(t)
		_kill_visual(t, dir, seg, float(offsets.get(t.id, 1.0)), kill_pitch_step)
		kill_pitch_step += 1
	for t: Target in nobles:
		rage_gain += t.def.rage_on_kill
		_kill_visual(t, dir, seg, float(offsets.get(t.id, 1.0)), kill_pitch_step)
		kill_pitch_step += 1

	var total_kills: int = correct.size() + nobles.size()
	# 连击：斩杀 +1；破甲未斩杀同样 +1（但不计斩杀、不给分）。
	var heat_now: float = combo_heat()
	var combo_gain: int = total_kills + armor_hits.size()
	if combo_gain > 0:
		var before_combo: int = combo
		combo += combo_gain
		max_combo = maxi(max_combo, combo)
		var mult: float = combo_multiplier(combo)
		var c: int = correct.size()
		var multi: float = Rules.multi_kill_multiplier(c, b.multi_kill_step)
		var gained: int = roundi(float(base) * mult * multi)
		var crossed: bool = floori(float(combo) / float(b.combo_step)) > floori(float(before_combo) / float(b.combo_step))
		if total_kills > 0:
			score += gained
			kills += total_kills
			prisoners_killed += c
			nobles_killed += nobles.size()
		if gained > 0:
			var sum_x: float = 0.0
			var sum_y: float = 0.0
			for t: Target in correct:
				sum_x += t.x
				sum_y += t.y
			var cx: float = sum_x / float(c)
			var cy: float = sum_y / float(c)
			# 目标层副字只放修饰词：单杀倍率 > 1 且本刀未跨档才写「连击 ×M」（跨档由账本层里程碑承担）；多杀靠更大字号的主字与倍率得分表达
			var sub_text: String = ""
			if c == 1 and mult > 1.0 and not crossed:
				sub_text = FeedbackText.mult(Loc.t(FeedbackDefs.LABEL_COMBO_KEY), mult)
			var score_slot: StringName = &"kill_avg"
			if c == 1 and nobles.is_empty():
				score_slot = StringName("t:%d" % correct[0].id)
			# 第三拍：得分弹字延后 pop-in（FeedbackDefs 的 BEAT_KILL）
			emit_feedback(&"kill_score_multi" if c >= 2 else &"kill_score", {
				"text": FeedbackText.score(gained), "sub": sub_text, "x": cx, "y": cy, "slot": score_slot})
		if c >= 2:
			add_shake((b.shake_multi_kill_base + float(mini(b.shake_multi_kill_cap, c))) * (1.0 + b.heat_shake_bonus * heat_now), dir)
			# 多杀按杀数递增时停：一刀 2 杀 55ms，之后每多 1 杀 +15ms（封顶 120ms）
			var multi_stop: float = b.hitstop_multi_kill + b.hitstop_multi_kill_extra * float(c - 2) + b.hitstop_heat_bonus * heat_now
			hitstop = maxf(hitstop, minf(multi_stop, b.hitstop_multi_kill_cap))
			_emit_sfx(&"critical", 0.8)
		if not nobles.is_empty():
			# 贵族：目标层各自弹代价字「HP -1」；连击 / 怒气进账本层
			for n: Target in nobles:
				emit_feedback(&"noble_kill", {
					"text": FeedbackText.loss(Loc.t(FeedbackDefs.LABEL_HP_KEY), n.def.hp_cost_on_kill),
					"x": n.x, "y": n.y, "target": n})
			add_shake(nobles[0].def.kill_shake * (1.0 + b.heat_shake_bonus * heat_now), dir)
			red_flash = maxf(red_flash, nobles[0].def.kill_red_flash)
			set_king_mood(&"angry", UnitDefs.unit(UnitDefs.KING).king.mood_noble)
		# 账本层：本刀连击增量；跨档时由「连击 ×M」替换「连击 +K」
		_ledger_add_combo(ledger_beat, combo_gain, combo_multiplier(combo) if crossed else 0.0)

	if not nobles.is_empty():
		var drain_hp: int = 0
		for t: Target in nobles:
			drain_hp += t.def.hp_cost_on_kill
		hp -= drain_hp
		red_flash = maxf(red_flash, nobles[0].def.kill_red_flash_drain)

	# 同刀先扣贵族代价再回复，回复不超过上限；只记录实际回复量（满血不弹字、不出回血特效）
	if heal_hp > 0:
		var before_hp: int = hp
		hp = mini(max_hp, hp + heal_hp)
		var gained: int = hp - before_hp
		_ledger_add_hp(ledger_beat, gained)
		if gained > 0:
			var gain_style: PopupDefs.Style = PopupDefs.style(&"ledger_hp_gain")
			hp_gain_delay = ledger_beat
			hp_gain_t = gain_style.life if gain_style != null else 0.8
			for src: Target in heal_sources:
				_spawn_heal_fx(src.x, src.y, ledger_beat)

	if rage_gain > 0.0:
		var was_in_rage: bool = in_rage
		add_rage(rage_gain)
		# 本次增量触发进入血怒时由「血 怒」播报接管，不弹账本字
		if was_in_rage or not in_rage:
			_ledger_add_rage(ledger_beat, rage_gain)

	if king_hit != null and king_hit.alive:
		if in_rage:
			# 血怒中：未碎甲 → 首刀碎甲（留在场上，继续结算本刀其余目标）；已碎甲 → 二刀弑君直接进入结局
			if king_hit.armor_broken:
				kill_king(king_hit, dir, seg)
				return
			king_armor_break(king_hit, dir, float(offsets.get(king_hit.id, 1.0)), seg)
		else:
			king_non_lethal_hit(king_hit, dir, float(offsets.get(king_hit.id, 1.0)), seg)

	if hp <= 0:
		trigger_death()


## 调试/自动演示用直线斩击（等价一次单段划痕）。
func simulate_slash(x1: float, y1: float, x2: float, y2: float) -> void:
	if state != State.PLAYING and state != State.INTRO:
		return
	var dx: float = x2 - x1
	var dy: float = y2 - y1
	var length: float = sqrt(dx * dx + dy * dy)
	if length < balance.slash_min_len:
		return
	exec_anim.on_activity()
	var s := Stroke.new()
	s.id = next_id
	next_id += 1
	s.last_x = x1
	s.last_y = y1
	s.last_t = time
	var dir: Vector2 = Vector2(dx / length, dy / length)
	var dbg_speed: float = length / 0.04
	_trail_add(x1, y1, dbg_speed)
	_trail_add(x2, y2, dbg_speed)
	if time - last_slash_sound > balance.slash_sound_debug_gap:
		_emit_sfx(&"slash", 0.75, 0.94)
		last_slash_sound = time
	process_slash_segment(x1, y1, x2, y2, s, dir)


## 击杀演出（三拍）：T0 白热切口 + 重音/时停 → +kill_gib_delay 半身分离/血雾/火花 → +kill_popup_delay 得分弹字。
## 表现数据（特效列表、血/火花/纸屑、音效层、时停/震屏/慢放）全部取自 `t.def`。
## `precision` 为命中点离圆心比例（≤ precise_hit_ratio 为会心）；`pitch_step` 为多杀琶音级数。
func _kill_visual(t: Target, dir: Vector2, seg: Segment, precision: float = 1.0, pitch_step: int = 0) -> void:
	var b: BalanceConfig = balance
	var def: UnitDefs.UnitDef = t.def
	var precise: bool = precision <= b.precise_hit_ratio
	var heat: float = combo_heat()
	var delay: float = b.kill_gib_delay
	var pitch_base: float = _pitch_mul(pitch_step * b.multi_kill_pitch_step) * (b.precise_pitch_mul if precise else 1.0)
	var part_mul: float = 1.0 + b.heat_particle_bonus * heat
	var shake_mul: float = 1.0 + b.heat_shake_bonus * heat
	var spark_mul: float = part_mul * (b.precise_spark_mult if precise else 1.0)
	t.alive = false
	_make_gibs(t, dir, seg)
	_cut_flash_for(t, seg)
	var ang: float = atan2(dir.y, dir.x)
	if precise:
		# 会心：切口处补一记小范围白闪
		spawn_fx(&"impact_white", t.x, t.y, ang, 0.85, 0.18)
	_spawn_fx_specs(def.kill_fx, t.x, t.y, ang, delay)
	if def.kill_blood_count > 0.0:
		spawn_blood(t.x, t.y, dir, roundi(def.kill_blood_count * part_mul), def.kill_blood_colors, delay)
	if def.kill_spark_count > 0.0:
		spawn_sparks(t.x, t.y, roundi(def.kill_spark_count * spark_mul), def.kill_spark_colors, delay)
	if precise and def.kill_crit_spark_count > 0.0:
		spawn_sparks(t.x, t.y, roundi(def.kill_crit_spark_count * part_mul), def.kill_spark_colors, delay)
	if def.kill_confetti > 0.0:
		spawn_confetti(t.x, t.y, roundi(def.kill_confetti * part_mul), delay)
	# 血怒中一刀斩杀破甲单位（铠甲 / 恶魔骑士）：改用专属音效层（低频金属碎裂 + 奖励脆响）与普通斩杀区分
	var sfx_layers: Array[UnitDefs.SfxSpec] = def.kill_sfx
	if in_rage and def.has_break_stage() and not def.rage_kill_sfx.is_empty():
		sfx_layers = def.rage_kill_sfx
	for spec: UnitDefs.SfxSpec in sfx_layers:
		var vol: float = spec.precise_vol if (precise and spec.precise_vol > 0.0) else spec.vol
		_emit_sfx(spec.name, vol, pitch_base * spec.pitch)
	_spawn_rings(def.kill_rings, t.x, t.y)
	add_shake(def.kill_shake * shake_mul, dir)
	hitstop = maxf(hitstop, def.kill_hitstop + b.hitstop_heat_bonus * heat)
	if def.kill_slowmo > 0.0:
		_trigger_slowmo(def.kill_slowmo, def.kill_slowmo_scale)
	if def.rage_kill_slowmo and in_rage:
		_trigger_slowmo(b.rage_kill_slowmo, b.rage_kill_slowmo_scale)
	if def.crown_gib:
		_spawn_crown_gib(t, delay)


## 弑君王冠：从头顶弹出，短暂滞空后落地。
func _spawn_crown_gib(t: Target, delay: float) -> void:
	var kd: UnitDefs.KingDef = t.def.king
	var crown := Gib.new()
	crown.sheet = SpriteDefs.CROWN_SHEET
	crown.frame = 0
	crown.frame_w = SpriteDefs.CROWN_W
	crown.frame_h = SpriteDefs.CROWN_H
	crown.sw = SpriteDefs.CROWN_W
	crown.sh = SpriteDefs.CROWN_H
	crown.flip = false
	crown.cx = t.x
	crown.cy = t.y - float(t.sh) * 0.5 + 14.0
	crown.vx = visual_rng.rand(-80.0, 80.0)
	crown.vy = -250.0
	crown.rot = 0.0
	crown.rot_speed = visual_rng.rand(5.0, 9.0)
	crown.life = 2.0
	crown.max_life = 2.0
	crown.side = 0.0
	crown.kind = &"crown"
	crown.no_clip = true
	crown.delay = delay
	crown.float_time = kd.crown_float_time
	gibs.append(crown)


## 沿斩击线把目标精灵切成两半（生成 2 个 gib，延迟 kill_gib_delay 后才分离飞散）。
func _make_gibs(t: Target, dir: Vector2, seg: Segment) -> void:
	var origin_x: float = t.x - float(t.sw) * 0.5
	var origin_y: float = t.y - float(t.sh) * 0.5
	var lx1: float = seg.x1 - origin_x
	var ly1: float = seg.y1 - origin_y
	var lx2: float = seg.x2 - origin_x
	var ly2: float = seg.y2 - origin_y
	if t.flip:
		lx1 = float(t.sw) - lx1
		lx2 = float(t.sw) - lx2
	var nx: float = -dir.y
	var ny: float = dir.x
	var sgn: float = -1.0 if t.flip else 1.0
	var sides: Array[float] = [-1.0, 1.0]
	for side_v: float in sides:
		var g := Gib.new()
		g.sheet = t.sheet
		g.frame = t.frame_index
		g.frame_w = t.sheet_w
		g.frame_h = t.sheet_h
		g.sw = t.sw
		g.sh = t.sh
		g.flip = t.flip
		g.cx = t.x
		g.cy = t.y
		g.vx = t.vx * 0.35 + dir.x * visual_rng.rand(10.0, 50.0) + nx * sgn * side_v * visual_rng.rand(55.0, 125.0)
		g.vy = t.vy * 0.35 + dir.y * visual_rng.rand(10.0, 50.0) + ny * sgn * side_v * visual_rng.rand(55.0, 125.0) - 25.0
		g.rot = 0.0
		g.rot_speed = side_v * visual_rng.rand(2.4, 6.2)
		g.life = t.def.kill_gib_life
		g.max_life = g.life
		g.side = side_v
		g.lx1 = lx1
		g.ly1 = ly1
		g.lx2 = lx2
		g.ly2 = ly2
		g.kind = t.def.key
		g.no_clip = false
		g.delay = balance.kill_gib_delay
		gibs.append(g)


# ============================================================
# 国王击杀 / 死亡 / miss / 情绪
# ============================================================

## 血怒中命中已碎甲的在场国王 → 结局（对应 `killKing`）。也供调试接口直接弑君。
func kill_king(k: Target, dir: Vector2, seg: Segment) -> void:
	if state != State.PLAYING:
		return
	var b: BalanceConfig = balance
	_kill_visual(k, dir, seg)
	king = null
	king_phase = false
	king_warning = 0.0
	king_warn_x = 0.0
	noble_warning = 0.0
	noble_warn_x = 0.0
	state = State.ENDING
	ending_t = 0.0
	stroke = null
	exec_anim.reset()
	white_flash = b.white_flash_ending
	slowmo = b.ending_slowmo
	in_rage = false
	rage = 0.0
	popups.clear()
	_reset_feedback_state()
	_emit_sfx(&"ending")
	emit_feedback(&"king_slay", {"sub": Loc.t(&"feedback.king_slay_sub")})


## HP 归零 → 吊死（对应 `triggerDeath`）。
func trigger_death() -> void:
	if state != State.PLAYING:
		return
	var b: BalanceConfig = balance
	state = State.HANGING
	hang_t = 0.0
	stroke = null
	exec_anim.reset()
	hp = 0
	if king != null:
		king.alive = false
		king = null
		king_phase = false
		king_warning = 0.0
	king_warn_x = 0.0
	noble_warning = 0.0
	noble_warn_x = 0.0
	king_mood = &"laugh"
	king_mood_t = 0.0
	_emit_sfx(&"death")
	add_shake(b.shake_death)
	red_flash = b.red_flash_death


## 犯人出界 → miss：扣 1 血、清连击与怒气、结束血怒（对应 `applyMiss`）。
func apply_miss(t: Target) -> void:
	if state != State.PLAYING:
		return
	var b: BalanceConfig = balance
	var hp_cost: int = 1
	var combo_before: int = combo
	var rage_before: float = rage
	hp -= hp_cost
	combo = 0
	rage = 0.0
	if in_rage:
		end_rage(&"miss", true)
	red_flash = maxf(red_flash, b.red_flash_miss)
	add_shake(b.shake_miss)
	_emit_sfx(&"miss")
	# 目标层：失败词 + 代价；连击中断 / 怒气清空进账本层（清空按原值显示）
	emit_feedback(&"miss", {
		"text": Loc.t(FeedbackDefs.MISS_WORD_KEY), "sub": FeedbackText.loss(Loc.t(FeedbackDefs.LABEL_HP_KEY), hp_cost),
		"x": clampf(t.x, 70.0, GameMath.W - 70.0), "y": clampf(t.y, 48.0, GameMath.H - 34.0), "target": t})
	if combo_before > 0:
		_ledger_combo_break(0.0)
	if rage_before > 0.0:
		_ledger_lose_rage(0.0, rage_before)
	set_king_mood(&"laugh", UnitDefs.unit(UnitDefs.KING).king.mood_miss)
	if hp <= 0:
		trigger_death()


## 角落国王情绪（国王在场时无效）。
func set_king_mood(mood_key: StringName, dur: float = 0.0) -> void:
	if king != null and king.alive:
		return
	king_mood = mood_key
	king_mood_t = dur


func update_king_mood(dt: float) -> void:
	if king != null and king.alive:
		king_mood = &"none"
		return
	if king_mood_t > 0.0:
		king_mood_t -= dt
		if king_mood_t <= 0.0:
			king_mood = &"watch" if in_rage else &"idle"
		return
	king_mood = &"watch" if in_rage else &"idle"


## 铠甲稀有度：25s 后、非血怒、场上没有存活恶魔骑士时，18% 概率顶替普通铠甲。
func pick_armored_kind() -> StringName:
	if elapsed < balance.champion_unlock_elapsed or in_rage:
		return &"armored"
	for t: Target in targets:
		if t.alive and t.def.key == UnitDefs.CHAMPION:
			return &"armored"
	return &"champion" if rule_rng.chance(balance.champion_chance) else &"armored"


# ============================================================
# 生成器与难度（对应 `updateSpawner`）
# ============================================================

func update_spawner(dt: float) -> void:
	var b: BalanceConfig = balance
	# 全局档位
	tier_timer += dt
	while tier_timer >= b.tier_duration:
		tier_timer -= b.tier_duration
		tier += 1
		tier_banner_t = b.tier_banner_time
		_emit_sfx(&"tierUp")
		emit_feedback(&"tier_up")

	# 国王冷却 / 预警 / 上场
	if king == null and not king_phase:
		if king_warning > 0.0:
			if in_rage:
				king_warning = 0.0
				king_warn_x = 0.0
				king_cooldown = 0.0
			else:
				king_warning -= dt
				if king_warning <= 0.0:
					king_warning = 0.0
					spawn_king(king_warn_x)
		else:
			# 冷却在血怒期间照常计时，只是不触发预警：血怒一结束国王就能上场。
			king_cooldown = maxf(0.0, king_cooldown - dt)
			if king_cooldown <= 0.0 and not in_rage:
				# 预警由 HUD 红胶囊 + 号角（听觉）与底部大金光（位置，`GlowLayer`）承担，不占中上弹字
				king_warning = b.king_warning_duration
				king_warn_x = _roll_spawn_x(UnitDefs.KING)
				_emit_sfx(&"horn")

	# 犯人投掷
	spawn_timer -= dt
	if spawn_timer <= 0.0:
		if king_phase and king != null:
			var kind: StringName = pick_armored_kind() if rule_rng.chance(b.king_phase_armor_chance) else &"normal"
			spawn_prisoner(kind)
			spawn_timer = rule_rng.rand(b.king_phase_interval_min, b.king_phase_interval_max) * (b.rage_spawn_interval_mult if in_rage else 1.0)
		else:
			var spawn_kind: StringName = &"normal"
			if armored_pending and elapsed >= b.first_armored_elapsed:
				spawn_kind = &"armored"
				armored_pending = false
			else:
				var armor_chance: float = Rules.armor_chance(tier, b.armor_chance_base, b.armor_chance_per_tier, b.armor_chance_cap)
				if rule_rng.chance(armor_chance):
					spawn_kind = &"armored"
			if spawn_kind == &"armored":
				spawn_kind = pick_armored_kind()
			spawn_prisoner(spawn_kind)
			var base: float = Rules.spawn_interval(tier, b.spawn_interval_base, b.spawn_interval_decay, b.spawn_interval_min)
			if in_rage:
				base *= b.rage_spawn_interval_mult
			spawn_timer = base * rule_rng.rand(b.spawn_interval_jitter_min, b.spawn_interval_jitter_max)

	# 贵族：预警提前锁定出场 x；到点在该位置生成，再按现有档位重置间隔
	if noble_warning > 0.0:
		noble_warning = maxf(0.0, noble_warning - dt)
		if noble_warning <= 0.0:
			noble_warning = 0.0
			spawn_noble(noble_warn_x)
			if in_rage:
				noble_timer = rule_rng.rand(b.noble_interval_rage_min, b.noble_interval_rage_max)
			elif king_phase:
				noble_timer = rule_rng.rand(b.noble_interval_king_min, b.noble_interval_king_max)
			else:
				noble_timer = rule_rng.rand(b.noble_interval_normal_min, b.noble_interval_normal_max)
	else:
		noble_timer -= dt
		if noble_timer <= 0.0:
			noble_timer = b.noble_retry_delay
		if not _has_alive_noble() and noble_timer <= b.noble_warning_duration:
			noble_warning = b.noble_warning_duration
			noble_warn_x = _roll_spawn_x(UnitDefs.NOBLE)


## 场上是否有存活贵族（决定是否启动下一次贵族预警）。
func _has_alive_noble() -> bool:
	for t: Target in targets:
		if t.alive and t.def != null and t.def.key == UnitDefs.NOBLE:
			return true
	return false


## 按单位生成定义的 x 区间抽签锁定预警出场 x；区间退化为单点时直接取该点（不消耗随机数）。
func _roll_spawn_x(unit_key: StringName) -> float:
	var sp: UnitDefs.SpawnDef = UnitDefs.unit(unit_key).spawn
	if is_equal_approx(sp.x_min, sp.x_max):
		return sp.x_min
	return rule_rng.rand(sp.x_min, sp.x_max)


# ============================================================
# 目标物理与出界（对应 `updateTargets`）
# ============================================================

func update_targets(dt: float) -> void:
	_update_targets(dt, state == State.PLAYING)


## 目标物理与出界：`enforce_penalty` 为真（对局中）才按出界判 miss；待机 / 走入与 `attract` 残留目标直接静默移除。
func _update_targets(dt: float, enforce_penalty: bool) -> void:
	var b: BalanceConfig = balance
	var margin: float = b.offscreen_margin
	for t: Target in targets:
		if not t.alive:
			continue
		t.age += dt
		t.hit_flash = maxf(0.0, t.hit_flash - dt)
		t.advance_animation(time)
		if t.float_t > 0.0:
			t.float_t = maxf(0.0, t.float_t - dt)
			var phys: UnitDefs.HitPhysDef = t.def.hit_phys
			var gs: float = phys.float_gravity_scale if phys != null else 1.0
			t.vy += GameMath.GRAV * gs * dt
		else:
			t.vy += GameMath.GRAV * dt
		t.x += t.vx * dt
		t.y += t.vy * dt
		var offscreen: bool = t.x < -margin or t.x > GameMath.W + margin or t.y > GameMath.H + margin
		if t.def.king != null:
			var kphys: UnitDefs.HitPhysDef = t.def.hit_phys
			if kphys != null:
				var sp: float = sqrt(t.vx * t.vx + t.vy * t.vy)
				if sp > kphys.speed_cap:
					t.vx = t.vx / sp * kphys.speed_cap
					t.vy = t.vy / sp * kphys.speed_cap
			if offscreen:
				king_return(false)
				if state != State.PLAYING:
					return
			continue
		if offscreen:
			t.alive = false
			if enforce_penalty and not t.attract and t.def.causes_miss:
				apply_miss(t)
				if state != State.PLAYING:
					return
	var alive_targets: Array[Target] = []
	for t: Target in targets:
		if t.alive:
			alive_targets.append(t)
	targets = alive_targets


# ============================================================
# 视觉状态推进（对应 `updateVisuals`）
# ============================================================

func update_visuals(dt: float, delay_dt: float = -1.0) -> void:
	var b: BalanceConfig = balance
	# 击杀三拍延迟按真实时间推进（不受时停/慢动作的视觉慢钟影响）
	var rdt: float = dt if delay_dt < 0.0 else delay_dt
	# HUD 入场按真实时间衰减
	hud_reveal_t = maxf(0.0, hud_reveal_t - rdt)
	red_flash = maxf(0.0, red_flash - b.red_flash_decay * dt)
	white_flash = maxf(0.0, white_flash - b.white_flash_decay * dt)
	if hint_t > 0.0:
		hint_t -= dt
	if tier_banner_t > 0.0:
		tier_banner_t -= dt
	if rage_bar_t > 0.0:
		rage_bar_t = maxf(0.0, rage_bar_t - dt)
	if hp_gain_delay > 0.0:
		hp_gain_delay = maxf(0.0, hp_gain_delay - rdt)
	elif hp_gain_t > 0.0:
		hp_gain_t = maxf(0.0, hp_gain_t - dt)

	# 刀光轨迹：每点独立寿命（快划拖尾更长）；抬手后加速溶解
	var releasing: bool = stroke == null
	for tp: TrailPoint in trail:
		if releasing:
			tp.ttl = maxf(0.0, tp.ttl - b.trail_release_fade_rate * dt)
	while not trail.is_empty() and (trail[0].ttl <= 0.0 or trail[0].t + trail[0].ttl < time):
		trail.pop_front()

	# 处刑者姿态动画：待机 / 起手 / 命中定格 / 收招，随视觉时钟推进（时停与慢动作下自动缩放）
	exec_anim.update(dt, b)

	# 序列帧特效（delay 到点才开始计时）
	var alive_fx: Array[FxEffect] = []
	for f: FxEffect in fx:
		if f.delay > 0.0:
			f.delay -= rdt
			alive_fx.append(f)
			continue
		f.t += dt
		if f.t < f.dur:
			alive_fx.append(f)
	fx = alive_fx

	# 击杀切口高亮（T0 拍）
	var alive_cuts: Array[CutFlash] = []
	for c: CutFlash in cut_flashes:
		if c.delay > 0.0:
			c.delay -= rdt
			alive_cuts.append(c)
			continue
		c.life -= dt
		if c.life > 0.0:
			alive_cuts.append(c)
	cut_flashes = alive_cuts

	# 格挡冲击环 / 出刃环
	var alive_rings: Array[Ring] = []
	for r: Ring in rings:
		if r.delay > 0.0:
			r.delay -= rdt
			alive_rings.append(r)
			continue
		r.life -= dt
		r.r += (r.max_r - r.r) * minf(1.0, dt * 12.0)
		if r.life > 0.0:
			alive_rings.append(r)
	rings = alive_rings

	# 半身：延迟期间黏在原点（两半合成完整目标），延迟结束才飞散；王冠滞空
	var alive_gibs: Array[Gib] = []
	for g: Gib in gibs:
		if g.delay > 0.0:
			g.delay -= rdt
			alive_gibs.append(g)
			continue
		g.life -= dt
		if g.float_time > 0.0:
			g.float_time = maxf(0.0, g.float_time - dt)
			g.vy += GameMath.GRAV * 0.08 * dt
			g.vy *= pow(0.2, dt)
			g.rot_speed *= pow(0.35, dt)
		else:
			g.vy += GameMath.GRAV * 0.55 * dt
		g.cx += g.vx * dt
		g.cy += g.vy * dt
		g.rot += g.rot_speed * dt
		if g.life > 0.0:
			alive_gibs.append(g)
	gibs = alive_gibs

	# 粒子（延迟 / 追踪目标）
	var alive_particles: Array[Particle] = []
	for p: Particle in particles:
		if p.delay > 0.0:
			p.delay -= rdt
			alive_particles.append(p)
			continue
		p.life -= dt
		if p.homing_gain > 0.0:
			p.vx += (p.homing.x - p.x) * p.homing_gain * dt
			p.vy += (p.homing.y - p.y) * p.homing_gain * dt
		p.vy += p.gravity * dt
		p.vx *= p.drag
		p.x += p.vx * dt
		p.y += p.vy * dt
		if p.life > 0.0:
			alive_particles.append(p)
	particles = alive_particles

	# 弹出文字（delay 到点后才出现并开始 pop-in）
	var alive_popups: Array[PopupText] = []
	for p: PopupText in popups:
		if p.delay > 0.0:
			p.delay -= rdt
			alive_popups.append(p)
			continue
		p.pop_t += dt
		p.life -= dt
		p.y += p.vy * dt
		p.vy += 42.0 * dt
		if p.life > 0.0:
			alive_popups.append(p)
	popups = alive_popups

	# 命中闪线
	var alive_lines: Array[FlashLine] = []
	for f: FlashLine in flash_lines:
		f.life -= dt
		if f.life > 0.0:
			alive_lines.append(f)
	flash_lines = alive_lines

	# 文字反馈帧末结算：账本层按拍点延迟发出（真实时间）；全局播报通道把排队的下一条接上
	flush_ledger(rdt)
	_update_announce_channel()
