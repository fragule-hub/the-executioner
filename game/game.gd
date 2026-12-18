extends Node
## `Game` autoload：会话状态唯一入口。持有 `Simulation`、`GameFlow`（流程与模态界面栈）与设置；
## 把输入/调试命令转给 core，把 core 产生的音效事件交给 `Audio`，状态变化时发 `state_changed`。
## 本脚本不写规则；规则全部在 `core/`。

signal state_changed

const AudioScript := preload("res://game/audio.gd")

var sim: Simulation = Simulation.new()
var flow: GameFlow = GameFlow.new()
var _last_state: Simulation.State = Simulation.State.MENU
var _audio: AudioScript = null
## 设置持久化路径；无头宿主（测试 / CI）置空：只改内存、不读写用户文件，保持结果确定。
var settings_path: String = SettingsStore.DEFAULT_PATH
## 本机存档（首次引导标记、记录排序偏好与处刑记录）；`_ready` 时读入。
var profile: ProfileData = ProfileData.new()
## 存档路径；无头宿主与 `-s` 工具脚本置空：不读写用户文件、不弹教程、开局直接走入。
var profile_path: String = ProfileStore.DEFAULT_PATH
## 首次启动点「开始游戏」时先打开教程：本次教程关闭后自动续走开局。
var _start_after_tutorial: bool = false


func _ready() -> void:
	_audio = get_node_or_null("/root/Audio") as AudioScript
	if _storage_isolated():
		settings_path = ""
		profile_path = ""
		flow.settings.reset_defaults()
		profile = ProfileData.new()
	else:
		flow.settings = SettingsStore.load_settings(settings_path)
		profile = ProfileStore.load_profile(profile_path)
	_apply_settings(false)


## 隔离判定：无头宿主（测试 / CI / 冒烟）或以 `-s` 启动的工具脚本（截图等）不读写真实设置与存档、不自动弹教程。
func _storage_isolated() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	for arg: String in OS.get_cmdline_args():
		if arg == "-s" or arg == "--script":
			return true
	return false


## 存档尚无引导标记（且非空路径隔离环境）：点开始游戏时先打开教程而非直接开局。
func _needs_first_tutorial() -> bool:
	return sim.state == Simulation.State.MENU and not profile_path.is_empty() and profile != null and not profile.tutorial_seen


## 任何入口打开教程即记已看过并立即落盘（空路径只改内存）。
func _mark_tutorial_seen() -> void:
	if profile == null or profile.tutorial_seen:
		return
	profile.tutorial_seen = true
	_save_profile()


## 主循环每帧调用：推进流程与转场；栈顶界面要求冻结且世界在 `playing` 时跳过 `sim.update` 与音效 flush。
func update(dt: float) -> void:
	flow.update(dt, sim)
	_continue_after_tutorial()
	_apply_duck()
	if flow.sim_frozen(sim.state):
		return
	sim.update(dt)
	_flush()


## 点击开始触发的教程被关闭后自动续走开局；栈顶已不是教程即消费标记（状态已不在主界面则直接丢弃）。
func _continue_after_tutorial() -> void:
	if not _start_after_tutorial:
		return
	if flow.top_screen() == FlowDefs.SCREEN_TUTORIAL:
		return
	_start_after_tutorial = false
	if sim.state == Simulation.State.MENU and not flow.blocked() and not _needs_first_tutorial():
		begin_from_menu()


## 当前状态的小写键名：`menu / intro / playing / hanging / gameover / ending`。
func state_key() -> StringName:
	return sim.state_key()


# —— 命令（输入与调试接口都走这里） ——

func start_run() -> void:
	_start_after_tutorial = false
	flow.reset_runtime()
	sim.start_run()
	_apply_duck()
	_flush()


## 结算 / 结局左按钮（「重新开始」/「开始新游戏」）：清场重置并走入（与主界面开局共用走入动画，不显示主界面文字）。
func restart_run() -> void:
	_start_after_tutorial = false
	flow.reset_runtime()
	if sim.begin_restart_intro():
		_apply_duck()
		_flush()


## 兼容旧入口（吊死跳过等）：菜单态会进入走入转场。
func handle_action() -> void:
	sim.handle_action()
	_flush()


## 主界面任意键 → 走入转场；首次启动（未看过教程）改为打开教程，关闭后自动续走开局。
## 返回 true 表示已进入走入（主界面左键按下据此在同一次按下里直接起笔）。
func begin_from_menu() -> bool:
	if _needs_first_tutorial():
		_start_after_tutorial = true
		open_tutorial()
		return false
	if flow.begin_from_menu(sim):
		_flush()
		return true
	return false


## 对局中打开暂停（Esc / 失焦自动暂停）：压入暂停屏并压低 BGM。
func enter_pause() -> void:
	if sim.state != Simulation.State.PLAYING or not flow.stack.is_empty():
		return
	flow.push_screen(FlowDefs.SCREEN_PAUSE)
	_apply_duck()
	ui_sound(&"tick", 0.9, 1.0)


## 暂停「继续」/ Esc：弹出暂停屏并恢复 BGM。
func resume() -> void:
	if flow.top_screen() != FlowDefs.SCREEN_PAUSE:
		return
	flow.pop_screen()
	_apply_duck()
	ui_sound(&"tick", 0.9, 1.0)


## 打开设置（主界面 Esc / 设置按钮，或暂停里的「设置」）。
func open_settings() -> void:
	if flow.top_screen() == FlowDefs.SCREEN_SETTINGS:
		return
	flow.push_screen(FlowDefs.SCREEN_SETTINGS)
	ui_sound(&"tick", 0.9, 1.0)


## 打开教程（主界面页脚「T 教程」/ T 键，暂停里的「教程」，或首次点开始游戏）：打开即记已看过并落盘。
func open_tutorial() -> void:
	if flow.top_screen() == FlowDefs.SCREEN_TUTORIAL:
		return
	_mark_tutorial_seen()
	flow.push_screen(FlowDefs.SCREEN_TUTORIAL)
	ui_sound(&"tick", 0.9, 1.0)


## 打开处刑记录（主界面页脚「H 记录」/ H 键，或暂停里的「记录」）。
func open_records() -> void:
	if flow.top_screen() == FlowDefs.SCREEN_RECORDS:
		return
	flow.push_screen(FlowDefs.SCREEN_RECORDS)
	ui_sound(&"tick", 0.9, 1.0)


## 打开致谢（主界面页脚「致谢」或设置面板左下角「致谢」）：只读屏，Esc / 点页脚按钮 / 点暗幕返回。
func open_credits() -> void:
	if flow.top_screen() == FlowDefs.SCREEN_CREDITS:
		return
	flow.push_screen(FlowDefs.SCREEN_CREDITS)
	ui_sound(&"tick", 0.9, 1.0)


## 记录屏切换排序：改存档偏好、落盘并播提示音（已是当前排序或模式非法则忽略）。
func set_record_sort(mode: StringName) -> void:
	if not ProfileDefs.is_valid_sort(mode) or profile == null or profile.sort_mode == mode:
		return
	profile.sort_mode = mode
	_save_profile()
	ui_sound(&"tick", 0.9, 1.0)


## 本局结束（`GAMEOVER` 吊死 / `ENDING` 弑君）：追加一条快照记录并落盘（空路径只记内存）。
func _record_finished_run() -> void:
	var outcome: StringName = ProfileDefs.OUTCOME_REGICIDE if sim.state == Simulation.State.ENDING else ProfileDefs.OUTCOME_HANGING
	var now: int = int(floor(Time.get_unix_time_from_system()))
	profile.add_record(RunRecord.from_sim(sim, outcome, now, _local_datetime_text()))
	_save_profile()


func _local_datetime_text() -> String:
	var d: Dictionary = Time.get_datetime_dict_from_system(false)
	return "%04d-%02d-%02d %02d:%02d" % [
		int(d.get("year", 0)), int(d.get("month", 0)), int(d.get("day", 0)), int(d.get("hour", 0)), int(d.get("minute", 0))]


func _save_profile() -> void:
	if profile_path.is_empty() or profile == null:
		return
	ProfileStore.save_profile(profile, profile_path)


## 弹出栈顶模态屏（设置返回上一层等）；关闭由点开始触发的教程后自动续走开局。
func close_modal() -> void:
	var was_tutorial: bool = flow.top_screen() == FlowDefs.SCREEN_TUTORIAL
	if flow.pop_screen():
		_apply_duck()
		ui_sound(&"tick", 0.9, 1.0)
		if was_tutorial:
			_continue_after_tutorial()


## 返回主界面：淡出 → 全黑进入待机 → 淡入。
func return_to_menu() -> void:
	if flow.blocked():
		return
	_start_after_tutorial = false
	flow.return_to_menu()


func start_stroke(x: float, y: float) -> void:
	sim.start_stroke(x, y)
	_flush()


func move_stroke(x: float, y: float) -> void:
	sim.move_stroke(x, y)
	_flush()


func end_stroke() -> void:
	sim.end_stroke()


func to_game_over() -> void:
	sim.to_game_over()
	_flush()


# —— 作弊（设置隐藏项「作弊模式」开启后生效；对局中 1 / 2） ——

## 作弊：一键满怒（未开启作弊模式或非对局中为空操作）。
func cheat_fill_rage() -> void:
	if flow.settings.cheat_mode and sim.cheat_fill_rage():
		_flush()


## 作弊：回满生命。
func cheat_heal() -> void:
	if flow.settings.cheat_mode and sim.cheat_heal():
		_flush()


# —— 设置 ——

## M 键 / 设置页开关：静音与 `Audio.enabled` 同源，立即生效并保存。
func toggle_mute() -> void:
	flow.settings.muted = not flow.settings.muted
	_apply_settings(true)


## F11 / Alt+Enter / 设置页开关：全屏切换。
func toggle_fullscreen() -> void:
	flow.settings.fullscreen = not flow.settings.fullscreen
	_apply_settings(true)


## 主界面页脚「语言」按钮：在可选语言间循环切换（中文 ↔ English），即时生效并保存。
func toggle_language() -> void:
	var idx: int = LocaleDefs.index_of(flow.settings.language)
	if idx < 0:
		idx = maxi(LocaleDefs.index_of(LocaleDefs.FALLBACK), 0)
	var next: int = (idx + 1) % maxi(LocaleDefs.count(), 1)
	flow.settings.language = LocaleDefs.locale_at(next)
	_apply_settings(true)


func set_setting(key: StringName, value: float) -> void:
	var it: SettingsDefs.Item = SettingsDefs.item(key)
	if it == null:
		return
	flow.settings.set_value(key, value)
	_apply_settings(true)


## 全部设置恢复默认并应用、保存。语言一并回到「系统语言」（隔离环境固定中文，保证测试确定）。
func reset_settings() -> void:
	flow.settings.reset_defaults()
	flow.settings.language = _default_language()
	_apply_settings(true)


## 语言默认值：真实启动跟随系统语言，隔离环境（无头 / 工具脚本）固定中文。
func _default_language() -> StringName:
	return LocaleDefs.FALLBACK if _storage_isolated() else Loc.system_locale()


func is_muted() -> bool:
	if _audio != null:
		return not _audio.enabled
	return flow.settings.muted


## 界面音效（tick 等）：经 `Audio` 按当前音效增益播放；无头宿主内部自动跳过。
func ui_sound(sfx_name: StringName, vol_mul: float = 0.9, pitch_mul: float = 1.0) -> void:
	if _audio != null:
		_audio.play(sfx_name, vol_mul, pitch_mul)


func save_settings() -> void:
	if settings_path.is_empty():
		return
	SettingsStore.save_settings(flow.settings, settings_path)


func _apply_settings(save: bool) -> void:
	Loc.set_locale(flow.settings.language)
	if _audio != null:
		_audio.apply_settings(flow.settings)
	_apply_display()
	if save:
		save_settings()


func _apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want: bool = flow.settings.fullscreen
	var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if want != full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if want else DisplayServer.WINDOW_MODE_WINDOWED)


func _apply_duck() -> void:
	if _audio != null:
		_audio.set_duck(FlowDefs.PAUSE_BGM_DUCK if flow.sim_frozen(sim.state) else 1.0)


func _flush() -> void:
	if _audio != null:
		for ev: SfxEvent in sim.take_sfx():
			_audio.play(ev.name, ev.volume_mul, ev.pitch_mul)
		_audio.set_mood(sim.mood())
	if sim.state != _last_state:
		_last_state = sim.state
		if sim.state == Simulation.State.GAMEOVER or sim.state == Simulation.State.ENDING:
			_record_finished_run()
		state_changed.emit()
