// 交火逻辑回归(v3.6.5 / v3.6.6):
//   A. 玩家按住左键但被闪光弹致盲时, 射速积分器不得无限蓄积 → 致盲结束后不能一帧泄出整匣
//   B. 空仓(无备弹)按住左键时同样只封顶 1 发 → 补弹/换弹完成后按正常射速开火
//   C. AI 点射: 射速积分器封顶 1+dt×射速 → 停顿/机动期间不攒弹, 持续交火按枪械射速循环
//   D. 停步后 vx/vy 清零 → 移动散布与目标预判不再拿旧速度
//   E. 子弹按"沿弹道最早的交点"结算: 两名单位同一路径时先打最近的, 不是数组里排前面的
//   F. 同一帧内先穿过单位再抵达墙体 → 单位先中弹(旧实现墙体优先, 会把子弹吞掉)
//   G. 不挡枪线: 玩家瞄准可见敌人并立即开火, 枪线上的红方队友侧移让开, 玩家不误伤队友且照常打到目标
//   H. 不挡枪线: 看不见敌人、玩家对墙持续开火时, 枪线上的红方队友同样侧移离开弹道走廊
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const html = fs.readFileSync(path.join(__dirname, '..', 'game', 'breach.html'), 'utf8');
const code = html.match(/<script>\s*('use strict';[\s\S]*?)<\/script>/)[1];

function makeCtx() {
  const t = {
    createImageData: (w, h) => ({ data: new Uint8ClampedArray(w * h * 4), width: w, height: h }),
    createRadialGradient: () => ({ addColorStop() {} }),
  };
  return new Proxy(t, { get(ta, p) { if (!(p in ta)) ta[p] = () => {}; return ta[p]; }, set(ta, p, v) { ta[p] = v; return true; } });
}
function makeEl() {
  const ls = {};
  return {
    style: {}, classList: { add() {}, remove() {}, toggle() {} },
    addEventListener(ev, fn) { (ls[ev] = ls[ev] || []).push(fn); },
    _fire(ev, obj) { for (const fn of ls[ev] || []) fn(obj); },
    appendChild() {}, className: '', disabled: false,
    textContent: '', innerHTML: '', width: 0, height: 0,
    getContext: () => makeCtx(), onclick: null
  };
}
function newEnv() {
  const els = {}; let rafCb = null; const listeners = {}; const store = {};
  const sb = {
    console, performance: { now: () => Date.now() },
    requestAnimationFrame: (fn) => { rafCb = fn; return 1; },
    localStorage: { getItem: k => store[k] || null, setItem: (k, v) => { store[k] = String(v); }, removeItem: k => { delete store[k]; } },
    window: { innerWidth: 1280, innerHeight: 800, addEventListener: (ev, fn) => { (listeners['window:' + ev] = listeners['window:' + ev] || []).push(fn); }, AudioContext: undefined, webkitAudioContext: undefined },
    document: {
      getElementById: (id) => els[id] || (els[id] = makeEl()),
      createElement: () => makeEl(),
      addEventListener: (ev, fn) => { (listeners['doc:' + ev] = listeners['doc:' + ev] || []).push(fn); }
    },
    location: { href: '' }, setTimeout, clearTimeout
  };
  store['breach_game_cfg'] = JSON.stringify({ diff: 'norm', weapon: 'ar', upgrades: {} });
  sb.globalThis = sb; sb.window.window = sb.window;
  vm.runInNewContext(code, sb);
  els['btnStart'].onclick();
  const G = sb.window.__game;
  const aimAt = (wx, wy) => { const z = 1280 / 2400 * 0.96, camx = 1200, camy = 500; els['cv']._fire('mousemove', { clientX: (wx - camx) * z + 640, clientY: (wy - camy) * z + 400 }); };
  const mouseDown = () => els['cv']._fire('mousedown', { button: 0 });
  const mouseUp = () => { for (const fn of listeners['window:mouseup'] || []) fn({ button: 0 }); };
  const keyDown = (k) => { for (const fn of listeners['doc:keydown'] || []) fn({ key: k, repeat: false, preventDefault() {} }); };
  const keyUp = (k) => { for (const fn of listeners['doc:keyup'] || []) fn({ key: k }); };
  let t = performance.now();
  const frames = (n, step) => { for (let i = 0; i < n; i++) { t += (step || 16); rafCb(t); } };
  return { sb, els, listeners, G, p: G.player, aimAt, mouseDown, mouseUp, keyDown, keyUp, frames };
}
function mulberry32(a) { return function () { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }

let pass = 0, fail = 0;
function ok(cond, msg) { if (cond) { pass++; console.log('ok: ' + msg); } else { fail++; console.log('FAIL: ' + msg); } }

// ---------- A. 致盲期间按住左键: fireAcc 不蓄积, 恢复后不一帧泄弹 ----------
{
  const E = newEnv();
  const { p, frames } = E;
  E.aimAt(600, 540); frames(2);            // 第 1 帧 dt=0.001(模拟首帧), 之后 16ms
  const w = p.weapon, m0 = w.mag;
  p.blind = 1.0;
  E.mouseDown();
  frames(30);                               // 0.48s, 仍在致盲
  ok(w.mag === m0, 'A1 致盲中按住左键不消耗弹药 (mag ' + w.mag + ' = ' + m0 + ')');
  ok(w.fireAcc <= 1.01, 'A2 致盲中按住左键 fireAcc 封顶 1 (' + w.fireAcc.toFixed(2) + ')');
  let guard = 0;
  while (p.blind > 0 && guard++ < 200) frames(1);
  const atEnd = w.mag;
  frames(1);
  ok(atEnd - w.mag === 1, 'A3 致盲结束后的第一帧只出膛 1 发 (实际 ' + (atEnd - w.mag) + ' 发)');
  frames(30);
  ok(atEnd - w.mag <= 8, 'A4 之后按正常射速继续 (30 帧共 ' + (atEnd - w.mag) + ' 发)');
  E.mouseUp();
}

// ---------- B. 空仓按住左键: fireAcc 不蓄积, 补弹后不瞬间打空 ----------
{
  const E = newEnv();
  const { p, frames } = E;
  E.aimAt(600, 540); frames(2);
  const w = p.weapon;
  w.mag = 0; w.reserve = 0; w.reloading = 0; w.fireAcc = 0;
  E.mouseDown();
  frames(200);                              // 3.2s 空仓扣扳机
  ok(w.mag === 0 && w.fireAcc <= 1.01, 'B1 空仓按住左键 fireAcc 封顶 1 (' + w.fireAcc.toFixed(2) + ')');
  w.reserve = 90;
  frames(1);
  ok(w.reloading > 0, 'B2 补上备弹后自动开始换弹 (reloading ' + w.reloading.toFixed(2) + ')');
  frames(125);                              // 换弹 1.5s + 约 0.5s 正常开火
  ok(w.mag > 15, 'B3 换弹完成后按正常射速开火, 不一帧打空弹匣 (mag ' + w.mag + ')');
  E.mouseUp();
}

// ---------- C. AI 点射: 积分器封顶 + 不会一帧连发整串 ----------
{
  const E = newEnv();
  const { G, p, frames } = E;
  G.setRandom(mulberry32(123));             // 与探针相同的确定性序列
  for (const u of G.units) if (u.team === 'red' && u.kind === 'robot') { u.blind = 9999; u.speed = 0; }
  for (const u of G.units) if (u.team === 'blue' && u.name !== '蓝·机1') { u.blind = 9999; u.speed = 0; }
  const b = G.units.find(u => u.name === '蓝·机1');
  p.x = 250; p.y = 880; p.hp = p.maxHp = 99999;
  b.x = 620; b.y = 880; b.hp = b.maxHp = 99999; b.blind = 0; b.speed = 178; b.face = Math.PI;
  b.ai.state = 'combat'; b.ai.pending = null; b.ai.burst = 4; b.ai.lastSee = 0; b.ai.lastTarget = p;
  b.weapon.magSize = 999; b.weapon.mag = 999; b.weapon.reserve = 0;   // 只测点射, 不换弹
  let prev = b.weapon.mag;
  const shotsAt = [];
  for (let f = 0; f < 600; f++) {
    frames(1);
    if (b.weapon.mag < prev) shotsAt.push(f);
    prev = b.weapon.mag;
  }
  let max10 = 0;
  for (let i = 0; i < shotsAt.length; i++) { let c = 0; while (i + c < shotsAt.length && shotsAt[i + c] - shotsAt[i] < 10) c++; if (c > max10) max10 = c; }
  ok(shotsAt.length >= 15, 'C1 持续交火 600 帧 AI 正常点射 (' + shotsAt.length + ' 发)');
  ok(max10 <= 3, 'C2 任意 10 帧内不超过 3 发, 没有逐帧连发整串 (' + max10 + ' 发)');
  ok(b.weapon.fireAcc <= 1 + 0.016 * b.weapon.fireRate + 0.02, 'C3 AI fireAcc 封顶 1+dt×射速 (' + b.weapon.fireAcc.toFixed(2) + ')');
}

// ---------- D. 停步后 vx/vy 清零(移动散布/预判不再吃旧速度) ----------
{
  const E = newEnv();
  const { p, frames } = E;
  p.x = 60; p.y = 400; p.hp = p.maxHp = 9999;   // 左户内走廊, 沿线无障碍
  frames(1);
  E.keyDown('d');
  frames(20);
  ok(p.vx > 50, 'D1 按 D 移动时 vx 反映真实速度 (' + p.vx.toFixed(1) + ')');
  E.keyUp('d');
  frames(2);
  ok(p.vx === 0 && p.vy === 0, 'D2 松开按键停步后 vx/vy 归零 (' + p.vx + ',' + p.vy + ')');
}

// ---------- E. 子弹先命中沿弹道最近的单位, 不是 units 数组里靠前的 ----------
{
  const E = newEnv();
  const { G, p, frames } = E;
  const blues = G.units.filter(u => u.team === 'blue' && !u.train);
  const far = blues[0], near = blues[1];    // units 顺序: 蓝·机1 在蓝·机2 之前
  for (const u of G.units) if (u !== p && u !== far && u !== near) u.dead = true;
  far.train = true; near.train = true;      // 不跑 AI: 保持原位
  far.hp = far.maxHp = 100; near.hp = near.maxHp = 100;
  p.x = 250; p.y = 880;
  // 两颗圆心只差 12px: 同一帧的 16px 位移同时覆盖两人(第一个同时命中两者的帧起点约 x=365)。
  // units 顺序: 蓝·机1(far, 391) 在 蓝·机2(near, 379) 之前 —— 旧实现按数组顺序先命中 far。
  far.x = 391; far.y = 880;                 // 较远, 但在 units 里排前
  near.x = 379; near.y = 880;               // 较近, 但在 units 里排后
  G.bullets.length = 0;
  G.bullets.push({ x: 300, y: 880, px: 300, py: 880, vx: 1000, vy: 0, dmg: 5, owner: p, life: 1, fire: false });
  frames(30);
  ok(near.hp < 100, 'E1 最近的单位先中弹 (near hp ' + near.hp.toFixed(1) + ')');
  ok(far.hp === 100, 'E2 同一发子弹没有先打中排在数组前面的远敌 (far hp ' + far.hp + ')');
}

// ---------- F. 同一帧先穿过单位、后抵达墙体: 单位先结算, 子弹不被墙吞 ----------
{
  const E = newEnv();
  const { G, p, frames } = E;
  const b = G.units.find(u => u.team === 'blue' && !u.train);
  for (const u of G.units) if (u !== p && u !== b) u.dead = true;
  b.train = true; b.hp = b.maxHp = 100;
  p.x = 100; p.y = 100;                      // 玩家避开弹道
  b.x = 500; b.y = 950;                      // 户型图南外墙在 y=980, 该竖线(x=500)无家具
  G.bullets.length = 0;
  // 0.016s × 3300 = 52.8px: 930 → 982.8, 一帧内先进入单位命中圈(≈937)再到南墙(≈980)
  G.bullets.push({ x: 500, y: 930, px: 500, py: 930, vx: 0, vy: 3300, dmg: 5, owner: p, life: 1, fire: false });
  frames(4);
  ok(b.hp < 100, 'F1 同一帧穿过单位再撞墙: 单位先中弹 (hp ' + b.hp.toFixed(1) + ')');
  ok(b.hp > 90, 'F2 只结算一次命中 (hp ' + b.hp.toFixed(1) + ')');
}

// ---------- G. 不挡枪线: 玩家瞄准可见敌人并立即开火, 枪线上的红方队友让开, 不误伤 ----------
{
  const E = newEnv();
  const { G, p, frames } = E;
  const r = G.units.find(u => u.name === '红·机A');
  const b = G.units.find(u => u.team === 'blue');
  for (const u of G.units) if (u !== p && u !== b && u !== r) u.dead = true;
  E.aimAt(620, 880);
  b.train = true; b.hp = b.maxHp = 99999; b.x = 620; b.y = 880;
  p.x = 250; p.y = 880; p.hp = p.maxHp = 9999;
  r.x = 420; r.y = 880; r.hp = r.maxHp = 100; r.blind = 0;
  r.ai.state = 'patrol'; r.ai.cmd = null; r.ai.pending = null;
  const perpOf = () => {
    const ax = Math.cos(p.face), ay = Math.sin(p.face);
    return Math.abs((r.x - p.x) * (-ay) + (r.y - p.y) * ax);
  };
  E.mouseDown();                            // 不等待, 立刻开始射击
  frames(120);
  E.mouseUp();
  ok(G.pStats.ff === 0, 'G1 瞄准敌人立即开火: 没有误伤挡线的队友 (ff=' + G.pStats.ff + ')');
  ok(r.hp === 100, 'G2 红机A 未被玩家子弹打中 (hp ' + r.hp.toFixed(1) + ')');
  ok(perpOf() > 30, 'G3 红机A 已侧移出枪线走廊 (perp ' + perpOf().toFixed(1) + ')');
  ok(b.hp < 99999, 'G4 玩家火力正常打到目标 (目标掉血 ' + (99999 - b.hp).toFixed(0) + ')');
}

// ---------- H. 不挡枪线: 看不见敌人、玩家对墙持续开火, 队友也应从枪线侧移开 ----------
{
  const E = newEnv();
  const { G, p, frames } = E;
  const r = G.units.find(u => u.name === '红·机A');
  for (const u of G.units) {
    if (u === p || u === r) continue;
    if (u.team === 'blue') { u.blind = 9999; u.speed = 0; }
    else u.dead = true;
  }
  E.aimAt(620, 880);
  p.x = 250; p.y = 880; p.hp = p.maxHp = 9999;
  r.x = 420; r.y = 880; r.hp = r.maxHp = 100; r.blind = 0;
  r.ai.state = 'patrol'; r.ai.cmd = null; r.ai.pending = null;
  E.mouseDown();
  frames(150);
  E.mouseUp();
  const ax = Math.cos(p.face), ay = Math.sin(p.face);
  const perp = Math.abs((r.x - p.x) * (-ay) + (r.y - p.y) * ax);
  ok(G.pStats.ff === 0, 'H1 对墙开火也没有误伤枪线上的队友 (ff=' + G.pStats.ff + ')');
  ok(r.hp === 100, 'H2 红机A 保持满血 (hp ' + r.hp.toFixed(1) + ')');
  ok(perp > 30, 'H3 红机A 已离开枪线走廊 (perp ' + perp.toFixed(1) + ')');
}

console.log(pass + ' 通过, ' + fail + ' 失败');
if (fail) process.exit(1);
console.log('COMBAT LOGIC TEST PASSED: ' + pass + ' 项通过, 0 失败');
