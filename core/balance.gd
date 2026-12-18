class_name BalanceConfig
extends Resource
## 《刽子手》全局可调数值表（规则与全局手感）。运行期实例是 `res://data/balance.tres`（由 `tools/make_balance.gd` 生成）。
## 单位专属数值（生命、判定、得分、怒气、受击/击杀反馈、出生轨迹）在 `data/unit_defs.gd`。
## 改数值先改 `docs/DESIGN.md`，再改这里与 tres。

@export_group("基础")
## 初始 / 最大生命（HUD 3 颗心）。
@export var max_hp: int = 3

@export_group("怒气")
@export var rage_max: float = 100.0
## 非血怒时每秒自然流失。
@export var rage_idle_decay: float = 1.0
## 血怒衰减 D(t) = base × (1 + growth × t)。
@export var rage_decay_base: float = 8.0
@export var rage_decay_growth: float = 0.15
## 进入血怒后第一次滴答音延迟。
@export var rage_tick_initial: float = 0.12
## 滴答间隔 = clamp(numerator / D, min, max)。
@export var rage_tick_numerator: float = 4.0
@export var rage_tick_min: float = 0.11
@export var rage_tick_max: float = 0.5

@export_group("连击与计分")
@export var combo_step: int = 5
@export var combo_multiplier_step: float = 0.5
@export var combo_multiplier_cap: float = 4.0
@export var multi_kill_step: float = 0.5

@export_group("命中判定")
## 判定半径额外余量（原型 `t.r + 1`）。
@export var hit_radius_bonus: float = 1.0
## 同一笔解除命中锁所需的离开距离余量（`r + 14`）。
@export var hit_lock_release_margin: float = 14.0
## 目标出界余量（x < -60、x > W+60、y > H+60）。
@export var offscreen_margin: float = 60.0
## 单段位移阈值：< 0.8px 忽略；< 2px 只记轨迹不判定。
@export var stroke_min_step: float = 0.8
@export var stroke_min_segment: float = 2.0
@export var slash_min_len: float = 1.0

@export_group("生成与档位")
@export var tier_duration: float = 32.0
@export var tier_speed_growth: float = 1.06
@export var spawn_timer_initial: float = 0.9
## 开局后首个必出铠甲所需的存活时间。
@export var first_armored_elapsed: float = 8.0
@export var armor_chance_base: float = 0.08
@export var armor_chance_per_tier: float = 0.035
@export var armor_chance_cap: float = 0.32
## 国王在场期间每次投掷的铠甲概率（含同批随从）。
@export var king_phase_armor_chance: float = 0.35
@export var spawn_interval_base: float = 1.25
@export var spawn_interval_decay: float = 0.92
@export var spawn_interval_min: float = 0.55
@export var spawn_interval_jitter_min: float = 0.86
@export var spawn_interval_jitter_max: float = 1.14
@export var king_phase_interval_min: float = 1.0
@export var king_phase_interval_max: float = 1.5
@export var rage_spawn_interval_mult: float = 0.6
@export var king_phase_spawn_timer_reset: float = 1.0
@export var champion_unlock_elapsed: float = 25.0
@export var champion_chance: float = 0.18

@export_group("贵族与国王排程")
@export var noble_timer_initial: float = 12.0
@export var noble_interval_normal_min: float = 12.0
@export var noble_interval_normal_max: float = 15.0
@export var noble_interval_rage_min: float = 6.0
@export var noble_interval_rage_max: float = 8.0
@export var noble_interval_king_min: float = 8.0
@export var noble_interval_king_max: float = 10.0
@export var noble_retry_delay: float = 0.35
## 贵族出场前的位置金光预警时长：`noble_timer` 进入最后这段时间时锁定出场 x、底部发光，到点生成。
@export var noble_warning_duration: float = 0.9
@export var king_cooldown_initial: float = 20.0
@export var king_cooldown_return_min: float = 18.0
@export var king_cooldown_return_max: float = 22.0
@export var king_warning_duration: float = 2.0

@export_group("手感与演出时长")
## 命中停顿（秒）：普通击杀越过约 40ms 的顿挫感知阈，重目标逐级加长（单位各自的停顿在 `UnitDefs`）。
@export var hitstop_rage: float = 0.05
## 一刀多杀的基础时停；每多杀 1 个追加 `hitstop_multi_kill_extra`，封顶 `hitstop_multi_kill_cap`。
@export var hitstop_multi_kill: float = 0.055
@export var hitstop_multi_kill_extra: float = 0.015
@export var hitstop_multi_kill_cap: float = 0.12
## 命中停顿期间视觉时钟（特效、粒子、弹字）的推进倍率：小于 1 制造凝滞感而不冻结画面。
@export var hitstop_visual_scale: float = 0.25
@export var shake_rage: float = 6.0
@export var shake_death: float = 6.0
@export var shake_miss: float = 5.5
## 多重奏 / 一刀多杀：震屏 = base + min(cap, 正确斩杀数)。
@export var shake_multi_kill_base: float = 3.0
@export var shake_multi_kill_cap: int = 4
## 方向性弹簧震屏：冲量初速 = 幅度 × gain；刚度决定回弹快慢，阻尼决定余震长短。
@export var shake_impulse_gain: float = 42.0
@export var shake_stiffness: float = 900.0
@export var shake_damping: float = 38.0
## 慢动作倍率与结束慢放。
@export var slowmo_scale: float = 0.35
@export var ending_slowmo: float = 1.0
@export var ending_slowmo_scale: float = 0.45
@export var ending_slowmo_time: float = 0.9
@export var rage_panic_slowmo: float = 0.28
## 闪屏初值。
@export var red_flash_rage: float = 0.68
@export var red_flash_death: float = 0.8
@export var red_flash_miss: float = 0.7
@export var white_flash_ending: float = 0.85
@export var shake_decay: float = 22.0
@export var red_flash_decay: float = 2.2
@export var white_flash_decay: float = 2.6
@export var ending_white_flash_decay: float = 2.4
## 吊死与结局的时序。
@export var hang_auto_gameover: float = 2.9
@export var hang_skip_delay: float = 0.6
@export var ending_restart_delay: float = 1.4
@export var ending_card_fade_start: float = 0.9
@export var ending_card_fade_duration: float = 0.5
## HUD 与提示。
@export var hint_time: float = 8.0
@export var tier_banner_time: float = 1.6
@export var trail_lifetime: float = 0.2
@export var flash_line_life: float = 0.14
## 处刑者姿态动画：起手 3 帧每帧 0.06s（≈16.7fps）；收招逆转起手 2 帧（帧 5 → 4）每帧 0.08s（≈12.5fps，比之前 0.12s 更利落，仍略慢于起手）。
@export var exec_attack_frame_step: float = 0.06
@export var exec_attack_end_frame_step: float = 0.08
## 拖动中鼠标停稳超过该时长，处刑者自行播完收招；必须大于起手总时长（3 × exec_attack_frame_step），
## 保证连续拖动一定完整播完起手进入命中定格。收招中再次移动直接回到命中定格，不回退到起手帧。
@export var exec_attack_stop_delay: float = 0.22
@export var slash_sound_stroke_gap: float = 0.09
@export var slash_sound_debug_gap: float = 0.06
@export var ai_interval: float = 0.11

@export_group("进阶手感")
## 击杀三拍：T0 切口高亮与重音 → +kill_gib_delay 半身分离/血雾/火花 → +kill_popup_delay 弹字 pop-in。
@export var kill_gib_delay: float = 0.035
@export var kill_popup_delay: float = 0.11
@export var popup_pop_time: float = 0.08
@export var popup_pop_scale: float = 0.3
@export var cut_flash_life: float = 0.05
## 刀光条带：速度参考（px/s）决定快划细亮长尾、慢划粗淡；抬手后加速溶解。
@export var trail_speed_ref: float = 1800.0
@export var trail_release_fade_rate: float = 4.0
@export var trail_slow_ttl_scale: float = 0.72
@export var trail_fast_ttl_scale: float = 1.27
@export var trail_outer_width_slow: float = 12.5
@export var trail_outer_width_fast: float = 7.0
@export var trail_core_width_slow: float = 4.4
@export var trail_core_width_fast: float = 2.0
## 按下瞬间的出刃闪（小白环）。
@export var blade_flash_life: float = 0.09
@export var blade_flash_radius: float = 16.0
## 命中精度：离圆心比例 ≤ precise_hit_ratio 为会心（更多火花、音高 +6%、局部白闪）。
@export var precise_hit_ratio: float = 0.45
@export var precise_spark_mult: float = 1.5
@export var precise_pitch_mul: float = 1.06
## 连击热度：combo 从 heat_combo_start 到 +heat_combo_span 线性 0→1；
## 驱动刀光白→金红、震屏/粒子/时停递增；每 combo_step 连音高 +1 半音，封顶 +12。
@export var heat_combo_start: float = 5.0
@export var heat_combo_span: float = 25.0
@export var heat_shake_bonus: float = 0.35
@export var heat_particle_bonus: float = 0.3
@export var hitstop_heat_bonus: float = 0.02
@export var combo_pitch_semitones_per_step: int = 1
@export var combo_pitch_cap_semitones: int = 12
## 多杀琶音：按命中顺序每个目标递增的半音数。
@export var multi_kill_pitch_step: int = 2
## 血怒中每次斩杀微慢动作（30ms ×0.5）。
@export var rage_kill_slowmo: float = 0.03
@export var rage_kill_slowmo_scale: float = 0.5
## 国王格挡时怒气条抖动时长。
@export var rage_bar_shake_time: float = 0.22
## 弑君：收尾金闪 / 暗角收紧再放开。
@export var ending_gold_flash: float = 0.6
@export var ending_gold_flash_decay: float = 2.2
@export var ending_vignette_tight_time: float = 0.22
@export var ending_vignette_release_time: float = 0.9
@export var ending_vignette_tight_scale: float = 0.75
## 刀光音：首次移动达到门槛后按速度映射音高/音量。
@export var slash_speed_sound_min_step: float = 6.0
@export var slash_speed_pitch_min: float = 0.9
@export var slash_speed_pitch_max: float = 1.35
@export var slash_speed_vol_min: float = 0.65
@export var slash_speed_vol_max: float = 1.0
