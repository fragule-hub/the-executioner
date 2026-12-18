class_name ExecAnim
extends RefCounted
## 处刑者姿态动画状态机（纯逻辑，按视觉时钟推进，不碰视图与输入）：
## `IDLE` 待机循环 → `START` 攻击起手（举刀 → 挥出 → 命中定格）→ `STRIKE` 命中定格（持续拖动时保持）→ `END` 收招（逆转起手：挥出帧 5 → 举刀帧 4）→ `IDLE`。
## 触发：按下 / 拖动（`on_activity`）起手或续接；位移停止超过 `exec_attack_stop_delay` 或抬手（`on_stop`）进入收招。
## 平滑约定：
## - 起手按 `balance.exec_attack_frame_step` 逐帧播完才收招：抬手或停稳都排在起手播完之后，避免从举刀 / 挥出直接跳到收招；
## - 收招按更慢的 `balance.exec_attack_end_frame_step` 播放；收招途中再次移动 / 按下直接回到命中定格（不回退到起手帧）；
## - 待机时钟 `idle_clock` 仅在 `IDLE` 推进且回到待机时归零，待机帧与上下浮动从第 0 帧平滑重新起步。

enum State { IDLE, START, STRIKE, END }

var state: State = State.IDLE
## 当前状态（START / END）已播放的时长（秒）。
var t: float = 0.0
## 距上次有效位移的时长（秒）：START / STRIKE 期间累计，到 `exec_attack_stop_delay` 转入收招。
var idle_t: float = 0.0
## 待机动画时钟（秒）：仅 IDLE 时推进，进入待机时归零（视图用它取待机帧与浮动相位）。
var idle_clock: float = 0.0
## 起手途中抬手：标记待起手播完后立即收招（不从起手中段硬切收招帧）。
var _stop_pending: bool = false


## 回到待机（开局、死亡、弑君时调用）：待机时钟一并归零。
func reset() -> void:
	state = State.IDLE
	t = 0.0
	idle_t = 0.0
	idle_clock = 0.0
	_stop_pending = false


## 按下或拖动：刷新停止计时；待机中从头播攻击起手，收招途中直接回到命中定格（避免回退起手帧的跳变），起手 / 定格期间保持进度。
func on_activity() -> void:
	idle_t = 0.0
	_stop_pending = false
	if state == State.IDLE:
		state = State.START
		t = 0.0
	elif state == State.END:
		state = State.STRIKE
		t = 0.0


## 抬手：起手中标记待播完后收招；命中定格中立即转入收招；待机 / 收招中保持。
func on_stop() -> void:
	if state == State.START:
		_stop_pending = true
	elif state == State.STRIKE:
		_enter_end()


## 推进视觉时钟（时停与慢动作下随传入 dt 缩放）。
func update(dt: float, b: BalanceConfig) -> void:
	if dt <= 0.0:
		return
	if state == State.IDLE:
		idle_clock += dt
		return
	if state == State.END:
		t += dt
		if t >= _end_total(b):
			reset()
		return
	# START / STRIKE：位移停止计时
	idle_t += dt
	if state == State.START:
		t += dt
		if t >= _start_total(b):
			# 起手必须完整播完：抬手或停稳都在此刻才转收招
			if _stop_pending or idle_t >= b.exec_attack_stop_delay:
				_enter_end()
			else:
				state = State.STRIKE
				t = 0.0
		return
	if idle_t >= b.exec_attack_stop_delay:
		_enter_end()


## 是否处于攻击姿态（非待机）。
func is_attacking() -> bool:
	return state != State.IDLE


## 当前应显示的挥砍帧编号；待机返回 -1（由视图按 `idle_clock` 播待机循环）。
func frame(b: BalanceConfig) -> int:
	match state:
		State.START:
			var start_idx: int = clampi(int(floorf(t / maxf(0.0001, b.exec_attack_frame_step))), 0, SpriteDefs.EXEC_ATK_START_FRAMES.size() - 1)
			return SpriteDefs.EXEC_ATK_START_FRAMES[start_idx]
		State.STRIKE:
			return SpriteDefs.EXEC_ATK_STRIKE_FRAME
		State.END:
			var end_idx: int = clampi(int(floorf(t / maxf(0.0001, b.exec_attack_end_frame_step))), 0, SpriteDefs.EXEC_ATK_END_FRAMES.size() - 1)
			return SpriteDefs.EXEC_ATK_END_FRAMES[end_idx]
		_:
			return -1


## 直接设定姿态与进度（截图脚本布置画面用；运行期由 `on_activity / on_stop / update` 驱动）。
func set_pose(p_state: State, p_t: float = 0.0) -> void:
	state = p_state
	t = maxf(0.0, p_t)
	idle_t = 0.0
	_stop_pending = false
	if p_state == State.IDLE:
		idle_clock = 0.0


func _start_total(b: BalanceConfig) -> float:
	return float(SpriteDefs.EXEC_ATK_START_FRAMES.size()) * b.exec_attack_frame_step


func _end_total(b: BalanceConfig) -> float:
	return float(SpriteDefs.EXEC_ATK_END_FRAMES.size()) * b.exec_attack_end_frame_step


func _enter_end() -> void:
	state = State.END
	t = 0.0
	idle_t = 0.0
	_stop_pending = false