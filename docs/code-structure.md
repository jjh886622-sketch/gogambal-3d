# 福翁项目代码结构记录

更新时间：2026-06-17

这份文档用于新对话交接。后续新增玩法时，优先按这里的目录边界放代码，避免所有逻辑继续堆到一个文件里。

## 当前重点工程

Godot 小样在：

```text
godot-prototype/
```

H5 原型仍保留在根目录，用于快速验证玩法和数值：

```text
index.html
styles.css
game.js
three-board.html
three-board.css
three-board.js
```

## Godot 当前结构

```text
godot-prototype/
  project.godot
  scenes/
    main.tscn
  assets/
    ui/
      board_page/
        bg_city.png
        tile_*.png
        building_*.png
        hud_*.png
        panel_history.png
        control_bottom_frame.png
        button_*_normal.png
        button_*_pressed.png
        button_*_disabled.png
      dice/
        dice_1.png
        dice_2.png
        dice_3.png
        dice_4.png
        dice_5.png
        dice_6.png
  scripts/
    main.gd
    core/
      game_config.gd
      economy_state.gd
    ui/
      game_hud.gd
    board/
      board_path.gd
    games/
      hard/
        mahjong_joker_game.gd
        mahjong_deck.gd
        mahjong_scoring.gd
        mahjong_round_ui.gd
      casual/
        pinball_machine.gd
tools/
  generate_board_ui_assets.py
  generate_dice_assets.py
```

当前 Godot 小样以手机竖屏为基准：

```text
viewport: 720 x 1280
```

新增 UI 时优先使用锚点和安全区域，不要再按横屏固定坐标摆放按钮。

当前竖屏布局规则：

- 信息区尽量压缩到顶部，不放主标题，优先保证 7 个状态字段在一行完整展示。
- 主操作区固定在底部，保留倍率、投骰、Boss；镜头按钮不常驻显示。
- 操作历史显示在左下角。
- 奖励获得和普通事件通知使用自动消失的冒泡提示，不再要求点击“继续地图”。
- 需要玩家选择的操作，例如事件选择、商店、结算重开，使用居中弹窗。
- 棋盘路径使用竖向长方形布局，优先保证手机竖屏观看。
- 当前棋盘格优先使用紧密连接的 3D 方块色块，不强制套用棋盘格贴图。若后续恢复贴图，必须先保证方块比例不变形、格子之间仍然连续。
- 主地图必须保持 3D 透视视角，不要改成纯俯视正交视角。相机可以更高、更稳，但要保留建筑体积、棋盘厚度和骰子区域的空间感。
- 所有硬核游戏和休闲小游戏 UI 必须遵守 720 x 1280 竖屏内框。单个横向组件建议控制在 640px 以内，避免 Godot 控件 padding 后越界。
- 顶部状态栏必须保持一行紧凑展示，不能因为新增资源字段把信息区撑出屏幕。
- 参考图的优先级是布局层级，其次才是素材风格。顶部应是薄信息栏，棋盘占中间主视觉，历史在左下角，底部操作区按倍率、投骰、Boss、镜头分组。不要用厚重素材框替代布局设计。
- 底部操作区高度应控制在约 70px，不要超过主屏高度的 6%。字号分层：标题约 15px，顶部数值约 12px，普通按钮约 12px，主按钮约 16px，历史约 10px。
- 建筑升级信息不再占用顶部常驻大条，优先贴近建筑展示。当前建筑在棋盘中心竖向排列，不与棋盘格重叠；建筑信息面板应靠近中心建筑列，不能退回屏幕右侧固定栏；信息格式固定为三行：建筑名、`Lv.x 金/材`、升级按钮。材料足够时升级按钮为绿色，不足时置灰禁用。
- 建筑 3D 显示层级应高于棋盘格，避免被格子、平台或贴地文字遮住。
- 棋盘格文字贴在色块表面层：编号放左下角，深灰色小字；格子类型放中间，资源格保留更醒目的字号。
- 骰子不常态留在地图。点击投骰后，真实 3D 骰子从棋盘外抛入屏幕内固定安全落点，经过落地弹跳和滚动后停在对应点数面，短暂停留后隐藏，避免遮挡棋盘格。不要再额外显示悬浮数字；点数由骰子贴图本身表达。骰子贴图保持不透明，避免透明面在 3D 滚动时排序闪烁。

## 模块职责

### 主入口模块

文件：

```text
godot-prototype/scripts/main.gd
```

职责：

- 初始化 3D 场景、相机、灯光、UI。
- 调度大富翁回合流程。
- 根据棋盘格类型进入资源、事件、商店、硬核游戏、休闲小游戏、Boss。
- 接收小游戏结果，并把奖励写回金币、建材、骰子、辅助卡、Boss 门票等全局状态。

注意：

- 主入口不应该继续塞具体小游戏内部玩法。
- 主入口可以负责“进入哪个模块”和“收到结果后怎么回到地图”。

### 配置模块

文件：

```text
godot-prototype/scripts/core/game_config.gd
```

职责：

- 全局目标数值，例如 Boss 解锁等级、门票数、最大回合数。
- 棋盘格分布。
- 建筑费用基础配置。
- 硬核游戏选项。
- 休闲小游戏列表。
- 棋盘格显示文案和颜色。

以后要改格子比例、建筑费用、小游戏列表，优先改这里。

### 经济和局内状态模块

文件：

```text
godot-prototype/scripts/core/economy_state.gd
```

职责：

- 维护当前局内状态，包括位置、回合、骰子、金币、建材、倍率、Boss 门票、辅助卡、建筑等级、升级折扣和流程标记。
- 提供资源增减方法，例如金币、建材、骰子、辅助卡。
- 提供建筑升级费用、基地总等级、Boss 解锁判断和重置状态。

注意：

- 这个模块只负责数值事实和基础规则，不创建 UI，不移动棋子，不决定落格事件。
- 主入口和小游戏结算需要改资源时，应优先调用这里的方法。

### UI 模块

文件：

```text
godot-prototype/scripts/ui/game_hud.gd
godot-prototype/assets/ui/board_page/
```

职责：

- 创建并刷新顶部资源栏、投骰操作区、建筑升级区和事件选择区。
- 向主入口发出投骰、倍率切换、Boss 挑战、重置镜头、建筑升级等信号。
- 展示事件、选项、奖励确认和本局结束面板。
- 加载大富翁页面顶部信息栏、底部操作栏、历史面板、弹窗和按钮状态贴图。

注意：

- UI 模块不直接修改经济状态，也不执行格子效果。
- 玩家点击按钮后，由信号或主入口提供的回调回到 `main.gd` 执行实际流程。
- UI 素材不要烘焙中文文字和动态数值。文字仍由 Godot 控件渲染，便于后续调整文案、数值和本地化。
- 按钮素材至少保留普通、按下、禁用三态，避免手机端看不出哪里可点击。

### 大富翁棋盘模块

文件：

```text
godot-prototype/scripts/board/board_path.gd
godot-prototype/assets/ui/board_page/tile_*.png
godot-prototype/assets/ui/board_page/building_*.png
```

职责：

- 生成棋盘路径坐标。
- 当前是 32 格矩形环形棋盘。
- 棋盘格按类型加载空白发光贴图，格子编号和类型名称继续由 `Label3D` 动态显示。
- 中央基地建筑当前用透明 PNG 贴片加 3D 发光底座表现，后续可替换成更精细的 2.5D 素材或 3D 模型。

以后如果要改成更复杂的 3D 街区、分叉路线、传送路线，应优先扩展 `board/` 目录，而不是直接改主入口。

## 大富翁页面素材规范

当前自生成素材位于：

```text
godot-prototype/assets/ui/board_page/
```

生成脚本位于：

```text
tools/generate_board_ui_assets.py
```

素材分层：

- 背景层：`bg_city.png`，720 x 1280，不包含按钮和文字。
- 棋盘格：`tile_start.png`、`tile_resource.png`、`tile_hard.png`、`tile_casual.png`、`tile_event.png`、`tile_shop.png`、`tile_flight.png`、`tile_boss.png`。
- 建筑：`building_coin_shop.png`、`building_workshop.png`、`building_mahjong_house.png`，透明背景。
- 信息层：`hud_top_frame.png`、`hud_message_bar.png`、`panel_history.png`、`modal_frame.png`。
- 操作层：`control_bottom_frame.png` 和 `button_*_normal/pressed/disabled.png`。

后续替换美术素材时，优先保持同名文件和大致尺寸。棋盘格、建筑、按钮建议使用透明 PNG；背景层可以使用不透明 PNG。

当前实现中，程序化素材只作为可替换资产实验，不应强制套在所有 UI 控件上。主界面 HUD 以 Godot 原生薄面板和清晰按钮状态为准，避免大面积发光边框遮挡棋盘主体。

### 硬核游戏模块

当前文件：

```text
godot-prototype/scripts/games/hard/mahjong_joker_game.gd
godot-prototype/scripts/games/hard/mahjong_deck.gd
godot-prototype/scripts/games/hard/mahjong_scoring.gd
godot-prototype/scripts/games/hard/mahjong_round_ui.gd
```

职责：

- `mahjong_joker_game.gd` 维护一局麻将快战状态，包括目标分、手牌、出牌次数、弃牌次数、出组记录、战前购买和奖励倍率。
- `mahjong_deck.gd` 生成三元素数牌和番子牌，处理洗牌、补牌、宝牌、剩余张数、牌面排序。
- `mahjong_scoring.gd` 按 H5 demo 规则识别废牌、对子、顺子、刻子、四同，并计算元素、宝牌、役牌和雀魂馆建筑加成。
- `mahjong_round_ui.gd` 创建 Godot 局内面板，显示手牌、当前分、奖励倍率、场风、门风、宝牌、战前购买、预览和本场出组。
- 麻将小丑牌 UI 必须作为独立 720 x 1280 竖屏战斗面板处理，当前面板使用约 520px 安全宽度并居中，避免右侧被裁切。避免横向固定大按钮把手牌区撑出屏幕。标题行保留“快速结束”按钮，点击后直接按当前牌局状态结算。

当前 Godot 版本已经把硬核格从占位选择接成可玩的麻将快战。规则来源以 `docs/hard-game-design.md` 和根目录 H5 demo 的 `index.html` / `game.js` 为准：

```text
10 张手牌
2-4 张出组
1-5 张弃牌
3 次基础出牌
5 次基础弃牌
场风 / 门风 / 宝牌
战前购买：+2弃牌、+1出牌、宝牌强化
出牌次数用完后自动结算
奖励倍率：未达阈值 ×1，过半 ×1.4，达标 ×2，超额 ×3
```

主入口只负责进入牌局、接收结算结果和发放金币、建材、Boss 门票或 Boss 通关结果。

### 休闲小游戏模块

当前文件：

```text
godot-prototype/scripts/games/casual/pinball_machine.gd
```

职责：

- 独立生成弹珠机场景。
- 管理弹珠真实物理、落槽、奖池亮灯。
- 通过 `reward_ready(slot)` 把奖励槽结果通知主入口。

未来建议：

```text
godot-prototype/scripts/games/casual/
  pinball_machine.gd
  claw_machine.gd
  guess_size_game.gd
```

休闲小游戏应尽量自己管理内部表现，只把“结果”交给 `main.gd`。

### 主页模块

当前还没有正式主页。未来建议新增：

```text
godot-prototype/scenes/home.tscn
godot-prototype/scripts/home/home_screen.gd
```

职责：

- 开始游戏。
- 选择地图。
- 查看角色、基地、道具、活动入口。
- 进入大富翁主场景。

当前阶段先不做主页，避免影响玩法验证。

## 新增模块规则

新增一个硬核游戏：

1. 放到 `godot-prototype/scripts/games/hard/`。
2. 在 `game_config.gd` 里登记入口配置。
3. 在 `main.gd` 里只写入口调度和结果接收。

新增一个休闲小游戏：

1. 放到 `godot-prototype/scripts/games/casual/`。
2. 小游戏内部自己处理动画、物理、点击等过程。
3. 结束时只把奖励结果通知 `main.gd`。

新增一种棋盘：

1. 放到 `godot-prototype/scripts/board/`。
2. 尽量只返回路径、格子配置、视觉配置。
3. 不要把小游戏和经济规则写进棋盘模块。

## 当前重构状态

已完成：

- 弹珠机从 `main.gd` 拆出到 `games/casual/pinball_machine.gd`。
- 棋盘路径从 `main.gd` 拆出到 `board/board_path.gd`。
- 全局配置从 `main.gd` 拆出到 `core/game_config.gd`。
- 麻将小丑牌占位规则从 `main.gd` 拆出到 `games/hard/mahjong_joker_game.gd`。
- 局内经济和基地状态从 `main.gd` 拆出到 `core/economy_state.gd`。
- HUD 创建、刷新和选择面板从 `main.gd` 拆出到 `ui/game_hud.gd`。
- 麻将快战从硬核占位按钮扩展为独立局内玩法，并拆出牌库、计分、局内 UI 和牌局状态模块。

暂未拆：

- 事件格、商店格、资源格仍在 `main.gd`。
- 建筑升级流程仍由 `main.gd` 调度，但费用和状态已在 `economy_state.gd`。

建议下一轮拆分顺序：

1. 先拆事件格、商店格、资源格。
2. 再拆建筑升级流程控制。
3. 再继续补麻将快战的弃牌区查看、元素剩余汇总和更完整胡牌结算。

这样风险最低，因为当前主入口已经从“状态 + UI + 调度”收缩为以地图流程调度为主。
