class_name GameFlow
extends RefCounted
## 流程与界面栈（纯逻辑，不碰 Node / 时钟 / 文件）：
## - 模态界面栈（`pause` / `settings`）：栈顶屏声明冻结时暂停世界；
## - 返回主界面的淡出 → 全黑执行 `enter_menu()` → 淡入；
## - 真实 UI 时钟 `ui_time`（不受暂停冻结影响）。
## 世界状态仍只在 `Simulation.state`；本类只做「现在和哪层界面交互、世界该不该推进」。

## 模态栈：按入栈顺序，栈顶在最后（主界面 / 结算等基础屏不在这里）。
var stack: Array[StringName] = []
## 设置值对象（`Game` 启动时加载后替换）。
var settings: GameSettings = GameSettings.new()
## 真实 UI 时钟（秒）：界面动画与防连响节流用，暂停时照常推进。
var ui_time: float = 0.0
## 转场遮罩不透明度 0..1（视图读取）。
var fade: float = 0.0
## 转场方向：0 无 / +1 淡出到全黑 / -1 从全黑淡入。
var _fade_dir: int = 0
## 到达全黑时执行的待办命令。
var _pending: StringName = &""


func _init() -> void:
	settings.reset_defaults()


## 每帧推进 UI 时钟与转场；全黑瞬间执行待办（清栈 + 进入主界面）后转淡入。
func update(dt: float, sim: Simulation) -> void:
	ui_time += dt
	if _fade_dir > 0:
		fade = minf(1.0, fade + dt / FlowDefs.FADE_OUT)
		if fade >= 1.0:
			_run_pending(sim)
			_pending = &""
			_fade_dir = -1
	elif _fade_dir < 0:
		fade = maxf(0.0, fade - dt / FlowDefs.FADE_IN)
		if fade <= 0.0:
			fade = 0.0
			_fade_dir = 0


## 转场进行中（含淡入尚未结束）：屏蔽全部输入。
func blocked() -> bool:
	return _fade_dir != 0 or fade > 0.0


## 栈顶屏 ID；栈空返回空名。
func top_screen() -> StringName:
	return stack.back() if not stack.is_empty() else &""


func has_modal() -> bool:
	return not stack.is_empty()


func push_screen(id: StringName) -> void:
	if id == &"" or stack.has(id):
		return
	stack.append(id)


func pop_screen() -> bool:
	if stack.is_empty():
		return false
	stack.pop_back()
	return true


## 栈顶屏要求冻结且世界在 `playing` → 本帧不推进模拟。
func sim_frozen(state: Simulation.State) -> bool:
	return state == Simulation.State.PLAYING and not stack.is_empty() and FlowDefs.screen_freezes(stack.back())


## 主界面任意键 → 走入：仅无模态、无转场、世界在 `menu` 时有效。
func begin_from_menu(sim: Simulation) -> bool:
	if not stack.is_empty() or blocked():
		return false
	return sim.begin_from_menu()


## 返回主界面：启动 0.25s 淡出 → 全黑清栈并 `sim.enter_menu()` → 0.30s 淡入。
func return_to_menu() -> void:
	if blocked():
		return
	_pending = FlowDefs.PENDING_GOTO_MENU
	_fade_dir = 1


## 清空模态栈与转场（测试复位 / 开局强制收口用）。
func reset_runtime() -> void:
	stack.clear()
	fade = 0.0
	_fade_dir = 0
	_pending = &""


func _run_pending(sim: Simulation) -> void:
	if _pending == FlowDefs.PENDING_GOTO_MENU:
		stack.clear()
		if sim != null:
			sim.enter_menu()
