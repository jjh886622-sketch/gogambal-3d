extends RefCounted

const GOAL_LEVEL := 10
const TICKET_GOAL := 2
const MAX_TURNS := 44

const TILE_TYPES := [
	"start", "resource", "casual", "event", "resource", "hard", "flight", "shop",
	"resource", "casual", "event", "resource", "casual", "hard", "resource", "flight",
	"shop", "casual", "event", "resource", "casual", "casual", "resource", "event",
	"shop", "resource", "casual", "flight", "resource", "hard", "event", "boss"
]

const BUILDINGS := {
	"mint": { "name": "冥币铺", "gold": 230, "material": 50 },
	"yard": { "name": "鬼工坊", "gold": 210, "material": 60 },
	"dojo": { "name": "雀魂馆", "gold": 260, "material": 65 }
}

const BATTLE_CHOICES := [
	{ "id": "pair", "label": "对子保底", "chips": 120, "mult": 1.1, "risk": 0.95 },
	{ "id": "sequence", "label": "顺子运营", "chips": 170, "mult": 1.35, "risk": 0.82 },
	{ "id": "triplet", "label": "刻子爆发", "chips": 245, "mult": 1.72, "risk": 0.66 },
	{ "id": "flush", "label": "清一色豪赌", "chips": 340, "mult": 2.15, "risk": 0.45 }
]

const CASUAL_GAMES := [
	{ "id": "claw", "label": "夹娃娃", "reward": "抓取辅助卡", "success": 0.72 },
	{ "id": "pachinko", "label": "弹珠机", "reward": "弹出随机加成", "success": 0.66 },
	{ "id": "guess", "label": "买大小", "reward": "赢取骰子和卡", "success": 0.58 }
]

const TILE_META := {
	"start": { "label": "起点", "title": "阎罗牌馆入口", "color": Color(0.32, 0.82, 0.9) },
	"resource": { "label": "资源", "title": "资源轮盘", "color": Color(0.95, 0.72, 0.2) },
	"hard": { "label": "硬核", "title": "麻将小丑牌", "color": Color(0.94, 0.34, 0.22) },
	"casual": { "label": "休闲", "title": "街机小游戏", "color": Color(0.28, 0.67, 1.0) },
	"event": { "label": "事件", "title": "街区事件", "color": Color(0.72, 0.42, 1.0) },
	"flight": { "label": "飞行", "title": "霓虹飞行格", "color": Color(0.38, 0.86, 0.55) },
	"shop": { "label": "商店", "title": "筹码便利店", "color": Color(1.0, 0.55, 0.2) },
	"boss": { "label": "Boss", "title": "最终牌桌门禁", "color": Color(1.0, 0.24, 0.32) }
}
