const ELEMENTS = ["fire", "earth", "gold"];
const ELEMENT_LABELS = { fire: "火", earth: "土", gold: "金", honor: "番" };
const HONORS = ["东", "南", "西", "北", "中", "发", "白"];
const WINDS = ["东", "南", "西", "北"];
const HAND_LIMIT = 10;
const BASE_PLAYS = 3;
const BASE_DISCARDS = 5;
const GOAL_LEVEL = 10;
const DICE_PACK_COST = 500;
const DICE_PACK_AMOUNT = 5;

const MAP = [
  "gold", "battle", "material", "chest", "gold", "raid",
  "material", "battle", "gold", "chest", "boss", "material",
  "gold", "battle", "raid", "material", "chest", "gold",
  "battle", "material", "raid", "gold", "boss", "chest"
];

const EVENT_LABELS = {
  gold: ["金币", "获得金币"],
  material: ["建材", "获得建材"],
  chest: ["宝箱", "随机资源"],
  battle: ["牌战", "麻将快战"],
  raid: ["偷袭", "抢好友资源"],
  boss: ["Boss", "高额奖励"]
};

const BUILDINGS = [
  { id: "mint", name: "冥币铺", desc: "金币格收益提高", baseCost: 90 },
  { id: "yard", name: "鬼工坊", desc: "建材格收益提高", baseCost: 80 },
  { id: "dojo", name: "雀魂馆", desc: "麻将快战得分提高", baseCost: 110 }
];

const state = {};
const $ = id => document.getElementById(id);
const els = {
  diceStock: $("diceStock"), gold: $("goldStat"), material: $("materialStat"), goal: $("goalStat"), turn: $("turnStat"),
  board: $("board"), diceFace: $("diceFace"), roll: $("rollButton"), eventCard: $("eventCard"), buildings: $("buildings"),
  bossLockText: $("bossLockText"), buyDice: $("buyDiceButton"), finalBoss: $("finalBossButton"),
  battleState: $("battleState"), battleSummary: $("battleSummary"), log: $("gameLog"), battleDialog: $("battleDialog"),
  battleLabel: $("battleLabel"), battleTitle: $("battleTitle"), battleScore: $("battleScore"), rewardMultiplier: $("rewardMultiplier"),
  playsLeft: $("playsLeft"), discardsLeft: $("discardsLeft"), roundWind: $("roundWind"), seatWind: $("seatWind"),
  doraTile: $("doraTile"), hand: $("hand"), play: $("playButton"), discard: $("discardButton"), sort: $("sortButton"),
  rules: $("rulesButton"), preview: $("preview"), meldCount: $("meldCount"), melds: $("melds"),
  finishBattle: $("finishBattleButton"), resultDialog: $("resultDialog"), resultTitle: $("resultTitle"),
  resultText: $("resultText"), resultContinue: $("resultContinueButton"), endDialog: $("endDialog"), endTitle: $("endTitle"),
  endText: $("endText"), endRestart: $("endRestartButton"), rulesDialog: $("rulesDialog"), closeRules: $("closeRulesButton")
};

function resetGame() {
  closeDialogs();
  Object.assign(state, {
    position: 0, turn: 1, dice: 28, multiplier: 1, gold: 1200, material: 80,
    buildings: { mint: 1, yard: 1, dojo: 1 },
    selected: new Set(), battle: null, lastEvent: null, won: false, gameOver: false, pendingEndText: null
  });
  els.log.innerHTML = "";
  log("新局开始。升级基地到10级后，挑战最终Boss通关。");
  render();
}

function closeDialogs() {
  [els.battleDialog, els.resultDialog, els.endDialog, els.rulesDialog].forEach(dialog => {
    if (dialog.open) dialog.close();
  });
}

function render() {
  renderStats();
  renderBoard();
  renderBuildings();
  renderBattlePanel();
}

function renderStats() {
  els.diceStock.textContent = state.dice;
  els.gold.textContent = state.gold;
  els.material.textContent = state.material;
  els.goal.textContent = `${totalBuildingLevel()} / ${GOAL_LEVEL}`;
  els.turn.textContent = state.turn;
  els.bossLockText.textContent = totalBuildingLevel() >= GOAL_LEVEL ? "最终Boss已解锁" : "升级基地解锁最终Boss";
  els.buyDice.disabled = state.gold < DICE_PACK_COST || !!state.battle || state.gameOver;
  els.finalBoss.disabled = totalBuildingLevel() < GOAL_LEVEL || !!state.battle || state.gameOver;
  els.roll.disabled = state.dice < state.multiplier || !!state.battle || state.gameOver;
  document.querySelectorAll(".multiplier").forEach(button => {
    const mult = Number(button.dataset.mult);
    button.classList.toggle("active", mult === state.multiplier);
    button.disabled = state.dice < mult || !!state.battle || state.gameOver;
  });
}

function renderBoard() {
  els.board.innerHTML = "";
  MAP.forEach((type, index) => {
    const tile = document.createElement("div");
    tile.className = `map-tile ${type} ${index === state.position ? "current" : ""}`;
    tile.innerHTML = `<strong>${EVENT_LABELS[type][0]}</strong><span>${index + 1} · ${EVENT_LABELS[type][1]}</span>${index === state.position ? '<div class="token">我</div>' : ""}`;
    els.board.appendChild(tile);
  });
}

function renderBuildings() {
  els.buildings.innerHTML = BUILDINGS.map(building => {
    const level = state.buildings[building.id];
    const cost = buildingCost(building.id);
    const can = state.gold >= cost.gold && state.material >= cost.material && !state.gameOver;
    return `
      <article class="building">
        <header><strong>${building.name}</strong><span>Lv.${level}</span></header>
        <p>${building.desc}</p>
        <button class="secondary-button" data-upgrade="${building.id}" ${can ? "" : "disabled"}>升级 · ${cost.gold}金币 / ${cost.material}建材</button>
      </article>
    `;
  }).join("");
  els.buildings.querySelectorAll("[data-upgrade]").forEach(button => {
    button.addEventListener("click", () => upgradeBuilding(button.dataset.upgrade));
  });
}

function renderBattlePanel() {
  els.battleState.textContent = state.battle ? "进行中" : "待触发";
  if (!state.battle) {
    els.battleSummary.textContent = "落到战斗、偷袭或Boss格后，进入30-60秒麻将快战。打出高分会提高事件奖励倍率。";
    return;
  }
  els.battleSummary.textContent = `当前快战 ${Math.floor(state.battle.score)} 分，奖励倍率 ×${rewardMult().toFixed(1)}。`;
}

function rollDice() {
  if (state.dice < state.multiplier || state.battle || state.gameOver) return;
  state.dice -= state.multiplier;
  const roll = Math.floor(Math.random() * 6) + 1;
  els.diceFace.textContent = roll;
  state.position = (state.position + roll) % MAP.length;
  state.turn += 1;
  const type = MAP[state.position];
  state.lastEvent = type;
  log(`×${state.multiplier} 投出 ${roll}，落到${EVENT_LABELS[type][0]}格。`);
  handleMapEvent(type);
  checkDiceFailure();
  render();
}

function handleMapEvent(type) {
  if (type === "boss" && totalBuildingLevel() < GOAL_LEVEL) {
    const amount = Math.round(30 * state.multiplier);
    state.material += amount;
    showResult("Boss门禁", `最终Boss还未解锁。巡逻小队留下 ${amount} 建材，继续升级基地。`);
    return;
  }
  if (["battle", "raid", "boss"].includes(type)) {
    startBattle(type);
    return;
  }
  const mult = state.multiplier;
  if (type === "gold") {
    const amount = Math.round((120 + state.buildings.mint * 35) * mult);
    state.gold += amount;
    showResult("金币入账", `获得 ${amount} 金币。倍率骰直接放大地图收益。`);
  }
  if (type === "material") {
    const amount = Math.round((35 + state.buildings.yard * 15) * mult);
    state.material += amount;
    showResult("建材入库", `获得 ${amount} 建材。可用于升级基地建筑。`);
  }
  if (type === "chest") {
    const gold = 80 * mult;
    const material = 25 * mult;
    state.gold += gold;
    state.material += material;
    showResult("宝箱开启", `获得 ${gold} 金币和 ${material} 建材。`);
  }
}

function startBattle(type) {
  const target = type === "boss" ? 760 : type === "raid" ? 360 : 300;
  const title = type === "boss" ? "最终Boss牌局" : type === "raid" ? "偷袭好友牌局" : "麻将快战";
  state.battle = {
    type, target, title, score: 0, plays: BASE_PLAYS, discards: BASE_DISCARDS,
    hand: [], deck: [], discardPile: [], melds: [], selected: new Set(),
    honorElements: {}, roundWind: pick(WINDS), seatWind: pick(WINDS), doraKey: randomTileKey(),
    prep: { doraBoost: false }
  };
  buildDeck();
  refillHand();
  els.battleLabel.textContent = EVENT_LABELS[type][0];
  els.battleTitle.textContent = `${title} · 目标 ${target}`;
  renderBattle();
  els.battleDialog.showModal();
}

function buildDeck() {
  const b = state.battle;
  b.deck = [];
  HONORS.forEach(honor => b.honorElements[honor] = pick(ELEMENTS));
  for (const element of ELEMENTS) {
    for (let rank = 1; rank <= 9; rank++) {
      for (let copy = 0; copy < 4; copy++) b.deck.push(createTile(element, rank));
    }
  }
  for (const honor of HONORS) {
    for (let copy = 0; copy < 4; copy++) b.deck.push(createTile("honor", honor));
  }
  shuffle(b.deck);
}

function createTile(element, rank) {
  const b = state.battle;
  const honor = element === "honor";
  const actualElement = honor ? b.honorElements[rank] : element;
  return {
    uid: `${element}-${rank}-${Math.random().toString(36).slice(2)}`,
    key: `${element}-${rank}`, element, actualElement, rank,
    chips: honor ? (["中", "发", "白"].includes(rank) ? 12 : 10) : rank
  };
}

function refillHand() {
  const b = state.battle;
  while (b.hand.length < HAND_LIMIT && b.deck.length) b.hand.push(b.deck.pop());
}

function renderBattle() {
  const b = state.battle;
  els.battleScore.textContent = Math.floor(b.score);
  els.rewardMultiplier.textContent = `×${rewardMult().toFixed(1)}`;
  els.playsLeft.textContent = b.plays;
  els.discardsLeft.textContent = b.discards;
  els.roundWind.textContent = b.roundWind;
  els.seatWind.textContent = b.seatWind;
  els.doraTile.textContent = tileNameFromKey(b.doraKey);
  els.hand.innerHTML = "";
  b.hand.forEach(tile => els.hand.appendChild(tileNode(tile, false)));
  els.play.disabled = b.selected.size < 2 || b.selected.size > 4 || b.plays <= 0;
  els.discard.disabled = b.selected.size < 1 || b.selected.size > 5 || b.discards <= 0;
  els.finishBattle.disabled = false;
  els.meldCount.textContent = `${b.melds.length} / ${BASE_PLAYS}`;
  els.melds.innerHTML = b.melds.length ? b.melds.map(meld => `
    <article class="meld-card">
      <header><strong>${meld.label}</strong><span class="meld-score">+${Math.floor(meld.score)}</span></header>
      <div class="mini-tiles">${meld.tiles.map(t => tileNode(t, true).outerHTML).join("")}</div>
      <div>${meld.formula}</div>
    </article>
  `).join("") : '<div class="event-card">本场出组会显示在这里。</div>';
  document.querySelectorAll("[data-prep]").forEach(button => {
    const kind = button.dataset.prep;
    const cost = prepCost(kind);
    const already = kind === "dora" && b.prep.doraBoost;
    button.disabled = b.melds.length > 0 || state.gold < cost || already;
  });
  updatePreview();
  renderBattlePanel();
  renderStats();
}

function tileNode(tile, small) {
  const b = state.battle;
  const button = document.createElement("button");
  button.type = "button";
  button.className = `tile ${small ? "small" : ""} ${tile.element === "honor" ? "honor" : tile.actualElement} ${b?.selected.has(tile.uid) ? "selected" : ""}`;
  button.dataset.badge = tileBadge(tile);
  button.innerHTML = `<span class="element">${tile.element === "honor" ? "番" : ELEMENT_LABELS[tile.actualElement]}</span><strong class="rank">${tile.rank}</strong><span class="count">剩${remainingSame(tile)}</span>`;
  if (!small) button.addEventListener("click", () => toggleSelect(tile.uid));
  return button;
}

function toggleSelect(uid) {
  const selected = state.battle.selected;
  if (selected.has(uid)) selected.delete(uid);
  else selected.add(uid);
  renderBattle();
}

function selectedTiles() {
  const b = state.battle;
  return b.hand.filter(tile => b.selected.has(tile.uid));
}

function classify(tiles) {
  const b = state.battle;
  const sorted = [...tiles].sort(tileSort);
  const chips = sorted.reduce((sum, tile) => sum + tile.chips, 0);
  const sameFace = sorted.every(tile => tileFaceKey(tile) === tileFaceKey(sorted[0]));
  const allNumber = sorted.every(tile => tile.element !== "honor");
  const sameElement = sorted.every(tile => tile.actualElement === sorted[0].actualElement);
  const ranks = sorted.map(tile => tile.rank);
  const isSequence = sorted.length === 3 && allNumber && sameElement && ranks[1] === ranks[0] + 1 && ranks[2] === ranks[1] + 1;
  let label = "废牌", add = 0, mult = 0.25;
  if (sorted.length === 2 && sameFace) { label = "对子"; mult = 1; }
  else if (isSequence) { label = "顺子"; add = 10; mult = 1.5; }
  else if (sorted.length === 3 && sameFace) { label = sorted[0].element === "honor" ? "番子刻" : "刻子"; add = 15; mult = 2; }
  else if (sorted.length === 4 && sameFace) { label = "四同"; add = 30; mult = 3; }
  const special = specialBonus(sorted);
  add += special.chips;
  mult += special.mult;
  const elementBonus = sameElement ? 1.25 : 1;
  const dojo = buildingBonus();
  const score = Math.max(0, (chips + add) * mult * elementBonus * dojo);
  return { label, tiles: sorted, score, formula: `(${chips}+${add}) ×${mult.toFixed(1)} ×元素${elementBonus.toFixed(2)} ×建筑${dojo.toFixed(2)}${special.label ? ` · ${special.label}` : ""}` };
}

function specialBonus(tiles) {
  const b = state.battle;
  let chips = 0, mult = 0;
  const labels = [];
  const dora = tiles.filter(tile => tile.key === b.doraKey).length;
  if (dora) {
    const boost = b.prep.doraBoost ? 2 : 1;
    chips += dora * 12 * boost;
    mult += dora * 0.25 * boost;
    labels.push(`宝牌×${dora}${boost > 1 ? "强化" : ""}`);
  }
  const allSameHonor = tiles.length >= 2 && tiles.every(tile => tile.element === "honor" && tile.key === tiles[0].key);
  if (allSameHonor) {
    const honor = tiles[0].rank;
    let yaku = 0;
    if (["中", "发", "白"].includes(honor)) yaku += 1;
    if (honor === b.roundWind) yaku += 1;
    if (honor === b.seatWind) yaku += 1;
    if (yaku) { chips += yaku * 18; mult += yaku * 0.45; labels.push(`${honor}役牌`); }
  }
  return { chips, mult, label: labels.join("、") };
}

function playSelected() {
  const b = state.battle;
  const tiles = selectedTiles();
  if (tiles.length < 2 || tiles.length > 4 || b.plays <= 0) return;
  const meld = classify(tiles);
  b.plays -= 1;
  b.score += meld.score;
  b.melds.push(meld);
  removeFromHand(tiles);
  b.selected.clear();
  refillHand();
  log(`快战打出${meld.label}，+${Math.floor(meld.score)}分。`);
  renderBattle();
}

function discardSelected() {
  const b = state.battle;
  const tiles = selectedTiles();
  if (tiles.length < 1 || tiles.length > 5 || b.discards <= 0) return;
  b.discards -= 1;
  b.discardPile.push(...tiles);
  removeFromHand(tiles);
  b.selected.clear();
  refillHand();
  renderBattle();
}

function finishBattle() {
  const b = state.battle;
  if (!b) return;
  const mult = rewardMult();
  const type = b.type;
  els.battleDialog.close();
  state.battle = null;
  if (type === "battle") {
    const gold = Math.round(180 * state.multiplier * mult);
    const material = Math.round(35 * state.multiplier * mult);
    state.gold += gold;
    state.material += material;
    showResult("牌战胜利", `快战倍率 ×${mult.toFixed(1)}，获得 ${gold} 金币和 ${material} 建材。`);
  } else if (type === "raid") {
    const gold = Math.round(260 * state.multiplier * mult);
    state.gold += gold;
    showResult("偷袭成功", `从好友牌馆抢到 ${gold} 金币。这里后续可接真实社交目标。`);
  } else {
    const passed = b.score >= b.target;
    if (passed) {
      state.won = true;
      showEnd(true, `最终Boss牌局获得 ${Math.floor(b.score)} 分，目标 ${b.target}。基地总等级 ${totalBuildingLevel()}，本局通关。`);
    } else {
      state.dice += 3;
      showResult("Boss未破", `最终Boss牌局只有 ${Math.floor(b.score)} 分，未达到 ${b.target}。返还3枚骰子，调整基地后再挑战。`);
    }
  }
  checkDiceFailure();
  render();
}

function rewardMult() {
  const b = state.battle;
  if (!b) return 1;
  if (b.score >= b.target * 1.6) return 3;
  if (b.score >= b.target) return 2;
  if (b.score >= b.target * 0.55) return 1.4;
  return 1;
}

function updatePreview() {
  if (!state.battle) return;
  const tiles = selectedTiles();
  if (!tiles.length) {
    els.preview.className = "preview";
    els.preview.textContent = "选择2-4张打出牌型，或弃掉1-5张找更好的组合。";
    return;
  }
  const meld = classify(tiles);
  els.preview.className = `preview ${meld.label === "废牌" ? "bad" : "good"}`;
  els.preview.textContent = `${meld.label}：${meld.formula}，预计 +${Math.floor(meld.score)} 分。`;
}

function showResult(title, text) {
  els.resultTitle.textContent = title;
  els.resultText.textContent = text;
  els.resultDialog.showModal();
  log(text);
}

function upgradeBuilding(id) {
  const cost = buildingCost(id);
  if (state.gold < cost.gold || state.material < cost.material || state.gameOver) return;
  state.gold -= cost.gold;
  state.material -= cost.material;
  state.buildings[id] += 1;
  log(`${BUILDINGS.find(b => b.id === id).name} 升到 Lv.${state.buildings[id]}。`);
  render();
}

function buildingCost(id) {
  const base = BUILDINGS.find(b => b.id === id).baseCost;
  return {
    material: Math.round(base * state.buildings[id] * 1.15),
    gold: Math.round((base * 5 + 180) * state.buildings[id] * 1.12)
  };
}

function buildingBonus() {
  return 1 + (state.buildings.dojo - 1) * 0.12;
}

function totalBuildingLevel() {
  return Object.values(state.buildings).reduce((sum, level) => sum + level, 0);
}

function buyDicePack() {
  if (state.gold < DICE_PACK_COST || state.battle || state.gameOver) return;
  state.gold -= DICE_PACK_COST;
  state.dice += DICE_PACK_AMOUNT;
  log(`购买${DICE_PACK_AMOUNT}枚骰子，花费${DICE_PACK_COST}金币。`);
  render();
}

function prepCost(kind) {
  return { discard: 100, play: 150, dora: 200 }[kind] ?? 0;
}

function buyPrep(kind) {
  const b = state.battle;
  const cost = prepCost(kind);
  if (!b || b.melds.length > 0 || state.gold < cost) return;
  if (kind === "dora" && b.prep.doraBoost) return;
  state.gold -= cost;
  if (kind === "discard") b.discards += 2;
  if (kind === "play") b.plays += 1;
  if (kind === "dora") b.prep.doraBoost = true;
  log(`战前购买：${kind === "discard" ? "+2弃牌" : kind === "play" ? "+1出牌" : "宝牌强化"}。`);
  renderBattle();
}

function challengeFinalBoss() {
  if (totalBuildingLevel() < GOAL_LEVEL || state.battle || state.gameOver) return;
  log("主动挑战最终Boss。");
  startBattle("boss");
  render();
}

function checkDiceFailure() {
  if (state.gameOver || state.won || state.battle) return;
  if (state.dice <= 0) {
    const text = `骰子已经耗尽，基地总等级 ${totalBuildingLevel()} / ${GOAL_LEVEL}。本局没有完成最终挑战。`;
    if (els.resultDialog.open) {
      state.pendingEndText = text;
      return;
    }
    showEnd(false, text);
  }
}

function showEnd(won, text) {
  state.gameOver = true;
  state.won = won;
  els.endTitle.textContent = won ? "通关成功" : "本局失败";
  els.endText.textContent = text;
  els.endDialog.showModal();
  log(text);
}

function removeFromHand(tiles) {
  const ids = new Set(tiles.map(tile => tile.uid));
  state.battle.hand = state.battle.hand.filter(tile => !ids.has(tile.uid));
}

function remainingSame(tile) {
  return state.battle.deck.filter(other => tileFaceKey(other) === tileFaceKey(tile)).length;
}

function tileFaceKey(tile) {
  return tile.element === "honor" ? `honor-${tile.rank}` : `${tile.actualElement}-${tile.rank}`;
}

function tileBadge(tile) {
  const b = state.battle;
  if (!b) return "";
  const badges = [];
  if (tile.key === b.doraKey) badges.push("宝");
  if (tile.element === "honor" && (tile.rank === b.roundWind || tile.rank === b.seatWind || ["中", "发", "白"].includes(tile.rank))) badges.push("役");
  return badges.join("");
}

function tileNameFromKey(key) {
  const [element, rank] = key.split("-");
  return element === "honor" ? rank : `${ELEMENT_LABELS[element]}${rank}`;
}

function randomTileKey() {
  if (Math.random() < 0.78) return `${pick(ELEMENTS)}-${Math.floor(Math.random() * 9) + 1}`;
  return `honor-${pick(HONORS)}`;
}

function tileSort(a, b) {
  const order = { fire: 0, earth: 1, gold: 2, honor: 3 };
  return order[a.element] - order[b.element] || String(a.rank).localeCompare(String(b.rank), "zh-Hans", { numeric: true });
}

function sortHand() {
  if (!state.battle) return;
  state.battle.hand.sort(tileSort);
  renderBattle();
}

function pick(items) { return items[Math.floor(Math.random() * items.length)]; }
function shuffle(items) {
  for (let i = items.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [items[i], items[j]] = [items[j], items[i]];
  }
}
function log(message) {
  const li = document.createElement("li");
  li.textContent = message;
  els.log.prepend(li);
  while (els.log.children.length > 12) els.log.lastChild.remove();
}

document.querySelectorAll(".multiplier").forEach(button => {
  button.addEventListener("click", () => {
    state.multiplier = Number(button.dataset.mult);
    render();
  });
});
els.roll.addEventListener("click", rollDice);
els.play.addEventListener("click", playSelected);
els.discard.addEventListener("click", discardSelected);
els.sort.addEventListener("click", sortHand);
els.finishBattle.addEventListener("click", finishBattle);
els.resultContinue.addEventListener("click", () => {
  els.resultDialog.close();
  if (state.pendingEndText) {
    const text = state.pendingEndText;
    state.pendingEndText = null;
    showEnd(false, text);
    render();
  }
});
els.buyDice.addEventListener("click", buyDicePack);
els.finalBoss.addEventListener("click", challengeFinalBoss);
els.endRestart.addEventListener("click", resetGame);
document.querySelectorAll("[data-prep]").forEach(button => {
  button.addEventListener("click", () => buyPrep(button.dataset.prep));
});
els.rules.addEventListener("click", () => els.rulesDialog.showModal());
els.closeRules.addEventListener("click", () => els.rulesDialog.close());
$("restartButton").addEventListener("click", resetGame);
[els.battleDialog, els.resultDialog, els.endDialog, els.rulesDialog].forEach(dialog => {
  dialog.addEventListener("cancel", event => event.preventDefault());
});

resetGame();
