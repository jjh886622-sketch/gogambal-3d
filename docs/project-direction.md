# 福翁麻将 / 赛博赌博街项目方向总览

更新时间：2026-06-17

这份文档是新对话入口。它只记录总方向、当前进度、文档索引和下一步。具体策划请阅读对应子文档。

## 新对话阅读顺序

建议新开对话时先读：

1. `docs/project-direction.md`
2. `docs/main-project-framework.md`
3. `docs/code-structure.md`

如果要做硬核游戏，再读：

```text
docs/hard-game-design.md
```

如果要做休闲游戏，再读：

```text
docs/casual-game-design.md
```

## 一句话定位

做一个移动端轻社交 3D 大富翁地图游戏：玩家投骰走赛博赌博街，通过资源、事件、商店、休闲小游戏和硬核小游戏养成基地，最终解锁并挑战 Boss。

## 当前核心判断

- 大富翁 3D 地图是主体验，不能剔除。
- 麻将小丑牌是硬核小游戏模块，不是整个产品本体。
- 休闲小游戏用于丰富节奏，主要产出辅助卡。
- 辅助卡服务硬核小游戏，提高成功率或增加策略空间。
- 基地建筑不是棋盘格。基地是独立升级系统，棋盘格只负责触发事件和小游戏。
- 未来差异化重点是 3D 场景、轻社交、多小游戏和赛博赌博街包装。

## 已拆分策划文档

### 主项目背景和框架

文件：

```text
docs/main-project-framework.md
```

内容：

- 产品定位。
- 主循环。
- 棋盘格类型。
- 资源定位。
- 基地升级。
- 节奏目标。
- Godot 和 H5 技术方向。

### 硬核游戏策划

文件：

```text
docs/hard-game-design.md
```

内容：

- 麻将小丑牌定位。
- 和《我在地府打麻将》的差异。
- 手牌、弃牌、牌型、元素属性方向。
- 计分方向。
- 奖励定位。
- 和休闲小游戏的关系。

### 休闲游戏策划

文件：

```text
docs/casual-game-design.md
```

内容：

- 休闲小游戏定位。
- 弹珠机完整闭环。
- 夹娃娃方向。
- 买大小 / 转盘方向。
- 辅助卡方向。
- 和大富翁地图的关系。

### 代码结构记录

文件：

```text
docs/code-structure.md
```

内容：

- Godot 当前代码结构。
- 主入口、配置、棋盘、硬核游戏、休闲游戏模块职责。
- 后续新增模块规则。
- 下一轮代码拆分建议。

## 当前 Godot 进度

Godot 小样路径：

```text
godot-prototype/
```

已完成：

- 32 格 3D 大富翁棋盘。
- 3D 棋子逐格移动。
- 骰子旋转。
- 飞行格动画。
- 资源格、休闲格、事件格、商店格、Boss 格占位。
- 硬核格已接入麻将快战局内玩法。
- 基地升级。
- Boss 双条件解锁：基地等级 + Boss 门票。
- 弹珠机独立场景区域。
- 弹珠机真实物理小样。
- 弹珠机完整反馈链：发射、下落、进奖池、亮灯、奖励弹窗、回地图。
- 初步代码拆分：配置、棋盘路径、硬核游戏规则、弹珠机模块。
- 麻将快战已从硬核占位按钮接成 H5 demo 规则版局内玩法：10 张手牌、2-4 张出组、1-5 张弃牌、场风、门风、宝牌、战前购买和奖励倍率。

当前 Godot 代码结构：

```text
godot-prototype/scripts/
  main.gd
  core/game_config.gd
  core/economy_state.gd
  ui/game_hud.gd
  board/board_path.gd
  games/hard/mahjong_joker_game.gd
  games/hard/mahjong_deck.gd
  games/hard/mahjong_scoring.gd
  games/hard/mahjong_round_ui.gd
  games/casual/pinball_machine.gd
```

当前 Godot 显示基准：

```text
720 x 1280 手机竖屏
```

当前 UI 方向：

- 棋盘是主视觉，浮窗尽量不遮挡棋盘。
- 顶部展示压缩状态信息。
- 底部固定投骰、倍率、Boss、镜头等主操作。
- 左下角显示操作历史。
- 奖励和普通通知使用冒泡提示自动消失。
- 需要选择的事件和商店使用居中弹窗。
- 棋盘格排列优先采用适合竖屏观看的长方形环线。

## 当前 H5 进度

H5 原型仍保留在根目录：

```text
index.html
styles.css
game.js
three-board.html
three-board.css
three-board.js
```

作用：

- 快速回看旧玩法。
- 快速对照数值和地图节奏。

后续主推进建议转向 Godot。

## 当前节奏基线

- 地图推进中位目标：5-10 分钟，不含小游戏时间。
- 完整一局目标：20-30 分钟，含小游戏时间。
- 一局硬核小游戏：约 3-4 次。
- 一局休闲小游戏：约 5-10 次。
- Boss 解锁：基地总等级 10 + Boss 门票 2 张。
- 当前初始资源：42 骰子、900 金币、130 建材、1 张辅助卡。

## 下一步建议

推荐顺序：

1. 优化麻将快战 Godot 局内牌面和移动端布局。
2. 加入弃牌区查看和牌库剩余元素提示。
3. 继续打磨弹珠机手感。
4. 做第二个休闲小游戏，例如夹娃娃。
5. 拆分事件格、商店格、资源格代码。
6. 引入一个 GLB 建筑模型和一套贴图，验证资产管线。

## 新对话可直接使用的提示

可以复制这段给新对话：

```text
请先阅读 /Users/jj/Documents/GameFUweng/docs/project-direction.md、
/Users/jj/Documents/GameFUweng/docs/main-project-framework.md、
/Users/jj/Documents/GameFUweng/docs/code-structure.md。
如果本次任务涉及硬核游戏，再阅读 docs/hard-game-design.md；
如果涉及休闲游戏，再阅读 docs/casual-game-design.md。
然后继续开发 Godot 小样。
```
