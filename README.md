# 刽子手 The Executioner

> 类水果忍者、奇幻像素、黑色讽刺的 2D 街机斩击游戏，使用 **Godot 4.8-stable** 制作。

你站在处刑场的左下角，是这里的刽子手；国王坐在右下角，最喜欢的事就是观看处刑。为了看得清楚，他要求每次处刑时都要将犯人抛到空中——你必须赶在犯人落地之前，拖动鼠标将他们一一斩杀。

## 玩法

- **拖动鼠标斩击**：按住左键拖动，划过的敌人会被刀光切开；滑出窗口再拖回来还能接着这一刀。
- **名誉就是生命**：初始 3 点名誉。犯人从左、右、下侧出界会丢名誉；误杀被抛上天的贵族也会丢名誉。名誉归零，你就会被国王吊死。
- **铠甲与血怒**：有些犯人穿着铠甲，需要斩击多次才能击杀，但每次斩杀都会积攒怒气。怒气满后进入**血怒**，任何铠甲都能一刀斩杀。
- **国王**：国王无聊时会亲自跃上半空近距离观刑。他身上的王家祖传铠甲会格挡一切斩击，每次命中只让你损失少量怒气——不过别担心，靠近斩他不会受罚。
- **弑君**：血怒期间如果国王在场，第一刀先击碎王铠，第二刀才能取他性命，迎来结局。
- **连击与加速**：连击会提高得分倍率，生存越久处刑节奏越快；恶魔骑士等精英敌人会带来更高风险与回报。

## 特色

- 640×360 逻辑分辨率的像素风画面，Nearest 最近邻缩放。
- 完整的流程界面：实景主界面、走入转场、对局、暂停、设置、教程、处刑记录、结算、结局、致谢。
- 中英双语界面与可调 CRT 全屏显像管特效（扫描线、色散、暗角、轻微桶形弯曲等）。
- 本地存档记录每局成绩（`user://profile.cfg`）与 12 项可持久化设置（`user://settings.cfg`）。
- 隐藏作弊模式（设置「体验」页右下角小星星彩蛋，仅在本次运行内生效，不写入存档）。

## 运行

1. 安装 **Godot 4.8-stable**（标准版即可）。
2. 在本仓库根目录用 Godot 打开 `project.godot`，按 `F5` 运行；或命令行执行 `godot --path .`。
3. 导出预设已包含 `Windows Desktop` 与 `Web`（`export_presets.cfg`）；首次导出前按 Godot 提示安装对应版本导出模板。

> 仓库只包含运行游戏所需的纯净源码与素材，不包含截图、文档、构建产物与测试框架。

## 许可

- **源代码**：以 **GNU Affero General Public License v3.0（AGPL-3.0）** 发布，全文见 [`LICENSE`](LICENSE)。
- **第三方素材与字体**：**不适用 AGPL-3.0**，各自遵循原作者发布时声明的许可与署名要求，详见 [`ASSETS_LICENSES.md`](ASSETS_LICENSES.md)。
- 如需再分发或商用本仓库中的美术、音乐、音效、字体，请先阅读对应许可并通过致谢中的链接核对原作者条款。

## 致谢

**制作人**：耀光

### 素材作者

- **美术**
  - [ansimuz](https://ansimuz.itch.io/) —《Castle Cellar》《Gothicvania》
  - [Clockwork Raven](https://clockworkraven.itch.io/) —《Human Pack 2》
  - [overboy](https://overboy.itch.io/) —《Knight_LVL2/3/4》
  - [zLizard](https://z-spider.itch.io/) —《Ornate Retro UI》
  - [Will Tice / unTied Games](https://untiedgames.itch.io/) —《Super Pixel Effects GIGAPACK》（需署名）
- **音效**
  - [Helton Yan](https://heltonyan.itch.io/) —《Pixel Combat》
  - [Chequered Ink](https://ci.itch.io/) —《400+ Sounds Pack》（CC0）
- **音乐**
  - [François Gérin-Lajoie](https://oragus.itch.io/) —《Mini 8-Bit Fantasy Music Pack》
- **字体**
  - 凤凰点阵体（Vonwaon Bitmap Font）— Haoyu Qiu，CC0
  - 缝合像素（Fusion Pixel Font）— TakWolf，SIL OFL 1.1
  - 粗柳坊新（CLFN 16 / 24）— DWNfonts，设计 ISAS / VileR，CC BY-SA 4.0

感谢以上作者无偿或有偿分享的优秀素材，也感谢 Godot Engine 与开源社区。