# Design

## Visual Theme

深色牌馆地图台：地图格子、基地建筑和麻将快战都用克制的产品界面表达。火、土、金和番子颜色只承担信息区分，奖励结算时才给强反馈。

## Color Palette

- Background: `oklch(0.12 0 0)`
- Surface: `oklch(0.17 0.012 200)`
- Raised Surface: `oklch(0.22 0.018 200)`
- Ink: `oklch(0.94 0.01 200)`
- Muted: `oklch(0.71 0.018 200)`
- Primary: `oklch(0.67 0.13 195)`
- Fire: `oklch(0.66 0.19 35)`
- Earth: `oklch(0.67 0.13 145)`
- Gold: `oklch(0.79 0.16 88)`
- Honor: `oklch(0.73 0.12 300)`
- Danger: `oklch(0.62 0.21 25)`

## Typography

Use the system sans-serif stack. Scores, resources and dice counts use tabular figures. Tile ranks are large enough for fast scanning.

## Components

- Map tiles show event type and player position.
- Buildings show level, effect and upgrade cost.
- Mahjong tiles use fixed dimensions and element color markers.
- Dialogs are reserved for quick battle and event rewards.

## Layout

Desktop uses a map-first workspace with side base panel. Mobile stacks the map, dice controls and base panel while keeping battle dialogs full-width.

## Motion

Use short 150-250ms state transitions. Motion conveys dice roll, tile selection and reward settlement only. Respect reduced-motion preferences.
