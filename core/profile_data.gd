class_name ProfileData
extends RefCounted
## 本机存档值对象（`user://profile.cfg`）：新手引导标记、记录排序偏好与处刑记录列表。
## 记录按追加顺序存放（上限 `ProfileDefs.MAX_RECORDS`，超出淘汰最旧）；展示排序返回新数组，不改内部顺序。

var tutorial_seen: bool = false
var sort_mode: StringName = ProfileDefs.DEFAULT_SORT
var records: Array[RunRecord] = []


## 追加一条记录；达到上限时先淘汰最旧（`time_unix` 最小，同时间保留先入者）再追加。
func add_record(rec: RunRecord) -> void:
	if rec == null:
		return
	while records.size() >= ProfileDefs.MAX_RECORDS:
		records.remove_at(_oldest_index())
	records.append(rec)


## 按 `mode` 排序后的副本：`score` = 分数降序 → 存活降序 → 时间降序；`time` = 时间降序；同级保持追加顺序。
func sorted_records(mode: StringName) -> Array[RunRecord]:
	var recs: Array[RunRecord] = records
	var order: Array[int] = []
	order.resize(recs.size())
	for i: int in range(recs.size()):
		order[i] = i
	if mode == ProfileDefs.SORT_TIME:
		order.sort_custom(func(a: int, b: int) -> bool:
			var ta: int = recs[a].time_unix
			var tb: int = recs[b].time_unix
			if ta != tb:
				return ta > tb
			return a < b
		)
	else:
		order.sort_custom(func(a: int, b: int) -> bool:
			var ra: RunRecord = recs[a]
			var rb: RunRecord = recs[b]
			if ra.score != rb.score:
				return ra.score > rb.score
			if not is_equal_approx(ra.elapsed, rb.elapsed):
				return ra.elapsed > rb.elapsed
			if ra.time_unix != rb.time_unix:
				return ra.time_unix > rb.time_unix
			return a < b
		)
	var out: Array[RunRecord] = []
	for i: int in order:
		out.append(recs[i])
	return out


func best_score() -> int:
	var best: int = 0
	for rec: RunRecord in records:
		best = maxi(best, rec.score)
	return best


func regicide_count() -> int:
	var count: int = 0
	for rec: RunRecord in records:
		if rec.is_regicide():
			count += 1
	return count


func total_runs() -> int:
	return records.size()


func to_dict() -> Dictionary:
	var entries: Array = []
	for rec: RunRecord in records:
		entries.append(rec.to_dict())
	return {
		"version": ProfileDefs.VERSION,
		"tutorial_seen": tutorial_seen,
		"sort_mode": String(sort_mode),
		"records": entries,
	}


## 整体载入并校验：类型不符回落默认；非字典条目跳过；超过上限按时间保留最新。
func from_dict(raw: Variant) -> void:
	tutorial_seen = false
	sort_mode = ProfileDefs.DEFAULT_SORT
	records.clear()
	if not (raw is Dictionary):
		return
	var d: Dictionary = raw as Dictionary
	var seen_raw: Variant = d.get("tutorial_seen", false)
	if seen_raw is bool:
		tutorial_seen = bool(seen_raw)
	var sort_raw: Variant = d.get("sort_mode", "")
	if sort_raw is String or sort_raw is StringName:
		var sort_name: StringName = StringName(sort_raw)
		if ProfileDefs.is_valid_sort(sort_name):
			sort_mode = sort_name
	var entries: Variant = d.get("records", [])
	if entries is Array:
		for entry: Variant in (entries as Array):
			if entry is Dictionary:
				records.append(RunRecord.from_dict(entry))
	while records.size() > ProfileDefs.MAX_RECORDS:
		records.remove_at(_oldest_index())


## 最旧记录的索引：`time_unix` 最小；同时间取靠后（先入者保留）。
func _oldest_index() -> int:
	var oldest: int = 0
	for i: int in range(1, records.size()):
		if records[i].time_unix <= records[oldest].time_unix:
			oldest = i
	return oldest
