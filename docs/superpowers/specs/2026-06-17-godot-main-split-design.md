# Godot 主入口轻量拆分设计

日期：2026-06-17

## 背景

Godot 小样当前已经验证了 3D 大富翁地图、骰子、飞行格、基地升级、Boss 解锁和弹珠机闭环。主要风险是 `godot-prototype/scripts/main.gd` 已接近 950 行，继续加入麻将小丑牌、夹娃娃或商店事件时，主入口会继续膨胀。

本轮选择“架构整理优先”的轻量拆分方案。目标是保持玩法行为不变，只把最容易复用和膨胀的状态计算与 UI 创建拆出。

## 范围

本轮只做方案 1：轻量拆分，保玩法不变。

包含：

- 新增 `godot-prototype/scripts/core/economy_state.gd`。
- 新增 `godot-prototype/scripts/ui/game_hud.gd`。
- 调整 `godot-prototype/scripts/main.gd`，让它从直接管理所有状态和 UI，转为调度地图流程、小游戏入口和结果结算。
- 更新 `docs/code-structure.md`，记录新的模块职责。

不包含：

- 不新增麻将小丑牌真实局内玩法。
- 不新增夹娃娃、买大小或其他休闲小游戏。
- 不调整棋盘格分布、建筑费用、初始资源和 Boss 解锁数值。
- 不重做场景资源、模型、贴图或主页。

## 模块设计

### EconomyState

路径：

```text
godot-prototype/scripts/core/economy_state.gd
```

职责：

- 维护局内数值状态：位置、回合、骰子、金币、建材、倍率、门票、辅助卡、建筑等级、升级折扣、流程标记。
- 提供资源增减方法：`add_gold`、`spend_gold`、`add_material`、`add_dice`、`add_support_cards`。
- 提供基地方法：`building_cost`、`total_building_level`、`can_challenge_boss`、`reset`。
- 使用 `GameConfig` 中的建筑配置、Boss 目标和初始规则。

边界：

- 不创建 UI。
- 不移动棋子。
- 不决定落格事件。
- 不调用小游戏。

### GameHud

路径：

```text
godot-prototype/scripts/ui/game_hud.gd
```

职责：

- 创建顶部资源栏、投骰操作区、建筑升级区和事件选择区。
- 暴露信号给 `main.gd`：投骰、倍率切换、Boss 挑战、重置镜头、建筑升级。
- 提供渲染方法：`render`、`show_choice`、`show_event`、`show_end`、`clear_options`。
- 按 `EconomyState` 当前状态刷新按钮可用性、建筑费用和 HUD 文案。

边界：

- 不修改经济状态。
- 不执行格子效果。
- 不直接启动小游戏。
- 选择按钮只负责回调 `main.gd` 提供的行为。

### Main

路径：

```text
godot-prototype/scripts/main.gd
```

保留职责：

- 初始化 3D 场景、相机、棋盘、建筑、棋子、骰子和小游戏模块。
- 调度投骰、移动、飞行格、格子解析。
- 根据格子类型进入资源、事件、商店、硬核游戏、休闲小游戏和 Boss。
- 接收弹珠机结果，并通过 `EconomyState` 写入奖励。
- 调用 `GameHud` 展示事件、选择和结束状态。

移出职责：

- 资源和建筑数值计算移到 `EconomyState`。
- UI 控件创建与刷新移到 `GameHud`。

## 数据流

1. `main.gd` 创建 `EconomyState` 和 `GameHud`。
2. `GameHud` 发出按钮信号，例如投骰、升级建筑、挑战 Boss。
3. `main.gd` 接收信号并执行流程。
4. 流程中的资源变化统一调用 `EconomyState`。
5. 每次状态变化后，`main.gd` 调用 `GameHud.render(economy, current_tile_meta)`。
6. 需要玩家选择时，`main.gd` 调用 `GameHud.show_choice(...)`，按钮回调仍回到 `main.gd`。

## 行为保持

拆分后应保持以下体验不变：

- 初始资源仍为 42 骰子、900 金币、130 建材、1 张辅助卡。
- 建筑初始等级仍为 1/1/1。
- Boss 解锁仍为基地总等级 10 加 2 张 Boss 门票。
- 棋盘、格子、弹珠机、事件、商店和硬核占位选择的现有流程不改变。
- 弹珠机仍通过 `reward_ready(slot)` 回到主流程领奖。

## 错误处理

- `EconomyState` 的资源增减方法保证资源不低于 0。
- `GameHud.render` 在按钮或标签尚未创建时应避免崩溃，便于后续局部重建 UI。
- `main.gd` 仍负责阻止移动中、面板中或游戏结束后重复操作。

## 验证方式

完成后需要检查：

- Godot 脚本语法检查通过。
- 运行主场景后 HUD 显示正常。
- 投骰、移动、资源格、事件格、商店格、建筑升级、Boss 按钮状态可正常工作。
- 触发弹珠机后能发射、落槽、亮灯、领奖并回到地图。
- `main.gd` 行数明显下降，并且不再直接创建主要 HUD 控件。
- `docs/code-structure.md` 已更新新模块职责。

## 后续连接点

这轮完成后，下一轮可以在不继续扩大 `main.gd` 的前提下做麻将小丑牌 MVP。硬核游戏模块只需要通过主流程读取 `EconomyState` 的辅助卡、雀魂馆等级和门票奖励接口。

