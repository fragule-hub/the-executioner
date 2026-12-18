class_name RunRecord
extends RefCounted
## 单条处刑记录：一局结束瞬间的成绩快照（纯值对象，不碰节点、文件与时钟；时间戳由 `Game` 注入）。
## 字段在 `from_dict` / `from_sim` 中逐项校验，非法值回落安全默认。

var score: int = 0
var elapsed: float = 0.0
var max_combo: int = 0
var kills: int = 0
var outcome: StringName = ProfileDefs.OUTCOME_HANGING
var time_unix: int = 0
## 保存时本地时间文本 `YYYY-MM-DD HH:MM`（展示取 `short_date()`）。
var date: String = ""


func is_regicide() -> bool:
	return outcome == ProfileDefs.OUTCOME_REGICIDE


## 列表右上角短日期 `MM-DD HH:MM`；不足长度时原样返回。
func short_date() -> String:
	if date.length() >= 16:
		return date.substr(5, 11)
	return date


func to_dict() -> Dictionary:
	return {
		"score": score,
		"elapsed": elapsed,
		"max_combo": max_combo,
		"kills": kills,
		"outcome": String(outcome),
		"time_unix": time_unix,
		"date": date,
	}


## 由存档字典还原并逐字段校验；未知 / 缺失字段回落默认值。
static func from_dict(raw: Variant) -> RunRecord:
	var rec := RunRecord.new()
	if not (raw is Dictionary):
		return rec
	var d: Dictionary = raw as Dictionary
	rec.score = maxi(0, _to_int(d.get("score", 0)))
	rec.elapsed = _to_nonneg_float(d.get("elapsed", 0.0))
	rec.max_combo = maxi(0, _to_int(d.get("max_combo", 0)))
	rec.kills = maxi(0, _to_int(d.get("kills", 0)))
	var outcome_raw: Variant = d.get("outcome", "")
	if outcome_raw is String or outcome_raw is StringName:
		var outcome_name: StringName = StringName(outcome_raw)
		if outcome_name == ProfileDefs.OUTCOME_REGICIDE:
			rec.outcome = ProfileDefs.OUTCOME_REGICIDE
	rec.time_unix = maxi(0, _to_int(d.get("time_unix", 0)))
	var date_raw: Variant = d.get("date", "")
	if date_raw is String:
		rec.date = date_raw
	return rec


## 从刚结束的一局取样：`outcome` 仅接受 `hanging / regicide`，其余回落 `hanging`。
static func from_sim(sim: Simulation, p_outcome: StringName, p_time_unix: int, p_date: String) -> RunRecord:
	var rec := RunRecord.new()
	if sim == null:
		return rec
	rec.score = maxi(0, sim.score)
	rec.elapsed = _to_nonneg_float(sim.elapsed)
	rec.max_combo = maxi(0, sim.max_combo)
	rec.kills = maxi(0, sim.kills)
	rec.outcome = ProfileDefs.OUTCOME_REGICIDE if p_outcome == ProfileDefs.OUTCOME_REGICIDE else ProfileDefs.OUTCOME_HANGING
	rec.time_unix = maxi(0, p_time_unix)
	rec.date = p_date
	return rec


static func _to_int(v: Variant) -> int:
	if v is int:
		return v
	if v is float:
		var f: float = v
		if is_nan(f) or is_inf(f):
			return 0
		return int(f)
	return 0


static func _to_nonneg_float(v: Variant) -> float:
	if v is int:
		return float(maxi(0, v))
	if v is float:
		var f: float = v
		if is_nan(f) or is_inf(f) or f < 0.0:
			return 0.0
		return f
	return 0.0
