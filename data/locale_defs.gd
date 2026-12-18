class_name LocaleDefs
extends RefCounted
## 语言表（纯数据，不碰引擎与文件）：界面可选语言、系统语言码到本项目语言的映射、序号换算。
## 文案本体在 `data/locale/strings.csv`（导入为 `.translation`，由 `project.godot` 注册）。

const ZH: StringName = &"zh_CN"
const EN: StringName = &"en"
## 可选语言（顺序即设置页「语言」行的选项顺序与存档里的序号）。
const LOCALES: Array[StringName] = [ZH, EN]
## 选项显示名（CSV key）；两端同形，便于用本语言习惯显示。
const LABEL_KEYS: Array[StringName] = [&"locale.zh", &"locale.en"]
## 系统语言无法识别时的落点。
const FALLBACK: StringName = ZH


## 系统语言码 → 本项目语言：`zh*`（zh、zh_CN、zh_TW、zh_Hans…）归中文，其余归英文。
static func pick_locale(system_code: String) -> StringName:
	if system_code.strip_edges().to_lower().begins_with("zh"):
		return ZH
	return EN


static func index_of(locale: StringName) -> int:
	return LOCALES.find(locale)


static func has(locale: StringName) -> bool:
	return LOCALES.has(locale)


## 序号 → 语言；越界夹到合法范围（存档被改坏时也不会空着）。
static func locale_at(index: int) -> StringName:
	return LOCALES[clampi(index, 0, LOCALES.size() - 1)]


static func count() -> int:
	return LOCALES.size()