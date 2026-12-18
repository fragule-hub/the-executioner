class_name DebugApi
extends Node
## 调试接口（等价原型 `window.__debug`，由主场景挂载为子节点 `DebugApi`）。
## 直接调用 `/root/Game` 与 `Simulation`，供测试、截图脚本与自动演示使用。

const KING_SLASH_HALF := 52.0

const GameScript := preload("res://game/game.gd")


func _game() -> GameScript:
	return get_node("/root/Game") as GameScript


func _sim() -> Simulation:
	return _game().sim


## 开始新局（菜单 → playing）。
func start_run() -> void:
	_game().start_run()


func spawn_normal() -> Target:
	return _sim().spawn_prisoner(&"normal")


func spawn_armored() -> Target:
	return _sim().spawn_prisoner(&"armored")


func spawn_champion() -> Target:
	return _sim().spawn_prisoner(&"champion")


func spawn_noble() -> Target:
	return _sim().spawn_noble()


## 若场上没有国王则发动国王上场（含 3 随从）；返回当前国王（可能为 null）。
func spawn_king() -> Target:
	var s: Simulation = _sim()
	if s.king == null:
		s.spawn_king()
	return s.king


## 直接满怒进入血怒（已在血怒中则不变）。
func force_rage() -> void:
	var s: Simulation = _sim()
	if not s.in_rage:
		s.rage = s.balance.rage_max
		s.enter_rage()


func set_rage(v: float) -> void:
	_sim().rage = v


## 等价一次单段直线斩击。
func slash(x1: float, y1: float, x2: float, y2: float) -> void:
	_sim().simulate_slash(x1, y1, x2, y2)


## 横斩在场国王 ±52px（非血怒 → 格挡掉怒；血怒未碎甲 → 首刀碎甲；血怒已碎甲 → 二刀弑君）。
func hit_king() -> void:
	var s: Simulation = _sim()
	if s.king != null:
		s.simulate_slash(s.king.x - KING_SLASH_HALF, s.king.y, s.king.x + KING_SLASH_HALF, s.king.y)


## 直接弑君（不要求血怒或命中判定）。
func slay_king() -> void:
	var s: Simulation = _sim()
	if s.king != null:
		var k: Target = s.king
		s.kill_king(k, Vector2(1.0, 0.0), Segment.new(k.x - KING_SLASH_HALF, k.y, k.x + KING_SLASH_HALF, k.y))


## 跳过吊死小剧场 → 结算。
func skip_hanging() -> void:
	_sim().to_game_over()


## 固定随机种子（规则流 / 视觉流），便于可复现测试与截图。
func seed_rng(rule_seed: int, visual_seed: int = 0) -> void:
	_sim().set_seed(rule_seed, visual_seed)


## 局内关键状态快照（键名与原型 `__debug.state()` 一致）。
func state() -> Dictionary[StringName, Variant]:
	var s: Simulation = _sim()
	return {
		&"state": s.state_key(),
		&"hp": s.hp,
		&"score": s.score,
		&"combo": s.combo,
		&"maxCombo": s.max_combo,
		&"rage": snappedf(s.rage, 0.01),
		&"inRage": s.in_rage,
		&"rageT": snappedf(s.rage_t, 0.01),
		&"king": s.king != null,
		&"kingArmorBroken": s.king != null and s.king.armor_broken,
		&"kingPhase": s.king_phase,
		&"kingWarning": s.king_warning,
		&"kingWarnX": s.king_warn_x,
		&"nobleWarning": s.noble_warning,
		&"nobleWarnX": s.noble_warn_x,
		&"targets": s.targets.size(),
		&"elapsed": snappedf(s.elapsed, 0.01),
		&"tier": s.tier,
		&"kills": s.kills,
		&"noblesKilled": s.nobles_killed,
		&"gibs": s.gibs.size(),
		&"particles": s.particles.size(),
	}
