class_name Loc
extends RefCounted
## 本地化的唯一入口（薄封装）：语言切换走 `TranslationServer.set_locale`，取词走 `translate`。
## 文案 key 与中英译文在 `data/locale/strings.csv`；同一 key 的多行文案用 `|` 分隔单元格，`lines()` 拆行。

## 多行文案的行分隔符（CSV 单元格内用，避免换行破坏表格）。
const LINE_SEP := "|"

static var _locale: StringName = LocaleDefs.FALLBACK


## 切换语言：非法语言回落到 `LocaleDefs.FALLBACK`，并把 `TranslationServer` 一起对齐（幂等）。
static func set_locale(locale: StringName) -> void:
	var next: StringName = locale if LocaleDefs.has(locale) else LocaleDefs.FALLBACK
	_locale = next
	TranslationServer.set_locale(String(next))


## 当前语言。
static func current() -> StringName:
	return _locale


## 系统语言（本机设置）对应的本项目语言：仅用于首次启动的默认值。
static func system_locale() -> StringName:
	return LocaleDefs.pick_locale(OS.get_locale())


## 取词：key 为空返回空串；缺失的 key 由 `TranslationServer` 回落到 fallback 语言。
static func t(key: StringName) -> String:
	if key == &"":
		return ""
	return TranslationServer.translate(String(key))


## 带参数的取词：`%s` / `%d` 由调用方按 key 的占位符给出。
static func tf(key: StringName, args: Array) -> String:
	return t(key) % args


## 多行文案：按 `|` 拆行（中英行数可不同）。
static func lines(key: StringName) -> PackedStringArray:
	return t(key).split(LINE_SEP, false)