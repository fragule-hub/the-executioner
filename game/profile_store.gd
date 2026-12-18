class_name ProfileStore
extends RefCounted
## 本机存档持久化（`ConfigFile` → `user://profile.cfg`）：`[meta]` 版本、`[profile]` 引导标记 / 排序、`[records]` 记录数组。
## 文件缺失 / 损坏回落默认存档；单条异常只跳过该条；空路径不读写（无头宿主 / 测试隔离，与 `SettingsStore` 同构）。

const DEFAULT_PATH := ProfileDefs.DEFAULT_PATH
const SECTION_META := "meta"
const SECTION_PROFILE := "profile"
const SECTION_RECORDS := "records"


## 读取存档：文件缺失 / 解析失败 → 默认对象；字段逐项校验。
static func load_profile(path: String = DEFAULT_PATH) -> ProfileData:
	var profile := ProfileData.new()
	if path.is_empty():
		return profile
	var cf := ConfigFile.new()
	if cf.load(path) != OK:
		return profile
	profile.from_dict({
		"tutorial_seen": cf.get_value(SECTION_PROFILE, "tutorial_seen", false),
		"sort_mode": cf.get_value(SECTION_PROFILE, "sort_mode", ProfileDefs.DEFAULT_SORT),
		"records": cf.get_value(SECTION_RECORDS, "entries", []),
	})
	return profile


## 写入存档；返回 `ConfigFile.save` 的结果码（空路径直接返回 `OK`，不写文件）。
static func save_profile(profile: ProfileData, path: String = DEFAULT_PATH) -> int:
	if path.is_empty() or profile == null:
		return OK
	var cf := ConfigFile.new()
	var entries: Array = []
	for rec: RunRecord in profile.records:
		entries.append(rec.to_dict())
	cf.set_value(SECTION_META, "version", ProfileDefs.VERSION)
	cf.set_value(SECTION_PROFILE, "tutorial_seen", profile.tutorial_seen)
	cf.set_value(SECTION_PROFILE, "sort_mode", String(profile.sort_mode))
	cf.set_value(SECTION_RECORDS, "entries", entries)
	return cf.save(path)
