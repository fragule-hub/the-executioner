class_name Autoplay
extends RefCounted
## 自动演示 AI（对应原型 `updateAI`）：仅用于流程验证，不代表真人难度。
## 每 `balance.ai_interval` 秒行动一次：优先横斩最靠下的可计分目标；否则血怒中横斩在场国王。

const CANDIDATE_Y_TOP := 36.0
const CANDIDATE_Y_BOTTOM := 310.0
const SLASH_HALF_WIDTH := 44.0
const KING_SLASH_HALF_WIDTH := 46.0


static func update(sim: Simulation, dt: float) -> void:
	if not sim.autoplay or sim.state != Simulation.State.PLAYING:
		return
	sim.ai_timer -= dt
	if sim.ai_timer > 0.0:
		return
	sim.ai_timer = sim.balance.ai_interval
	var cand: Target = null
	for t: Target in sim.targets:
		if not t.alive:
			continue
		# 跳过国王（未血怒只格挡）与贵族（击杀要扣血）
		if t.def.immune_until_rage or t.def.hp_cost_on_kill > 0:
			continue
		if t.y <= CANDIDATE_Y_TOP or t.y >= CANDIDATE_Y_BOTTOM:
			continue
		if cand == null or t.y > cand.y:
			cand = t
	if cand != null:
		var dirx: float = 1.0 if cand.x < GameMath.W * 0.5 else -1.0
		sim.simulate_slash(
			cand.x - SLASH_HALF_WIDTH * dirx,
			cand.y + sim.rule_rng.rand(-8.0, 8.0),
			cand.x + SLASH_HALF_WIDTH * dirx,
			cand.y + sim.rule_rng.rand(-8.0, 8.0))
		return
	if sim.king != null and sim.king.alive and sim.in_rage:
		sim.simulate_slash(
			sim.king.x - KING_SLASH_HALF_WIDTH,
			sim.king.y + sim.rule_rng.rand(-4.0, 4.0),
			sim.king.x + KING_SLASH_HALF_WIDTH,
			sim.king.y + sim.rule_rng.rand(-4.0, 4.0))
