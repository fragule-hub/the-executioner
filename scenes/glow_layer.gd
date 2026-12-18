class_name GlowLayer
extends Node2D
## 叠加发光层（`CanvasItemMaterial.BLEND_MODE_ADD`）：火光光晕、贵族 / 国王出场底部金光预警、目标光环、怒气光晕、
## 受击闪白、格挡冲击环、刀光轨迹、命中闪线与高亮冲击特效（对应原型 Canvas 的 `lighter`）。
## 由 `ArenaView` 创建并注入 `Simulation` 与贴图表；坐标与 `ArenaView` 相同，跟随震屏偏移。

## 火把：[x, y, 火焰缩放, 闪烁种子, 光晕半径]（`ArenaView` 画火焰帧，本层画光晕）。
## 坐标对齐 `bg.png` 自带烛芯：左侧双头吊灯烛体中心 (181.5,136)/(213.5,136)，右墙壁烛 (438.5,70)。
const TORCHES: Array = [
	[182.0, 139.0, 0.5, 1.3, 18.0],
	[214.0, 137.0, 0.5, 2.7, 18.0],
	[439.0, 76.0, 0.5, 4.1, 22.0],
]
## 由本层叠加绘制的冲击特效（其余特效由 `ArenaView` 普通混合绘制）。
const IMPACT_FX: Array[StringName] = [&"impact_white", &"impact_yellow"]

var _sim: Simulation
var _tex: Dictionary[StringName, Texture2D] = {}
var _fx_tex: Dictionary[StringName, Texture2D] = {}
## 震屏强度系数（由 `ArenaView` 每帧按设置写入；与主场景层使用同一系数）。
var _shake_k: float = 1.0
## 火把柔边径向渐变（硬边圆盘叠加在暗墙上会出现可见圆斑）。
var _torch_glow: GradientTexture2D


func setup(sim: Simulation, tex: Dictionary[StringName, Texture2D], fx_tex: Dictionary[StringName, Texture2D]) -> void:
	_sim = sim
	_tex = tex
	_fx_tex = fx_tex


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_torch_glow = DrawUtils.radial_gradient(64, PackedFloat32Array([0.0, 0.4, 1.0]),
		PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.4), Color(1.0, 1.0, 1.0, 0.0)]))


func set_shake_scale(k: float) -> void:
	_shake_k = clampf(k, 0.0, 1.0)


func _draw() -> void:
	if _sim == null:
		return
	var base: Vector2 = (_sim.shake_offset * _shake_k).round()
	draw_set_transform(base, 0.0, Vector2.ONE)
	_draw_torch_glows()
	_draw_spawn_warnings()
	_draw_halos()
	_draw_broken_armor_marks()
	_draw_exec_glow()
	_draw_rings()
	_draw_cut_flashes()
	_draw_trail()
	_draw_flash_lines()
	_draw_target_flashes(base)
	_draw_impact_fx(base)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ============================================================
# 光晕（火把 / 目标环 / 怒气）
# ============================================================

func _draw_torch_glows() -> void:
	if _torch_glow == null:
		return
	var t: float = _sim.time
	for spec: Array in TORCHES:
		var x: float = float(spec[0])
		var y: float = float(spec[1])
		var seed_v: float = float(spec[3])
		var glow_r: float = float(spec[4]) + sin(t * 7.0 + seed_v) * 1.5
		var glow_a: float = 0.20 + 0.06 * sin(t * 9.0 + seed_v)
		draw_texture_rect(_torch_glow, Rect2(x - glow_r, y - 6.0 - glow_r, glow_r * 2.0, glow_r * 2.0), false,
			Color(Palette.TORCH_GLOW.r, Palette.TORCH_GLOW.g, Palette.TORCH_GLOW.b, glow_a))


# ============================================================
# 出场金光预警（贵族 / 国王在底部锁定 x 处升起光团）
# ============================================================

## 仅 `PLAYING` 绘制；先贵族后国王（国王更大更亮，叠在上层）。锚点在场地下沿 `(x, H)`，下半被视口裁掉。
func _draw_spawn_warnings() -> void:
	if _sim.state != Simulation.State.PLAYING or _torch_glow == null:
		return
	var b: BalanceConfig = _sim.balance
	var time: float = _sim.time
	_draw_spawn_warn(WarnDefs.spec(UnitDefs.NOBLE), _sim.noble_warning, b.noble_warning_duration, _sim.noble_warn_x, time)
	_draw_spawn_warn(WarnDefs.spec(UnitDefs.KING), _sim.king_warning, b.king_warning_duration, _sim.king_warn_x, time)


func _draw_spawn_warn(spec: WarnDefs.WarnSpec, remaining: float, total: float, x: float, time: float) -> void:
	if spec == null or remaining <= 0.0 or total <= 0.0:
		return
	var a_outer: float = SpawnWarn.outer_alpha(spec, remaining, total, time)
	var a_core: float = SpawnWarn.core_alpha(spec, remaining, total, time)
	var k: float = SpawnWarn.scale(spec, remaining, total, time)
	if k <= 0.0 or (a_outer <= 0.0 and a_core <= 0.0):
		return
	var base_y: float = GameMath.H
	# 国王底沿亮带（宽 = band_w × 生长倍率，居中 y = H - 2）
	if spec.band_w > 0.0 and spec.band_h > 0.0 and a_outer > 0.0:
		var band_w: float = spec.band_w * k
		draw_rect(Rect2(x - band_w * 0.5, base_y - 2.0 - spec.band_h * 0.5, band_w, spec.band_h),
			Color(Palette.GOLD_BRIGHT.r, Palette.GOLD_BRIGHT.g, Palette.GOLD_BRIGHT.b, a_outer * 0.9), true)
	if a_outer > 0.0:
		var orx: float = spec.outer_rx * k
		var ory: float = spec.outer_ry * k
		draw_texture_rect(_torch_glow, Rect2(x - orx, base_y - ory, orx * 2.0, ory * 2.0), false,
			Color(spec.outer_color.r, spec.outer_color.g, spec.outer_color.b, a_outer))
	if a_core > 0.0:
		var crx: float = spec.core_rx * k
		var cry: float = spec.core_ry * k
		draw_texture_rect(_torch_glow, Rect2(x - crx, base_y - cry, crx * 2.0, cry * 2.0), false,
			Color(spec.core_color.r, spec.core_color.g, spec.core_color.b, a_core))


func _draw_halos() -> void:
	var time: float = _sim.time
	for t: Target in _sim.targets:
		if not t.alive:
			continue
		var halo: UnitDefs.HaloDef = t.def.visual.halo
		if halo == null:
			continue
		if halo.panic_only and not t.panic:
			continue
		var phase: float = t.phase if halo.use_phase else 0.0
		var a: float = halo.alpha_base + halo.alpha_amp * sin(time * halo.alpha_freq + phase)
		var r: float = halo.radius + sin(time * halo.radius_freq) * halo.radius_amp
		draw_circle(Vector2(t.x, t.y), r, Color(halo.color.r, halo.color.g, halo.color.b, a))


## 国王碎甲持续标记：围绕国王的金 / 赤双细环呼吸脉动（血怒结束后仍保留，直到回座或弑君）。
func _draw_broken_armor_marks() -> void:
	var time: float = _sim.time
	for t: Target in _sim.targets:
		if not t.alive or not t.armor_broken:
			continue
		var a: float = 0.42 + 0.18 * sin(time * 7.0)
		var r: float = 46.0 + sin(time * 7.0) * 1.5
		draw_arc(Vector2(t.x, t.y), r, 0.0, TAU, 40, Color(Palette.GOLD_BRIGHT.r, Palette.GOLD_BRIGHT.g, Palette.GOLD_BRIGHT.b, a), 2.0, true)
		draw_arc(Vector2(t.x, t.y), r + 3.0, 0.0, TAU, 40, Color(Palette.ALERT.r, Palette.ALERT.g, Palette.ALERT.b, a * 0.55), 1.5, true)


func _draw_exec_glow() -> void:
	if _sim.in_rage and _sim.state != Simulation.State.HANGING:
		var t: float = _sim.time
		var pulse: float = 0.18 + 0.05 * sin(t * 12.0)
		draw_circle(Vector2(36.0, 322.0), 62.0 + sin(t * 10.0) * 3.0,
			Color(Palette.EXEC_RAGE_GLOW.r, Palette.EXEC_RAGE_GLOW.g, Palette.EXEC_RAGE_GLOW.b, pulse))


# ============================================================
# 受击闪白 / 冲击环 / 刀光 / 闪线 / 高亮冲击特效
# ============================================================

func _draw_target_flashes(base: Vector2) -> void:
	var time: float = _sim.time
	for t: Target in _sim.targets:
		if not t.alive or t.hit_flash <= 0.0:
			continue
		var tex: Texture2D = _tex.get(t.sheet)
		if tex == null:
			continue
		var dy: float = roundf(t.y - float(t.sh) * 0.5 + t.bob_offset(time))
		var region: Rect2 = t.frame_region()
		var fa: float = minf(1.0, t.hit_flash * 6.0)
		var dest := Rect2(-roundf(float(t.sw) * 0.5), dy, float(t.sw), float(t.sh))
		if t.flip:
			draw_set_transform(base + Vector2(roundf(t.x), 0.0), 0.0, Vector2(-1.0, 1.0))
			draw_texture_rect_region(tex, dest, region, Color(1.0, 1.0, 1.0, fa))
			draw_set_transform(base, 0.0, Vector2.ONE)
		else:
			dest.position.x = roundf(t.x - float(t.sw) * 0.5)
			draw_texture_rect_region(tex, dest, region, Color(1.0, 1.0, 1.0, fa))


func _draw_rings() -> void:
	for r: Ring in _sim.rings:
		if r.delay > 0.0:
			continue
		var k: float = clampf(r.life / r.max_life, 0.0, 1.0)
		var c1: Color = Color(r.color.r, r.color.g, r.color.b, k * 0.95)
		draw_arc(Vector2(r.x, r.y), r.r, 0.0, TAU, 64, c1, maxf(1.0, r.width * k), true)
		var c2: Color = Color(r.color.r, r.color.g, r.color.b, k * 0.35)
		draw_arc(Vector2(r.x, r.y), r.r * 0.72, 0.0, TAU, 64, c2, maxf(1.0, r.width * 0.45 * k), true)


func _draw_cut_flashes() -> void:
	for c: CutFlash in _sim.cut_flashes:
		if c.delay > 0.0:
			continue
		var k: float = clampf(c.life / maxf(0.0001, c.max_life), 0.0, 1.0)
		# 白热切口：暖色光晕 + 白芯（叠加混合）
		draw_line(Vector2(c.x1, c.y1), Vector2(c.x2, c.y2), Color(Palette.CUT_GLOW.r, Palette.CUT_GLOW.g, Palette.CUT_GLOW.b, 0.55 * k), 5.0 * k + 1.5, true)
		draw_line(Vector2(c.x1, c.y1), Vector2(c.x2, c.y2), Color(Palette.CUT_CORE.r, Palette.CUT_CORE.g, Palette.CUT_CORE.b, 0.98 * k), 2.2 * k + 0.8, true)


func _draw_trail() -> void:
	var n: int = _sim.trail.size()
	if n < 2:
		return
	var time: float = _sim.time
	var b: BalanceConfig = _sim.balance
	var heat: float = _sim.combo_heat()
	var in_rage: bool = _sim.in_rage
	# 刀光随热度由白/红转为金红；血怒再偏红金
	var outer_base: Color = Palette.TRAIL_OUTER_LOW.lerp(Palette.TRAIL_OUTER_HIGH, heat)
	var core_base: Color = Palette.TRAIL_CORE_LOW.lerp(Palette.TRAIL_CORE_HIGH, heat)
	if in_rage:
		outer_base = outer_base.lerp(Palette.TRAIL_RAGE_OUTER, 0.65)
		core_base = core_base.lerp(Palette.TRAIL_RAGE_CORE, 0.5)
	var rage_w: float = 1.25 if in_rage else 1.0
	for pass_i: int in range(2):
		for i: int in range(1, n):
			var a_p: TrailPoint = _sim.trail[i - 1]
			var b_p: TrailPoint = _sim.trail[i]
			var ttl: float = maxf(0.0001, b_p.ttl)
			var age: float = clampf(1.0 - (time - b_p.t) / ttl, 0.0, 1.0)
			if age <= 0.0:
				continue
			var fast: float = clampf(b_p.fast, 0.0, 1.0)
			var col: Color
			var width: float
			if pass_i == 0:
				col = Color(outer_base.r, outer_base.g, outer_base.b, (0.35 if in_rage else 0.30) * (0.55 + 0.45 * fast) * age)
				width = lerpf(b.trail_outer_width_slow, b.trail_outer_width_fast, fast) * rage_w * age + 2.0
			else:
				col = Color(core_base.r, core_base.g, core_base.b, 0.95 * (0.78 + 0.22 * fast) * age)
				width = lerpf(b.trail_core_width_slow, b.trail_core_width_fast, fast) * rage_w * age + 1.0
			draw_line(Vector2(a_p.x, a_p.y), Vector2(b_p.x, b_p.y), col, width, true)


func _draw_flash_lines() -> void:
	for f: FlashLine in _sim.flash_lines:
		var a: float = clampf(f.life / f.max_life, 0.0, 1.0)
		draw_line(Vector2(f.x1, f.y1), Vector2(f.x2, f.y2), Color(Palette.FLASH_LINE_GLOW.r, Palette.FLASH_LINE_GLOW.g, Palette.FLASH_LINE_GLOW.b, 0.35 * a), 8.0 * a + 2.0, true)
		draw_line(Vector2(f.x1, f.y1), Vector2(f.x2, f.y2), Color(Palette.WHITE.r, Palette.WHITE.g, Palette.WHITE.b, 0.95 * a), 2.5 * a + 0.5, true)


func _draw_impact_fx(base: Vector2) -> void:
	for f: FxEffect in _sim.fx:
		if not IMPACT_FX.has(f.kind) or f.delay > 0.0:
			continue
		var tex: Texture2D = _fx_tex.get(f.kind)
		if tex == null:
			continue
		var region: Rect2 = SpriteDefs.fx_frame_region(f.kind, f.t, f.dur)
		if region.size.x <= 0.0:
			continue
		var w: float = region.size.x * f.scale
		var h: float = region.size.y * f.scale
		draw_set_transform(base + Vector2(f.x, f.y), f.rot, Vector2.ONE)
		draw_texture_rect_region(tex, Rect2(-w * 0.5, -h * 0.5, w, h), region, Color(1.0, 1.0, 1.0, f.alpha))
	draw_set_transform(base, 0.0, Vector2.ONE)
