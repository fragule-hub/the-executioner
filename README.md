# 刽子手 The Executioner

> 游戏内教程原文（5 页图文卡），使用 **Godot 4.8-stable** 制作。

## 处刑场

你在左下角，是刽子手，右下角的是国王。  
国王最喜欢的事就是观看处刑。

为了便于观看，他要求每次处刑时都要将犯人扔到空中，刽子手必须在犯人落地之前斩杀这些犯人。

拖动鼠标滑动，来斩杀这些犯人。

## 名誉与出界

犯人从窗口左、右、下侧离开视为出界，犯人出界会使你名誉受损。

你初始具有 3 点名誉，也可以理解为这是你的生命；当名誉归零时，你会被国王处死，换另一名刽子手上台。

## 铠甲与血怒

有时被抛出的犯人会身着盔甲，你必须对其进行多次斩击才能将其斩杀。

不过，你每次斩杀时都会叠加怒气；怒气满后会进入血怒状态，此时无论对方身着什么盔甲，你都能直接斩杀。

## 贵族

此外，国王兴致高涨时会将贵族也一起抛到空中，你必须避开他们；

意外斩杀贵族，会使你名誉受损。

## 国王

同时，国王在无聊时也会将自己抛到空中，来近距离观看处刑。他身着王家祖传的无敌盔甲，无论任何斩击都能无效。

因为能在如此近的距离观看让国王很是高兴，因此你在斩击时无需担心招惹他而避开他；但斩击永远无敌的盔甲还是会让怒气轻微降低。

现在，作为刽子手上任吧，期待你能活得久点。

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