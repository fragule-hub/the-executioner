class_name ArenaView
extends Node2D
## 竞技场视图（对应原型 `render.js`）：场景、目标、半身、特效、氛围、HUD 与红白闪屏。
## 只读 `Simulation` 的字段；输入与规则推进由 `Main` / `Game` 负责。

const EXEC_X := -25.0
const EXEC_Y := 262.0
const CK_X := 470.0
const CK_Y := 222.0
const CK_W := 158.0
const CK_H := 132.0

const GameScript := preload("res://game/game.gd")

var _game: GameScript
var _sim: Simulation
var _flow: GameFlow
var _fonts: Dictionary[StringName, FontFile] = {}
var _tex: Dictionary[StringName, Texture2D] = {}
var _fx_tex: Dictionary[StringName, Texture2D] = {}
## 叠加发光子层：负责火光、光环、受击闪白、冲击环、刀光与闪线。
var _glow: GlowLayer
## 本帧震屏偏移（仅作用于场景层，不作用 HUD 与氛围）。
var _base: Vector2 = Vector2.ZERO
# 缓存渐变贴图
var _vignette: GradientTexture2D
var _rage_haze: GradientTexture2D
var _corner_glow: GradientTexture2D
var _panel_grad: GradientTexture2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_game = get_node("/root/Game") as GameScript
	_sim = _game.sim
	_flow = _game.flow
	_fonts = FontDefs.load_all()
	_tex = SpriteDefs.load_textures()
	_fx_tex = SpriteDefs.load_fx_textures()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = GlowLayer.new()
	_glow.name = "GlowLayer"
	_glow.material = mat
	_glow.setup(_sim, _tex, _fx_tex)
	add_child(_glow)
	# 暗角：半径 390 的圆（中心 0 alpha → r=90 仍 0 → r=390 alpha 0.58）
	_vignette = DrawUtils.radial_gradient(780, PackedFloat32Array([0.0, 90.0 / 390.0, 1.0]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.58)]))
	# 血怒红晕：半径 380，r=0 透明 → 0.65 处 0.08 → 边缘 0.28
	_rage_haze = DrawUtils.radial_gradient(760, PackedFloat32Array([0.0, 70.0 / 380.0, 0.65, 1.0]),
		PackedColorArray([
			Color(180.0 / 255.0, 20.0 / 255.0, 20.0 / 255.0, 0.0),
			Color(180.0 / 255.0, 20.0 / 255.0, 20.0 / 255.0, 0.0),
			Color(180.0 / 255.0, 20.0 / 255.0, 20.0 / 255.0, 0.08),
			Color(200.0 / 255.0, 10.0 / 255.0, 10.0 / 255.0, 0.28)]))
	# 看台烛光：半径 84 的暖色径向光
	_corner_glow = DrawUtils.radial_gradient(168, PackedFloat32Array([0.0, 1.0]),
		PackedColorArray([Color(1.0, 150.0 / 255.0, 80.0 / 255.0, 0.22), Color(1.0, 150.0 / 255.0, 80.0 / 255.0, 0.0)]))
	_panel_grad = DrawUtils.vertical_gradient(PackedFloat32Array([0.0, 0.5, 1.0]),
		PackedColorArray([Color("32101c"), Color("1e0a12"), Color("10060b")]))


## 设置绘制变换（在当前震屏偏移 `_base` 之上叠加局部变换）。
func _xform(pos: Vector2, rot: float = 0.0, scale_v: Vector2 = Vector2.ONE) -> void:
	draw_set_transform(_base + pos, rot, scale_v)


## 请求重绘本体与发光子层（主循环与截图脚本每帧调用）。
func request_redraw() -> void:
	queue_redraw()
	if _glow != null:
		_glow.queue_redraw()


func _draw() -> void:
	if _sim == null:
		return
	draw_rect(Rect2(0.0, 0.0, GameMath.W, GameMath.H), Color.BLACK, true)
	if not _tex.has(&"bg"):
		return
	var shake_k: float = _current_shake_k()
	if _glow != null:
		_glow.set_shake_scale(shake_k)
	_base = (_sim.shake_offset * shake_k).round()
	_xform(Vector2.ZERO)
	draw_texture(_tex[&"bg"], Vector2.ZERO)
	if _tex.has(&"frame"):
		draw_texture(_tex[&"frame"], Vector2.ZERO)
	_draw_torches()
	# 主界面实景待机时角色不在场（左下 / 右下留空）；`INTRO` 起走入，对局 / 结局就位
	if _sim.state != Simulation.State.MENU:
		_draw_corner_king()
		_draw_executioner()
	_draw_targets()
	_draw_gibs()
	_draw_fx()
	_draw_particles()
	_draw_popups()
	# 氛围、HUD 与全屏闪屏不跟随震屏
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_atmosphere()
	if _sim.state == Simulation.State.PLAYING:
		# HUD 入场：0.22s 从下方 6px 淡入上移到位（`hud_reveal_t` 归零后恒显）
		var reveal: float = 0.0
		if FlowDefs.HUD_REVEAL_TIME > 0.0:
			reveal = clampf(_sim.hud_reveal_t / FlowDefs.HUD_REVEAL_TIME, 0.0, 1.0)
		var hud_alpha: float = 1.0 - reveal
		var hud_dy: float = FlowDefs.HUD_REVEAL_RISE * reveal
		if hud_alpha > 0.0:
			draw_set_transform(Vector2(0.0, hud_dy), 0.0, Vector2.ONE)
			_draw_hud(hud_alpha)
			# 账本层弹字画在 HUD 坐标系（不随震屏、仅 playing 显示）
			_draw_ledger_popups(hud_dy, hud_alpha)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var flash_k: float = _current_flash_k()
	if _sim.red_flash > 0.0 and flash_k > 0.0:
		var ra: float = minf(0.5, _sim.red_flash * 0.55) * flash_k
		draw_rect(Rect2(0.0, 0.0, GameMath.W, GameMath.H), Color(Palette.RED_SCREEN.r, Palette.RED_SCREEN.g, Palette.RED_SCREEN.b, ra), true)
	if _sim.white_flash > 0.0 and flash_k > 0.0:
		draw_rect(Rect2(0.0, 0.0, GameMath.W, GameMath.H), Color(Palette.WHITE.r, Palette.WHITE.g, Palette.WHITE.b, minf(0.92, _sim.white_flash) * flash_k), true)
	if _sim.gold_flash > 0.0 and flash_k > 0.0:
		draw_rect(Rect2(0.0, 0.0, GameMath.W, GameMath.H), Color(Palette.GOLD_SCREEN.r, Palette.GOLD_SCREEN.g, Palette.GOLD_SCREEN.b, minf(0.55, _sim.gold_flash * 0.55) * flash_k), true)
	if _glow != null:
		_glow.queue_redraw()


func _draw_sheet(key: StringName, frame: int, fw: int, fh: int, dest: Rect2, mod: Color = Color.WHITE) -> void:
	var tex: Texture2D = _tex.get(key)
	if tex == null:
		return
	draw_texture_rect_region(tex, dest, Rect2(float(frame * fw), 0.0, float(fw), float(fh)), mod)


## 设置里的震屏 / 闪屏强度（0..1，100% 保持原有手感）；未注入流程时按 100%。
func _current_shake_k() -> float:
	if _flow == null:
		return 1.0
	return clampf(_flow.settings.shake / 100.0, 0.0, 1.0)


func _current_flash_k() -> float:
	if _flow == null:
		return 1.0
	return clampf(_flow.settings.flash / 100.0, 0.0, 1.0)


# ============================================================
# 火光与角落国王看台
# ============================================================

func _draw_torches() -> void:
	var fire_tex: Texture2D = _fx_tex.get(&"fire")
	if fire_tex == null:
		return
	var t: float = _sim.time
	for spec: Array in GlowLayer.TORCHES:
		_flame(fire_tex, t, float(spec[0]), float(spec[1]), float(spec[2]), float(spec[3]))


func _flame(fire_tex: Texture2D, t: float, x: float, y: float, scale_v: float, seed_v: float) -> void:
	var frame: int = posmod(int(floorf(t * SpriteDefs.FIRE_FPS + seed_v * 5.0)), SpriteDefs.FIRE_FRAMES)
	var w: float = roundf(32.0 * scale_v)
	var h: float = roundf(32.0 * scale_v)
	draw_texture_rect_region(fire_tex, Rect2(roundf(x - w * 0.5), roundf(y - h * 0.82), w, h), Rect2(float(frame * 32), 0.0, 32.0, 32.0))


func _draw_bubble(x: float, y: float, text: String, color: Color) -> void:
	var w: float = maxf(24.0, float(text.length()) * 9.0 + 14.0)
	draw_rect(Rect2(x - w * 0.5 - 1.0, y - 13.0, w + 2.0, 17.0), Color("f4ecdc"), true)
	draw_rect(Rect2(x - w * 0.5 + 1.0, y - 11.0, w - 2.0, 13.0), Color("1a141c"), true)
	draw_rect(Rect2(x - 3.0, y + 4.0, 6.0, 2.0), Color("f4ecdc"), true)
	draw_rect(Rect2(x - 1.0, y + 6.0, 2.0, 2.0), Color("f4ecdc"), true)
	DrawUtils.draw_text(self, _fonts, text, x, y, 12.0, color, {"align": "center", "shadow": false})


## 走入缓动进度（0..1，ease-out cubic）；尚未到起步时刻为 0，走完为 1。
static func _intro_ease(t: float, delay: float, duration: float) -> float:
	if t <= delay:
		return 0.0
	if duration <= 0.0:
		return 1.0
	var p: float = clampf((t - delay) / duration, 0.0, 1.0)
	return 1.0 - pow(1.0 - p, 3.0)


## 看台水平位置：主界面开局走入时从右侧滑入到位；结算 / 结局重开时国王已在右下角就位。
static func corner_king_x(state: Simulation.State, intro_t: float, from_menu: bool) -> float:
	if state == Simulation.State.INTRO and from_menu:
		return lerpf(FlowDefs.INTRO_KING_START_X, FlowDefs.INTRO_KING_END_X,
			_intro_ease(intro_t, FlowDefs.INTRO_KING_DELAY, FlowDefs.INTRO_KING_TIME))
	return CK_X


func _draw_corner_king() -> void:
	var px: float = corner_king_x(_sim.state, _sim.intro_t, _sim.intro_from_menu)
	var py: float = CK_Y
	var pw: float = CK_W
	var ph: float = CK_H
	# 背板：暗红渐变 + 顶部烛光
	if _panel_grad != null:
		draw_texture_rect(_panel_grad, Rect2(px + 9.0, py + 9.0, pw - 18.0, ph - 18.0), false)
	if _corner_glow != null:
		draw_texture_rect(_corner_glow, Rect2(px + pw * 0.5 - 84.0, py + 60.0 - 84.0, 168.0, 168.0), false)
	# 细金线内框
	draw_rect(Rect2(px + 14.5, py + 14.5, pw - 29.0, ph - 29.0), Color(217.0 / 255.0, 169.0 / 255.0, 74.0 / 255.0, 0.34), false, 1.0)
	# 暗红花纹框
	var ui_tex: Texture2D = _tex.get(&"ui")
	DrawUtils.draw_ui9(self, ui_tex, SpriteDefs.UI_RECTS[&"frameLight"], px, py, pw, ph, 16, 1.0)
	var cx: float = px + pw * 0.5
	var feet: float = py + ph - 15.0
	var t: float = _sim.time
	if (_sim.king != null and _sim.king.alive) or _sim.state == Simulation.State.ENDING:
		# 王座空了：只剩王冠
		var crown_tex: Texture2D = _tex.get(&"crown")
		if crown_tex != null:
			draw_texture_rect_region(crown_tex, Rect2(roundf(cx - 45.0), roundf(py + ph * 0.5 - 8.0), 90.0, 36.0),
				Rect2(0.0, 0.0, float(SpriteDefs.CROWN_W), float(SpriteDefs.CROWN_H)), Color(1.0, 1.0, 1.0, 0.95))
		_draw_bubble(cx, py + 40.0, "...", Color("d8c8b8"))
		return
	var mood: StringName = _sim.king_mood
	if mood == &"none" or mood == &"":
		mood = &"idle"
	var frame: int = 0
	var ox: float = 0.0
	var oy: float = 0.0
	match mood:
		&"laugh":
			frame = SpriteDefs.KING_FRAME_LAUGH
			oy = roundf(sin(t * 18.0) * 3.0)
		&"angry":
			frame = SpriteDefs.KING_FRAME_ANGRY
			ox = roundf(sin(t * 42.0) * 2.0)
		&"watch":
			frame = SpriteDefs.KING_FRAME_WATCH
			ox = -3.0
			oy = 1.0
		&"panic":
			frame = SpriteDefs.KING_FRAME_PANIC
		_:
			var idle_frames: Array[int] = [SpriteDefs.KING_FRAME_IDLE_0, SpriteDefs.KING_FRAME_IDLE_1]
			frame = idle_frames[int(floorf(t * SpriteDefs.KING_IDLE_FPS)) % idle_frames.size()]
			oy = roundf(sin(t * SpriteDefs.KING_IDLE_FPS) * 1.5)
	_draw_sheet(SpriteDefs.KING_SHEET, frame, 48, 48, Rect2(roundf(cx - 48.0 + ox), roundf(feet - 92.0 + oy), 96.0, 96.0))
	if mood == &"laugh":
		_draw_bubble(cx, py + 32.0, Loc.t(&"arena.king_laugh"), Palette.GOLD)
	elif mood == &"angry":
		_draw_bubble(cx, py + 32.0, "!!", Palette.KING_SLAY_SUB)
	elif mood == &"watch":
		_draw_bubble(cx, py + 32.0, "…", Palette.GOLD_BRIGHT)


# ============================================================
# 刽子手
# ============================================================

## 处刑者是否在场：主界面 / 吊死 / 处刑结束不画；走入、对局与结局绘制。
static func shows_executioner(state: Simulation.State) -> bool:
	return state != Simulation.State.MENU and state != Simulation.State.HANGING and state != Simulation.State.GAMEOVER


func _draw_executioner() -> void:
	if not shows_executioner(_sim.state):
		return
	var exec_tex: Texture2D = _tex.get(SpriteDefs.EXEC_SHEET)
	if exec_tex == null:
		return
	var b: BalanceConfig = _sim.balance
	# 攻击姿态由 `ExecAnim` 决定（起手 / 定格 / 收招）；待机或非 playing 走待机循环
	var attack_frame: int = -1
	if _sim.state == Simulation.State.PLAYING:
		attack_frame = _sim.exec_anim.frame(b)
	var x: float = EXEC_X
	var y: float = EXEC_Y
	if _sim.state == Simulation.State.INTRO:
		# 走入：0.05s 起 0.78s ease-out 从画面外滑到站位；每 0.26s 一步、抬脚 4px；到位 0.12s 回弹落定
		var it: float = _sim.intro_t
		x = lerpf(FlowDefs.INTRO_EXEC_START_X, FlowDefs.INTRO_EXEC_END_X,
			_intro_ease(it, FlowDefs.INTRO_EXEC_DELAY, FlowDefs.INTRO_EXEC_TIME))
		var walk_t: float = it - FlowDefs.INTRO_EXEC_DELAY
		if walk_t > 0.0 and x < FlowDefs.INTRO_EXEC_END_X:
			var step_k: float = fposmod(walk_t, FlowDefs.INTRO_EXEC_STEP_INTERVAL) / FlowDefs.INTRO_EXEC_STEP_INTERVAL
			y -= roundf(sin(step_k * PI) * FlowDefs.INTRO_EXEC_STEP_AMP)
		var land_t: float = it - (FlowDefs.INTRO_EXEC_DELAY + FlowDefs.INTRO_EXEC_TIME)
		if land_t > 0.0 and land_t < 0.12:
			y += roundf(sin(land_t / 0.12 * PI) * 2.0)
	var w: float = float(SpriteDefs.EXEC_W)
	var h: float = float(SpriteDefs.EXEC_H)
	if attack_frame >= 0:
		# 固定站姿：只切挥砍帧，不随划痕方向旋转或镜像
		draw_texture_rect_region(exec_tex, Rect2(x, y, w, h), Rect2(float(attack_frame * SpriteDefs.EXEC_W), 0.0, w, h))
	else:
		if _sim.state != Simulation.State.INTRO:
			# 浮动用待机时钟：待机开始时从 0 起步，收招 → 待机不会带着随机相位上下跳
			y += roundf(sin(_sim.exec_anim.idle_clock * 2.1))
		var idle_frames: Array[int] = SpriteDefs.EXEC_IDLE_FRAMES
		var frame_idle: int = idle_frames[int(floorf(_sim.exec_anim.idle_clock * SpriteDefs.EXEC_IDLE_FPS)) % idle_frames.size()]
		draw_texture_rect_region(exec_tex, Rect2(x, y, w, h), Rect2(float(frame_idle * SpriteDefs.EXEC_W), 0.0, w, h))


# ============================================================
# 目标
# ============================================================

func _draw_targets() -> void:
	var list: Array[Target] = []
	for t: Target in _sim.targets:
		if t.alive:
			list.append(t)
	list.sort_custom(func(a: Target, b: Target) -> bool: return a.y < b.y)
	var time: float = _sim.time
	for t: Target in list:
		var dy: float = roundf(t.y - float(t.sh) * 0.5 + t.bob_offset(time))
		_draw_target_sprite(t, dy)
		if t.armor_broken:
			_draw_armor_cracks(t, time)
		# 光环与受击闪白由 `GlowLayer` 叠加绘制
		var vis: UnitDefs.VisualDef = t.def.visual
		if vis.hp_bar != null:
			_draw_hp_bar(t, vis.hp_bar)
		if vis.crown_marker:
			_draw_crown_marker(t, time)
		if t.panic and vis.panic_mark != "":
			DrawUtils.draw_text(self, _fonts, vis.panic_mark, t.x, t.y - float(t.sh) * 0.5 - 14.0, 20.0, Palette.PANIC,
				{"align": "center", "stroke": true, "strokeWidth": 3.0, "shadow": false})
	# 绘制变换已由 _draw_target_sprite 复位；兜底归位
	_xform(Vector2.ZERO)


## 碎甲裂纹（国王碎甲后持续到回座）：叠在精灵上的暗缝 + 金亮描边，随时间明暗呼吸。
func _draw_armor_cracks(t: Target, time: float) -> void:
	var x: float = roundf(t.x)
	var y: float = roundf(t.y)
	var pulse: float = 0.72 + 0.28 * sin(time * 7.0)
	var dark := Color(0.07, 0.03, 0.05, 0.92)
	var glow := Color(Palette.GOLD_BRIGHT.r, Palette.GOLD_BRIGHT.g, Palette.GOLD_BRIGHT.b, pulse)
	var lines: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(x + 22.0, y - 34.0), Vector2(x + 8.0, y - 14.0), Vector2(x + 14.0, y - 2.0), Vector2(x - 4.0, y + 14.0), Vector2(x + 2.0, y + 30.0)]),
		PackedVector2Array([Vector2(x - 26.0, y - 8.0), Vector2(x - 10.0, y + 2.0), Vector2(x - 16.0, y + 12.0), Vector2(x - 2.0, y + 22.0)]),
		PackedVector2Array([Vector2(x + 14.0, y - 2.0), Vector2(x + 30.0, y + 4.0)]),
	]
	for pts: PackedVector2Array in lines:
		draw_polyline(pts, dark, 3.0, true)
		draw_polyline(pts, glow, 1.2, true)


## 头顶耐久格（铠甲 2 格钢色 / 恶魔骑士 5 格金色；样式见 `UnitDefs.HpBarDef`）。
func _draw_hp_bar(t: Target, bar: UnitDefs.HpBarDef) -> void:
	var n: int = t.max_hp
	var total: float = float(n) * bar.width + float(n - 1) * bar.gap
	var bx: float = roundf(t.x - total * 0.5)
	var by: float = roundf(t.y - float(t.sh) * 0.5 - bar.y_offset)
	for i: int in range(n):
		draw_rect(Rect2(bx + float(i) * (bar.width + bar.gap) - 1.0, by - 1.0, bar.width + 2.0, 4.0), bar.back_color, true)
		var col: Color = bar.empty_color
		if i < t.hp:
			col = bar.alive_color
		draw_rect(Rect2(bx + float(i) * (bar.width + bar.gap), by, bar.width, 2.0), col, true)


## 贵族头顶小金冠标记（`def.visual.crown_marker`）。
func _draw_crown_marker(t: Target, time: float) -> void:
	DrawUtils.draw_noble_crown(self, roundf(t.x - 5.0), roundf(t.y - float(t.sh) * 0.5 - 12.0 + sin(time * 6.0) * 1.5))


func _draw_target_sprite(t: Target, dy: float) -> void:
	var tex: Texture2D = _tex.get(t.sheet)
	if tex == null:
		return
	var region: Rect2 = t.frame_region()
	if t.flip:
		_xform(Vector2(roundf(t.x), 0.0), 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect_region(tex, Rect2(-roundf(float(t.sw) * 0.5), dy, float(t.sw), float(t.sh)), region)
		_xform(Vector2.ZERO)
	else:
		draw_texture_rect_region(tex, Rect2(roundf(t.x - float(t.sw) * 0.5), dy, float(t.sw), float(t.sh)), region)


# ============================================================
# 半身、特效、环、粒子、轨迹、闪线、弹字
# ============================================================

func _draw_gibs() -> void:
	for g: Gib in _sim.gibs:
		var lifespan: float = 0.35 if g.kind == &"crown" else 0.28
		var alpha: float = clampf(g.life / lifespan, 0.0, 1.0)
		if alpha <= 0.0:
			continue
		_xform(Vector2(g.cx, g.cy), g.rot, Vector2.ONE)
		var tex: Texture2D = _tex.get(g.sheet)
		if tex != null:
			if g.no_clip:
				draw_texture_rect_region(tex,
					Rect2(-float(g.sw) * 0.5, -float(g.sh) * 0.5, float(g.sw), float(g.sh)),
					Rect2(0.0, 0.0, float(g.frame_w), float(g.frame_h)),
					Color(1.0, 1.0, 1.0, alpha))
			else:
				var poly: PackedVector2Array = GameMath.half_plane_rect_polygon(g.lx1, g.ly1, g.lx2, g.ly2, g.side, float(g.sw), float(g.sh))
				if poly.size() >= 3:
					var pts := PackedVector2Array()
					var uvs := PackedVector2Array()
					var cols := PackedColorArray()
					var fw: float = float(g.frame_w)
					var fh: float = float(g.frame_h)
					var swf: float = float(g.sw)
					var shf: float = float(g.sh)
					var fx0: float = float(g.frame * g.frame_w)
					var tex_w: float = float(tex.get_width())
					var tex_h: float = float(tex.get_height())
					for p: Vector2 in poly:
						pts.append(Vector2(p.x - swf * 0.5, p.y - shf * 0.5))
						var u: float = p.x / swf
						if g.flip:
							u = 1.0 - u
						uvs.append(Vector2((fx0 + u * fw) / tex_w, (p.y / shf) * fh / tex_h))
						cols.append(Color(1.0, 1.0, 1.0, alpha))
					draw_polygon(pts, cols, uvs, tex)
		_xform(Vector2.ZERO)


func _draw_fx() -> void:
	for f: FxEffect in _sim.fx:
		if GlowLayer.IMPACT_FX.has(f.kind) or f.delay > 0.0:
			continue
		var tex: Texture2D = _fx_tex.get(f.kind)
		if tex == null:
			continue
		var region: Rect2 = SpriteDefs.fx_frame_region(f.kind, f.t, f.dur)
		if region.size.x <= 0.0:
			continue
		var w: float = region.size.x * f.scale
		var h: float = region.size.y * f.scale
		_xform(Vector2(f.x, f.y), f.rot, Vector2.ONE)
		draw_texture_rect_region(tex, Rect2(-w * 0.5, -h * 0.5, w, h), region, Color(1.0, 1.0, 1.0, f.alpha))
	_xform(Vector2.ZERO)


func _draw_particles() -> void:
	for p: Particle in _sim.particles:
		if p.delay > 0.0:
			continue
		var a: float = clampf(p.life / p.max_life * 1.6, 0.0, 1.0)
		if a <= 0.0:
			continue
		var s: float = maxf(1.0, roundf(float(p.size)))
		draw_rect(Rect2(roundf(p.x - s * 0.5), roundf(p.y - s * 0.5), s, s), Color(p.color.r, p.color.g, p.color.b, a), true)


func _draw_popups() -> void:
	# 世界层弹字（目标层 / 播报层 / 就地提示）随震屏位移；账本层在 HUD 坐标系单独绘制
	for p: PopupText in _sim.popups:
		if p.layer == FeedbackDefs.Layer.LEDGER:
			continue
		_draw_popup_at(p, _base + Vector2(p.x, p.y))
	_xform(Vector2.ZERO)


func _draw_ledger_popups(hud_dy: float, hud_alpha: float) -> void:
	draw_set_transform(Vector2(0.0, hud_dy), 0.0, Vector2.ONE)
	for p: PopupText in _sim.popups:
		if p.layer != FeedbackDefs.Layer.LEDGER:
			continue
		_draw_popup_at(p, Vector2(p.x, p.y), hud_alpha)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 画一条弹字：`origin` 为它在本帧变换下的出生点（世界层含震屏偏移，账本层为 HUD 坐标）。
func _draw_popup_at(p: PopupText, origin: Vector2, global_alpha: float = 1.0) -> void:
	if p.delay > 0.0:
		return
	var fade: float = clampf(p.life / p.max_life * 2.2, 0.0, 1.0)
	var pop_total: float = maxf(0.0001, p.pop_time)
	var appear: float = clampf(p.pop_t / pop_total, 0.0, 1.0)
	var ease_t: float = 1.0 - pow(1.0 - appear, 3.0)
	var scale_v: float = lerpf(1.0 + _sim.balance.popup_pop_scale, 1.0, ease_t)
	if p.size >= 20.0:
		# 关键大数字：落定后继续极缓慢放大
		scale_v *= 1.0 + 0.05 * clampf(p.pop_t / maxf(0.0001, p.max_life), 0.0, 1.0)
	var alpha: float = fade * ease_t * clampf(global_alpha, 0.0, 1.0)
	if alpha <= 0.0:
		return
	var slide: float = (1.0 - ease_t) * 5.0
	draw_set_transform(origin + Vector2(0.0, slide), 0.0, Vector2(scale_v, scale_v))
	DrawUtils.draw_text(self, _fonts, p.text, 0.0, 0.0, p.size, p.color,
		{"align": "center", "stroke": true, "strokeWidth": 4.0 if p.size >= 20.0 else 3.0, "alpha": alpha})
	if not p.sub.is_empty():
		DrawUtils.draw_text(self, _fonts, p.sub, 0.0, p.size + 2.0, maxf(9.0, p.size * 0.62), p.sub_color,
			{"align": "center", "stroke": true, "strokeWidth": 2.0, "alpha": alpha, "shadow": false})


# ============================================================
# 氛围与 HUD
# ============================================================

func _draw_atmosphere() -> void:
	if _vignette != null:
		draw_texture_rect(_vignette, Rect2(GameMath.W * 0.5 - 390.0, GameMath.H * 0.5 - 390.0, 780.0, 780.0), false)
	if _sim.state == Simulation.State.ENDING and _vignette != null:
		# 弑君收尾：暗角先收紧再放开
		var b: BalanceConfig = _sim.balance
		var et: float = _sim.ending_t
		var tight: float = clampf(et / maxf(0.001, b.ending_vignette_tight_time), 0.0, 1.0)
		var rel: float = clampf((et - b.ending_vignette_tight_time) / maxf(0.001, b.ending_vignette_release_time - b.ending_vignette_tight_time), 0.0, 1.0)
		var amount: float = tight * (1.0 - rel)
		if amount > 0.0:
			var s: float = 780.0 * lerpf(1.0, b.ending_vignette_tight_scale, amount)
			draw_texture_rect(_vignette, Rect2(GameMath.W * 0.5 - s * 0.5, GameMath.H * 0.5 - s * 0.5, s, s), false, Color(1.0, 1.0, 1.0, amount))
	if _sim.in_rage:
		if _rage_haze != null:
			# 血怒：红晕随呼吸脉动
			var haze_a: float = 0.82 + 0.18 * sin(_sim.time * 12.0)
			draw_texture_rect(_rage_haze, Rect2(GameMath.W * 0.5 - 380.0, GameMath.H * 0.5 - 380.0, 760.0, 760.0), false, Color(1.0, 1.0, 1.0, haze_a))
		var la: float = 0.08 + 0.03 * sin(_sim.time * 12.0)
		var lc := Color(1.0, 138.0 / 255.0, 106.0 / 255.0, la)
		for i: int in range(16):
			var y: float = fmod(float(i * 47) + fmod(_sim.time * 260.0, GameMath.H), GameMath.H)
			var x: float = fmod(float(i * 113) + _sim.time * float(260 + i * 22), GameMath.W + 120.0) - 60.0
			draw_line(Vector2(x, y), Vector2(x + 26.0 + float(i % 4) * 14.0, y), lc, 1.5, true)


## HUD 绘制辅助：把 HUD 入场淡入系数 `a` 乘进图元的 alpha。
func _hud_rect(rect: Rect2, color: Color, a: float, filled: bool = true) -> void:
	if a <= 0.0:
		return
	var c := Color(color.r, color.g, color.b, color.a * a)
	if filled:
		draw_rect(rect, c, true)
	else:
		draw_rect(rect, c, false, 1.0)

func _hud_circle(pos: Vector2, radius: float, color: Color, a: float) -> void:
	if a <= 0.0:
		return
	draw_circle(pos, radius, Color(color.r, color.g, color.b, color.a * a))

## HUD 面板：半透明暗底 + 暗红花纹描边（`alpha` 为底色系数，`a` 为 HUD 入场淡入系数）。
func _hud_panel(ui_tex: Texture2D, x: float, y: float, w: float, h: float, bg: Color, alpha: float, a: float) -> void:
	draw_rect(Rect2(x + 6.0, y + 6.0, w - 12.0, h - 12.0), Color(bg.r, bg.g, bg.b, alpha * 0.84 * a), true)
	DrawUtils.draw_ui9(self, ui_tex, SpriteDefs.UI_RECTS[&"frameLight"], x, y, w, h, 16, 0.95 * a)

func _hud_text(text: String, x: float, y: float, size: float, color: Color, opts: Dictionary, a: float) -> void:
	var o: Dictionary = opts.duplicate()
	o["alpha"] = float(o.get("alpha", 1.0)) * a
	DrawUtils.draw_text(self, _fonts, text, x, y, size, color, o)


func _draw_hud(a: float) -> void:
	var ui_tex: Texture2D = _tex.get(&"ui")
	var t: float = _sim.time
	# 实际回复生命的 HUD 强调：心形绿晕 + 生命面板绿框 + 扩散弧，与账本层「HP +1」同拍点起
	var heal_p: float = 0.0
	var heal_k: float = 0.0
	if _sim.hp_gain_delay <= 0.0 and _sim.hp_gain_t > 0.0:
		var heal_style: PopupDefs.Style = PopupDefs.style(&"ledger_hp_gain")
		var heal_life: float = heal_style.life if heal_style != null else 0.8
		heal_p = clampf(1.0 - _sim.hp_gain_t / maxf(0.0001, heal_life), 0.0, 1.0)
		heal_k = (1.0 - heal_p) * clampf(heal_p * 10.0, 0.0, 1.0)
	# 生命
	_hud_panel(ui_tex, 8.0, 6.0, 126.0, 46.0, Color("140a10"), 0.9, a)
	if heal_k > 0.0:
		var hc: Color = Palette.HP_GAIN
		draw_rect(Rect2(7.0, 5.0, 128.0, 48.0), Color(hc.r, hc.g, hc.b, 0.85 * heal_k * a), false, 2.0)
		draw_arc(Vector2(71.0, 29.0), 24.0 + 42.0 * heal_p, 0.0, TAU, 40, Color(hc.r, hc.g, hc.b, 0.75 * (1.0 - heal_p) * a), 2.0, true)
	_hud_text(Loc.t(&"hud.hp"), 20.0, 35.0, 12.0, Color("e8c8a8"), {"shadow": false}, a)
	for i: int in range(3):
		var hx: float = 38.0 + float(i) * 28.0
		var hy: float = 17.0
		if i < _sim.hp:
			var ga: float = 0.32 + 0.06 * sin(t * 5.0 + float(i))
			_hud_circle(Vector2(hx + 13.0, hy + 12.0), 15.0, Color(Palette.HEART_GLOW.r, Palette.HEART_GLOW.g, Palette.HEART_GLOW.b, ga), a)
			if heal_k > 0.0:
				_hud_circle(Vector2(hx + 13.0, hy + 12.0), 16.0 + 3.0 * heal_k, Color(Palette.HP_GAIN.r, Palette.HP_GAIN.g, Palette.HP_GAIN.b, 0.42 * heal_k), a)
		var heart_key: StringName = &"heartFull" if i < _sim.hp else &"heartEmpty"
		DrawUtils.draw_ui(self, ui_tex, SpriteDefs.UI_RECTS[heart_key], hx, hy, 26.0, 23.0, a)
	# 血怒
	var rx: float = 176.0
	var ry: float = 6.0
	var rw: float = 288.0
	var rh: float = 46.0
	_hud_panel(ui_tex, rx, ry, rw, rh, Color("160a10"), 0.92, a)
	_hud_text(Loc.t(&"hud.rage"), rx + 18.0, ry + 27.0, 12.0, Palette.GOLD_BRIGHT if _sim.in_rage else Color("ffd8b0"), {"shadow": false}, a)
	var bar_off: Vector2 = Vector2.ZERO
	if _sim.rage_bar_t > 0.0:
		var shake_k: float = clampf(_sim.rage_bar_t / maxf(0.001, _sim.balance.rage_bar_shake_time), 0.0, 1.0)
		bar_off = Vector2(roundf(sin(t * 70.0) * 3.0 * shake_k), roundf(cos(t * 55.0) * 1.5 * shake_k))
	var bx: float = rx + 58.0 + bar_off.x
	var by: float = ry + 12.0 + bar_off.y
	var bw: float = rw - 126.0
	var bh: float = 11.0
	DrawUtils.draw_ui9(self, ui_tex, SpriteDefs.UI_RECTS[&"barDark"], bx, by, bw, bh, 4, a)
	var ix: float = bx + 3.0
	var iy: float = by + 2.0
	var iw: float = bw - 6.0
	var ih: float = 7.0
	var frac: float = clampf(_sim.rage / 100.0, 0.0, 1.0)
	var fw: float = roundf(iw * frac)
	if fw > 0.0:
		DrawUtils.draw_ui9(self, ui_tex, SpriteDefs.UI_RECTS[&"barRed"], ix, iy, maxf(4.0, fw), ih, 2, a)
		if _sim.in_rage:
			var pa: float = 0.3 + 0.18 * sin(t * 14.0)
			_hud_rect(Rect2(ix + 2.0, iy, maxf(0.0, fw - 4.0), ih), Color(1.0, 211.0 / 255.0, 106.0 / 255.0, pa), a)
		for i: int in range(1, 10):
			var tx: float = ix + floorf(iw * float(i) / 10.0)
			if tx < ix + fw:
				_hud_rect(Rect2(tx, iy, 1.0, ih), Color(0.0, 0.0, 0.0, 0.35), a)
	if _sim.in_rage:
		var mult: float = 1.0 + 0.15 * _sim.rage_t
		_hud_text("×%.2f" % mult, rx + rw - 18.0, ry + 27.0, 12.0, Color("ffd36a"), {"align": "right", "shadow": false}, a)
		if _sim.rage_t > 0.1:
			var ba: float = 0.35 + 0.2 * sin(t * 14.0)
			_hud_rect(Rect2(rx + 2.0, ry + 2.0, rw - 4.0, rh - 4.0), Color(1.0, 106.0 / 255.0, 74.0 / 255.0, ba), a, false)
	else:
		_hud_text("%d%%" % int(floorf(_sim.rage)), rx + rw - 18.0, ry + 27.0, 12.0, Color("e8c8b0"), {"align": "right", "shadow": false}, a)
	# 分数与连击
	_hud_panel(ui_tex, 488.0, 6.0, 144.0, 46.0, Color("140a10"), 0.9, a)
	_hud_text(Loc.t(&"hud.score"), 500.0, 22.0, 10.0, Color("b8a890"), {"shadow": false}, a)
	_hud_text(str(_sim.score).lpad(6, "0"), 622.0, 24.0, 16.0, Palette.GOLD, {"align": "right", "stroke": true, "strokeWidth": 2.0, "shadow": false}, a)
	_hud_text(Loc.tf(&"hud.combo", [str(_sim.combo)]), 500.0, 42.0, 10.0, Color("f0e6d8"), {"shadow": false}, a)
	var cmult: float = _sim.combo_multiplier(_sim.combo)
	_hud_text("×%.1f" % cmult, 622.0, 42.0, 11.0, Palette.GOLD_BRIGHT if cmult > 1.0 else Color("9a8a80"), {"align": "right", "shadow": false}, a)
	# 国王预警
	if _sim.state == Simulation.State.PLAYING and _sim.king_warning > 0.0:
		var wa: float = 0.72 + 0.28 * sin(t * 16.0)
		DrawUtils.draw_ui9(self, ui_tex, SpriteDefs.UI_RECTS[&"pillRed"], 204.0, 56.0, 232.0, 28.0, 10, 0.95 * a)
		_hud_text(Loc.t(&"hud.king_incoming"), 320.0, 76.0, 14.0, Palette.GOLD, {"align": "center", "shadow": false, "alpha": wa}, a)
	# 音效状态
	var muted: bool = _game.is_muted()
	_hud_text(Loc.t(&"hud.mute_on") if muted else Loc.t(&"hud.mute_off"), 632.0, 68.0, 9.0, Color("9a8a80"), {"align": "right", "shadow": false}, a)
	# 操作提示
	if _sim.state == Simulation.State.PLAYING and _sim.hint_t > 0.0:
		var ha: float = clampf(_sim.hint_t, 0.0, 1.0)
		_hud_panel(ui_tex, 220.0, 328.0, 200.0, 26.0, Color("0e0a12"), 0.8 * ha, a)
		_hud_text(Loc.t(&"hud.hint_drag"), 320.0, 346.0, 11.0, Color("e8d8c8"), {"align": "center", "shadow": false, "alpha": ha}, a)
