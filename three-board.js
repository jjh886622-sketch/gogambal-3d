const TILE_TYPES = [
  "start", "resource", "casual", "event", "resource", "hard", "flight", "shop",
  "resource", "casual", "event", "resource", "casual", "hard", "resource", "flight",
  "shop", "casual", "event", "resource", "casual", "casual", "resource", "event",
  "shop", "resource", "casual", "flight", "resource", "hard", "event", "boss"
];

const TILE_META = {
  start: { label: "起点", title: "阎罗牌馆入口", text: "穿过起点会补一点骰子，保持地图推进。", color: 0x6ed7e8 },
  resource: { label: "资源", title: "资源轮盘", text: "转动轮盘，获得金币、建材、骰子或辅助卡。", color: 0xf3c84f },
  hard: { label: "硬核", title: "麻将小丑牌", text: "进入硬核小游戏。胜利获得Boss门票和大额资源。", color: 0xf06f47 },
  casual: { label: "休闲", title: "街机小游戏", text: "夹娃娃、弹珠机等轻玩法，主要产出辅助卡。", color: 0x5db9ff },
  event: { label: "事件", title: "街区事件", text: "三选一事件，提供风险、交易和路线变化。", color: 0xc27bff },
  flight: { label: "飞行", title: "霓虹飞行格", text: "棋子飞到另一个街区位置，制造地图变化。", color: 0x70d59b },
  shop: { label: "商店", title: "筹码便利店", text: "购买骰子、辅助卡、建筑折扣和飞行票。", color: 0xff9d4d },
  boss: { label: "Boss", title: "最终牌桌门禁", text: "需要基地等级和硬核门票都达标。", color: 0xff4f61 }
};

const GOAL_LEVEL = 10;
const TICKET_GOAL = 2;
const MAX_TURNS = 44;
const BUILDINGS = {
  mint: { name: "冥币铺", gold: 230, material: 50 },
  yard: { name: "鬼工坊", gold: 210, material: 60 },
  dojo: { name: "雀魂馆", gold: 260, material: 65 }
};
const BATTLE_CHOICES = [
  { id: "pair", label: "对子保底", chips: 120, mult: 1.1, risk: 0.95 },
  { id: "sequence", label: "顺子运营", chips: 170, mult: 1.35, risk: 0.82 },
  { id: "triplet", label: "刻子爆发", chips: 245, mult: 1.72, risk: 0.66 },
  { id: "flush", label: "清一色豪赌", chips: 340, mult: 2.15, risk: 0.45 }
];
const CASUAL_GAMES = [
  { id: "claw", label: "夹娃娃", reward: "抓取辅助卡", success: 0.72 },
  { id: "pachinko", label: "弹珠机", reward: "弹出随机加成", success: 0.66 },
  { id: "wheel", label: "买大小", reward: "赢取骰子和卡", success: 0.58 }
];

const els = {
  canvas: document.getElementById("boardCanvas"),
  position: document.getElementById("positionStat"),
  goal: document.getElementById("goalStat"),
  ticket: document.getElementById("ticketStat"),
  card: document.getElementById("cardStat"),
  dice: document.getElementById("diceStat"),
  gold: document.getElementById("goldStat"),
  material: document.getElementById("materialStat"),
  roll: document.getElementById("rollButton"),
  boss: document.getElementById("bossButton"),
  resetCamera: document.getElementById("resetCameraButton"),
  phase: document.getElementById("phaseLabel"),
  rollValue: document.getElementById("rollValue"),
  tileType: document.getElementById("tileType"),
  tileTitle: document.getElementById("tileTitle"),
  tileText: document.getElementById("tileText"),
  mint: document.getElementById("mintLevel"),
  yard: document.getElementById("yardLevel"),
  dojo: document.getElementById("dojoLevel"),
  dialog: document.getElementById("eventDialog"),
  dialogLabel: document.getElementById("dialogLabel"),
  dialogTitle: document.getElementById("dialogTitle"),
  dialogText: document.getElementById("dialogText"),
  dialogButton: document.getElementById("dialogButton"),
  battleDialog: document.getElementById("battleDialog"),
  battleLabel: document.getElementById("battleLabel"),
  battleTitle: document.getElementById("battleTitle"),
  battleText: document.getElementById("battleText"),
  battleOptions: document.getElementById("battleOptions"),
  endDialog: document.getElementById("endDialog"),
  endTitle: document.getElementById("endTitle"),
  endText: document.getElementById("endText"),
  restart: document.getElementById("restartButton")
};

const state = {
  position: 0,
  turn: 0,
  dice: 42,
  gold: 900,
  material: 130,
  multiplier: 1,
  moving: false,
  inBattle: false,
  gameOver: false,
  tickets: 0,
  supportCards: 1,
  upgradeDiscount: 0,
  buildings: { mint: 1, yard: 1, dojo: 1 }
};

const scene = new THREE.Scene();
scene.fog = new THREE.Fog(0x05080d, 18, 42);

const renderer = new THREE.WebGLRenderer({ canvas: els.canvas, antialias: true, alpha: true });
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;

const camera = new THREE.PerspectiveCamera(45, 1, 0.1, 120);
const cameraTarget = new THREE.Vector3(0, 0, 0);
const desiredCamera = new THREE.Vector3(10, 12, 14);

const clock = new THREE.Clock();
const pathPoints = makePath();
const tileMeshes = [];
const buildingMeshes = [];
let player;
let diceGroup;
let dicePivot;
let moveTween = null;
let diceTween = null;
let flightTween = null;

setupScene();
resize();
renderHud();
animate();

window.addEventListener("resize", resize);
els.roll.addEventListener("click", rollDice);
els.boss.addEventListener("click", () => {
  if (canChallengeBoss()) startBattle("boss");
});
els.resetCamera.addEventListener("click", resetCamera);
els.dialogButton.addEventListener("click", () => els.dialog.close());
els.restart.addEventListener("click", resetGame);
document.querySelectorAll("[data-upgrade]").forEach(button => {
  button.addEventListener("click", () => upgradeBuilding(button.dataset.upgrade));
});
document.querySelectorAll(".multiplier").forEach(button => {
  button.addEventListener("click", () => {
    if (state.moving || state.inBattle || state.gameOver) return;
    state.multiplier = Number(button.dataset.mult);
    renderHud();
  });
});
els.dialog.addEventListener("cancel", event => event.preventDefault());
els.battleDialog.addEventListener("cancel", event => event.preventDefault());
els.endDialog.addEventListener("cancel", event => event.preventDefault());

function setupScene() {
  scene.add(new THREE.HemisphereLight(0x8fdfff, 0x111018, 1.3));

  const key = new THREE.DirectionalLight(0xffffff, 2.1);
  key.position.set(8, 14, 8);
  key.castShadow = true;
  key.shadow.mapSize.set(2048, 2048);
  key.shadow.camera.near = 1;
  key.shadow.camera.far = 34;
  key.shadow.camera.left = -18;
  key.shadow.camera.right = 18;
  key.shadow.camera.top = 18;
  key.shadow.camera.bottom = -18;
  scene.add(key);

  const ground = new THREE.Mesh(
    new THREE.CylinderGeometry(15.5, 16.8, 0.55, 8),
    new THREE.MeshStandardMaterial({ color: 0x121821, roughness: 0.82, metalness: 0.18 })
  );
  ground.position.y = -0.35;
  ground.receiveShadow = true;
  scene.add(ground);

  const center = new THREE.Mesh(
    new THREE.BoxGeometry(9.6, 0.3, 6.2),
    new THREE.MeshStandardMaterial({ color: 0x192330, roughness: 0.7, metalness: 0.35 })
  );
  center.position.y = 0.03;
  center.receiveShadow = true;
  scene.add(center);

  addNeonRing();
  createTiles();
  createBuildings();
  createPlayer();
  createDice();
  resetCamera();
}

function addNeonRing() {
  const curve = new THREE.CatmullRomCurve3([...pathPoints, pathPoints[0]], true);
  const tube = new THREE.Mesh(
    new THREE.TubeGeometry(curve, 180, 0.035, 8, true),
    new THREE.MeshBasicMaterial({ color: 0x47d9ff })
  );
  tube.position.y = -0.01;
  scene.add(tube);
}

function createTiles() {
  TILE_TYPES.forEach((type, index) => {
    const meta = TILE_META[type];
    const pos = pathPoints[index];
    const next = pathPoints[(index + 1) % pathPoints.length];
    const angle = Math.atan2(next.x - pos.x, next.z - pos.z);

    const tile = new THREE.Mesh(
      new THREE.BoxGeometry(1.45, 0.22, 1.45),
      new THREE.MeshStandardMaterial({
        color: meta.color,
        roughness: 0.42,
        metalness: 0.24,
        emissive: meta.color,
        emissiveIntensity: index === state.position ? 0.55 : 0.16
      })
    );
    tile.position.copy(pos);
    tile.position.y = 0.14;
    tile.rotation.y = angle;
    tile.castShadow = true;
    tile.receiveShadow = true;
    scene.add(tile);
    tileMeshes.push(tile);

    const marker = new THREE.Mesh(
      new THREE.CylinderGeometry(0.08, 0.08, 0.75, 10),
      new THREE.MeshBasicMaterial({ color: meta.color })
    );
    marker.position.set(pos.x, 0.75, pos.z);
    scene.add(marker);
  });
}

function createBuildings() {
  const configs = [
    { id: "mint", position: [-3.6, 0, -1.5], color: 0xf3c84f, height: 1.7 },
    { id: "yard", position: [0, 0, 1.5], color: 0x70d59b, height: 1.35 },
    { id: "dojo", position: [3.6, 0, -1.3], color: 0xf06f47, height: 1.55 }
  ];

  configs.forEach(config => {
    const group = new THREE.Group();
    const base = new THREE.Mesh(
      new THREE.BoxGeometry(1.35, config.height, 1.35),
      new THREE.MeshStandardMaterial({
        color: config.color,
        roughness: 0.48,
        metalness: 0.35,
        emissive: config.color,
        emissiveIntensity: 0.18
      })
    );
    base.position.y = config.height / 2;
    base.castShadow = true;
    base.receiveShadow = true;
    group.add(base);

    const roof = new THREE.Mesh(
      new THREE.ConeGeometry(1.05, 0.65, 4),
      new THREE.MeshStandardMaterial({ color: 0x0f141d, roughness: 0.45, metalness: 0.5 })
    );
    roof.position.y = config.height + 0.42;
    roof.rotation.y = Math.PI / 4;
    roof.castShadow = true;
    group.add(roof);

    group.position.set(...config.position);
    group.userData = config;
    scene.add(group);
    buildingMeshes.push(group);
  });
}

function createPlayer() {
  player = new THREE.Group();
  const body = new THREE.Mesh(
    new THREE.CylinderGeometry(0.34, 0.42, 0.95, 24),
    new THREE.MeshStandardMaterial({ color: 0xeef8ff, roughness: 0.32, metalness: 0.12 })
  );
  body.position.y = 0.85;
  body.castShadow = true;
  player.add(body);

  const head = new THREE.Mesh(
    new THREE.SphereGeometry(0.36, 24, 16),
    new THREE.MeshStandardMaterial({ color: 0xeef8ff, roughness: 0.32, metalness: 0.12 })
  );
  head.position.y = 1.48;
  head.castShadow = true;
  player.add(head);

  const glow = new THREE.Mesh(
    new THREE.TorusGeometry(0.55, 0.035, 8, 32),
    new THREE.MeshBasicMaterial({ color: 0x64e6ff })
  );
  glow.rotation.x = Math.PI / 2;
  glow.position.y = 0.18;
  player.add(glow);
  scene.add(player);
  setPlayerToTile(0);
}

function createDice() {
  dicePivot = new THREE.Group();
  dicePivot.position.set(6.1, 1.45, 0);

  diceGroup = new THREE.Mesh(
    new THREE.BoxGeometry(1.15, 1.15, 1.15),
    makeDiceMaterials()
  );
  diceGroup.castShadow = true;
  diceGroup.receiveShadow = true;
  dicePivot.add(diceGroup);
  scene.add(dicePivot);

  const plinth = new THREE.Mesh(
    new THREE.CylinderGeometry(1.4, 1.55, 0.28, 32),
    new THREE.MeshStandardMaterial({ color: 0x1d2834, roughness: 0.52, metalness: 0.5 })
  );
  plinth.position.set(6.1, 0.12, 0);
  plinth.receiveShadow = true;
  scene.add(plinth);
}

function makeDiceMaterials() {
  return [1, 6, 2, 5, 3, 4].map(value => {
    const canvas = document.createElement("canvas");
    canvas.width = 256;
    canvas.height = 256;
    const ctx = canvas.getContext("2d");
    ctx.fillStyle = "#edf7ff";
    roundRect(ctx, 18, 18, 220, 220, 34);
    ctx.fill();
    ctx.fillStyle = value === 1 ? "#f35c52" : "#111821";
    dicePips(value).forEach(([x, y]) => {
      ctx.beginPath();
      ctx.arc(x * 256, y * 256, 18, 0, Math.PI * 2);
      ctx.fill();
    });
    const texture = new THREE.CanvasTexture(canvas);
    if ("colorSpace" in texture && THREE.SRGBColorSpace) texture.colorSpace = THREE.SRGBColorSpace;
    else texture.encoding = THREE.sRGBEncoding;
    return new THREE.MeshStandardMaterial({ map: texture, roughness: 0.36, metalness: 0.05 });
  });
}

function dicePips(value) {
  const p = {
    1: [[0.5, 0.5]],
    2: [[0.32, 0.32], [0.68, 0.68]],
    3: [[0.3, 0.3], [0.5, 0.5], [0.7, 0.7]],
    4: [[0.31, 0.31], [0.69, 0.31], [0.31, 0.69], [0.69, 0.69]],
    5: [[0.31, 0.31], [0.69, 0.31], [0.5, 0.5], [0.31, 0.69], [0.69, 0.69]],
    6: [[0.31, 0.28], [0.69, 0.28], [0.31, 0.5], [0.69, 0.5], [0.31, 0.72], [0.69, 0.72]]
  };
  return p[value];
}

function roundRect(ctx, x, y, width, height, radius) {
  ctx.beginPath();
  ctx.moveTo(x + radius, y);
  ctx.arcTo(x + width, y, x + width, y + height, radius);
  ctx.arcTo(x + width, y + height, x, y + height, radius);
  ctx.arcTo(x, y + height, x, y, radius);
  ctx.arcTo(x, y, x + width, y, radius);
  ctx.closePath();
}

function rollDice() {
  if (state.moving || state.inBattle || state.gameOver || state.dice < state.multiplier) return;
  state.moving = true;
  state.turn += 1;
  state.dice -= state.multiplier;
  const roll = Math.floor(Math.random() * 6) + 1;
  els.rollValue.textContent = roll;
  els.phase.textContent = "骰子滚动";
  renderHud();

  diceTween = {
    start: performance.now(),
    duration: 850,
    roll,
    startRotation: diceGroup.rotation.clone()
  };

  setTimeout(() => {
    movePlayer(roll);
  }, 720);
}

function movePlayer(steps) {
  const from = state.position;
  const targets = [];
  for (let i = 1; i <= steps; i++) {
    targets.push((from + i) % pathPoints.length);
  }
  moveTween = {
    targets,
    index: 0,
    startTime: performance.now(),
    duration: 280,
    from: player.position.clone(),
    to: tilePlayerPosition(targets[0])
  };
  els.phase.textContent = "棋子移动";
}

function advanceMoveTween(now) {
  if (!moveTween) return;
  const t = Math.min((now - moveTween.startTime) / moveTween.duration, 1);
  const eased = easeOutQuart(t);
  player.position.lerpVectors(moveTween.from, moveTween.to, eased);
  player.position.y += Math.sin(t * Math.PI) * 0.22;
  if (t < 1) return;

  state.position = moveTween.targets[moveTween.index];
  pulseTile(state.position);
  moveTween.index += 1;
  if (moveTween.index >= moveTween.targets.length) {
    moveTween = null;
    state.moving = false;
    resolveTile();
    renderHud();
    return;
  }
  moveTween.from = player.position.clone();
  moveTween.to = tilePlayerPosition(moveTween.targets[moveTween.index]);
  moveTween.startTime = now;
}

function advanceFlightTween(now) {
  if (!flightTween) return;
  const t = Math.min((now - flightTween.startTime) / flightTween.duration, 1);
  const eased = easeOutQuart(t);
  player.position.lerpVectors(flightTween.from, flightTween.to, eased);
  player.position.y += Math.sin(t * Math.PI) * 2.2;
  if (t < 1) return;
  state.position = flightTween.target;
  flightTween = null;
  state.moving = false;
  pulseTile(state.position);
  resolveTile(true);
  renderHud();
}

function advanceDiceTween(now) {
  if (!diceTween) return;
  const t = Math.min((now - diceTween.start) / diceTween.duration, 1);
  const spin = easeOutQuart(t) * Math.PI * 5;
  diceGroup.rotation.x = diceTween.startRotation.x + spin + diceTween.roll * 0.16;
  diceGroup.rotation.y = diceTween.startRotation.y + spin * 0.75;
  diceGroup.rotation.z = diceTween.startRotation.z + spin * 0.55;
  dicePivot.position.y = 1.45 + Math.sin(t * Math.PI) * 1.1;
  if (t >= 1) {
    diceTween = null;
    dicePivot.position.y = 1.45;
  }
}

function resolveTile(fromFlight = false) {
  const type = TILE_TYPES[state.position];
  const meta = TILE_META[type];
  els.phase.textContent = "落格结算";

  if (type === "start") {
    state.dice += 1;
    showEvent({ ...meta, text: "经过阎罗牌馆入口，补充1枚骰子。" });
    return;
  }
  if (type === "resource") {
    resolveResource();
    return;
  }
  if (type === "hard") {
    startBattle("hard");
    return;
  }
  if (type === "casual") {
    startCasualGame();
    return;
  }
  if (type === "event") {
    startEventChoice();
    return;
  }
  if (type === "flight") {
    if (fromFlight) {
      showEvent({ ...meta, text: "飞行落点再次命中飞行格，获得1枚骰子作为补偿。" });
      state.dice += 1;
      return;
    }
    startFlight();
    return;
  }
  if (type === "shop") {
    startShop();
    return;
  }

  if (type === "boss" && canChallengeBoss()) {
    startBattle("boss");
    return;
  }
  showEvent({
    ...meta,
    text: `还不能挑战最终Boss。需要基地 ${GOAL_LEVEL} 级和 ${TICKET_GOAL} 张门票。当前基地 ${totalBuildingLevel()} 级，门票 ${state.tickets} 张。`
  });
  checkFailure();
}

function applyBuildingScale() {
  buildingMeshes.forEach(group => {
    const level = state.buildings[group.userData.id];
    group.scale.y = 1 + (level - 1) * 0.16;
  });
}

function showEvent(meta) {
  els.tileType.textContent = meta.label;
  els.tileTitle.textContent = meta.title;
  els.tileText.textContent = meta.text;
  els.dialogLabel.textContent = meta.label;
  els.dialogTitle.textContent = meta.title;
  els.dialogText.textContent = meta.text;
  els.dialog.showModal();
}

function resolveResource() {
  const rewards = [
    { label: "金币", apply: () => addGold(Math.round(120 + state.buildings.mint * 28)), text: amount => `资源轮盘停在金币，获得 ${amount} 金币。` },
    { label: "建材", apply: () => addMaterial(Math.round(45 + state.buildings.yard * 18)), text: amount => `资源轮盘停在建材，获得 ${amount} 建材。` },
    { label: "骰子", apply: () => addDice(2), text: amount => `资源轮盘停在骰子，获得 ${amount} 枚骰子。` },
    { label: "混合", apply: () => { const gold = addGold(80); const material = addMaterial(28); return `${gold} 金币和 ${material} 建材`; }, text: amount => `资源轮盘停在混合奖励，获得 ${amount}。` },
    { label: "辅助卡", apply: () => addSupportCards(1), text: amount => `资源轮盘停在辅助卡，获得 ${amount} 张辅助卡。` }
  ];
  const reward = rewards[Math.floor(Math.random() * rewards.length)];
  const amount = reward.apply();
  showEvent({ label: "资源", title: `资源轮盘 · ${reward.label}`, text: reward.text(amount) });
  renderHud();
}

function startCasualGame() {
  state.inBattle = true;
  const game = CASUAL_GAMES[Math.floor(Math.random() * CASUAL_GAMES.length)];
  els.battleLabel.textContent = "休闲小游戏";
  els.battleTitle.textContent = `${game.label} · ${game.reward}`;
  els.battleText.textContent = "轻操作玩法用于调节节奏。奖励以辅助卡为主，用来提高硬核小游戏成功率。";
  els.battleOptions.innerHTML = `
    <button class="battle-option" data-casual="safe" type="button">
      <strong>稳一点</strong><span>成功率高，奖励1张辅助卡</span>
    </button>
    <button class="battle-option" data-casual="greedy" type="button">
      <strong>搏一下</strong><span>成功率较低，奖励2张辅助卡和少量金币</span>
    </button>
  `;
  els.battleOptions.querySelectorAll("[data-casual]").forEach(button => {
    button.addEventListener("click", () => finishCasualGame(game, button.dataset.casual));
  });
  els.battleDialog.showModal();
  renderHud();
}

function finishCasualGame(game, mode) {
  const successRate = mode === "greedy" ? game.success - 0.18 : game.success + 0.12;
  const success = Math.random() <= successRate;
  state.inBattle = false;
  els.battleDialog.close();
  if (success) {
    const cards = mode === "greedy" ? 2 : 1;
    addSupportCards(cards);
    const gold = mode === "greedy" ? addGold(90) : 0;
    showEvent({
      label: "休闲",
      title: `${game.label}成功`,
      text: `获得 ${cards} 张辅助卡${gold ? `和 ${gold} 金币` : ""}。这些卡会提高下一次硬核小游戏成功率。`
    });
  } else {
    addDice(1);
    showEvent({ label: "休闲", title: `${game.label}失手`, text: "没有抓到大奖，补偿1枚骰子。" });
  }
  renderHud();
}

function startEventChoice() {
  state.inBattle = true;
  const event = pick([
    {
      title: "老千巡逻",
      text: "街区巡逻压过来了，选一个处理方式。",
      options: [
        { label: "交保护费", text: "花120金币，获得1张辅助卡", apply: () => { spendGold(120); addSupportCards(1); } },
        { label: "赌一把", text: "50%获得260金币，否则失去1枚骰子", apply: () => Math.random() < 0.5 ? addGold(260) : addDice(-1) },
        { label: "绕路", text: "直接获得2枚骰子", apply: () => addDice(2) }
      ]
    },
    {
      title: "地下赞助",
      text: "赞助商愿意投资源，但条件不同。",
      options: [
        { label: "拿金币", text: "获得180金币", apply: () => addGold(180) },
        { label: "拿建材", text: "获得70建材", apply: () => addMaterial(70) },
        { label: "拿卡牌", text: "获得2张辅助卡", apply: () => addSupportCards(2) }
      ]
    },
    {
      title: "黑市合同",
      text: "黑市提供一次短期交易。",
      options: [
        { label: "升级折扣", text: "下次建筑升级便宜25%", apply: () => { state.upgradeDiscount = Math.max(state.upgradeDiscount, 0.25); } },
        { label: "买骰子", text: "花160金币买3枚骰子", apply: () => { spendGold(160); addDice(3); } },
        { label: "买情报", text: "获得1张辅助卡和40建材", apply: () => { addSupportCards(1); addMaterial(40); } }
      ]
    },
    {
      title: "好友求援",
      text: "好友牌馆被偷袭，你可以选择帮忙或趁机下注。",
      options: [
        { label: "帮忙", text: "获得2张辅助卡", apply: () => addSupportCards(2) },
        { label: "下注", text: "获得160金币", apply: () => addGold(160) },
        { label: "分资源", text: "获得80金币和35建材", apply: () => { addGold(80); addMaterial(35); } }
      ]
    }
  ]);
  els.battleLabel.textContent = "街区事件";
  els.battleTitle.textContent = event.title;
  els.battleText.textContent = event.text;
  els.battleOptions.innerHTML = event.options.map((option, index) => `
    <button class="battle-option" data-event="${index}" type="button">
      <strong>${option.label}</strong><span>${option.text}</span>
    </button>
  `).join("");
  els.battleOptions.querySelectorAll("[data-event]").forEach(button => {
    button.addEventListener("click", () => {
      const option = event.options[Number(button.dataset.event)];
      option.apply();
      state.inBattle = false;
      els.battleDialog.close();
      showEvent({ label: "事件", title: option.label, text: option.text });
      renderHud();
    });
  });
  els.battleDialog.showModal();
}

function startShop() {
  state.inBattle = true;
  const options = [
    { label: "买5枚骰子", text: "260金币", can: () => state.gold >= 260, apply: () => { spendGold(260); addDice(5); } },
    { label: "买2张辅助卡", text: "220金币", can: () => state.gold >= 220, apply: () => { spendGold(220); addSupportCards(2); } },
    { label: "建筑折扣券", text: "180金币，下次升级便宜25%", can: () => state.gold >= 180, apply: () => { spendGold(180); state.upgradeDiscount = Math.max(state.upgradeDiscount, 0.25); } },
    { label: "建材包", text: "240金币换95建材", can: () => state.gold >= 240, apply: () => { spendGold(240); addMaterial(95); } }
  ];
  els.battleLabel.textContent = "商店";
  els.battleTitle.textContent = "筹码便利店";
  els.battleText.textContent = "商店主要提供节奏补救，不直接卖通关。";
  els.battleOptions.innerHTML = options.map((option, index) => `
    <button class="battle-option" data-shop="${index}" ${option.can() ? "" : "disabled"} type="button">
      <strong>${option.label}</strong><span>${option.text}</span>
    </button>
  `).join("");
  els.battleOptions.querySelectorAll("[data-shop]").forEach(button => {
    button.addEventListener("click", () => {
      const option = options[Number(button.dataset.shop)];
      if (!option.can()) return;
      option.apply();
      state.inBattle = false;
      els.battleDialog.close();
      showEvent({ label: "商店", title: option.label, text: option.text });
      renderHud();
    });
  });
  els.battleDialog.showModal();
}

function startFlight() {
  const candidates = TILE_TYPES
    .map((type, index) => ({ type, index }))
    .filter(item => ["resource", "casual", "hard", "shop", "event"].includes(item.type) && item.index !== state.position);
  const target = pick(candidates).index;
  flightTween = {
    target,
    from: player.position.clone(),
    to: tilePlayerPosition(target),
    startTime: performance.now(),
    duration: 850
  };
  state.moving = true;
  els.phase.textContent = "飞行跳转";
}

function startBattle(type) {
  if (state.inBattle || state.gameOver) return;
  const target = battleTarget(type);
  state.inBattle = true;
  const usedCard = type !== "boss" && state.supportCards > 0;
  if (usedCard) state.supportCards -= 1;
  els.battleLabel.textContent = type === "boss" ? "最终Boss" : "硬核小游戏";
  els.battleTitle.textContent = `${type === "boss" ? "最终牌桌" : "麻将小丑牌"} · 目标 ${target}`;
  els.battleText.textContent = type === "boss"
    ? "最终Boss需要基地等级和门票都达标。选择高牌型冲刺通关。"
    : `硬核小游戏会产出Boss门票。${usedCard ? "已自动消耗1张辅助卡，本场分数+40%，成功率也提高。" : "没有辅助卡，本场按基础分结算。"}`;
  els.battleOptions.innerHTML = BATTLE_CHOICES.map(choice => {
    const score = estimateBattleScore(choice, usedCard);
    return `
      <button class="battle-option" data-choice="${choice.id}" type="button">
        <strong>${choice.label}</strong>
        <span>预估 ${score} 分 · 成功率 ${Math.round(choice.risk * 100)}%</span>
      </button>
    `;
  }).join("");
  els.battleOptions.querySelectorAll("[data-choice]").forEach(button => {
    button.addEventListener("click", () => finishBattle(type, button.dataset.choice, usedCard));
  });
  els.battleDialog.showModal();
  renderHud();
}

function finishBattle(type, choiceId, usedCard = false) {
  const choice = BATTLE_CHOICES.find(item => item.id === choiceId);
  const score = estimateBattleScore(choice, usedCard);
  const successChance = Math.min(0.98, choice.risk + (usedCard && type !== "boss" ? 0.18 : 0));
  const success = Math.random() <= successChance || score >= battleTarget(type);
  els.battleDialog.close();
  state.inBattle = false;

  if (type === "boss") {
    if (success && score >= battleTarget(type) * 0.82) {
      showEnd(true, `最终牌桌打出 ${score} 分，基地 ${totalBuildingLevel()} 级，门票 ${state.tickets} 张，成功通关。`);
      return;
    }
    state.dice += 3;
    showEvent({
      label: "Boss",
      title: "Boss未破",
      text: `本次只有 ${score} 分，未能压过最终牌桌。返还3枚骰子，建议继续升级雀魂馆或购买倍率收益。`
    });
    renderHud();
    return;
  }

  const rewardRatio = success ? Math.max(1, score / battleTarget(type)) : 0.65;
  const gold = Math.round(210 * rewardRatio * state.multiplier);
  const material = Math.round(60 * rewardRatio * state.multiplier);
  state.gold += gold;
  state.material += material;
  if (success) state.tickets = Math.min(TICKET_GOAL, state.tickets + 1);
  showEvent({
    label: "硬核",
    title: success ? `${choice.label}得手` : `${choice.label}失手`,
    text: `${success ? `获得1张Boss门票，当前 ${state.tickets}/${TICKET_GOAL}` : "只拿到保底"}，并获得 ${gold} 金币和 ${material} 建材。`
  });
  renderHud();
}

function battleTarget(type) {
  const base = type === "boss" ? 520 : 320;
  return Math.round(base + totalBuildingLevel() * (type === "boss" ? 28 : 12));
}

function estimateBattleScore(choice, usedCard = false) {
  const cardBoost = usedCard ? 1.4 : 1;
  return Math.round(choice.chips * choice.mult * (1 + (state.buildings.dojo - 1) * 0.14) * cardBoost);
}

function upgradeBuilding(id) {
  if (state.moving || state.inBattle || state.gameOver) return;
  const cost = buildingCost(id);
  if (state.gold < cost.gold || state.material < cost.material) {
    showEvent({
      label: "升级不足",
      title: `${BUILDINGS[id].name}无法升级`,
      text: `需要 ${cost.gold} 金币和 ${cost.material} 建材。当前资源还不够，优先走资源格或打牌战。`
    });
    return;
  }
  state.gold -= cost.gold;
  state.material -= cost.material;
  state.upgradeDiscount = 0;
  state.buildings[id] += 1;
  applyBuildingScale();
  showEvent({
    label: "基地升级",
    title: `${BUILDINGS[id].name} Lv.${state.buildings[id]}`,
    text: `${BUILDINGS[id].name}升级成功。基地总等级 ${totalBuildingLevel()} / ${GOAL_LEVEL}。`
  });
  renderHud();
}

function buildingCost(id) {
  const level = state.buildings[id];
  const base = BUILDINGS[id];
  const discount = 1 - state.upgradeDiscount;
  return {
    gold: Math.round(base.gold * level * 1.12 * discount),
    material: Math.round(base.material * level * 1.1 * discount)
  };
}

function totalBuildingLevel() {
  return Object.values(state.buildings).reduce((sum, level) => sum + level, 0);
}

function canChallengeBoss() {
  return totalBuildingLevel() >= GOAL_LEVEL && state.tickets >= TICKET_GOAL;
}

function checkFailure() {
  if (state.gameOver || state.inBattle || state.moving) return;
  if (state.dice <= 0 || state.turn >= MAX_TURNS) {
    if (canChallengeBoss()) return;
    showEnd(false, `骰子或回合已经耗尽。基地 ${totalBuildingLevel()} / ${GOAL_LEVEL}，门票 ${state.tickets} / ${TICKET_GOAL}。`);
  }
}

function showEnd(won, text) {
  state.gameOver = true;
  state.inBattle = false;
  state.moving = false;
  if (els.battleDialog.open) els.battleDialog.close();
  if (els.dialog.open) els.dialog.close();
  els.endTitle.textContent = won ? "通关成功" : "本局失败";
  els.endText.textContent = text;
  els.endDialog.showModal();
  renderHud();
}

function resetGame() {
  Object.assign(state, {
    position: 0,
    turn: 0,
    dice: 42,
    gold: 900,
    material: 130,
    multiplier: 1,
    moving: false,
    inBattle: false,
    gameOver: false,
    tickets: 0,
    supportCards: 1,
    upgradeDiscount: 0,
    buildings: { mint: 1, yard: 1, dojo: 1 }
  });
  if (els.dialog.open) els.dialog.close();
  if (els.battleDialog.open) els.battleDialog.close();
  if (els.endDialog.open) els.endDialog.close();
  setPlayerToTile(0);
  applyBuildingScale();
  renderHud();
}

function pulseTile(index) {
  tileMeshes.forEach((mesh, i) => {
    mesh.material.emissiveIntensity = i === index ? 0.7 : 0.16;
    mesh.scale.setScalar(i === index ? 1.12 : 1);
  });
}

function renderHud() {
  const type = TILE_TYPES[state.position];
  const meta = TILE_META[type];
  els.position.textContent = `${state.position + 1} · ${meta.label}`;
  els.goal.textContent = `${totalBuildingLevel()} / ${GOAL_LEVEL}`;
  els.ticket.textContent = `${state.tickets} / ${TICKET_GOAL}`;
  els.card.textContent = state.supportCards;
  els.dice.textContent = state.dice;
  els.gold.textContent = state.gold;
  els.material.textContent = state.material;
  els.mint.textContent = buildingLabel("mint");
  els.yard.textContent = buildingLabel("yard");
  els.dojo.textContent = buildingLabel("dojo");
  els.boss.disabled = state.moving || state.inBattle || state.gameOver || !canChallengeBoss();
  els.roll.disabled = state.moving || state.inBattle || state.gameOver || state.dice < state.multiplier;
  if (state.gameOver) els.phase.textContent = "本局结束";
  else if (canChallengeBoss()) els.phase.textContent = "Boss已解锁";
  document.querySelectorAll(".multiplier").forEach(button => {
    const mult = Number(button.dataset.mult);
    button.classList.toggle("active", state.multiplier === mult);
    button.disabled = state.moving || state.inBattle || state.gameOver || state.dice < mult;
  });
  document.querySelectorAll("[data-upgrade]").forEach(button => {
    const id = button.dataset.upgrade;
    const cost = buildingCost(id);
    const can = state.gold >= cost.gold && state.material >= cost.material && !state.moving && !state.inBattle && !state.gameOver;
    button.disabled = !can;
    button.textContent = `${cost.gold}金/${cost.material}材`;
  });
}

function buildingLabel(id) {
  const cost = buildingCost(id);
  return `Lv.${state.buildings[id]} · ${cost.gold}金/${cost.material}材`;
}

function addGold(amount) {
  state.gold = Math.max(0, state.gold + amount);
  return amount;
}

function spendGold(amount) {
  const spent = Math.min(state.gold, amount);
  state.gold -= spent;
  return spent;
}

function addMaterial(amount) {
  state.material = Math.max(0, state.material + amount);
  return amount;
}

function addDice(amount) {
  state.dice = Math.max(0, state.dice + amount);
  return amount;
}

function addSupportCards(amount) {
  state.supportCards = Math.max(0, state.supportCards + amount);
  return amount;
}

function pick(items) {
  return items[Math.floor(Math.random() * items.length)];
}

function resetCamera() {
  desiredCamera.set(10, 12, 14);
  cameraTarget.set(0, 0, 0);
}

function setPlayerToTile(index) {
  player.position.copy(tilePlayerPosition(index));
  pulseTile(index);
}

function tilePlayerPosition(index) {
  const point = pathPoints[index];
  return new THREE.Vector3(point.x, 0.54, point.z);
}

function makePath() {
  const points = [];
  const left = -9.6;
  const right = 9.6;
  const top = -6.4;
  const bottom = 6.4;
  for (let i = 0; i < 9; i++) points.push(new THREE.Vector3(left + i * 2.4, 0, top));
  for (let i = 1; i < 8; i++) points.push(new THREE.Vector3(right, 0, top + i * 1.6));
  for (let i = 8; i >= 0; i--) points.push(new THREE.Vector3(left + i * 2.4, 0, bottom));
  for (let i = 7; i > 0; i--) points.push(new THREE.Vector3(left, 0, top + i * 1.6));
  return points.slice(0, TILE_TYPES.length);
}

function resize() {
  const width = els.canvas.clientWidth || window.innerWidth;
  const height = els.canvas.clientHeight || window.innerHeight;
  renderer.setSize(width, height, false);
  camera.aspect = width / height;
  camera.updateProjectionMatrix();
}

function animate() {
  requestAnimationFrame(animate);
  const delta = clock.getDelta();
  const now = performance.now();
  advanceDiceTween(now);
  advanceMoveTween(now);
  advanceFlightTween(now);

  const playerTarget = player ? player.position : cameraTarget;
  cameraTarget.lerp(new THREE.Vector3(playerTarget.x * 0.18, 0, playerTarget.z * 0.18), 1 - Math.pow(0.001, delta));
  const follow = new THREE.Vector3(playerTarget.x * 0.12 + 10, 12, playerTarget.z * 0.12 + 14);
  desiredCamera.lerp(follow, 1 - Math.pow(0.004, delta));
  camera.position.copy(desiredCamera);
  camera.lookAt(cameraTarget);

  if (player) player.rotation.y += delta * 0.9;
  renderer.render(scene, camera);
}

function easeOutQuart(t) {
  return 1 - Math.pow(1 - t, 4);
}
