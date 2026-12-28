// Røde Pølse RP inventar i ox_inventory's stil: venstre = dig, højre = jorden / handskerum / bagagerum / lager / butik / crafting.
// Serveren (vRP) afgør alt; her vises og sendes kun ønsker. Callbacks: use, give, drop, pickup, buy, craft, order, close.
const SLOTS = 30;
const res = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'rpr_inventory';
const $ = (id) => document.getElementById(id);
let data = null, icons = {}, order = [];
let drag = null, tipTimer = null, hotTimer = null;
let PL = [], GR = []; // pladserne, som de står på skærmen: { it, count } eller undefined

function post(name, body) {
  return fetch(`https://${res}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body || {}) }).catch(() => {});
}
function esc(s) { return String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c])); }
// samme vægtformat som ox: 1kg og opefter med to decimaler, ellers gram
function wfmt(kg) {
  const g = Math.round((Number(kg) || 0) * 1000);
  if (g <= 0) return '';
  return g >= 1000 ? (g / 1000).toLocaleString('da-DK', { minimumFractionDigits: 2, maximumFractionDigits: 2 }) + 'kg' : g + 'g';
}
const nfmt = (n) => Number(n || 0).toLocaleString('da-DK');
function num(w) { return String(Math.round((Number(w) || 0) * 100) / 100); }

// vægtbar med ox' farveblanding (grøn -> orange -> rød)
const RED = [231, 76, 60], GREEN = [39, 174, 96], ORANGE = [211, 84, 0];
function mix(a, b, t) { return `rgb(${a.map((v, i) => Math.round(v * t + b[i] * (1 - t))).join(', ')})`; }
function bar(el, w, max) {
  const p = max > 0 ? Math.min(100, w / max * 100) : 0;
  el.style.width = p + '%';
  el.style.visibility = p > 0 ? 'visible' : 'hidden';
  el.style.backgroundColor = p > 50 ? mix(RED, ORANGE, p / 100) : mix(ORANGE, GREEN, p / 50);
}

// ===== pladser =====
// order[i]: '' = tom, 'id' = resten af den ting, { id, n } = n stk. af den ting (delt stak).
// Samme regel som itemInSlot i client.lua.
function layout(items, ord) {
  const byId = new Map(items.map(i => [i.id, i]));
  const rem = new Map(items.map(i => [i.id, i.amount]));
  const out = [], first = new Map();
  const put = (i, id, c) => { out[i] = { it: byId.get(id), count: c }; if (!first.has(id) || i < first.get(id)) first.set(id, i); };
  (ord || []).forEach((e, i) => {
    if (e && typeof e === 'object' && byId.has(e.id) && rem.get(e.id) > 0) {
      const c = Math.min(Math.max(1, Math.floor(e.n) || 1), rem.get(e.id));
      put(i, e.id, c); rem.set(e.id, rem.get(e.id) - c);
    }
  });
  (ord || []).forEach((e, i) => {
    if (typeof e === 'string' && e && byId.has(e) && !out[i] && rem.get(e) > 0) { put(i, e, rem.get(e)); rem.set(e, 0); }
  });
  let k = 0;
  for (const it of items) {
    const r = rem.get(it.id);
    if (r > 0) {
      if (first.has(it.id)) out[first.get(it.id)].count += r;
      else { while (out[k]) k++; put(k, it.id, r); }
      rem.set(it.id, 0);
    }
  }
  return out;
}
// skriv pladserne tilbage som order: ting på én plads = 'id', delte ting = { id, n }
function toOrder(slots) {
  const many = new Map();
  slots.forEach(s => { if (s) many.set(s.it.id, (many.get(s.it.id) || 0) + 1); });
  const list = [];
  for (let i = 0; i < slots.length; i++) {
    const s = slots[i];
    list[i] = !s ? '' : (many.get(s.it.id) > 1 ? { id: s.it.id, n: s.count } : s.it.id);
  }
  while (list.length && !list[list.length - 1]) list.pop();
  return list;
}

// ===== billeder =====
function ammoFor(w) {
  w = String(w || '').toUpperCase();
  if (/SHOTGUN|MUSKET/.test(w)) return 'shotgun_ammo';
  if (/SNIPER|MARKSMANRIFLE|PRECISION/.test(w)) return 'snp_ammo';
  if (/SMG|PDW|MACHINEPISTOL|GUSENBERG/.test(w)) return 'smg_ammo';
  if (/COMBATMG|_MG|MINIGUN/.test(w)) return 'mg_ammo';
  if (/PISTOL|REVOLVER|DOUBLEACTION/.test(w)) return 'pistol_ammo';
  return 'rifle_ammo';
}
const safe = (s) => /^[a-z0-9_-]+$/i.test(s);
function img(file, fallback) {
  const fb = fallback ? ` onerror="this.onerror=null;this.src='img/${fallback}.webp'"` : '';
  return `<img src="img/${file}.webp" alt="" draggable="false"${fb}>`;
}
function iconFile(id, base) {
  const parts = String(id).split('|');
  if (parts[0] === 'wbody' && parts[1] && safe(parts[1])) return [parts[1].toLowerCase(), 'weapon_pistol'];
  if (parts[0] === 'wammo' && parts[1]) return [ammoFor(parts[1])];
  const ic = icons[id] || icons[parts[1]] || icons[parts[0]] || icons[base];
  if (ic && safe(ic)) return [ic];
  return ic ? ['', '', ic] : null;
}
function iconInner(it) {
  const f = iconFile(it.id, it.base);
  if (!f) return null;
  return f[0] ? img(f[0], f[1]) : esc(f[2]);
}
function iconHTML(it) {
  const inner = iconInner(it);
  return inner ? `<div class="ico">${inner}</div>` : `<div class="ico letter">${esc((it.name || '?').charAt(0))}</div>`;
}
const serialOf = (id) => { const p = String(id).split('|'); return p[0] === 'wbody' && p[2] ? p[2] : null; };

// ===== tegning =====
function slotHTML(s, idx, side, kind) {
  const hot = side === 'p' && idx < 5;
  const it = s && s.it;
  const attrs = `class="inventory-slot${kind === 'craft' && it && !it.can ? ' locked' : ''}" data-side="${side}" data-idx="${idx}"` + (it ? ` data-id="${esc(it.id)}"` : '');
  if (!it) return `<div ${attrs}></div>`;
  let info;
  if (kind === 'shop') info = `<p class="price">${nfmt(it.price)} kr.</p>`;
  else if (kind === 'craft') info = `<p>${it.time ? it.time + ' sek.' : ''}</p>`;
  else info = `<p>${wfmt(it.weight * s.count)}</p><p>${nfmt(s.count)}x</p>`;
  return `<div ${attrs}>${iconHTML(it)}<div class="item-slot-wrapper">` +
    `<div class="${hot ? 'item-hotslot-header-wrapper' : 'item-slot-header-wrapper'}">` +
      (hot ? `<div class="inventory-slot-number">${idx + 1}</div>` : '') +
      `<div class="item-slot-info-wrapper">${info}</div>` +
    `</div>` +
    `<div><div class="inventory-slot-label-box"><div class="inventory-slot-label-text">${esc(it.name)}</div></div></div>` +
  `</div></div>`;
}

function kindOf() { return (data && data.ground && data.ground.kind) || 'ground'; }
function render() {
  if (!data) return;
  PL = layout(data.items, order);
  $('pname').textContent = data.name || 'Inventar';
  $('pweight').textContent = `${num(data.weight)}/${data.max}kg`;
  bar($('pbar'), data.weight, data.max);
  let h = '';
  for (let i = 0; i < Math.max(SLOTS, PL.length); i++) h += slotHTML(PL[i], i, 'p');
  $('pgrid').innerHTML = h;

  const gr = data.ground || { items: [], weight: 0, max: 30 };
  const kind = kindOf();
  GR = (gr.items || []).map(it => ({ it, count: it.amount || 1 }));
  $('gtitle').textContent = gr.title || 'Jorden';
  const hasWeight = kind !== 'shop' && kind !== 'craft';
  $('gweight').textContent = hasWeight ? `${num(gr.weight)}/${gr.max || 30}kg` : (kind === 'shop' ? 'Træk til venstre for at købe' : 'Træk til venstre for at lave');
  $('gbar').parentElement.style.visibility = hasWeight ? 'visible' : 'hidden';
  if (hasWeight) bar($('gbar'), gr.weight || 0, gr.max || 30);
  h = '';
  for (let i = 0; i < Math.max(SLOTS, GR.length); i++) h += slotHTML(GR[i], i, 'g', kind);
  $('ggrid').innerHTML = h;
}

function slotAt(side, idx) { return (side === 'p' ? PL : GR)[idx]; }
function slotOf(el) { return el ? slotAt(el.dataset.side, parseInt(el.dataset.idx, 10)) : null; }

// ===== handlinger =====
function amountFor(count, half) {
  if (half) return Math.max(1, Math.floor(count / 2));
  let n = parseInt($('amount').value, 10);
  if (!n || n <= 0 || n > count) n = count; // 0 eller for meget = alle på pladsen
  return n;
}
function act(kind, side, idx, half) {
  const s = slotAt(side, idx);
  if (!s) return;
  const id = s.it.id;
  if (kind === 'use') { post('use', { id, base: s.it.base, amount: parseInt($('amount').value, 10) || 0 }); return; }
  if (kind === 'buy') { post('buy', { id, amount: Math.max(1, parseInt($('amount').value, 10) || 1) }); return; }
  if (kind === 'craft') { post('craft', { id, amount: Math.max(1, parseInt($('amount').value, 10) || 1) }); return; }
  post(kind, { id, amount: amountFor(s.count, half) });
}
// flyt mellem siderne: venstre -> højre = drop (læg i), højre -> venstre = tag / køb / lav
function transfer(side, idx, half) {
  if (side === 'p') { if (kindOf() !== 'shop' && kindOf() !== 'craft') act('drop', 'p', idx, half); return; }
  const k = kindOf();
  act(k === 'shop' ? 'buy' : k === 'craft' ? 'craft' : 'pickup', 'g', idx, half);
}

// flyt / del / saml i dit eget inventar
function moveInPlayer(from, to, half) {
  const cur = PL.slice();
  const n = Math.max(SLOTS, cur.length);
  const src = cur[from], dst = cur[to];
  if (!src || isNaN(to) || to === from || to >= n) return;
  const amt = half ? Math.floor(src.count / 2) : amountFor(src.count, false);
  if (amt < 1) return;
  if (!dst) {
    cur[to] = { it: src.it, count: amt };
    src.count -= amt; if (src.count <= 0) cur[from] = undefined;
  } else if (dst.it.id === src.it.id) {
    dst.count += amt; src.count -= amt; if (src.count <= 0) cur[from] = undefined;
  } else if (!half && amt === src.count) {
    cur[from] = dst; cur[to] = src;
  } else return;
  order = toOrder(cur); post('order', { order }); render();
}

// ===== tooltip (efter et halvt sekund, som ox) =====
function hideTip() { clearTimeout(tipTimer); tipTimer = null; $('tooltip').classList.add('hidden'); }
function place(el, x, y) {
  const r = el.getBoundingClientRect();
  el.style.left = Math.max(4, Math.min(x, window.innerWidth - r.width - 8)) + 'px';
  el.style.top = Math.max(4, Math.min(y, window.innerHeight - r.height - 8)) + 'px';
}
function showTip(el, x, y) {
  const s = slotOf(el);
  if (!s) return;
  const it = s.it, kind = el.dataset.side === 'g' ? kindOf() : 'p';
  const w = wfmt(it.weight), sn = serialOf(it.id);
  let h = `<div class="tooltip-header-wrapper"><p>${esc(it.name)}</p><p>${kind === 'shop' ? nfmt(it.price) + ' kr.' : kind === 'craft' ? '' : nfmt(s.count) + 'x'}</p></div><div class="divider"></div>`;
  if (it.desc) h += `<div class="tooltip-description"><p>${esc(it.desc)}</p></div>`;
  if (sn) h += `<p class="tooltip-description">Serienr.: <b>${esc(sn)}</b></p>`;
  if (kind === 'craft' && Array.isArray(it.ingredients)) {
    h += `<div class="tooltip-ingredients">` + it.ingredients.map(g => {
      const f = iconFile(g.id, g.id.split('|')[0]);
      const pic = f && f[0] ? `<img src="img/${f[0]}.webp" alt="">` : '';
      return `<div class="tooltip-ingredient">${pic}<p>${nfmt(g.amount)}x ${esc(g.name)}${g.have < g.amount ? ' <span class="miss">(mangler)</span>' : ''}</p></div>`;
    }).join('') + `</div>`;
  }
  if (w && kind !== 'craft') h += `<p class="tooltip-description">Vægt: ${w} pr. stk.</p>`;
  const t = $('tooltip');
  t.innerHTML = h;
  t.classList.remove('hidden');
  place(t, x + 12, y + 12);
}
document.addEventListener('mouseover', (e) => {
  const el = e.target.closest('#inv .inventory-slot[data-id]');
  if (!el || drag) return;
  hideTip();
  const x = e.clientX, y = e.clientY;
  tipTimer = setTimeout(() => showTip(el, x, y), 500);
});
document.addEventListener('mouseout', (e) => {
  const el = e.target.closest('.inventory-slot[data-id]');
  if (el && !el.contains(e.relatedTarget)) hideTip();
});

// ===== højrekliksmenu =====
function hideCtx() { $('ctx').classList.add('hidden'); }
function moveLabel(side) {
  const k = kindOf(), title = ((data && data.ground && data.ground.title) || '').toLowerCase();
  if (side === 'p') return k === 'ground' ? 'Smid' : (k === 'shop' || k === 'craft') ? null : 'Læg i ' + title;
  return k === 'ground' ? 'Saml op' : k === 'shop' ? 'Køb' : k === 'craft' ? 'Lav' : 'Tag';
}
document.addEventListener('contextmenu', (e) => {
  e.preventDefault();
  hideTip();
  const el = e.target.closest('#inv .inventory-slot[data-id]');
  if (!el) { hideCtx(); return; }
  const side = el.dataset.side, idx = el.dataset.idx;
  const s = slotOf(el);
  const items = [];
  if (side === 'p') {
    items.push(['use', 'Brug'], ['give', 'Giv']);
    const ml = moveLabel('p'); if (ml) items.push(['move', ml]);
    if (s && s.count > 1) items.push(['split', 'Del i to']);
  } else items.push(['move', moveLabel('g')]);
  const m = $('ctx');
  m.innerHTML = items.map(([k, l]) => `<button class="context-menu-item" data-k="${k}" data-side="${side}" data-idx="${idx}">${esc(l)}</button>`).join('');
  m.classList.remove('hidden');
  place(m, e.clientX, e.clientY);
});
$('ctx').addEventListener('click', (e) => {
  const b = e.target.closest('.context-menu-item');
  if (!b) return;
  hideCtx();
  const idx = parseInt(b.dataset.idx, 10);
  if (b.dataset.k === 'move') transfer(b.dataset.side, idx);
  else if (b.dataset.k === 'split') {
    let to = 0; while (PL[to]) to++;
    moveInPlayer(idx, to, true);
  } else act(b.dataset.k, b.dataset.side, idx);
});

// ===== klik og knapper =====
document.addEventListener('click', (e) => {
  const el = e.target.closest('#inv .inventory-slot[data-id]');
  if (!el || (drag && drag.moved)) return;
  const idx = parseInt(el.dataset.idx, 10);
  if (e.ctrlKey) transfer(el.dataset.side, idx);
  else if (e.altKey && el.dataset.side === 'p') act('use', 'p', idx);
});
$('b-close').onclick = () => post('close');
$('b-info').onclick = () => $('dialog-overlay').classList.remove('hidden');
$('d-close').onclick = () => $('dialog-overlay').classList.add('hidden');
$('dialog-overlay').addEventListener('click', (e) => { if (e.target.id === 'dialog-overlay') $('dialog-overlay').classList.add('hidden'); });
$('amount').addEventListener('input', (e) => {
  const v = Math.floor(Number(e.target.value));
  if (isNaN(v) || v < 0) e.target.value = 0;
});
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape' || e.key === 'F2' || e.key === 'Tab') {
    e.preventDefault();
    if (!$('dialog-overlay').classList.contains('hidden')) { $('dialog-overlay').classList.add('hidden'); return; }
    post('close');
  }
});

// ===== træk og slip =====
document.addEventListener('mousedown', (e) => {
  if (!e.target.closest('#ctx')) hideCtx();
  if (e.button !== 0 || e.ctrlKey || e.altKey) return;
  const el = e.target.closest('#inv .inventory-slot[data-id]');
  const s = slotOf(el);
  if (!s) return;
  const inner = iconInner(s.it);
  drag = { side: el.dataset.side, idx: parseInt(el.dataset.idx, 10), x: e.clientX, y: e.clientY, moved: false, half: e.shiftKey, el,
    html: inner || `<span class="letter">${esc((s.it.name || '?').charAt(0))}</span>` };
});
document.addEventListener('mousemove', (e) => {
  if (!drag) return;
  if (!drag.moved && Math.hypot(e.clientX - drag.x, e.clientY - drag.y) < 6) return;
  if (!drag.moved) { drag.moved = true; hideTip(); drag.el.classList.add('dragging'); }
  const g = $('ghost');
  g.innerHTML = drag.html; g.classList.remove('hidden');
  g.style.transform = `translate(${e.clientX - g.offsetWidth / 2}px, ${e.clientY - g.offsetHeight / 2}px)`;
  document.querySelectorAll('.over').forEach(x => x.classList.remove('over'));
  const t = document.elementFromPoint(e.clientX, e.clientY);
  const ts = t && (t.closest('#inv .inventory-slot') || t.closest('#b-use, #b-give'));
  if (ts) ts.classList.add('over');
});
document.addEventListener('mouseup', (e) => {
  if (!drag) return;
  const d = drag;
  $('ghost').classList.add('hidden');
  document.querySelectorAll('.over').forEach(x => x.classList.remove('over'));
  if (d.el) d.el.classList.remove('dragging');
  if (!d.moved) { drag = null; return; }
  const t = document.elementFromPoint(e.clientX, e.clientY);
  const btn = t && t.closest('#b-use, #b-give');
  const panel = t && t.closest('.inventory-grid-wrapper');
  const ts = t && t.closest('.inventory-slot');
  if (btn) {
    if (d.side === 'p') act(btn.id === 'b-use' ? 'use' : 'give', 'p', d.idx);
  } else if (panel && panel.id === 'right' && d.side === 'p') {
    transfer('p', d.idx, d.half);
  } else if (panel && panel.id === 'left' && d.side === 'g') {
    transfer('g', d.idx, d.half);
  } else if (panel && panel.id === 'left' && d.side === 'p' && ts) {
    moveInPlayer(d.idx, parseInt(ts.dataset.idx, 10), d.half);
  }
  setTimeout(() => { drag = null; }, 0);
});

// ===== hotbar: vises i 3 sek., når man trykker 1-5 =====
function showHotbar(items, ord, ic) {
  if (ic) icons = ic;
  const p = layout(items || [], ord || []);
  let h = '';
  for (let i = 0; i < 5; i++) h += p[i] ? slotHTML(p[i], i, 'p').replace(/data-side="p"/, 'data-side="h"') : `<div class="inventory-slot"></div>`;
  const hb = $('hotbar');
  hb.innerHTML = h;
  hb.classList.remove('hidden');
  hb.style.animation = 'none'; void hb.offsetWidth; hb.style.animation = '';
  clearTimeout(hotTimer);
  hotTimer = setTimeout(() => hb.classList.add('hidden'), 3000);
}

// ===== beskeder fra spillet =====
window.addEventListener('message', (e) => {
  const m = e.data || {};
  if (m.action === 'open') {
    data = m.data || { items: [] }; icons = m.icons || {}; if (Array.isArray(m.order)) order = m.order;
    $('hotbar').classList.add('hidden');
    $('inv').classList.remove('hidden');
    render();
  } else if (m.action === 'close') {
    $('inv').classList.add('hidden'); drag = null; $('ghost').classList.add('hidden');
    hideTip(); hideCtx(); $('dialog-overlay').classList.add('hidden');
  } else if (m.action === 'hotbar') {
    if (!$('inv').classList.contains('hidden')) return;
    showHotbar(m.items, m.order, m.icons);
  }
});
