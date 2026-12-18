shader_type canvas_item;
render_mode unshaded;
// CRT 全屏后处理：读整幅画面（屏幕纹理）后叠加老监视器观感。
// 所有效果由单个 `strength`（0–1，对应设置里的 0–100%）线性缩放；`strength = 0` 时原样输出。
// 上限都刻意保守：像素字仍锐利、四角 HUD 不被裁掉、不做高频闪烁。

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform float strength : hint_range(0.0, 1.0) = 0.6;
// 逻辑分辨率（640×360）：扫描线 / 色散按虚拟像素计算，与 `viewport` 拉伸对齐。
uniform vec2 resolution = vec2(640.0, 360.0);

const float BARREL = 0.006;      // 桶形畸变系数（100% 时边角内缩约 3–4px）
const float SCANLINE = 0.22;     // 奇数行压暗比例（100% 时）
const float ABERRATION = 0.0014; // 色散偏移（屏幕 UV，100% 时约 0.9px）
const float VIGNETTE = 0.18;     // 边角压暗（100% 时）
const float BAND = 0.030;        // 缓慢下移亮带亮度
const float FLICKER = 0.008;     // 低频亮度呼吸
const float LIFT = 0.05;         // 整体轻微提亮（模拟余辉）

void fragment() {
	vec2 uv = SCREEN_UV;
	if (strength <= 0.001) {
		COLOR = vec4(texture(screen_tex, uv).rgb, 1.0);
	} else {
		vec2 n = uv * 2.0 - 1.0;
		float r2 = dot(n, n);
		// 桶形畸变：越靠边外扩越多，四角因此露出少量黑边（圆角感）
		vec2 warped = 0.5 + (uv - 0.5) * (1.0 + BARREL * strength * r2);
		if (warped.x < 0.0 || warped.x > 1.0 || warped.y < 0.0 || warped.y > 1.0) {
			COLOR = vec4(0.0, 0.0, 0.0, 1.0);
		} else {
			// 色散：红 / 蓝通道沿屏幕径向小幅错位
			float off = ABERRATION * strength;
			vec3 col;
			col.r = texture(screen_tex, warped + n * off).r;
			col.g = texture(screen_tex, warped).g;
			col.b = texture(screen_tex, warped - n * off).b;
			// 扫描线：按虚拟像素行交替压暗（屏幕拉伸 2× 后每 2 行成一条）
			float row = floor(warped.y * resolution.y);
			float dark = mod(row, 2.0);
			col *= 1.0 - SCANLINE * strength * dark;
			// 暗角
			float edge = length(n) / 1.41421356;
			col *= 1.0 - VIGNETTE * strength * pow(edge, 2.5);
			// 缓慢下移的亮带 + 低频呼吸
			float band_y = fract(TIME * 0.07);
			float band = exp(-pow((warped.y - band_y) * 9.0, 2.0)) * BAND * strength;
			float flicker = 1.0 + sin(TIME * 1.3) * FLICKER * strength;
			col = col * (1.0 + LIFT * strength) * flicker + vec3(band);
			COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
		}
	}
}