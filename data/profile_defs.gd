class_name ProfileDefs
extends RefCounted
## 本机存档常量（`user://profile.cfg`）：文件路径、版本、记录上限、结局 / 排序键与标签。
## 记录只存一局结束时的成绩快照；文件读写集中在 `ProfileStore`。

const DEFAULT_PATH := "user://profile.cfg"
const VERSION: int = 1
## 记录上限：超出淘汰最旧（按 `time_unix`，同时间先入者优先保留）。
const MAX_RECORDS: int = 50

## 结局类型：被吊死结算（`GAMEOVER`） / 血怒弑君结局（`ENDING`）。
const OUTCOME_HANGING: StringName = &"hanging"
const OUTCOME_REGICIDE: StringName = &"regicide"

## 记录屏排序：按分数 / 按时间。
const SORT_SCORE: StringName = &"score"
const SORT_TIME: StringName = &"time"
const DEFAULT_SORT: StringName = SORT_SCORE
const SORTS: Array[StringName] = [SORT_SCORE, SORT_TIME]


static func is_valid_sort(mode: StringName) -> bool:
	return mode == SORT_SCORE or mode == SORT_TIME


## 排序页签文案 key：`按分数` / `按时间`（显示时 `Loc.t`）。
static func sort_label_key(mode: StringName) -> StringName:
	if mode == SORT_TIME:
		return &"records.sort_time"
	return &"records.sort_score"


## 列表徽标文案 key：普通结局「处刑」，弑君「弑君」。
static func outcome_label_key(outcome: StringName) -> StringName:
	if outcome == OUTCOME_REGICIDE:
		return &"records.badge_regicide"
	return &"records.badge_hanging"
