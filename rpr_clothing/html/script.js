// Røde Pølse RP tøjmenu. Spillet afgør alle værdier; her vises de og sendes ønsker tilbage.
const res = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'rpr_clothing';
const $ = (id) => document.getElementById(id);
const menu = $('menu'), list = $('list'), iconsEl = $('icons');
let items = [], palette = [], tab = 'toej', active = -1;
const LAB = { comp: ['Vare', 'Tekstur'], prop: ['Vare', 'Tekstur'], hair: ['Frisure', 'Tekstur'], overlay: ['Type', ''] };

function post(name, data = {}) {
  return fetch(`https://${res}/${name}`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data)
  }).then(r => r.json()).catch(() => ({}));
}
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const rgb = (i) => { const p = palette[i]; return p ? `rgb(${p[0]},${p[1]},${p[2]})` : '#444'; };

function stepper(i, field, val, max, none, off) {
  const shown = val < 0 ? '' : val;
  return `<div class="step${off ? ' off' : ''}">
    <button data-i="${i}" data-f="${field}" data-d="-1">‹</button>
    <input data-i="${i}" data-f="${field}" type="number" value="${shown}" placeholder="${none ? 'Ingen' : '0'}" min="${none ? -1 : 0}" max="${Math.max(max - 1, 0)}">
    <button data-i="${i}" data-f="${field}" data-d="1">›</button></div>`;
}

function palHTML(i, slot, cur, title) {
  let sw = '';
  palette.forEach((_, n) => { sw += `<button data-i="${i}" data-slot="${slot}" data-c="${n}" class="${n === cur ? 'on' : ''}" style="background:${rgb(n)}" title="${n}"></button>`; });
  return `<details class="pal" data-key="${i}-${slot}"><summary>${title}<i style="background:${rgb(cur)}"></i></summary><div class="sw">${sw}</div></details>`;
}

function cardHTML(it, i) {
  const [l1, l2] = LAB[it.kind] || LAB.comp;
  const hasTex = it.kind !== 'overlay';
  const left = `<div><div class="lab">${l1}: ${it.maxDrawable}</div>${stepper(i, 'drawable', it.drawable, it.maxDrawable, it.none)}</div>`;
  const right = hasTex ? `<div><div class="lab">${l2}: ${it.drawable < 0 ? '–' : it.maxTexture}</div>${stepper(i, 'texture', it.texture, it.maxTexture, false, it.drawable < 0 || it.maxTexture <= 1)}</div>` : '';
  let pals = '';
  if (it.kind === 'hair') pals = palHTML(i, 1, it.color1, 'Farvepalet') + palHTML(i, 2, it.color2, 'Farvepalet sekundær');
  if (it.kind === 'overlay') pals = palHTML(i, 1, it.color1, 'Farve');
  return `<section class="card${i === active ? ' on' : ''}" id="card-${i}" data-i="${i}">
    <div class="top"><b>${esc(it.label)}</b>${it.changed ? `<button class="undo" data-reset="${i}">↺ Fortryd</button>` : ''}</div>
    <div class="cols${hasTex ? '' : ' one'}">${left}${right}</div>${pals}</section>`;
}

function render() {
  // husk hvilke farvepaletter der er åbne, og hvor langt der er rullet
  const openPals = new Set([...list.querySelectorAll('details[open]')].map(d => d.dataset.key));
  const scroll = list.scrollTop;
  const shown = items.map((it, i) => [it, i]).filter(([it]) => it.tab === tab);
  iconsEl.innerHTML = shown.map(([it, i]) =>
    `<button data-go="${i}" class="${i === active ? 'on' : ''}${it.changed ? ' changed' : ''}" title="${esc(it.label)}">${esc(it.icon || '•')}</button>`).join('');
  list.innerHTML = shown.map(([it, i]) => cardHTML(it, i)).join('');
  list.querySelectorAll('details').forEach(d => { if (openPals.has(d.dataset.key)) d.open = true; });
  list.scrollTop = scroll;
  document.querySelectorAll('.tabs button').forEach(b => b.classList.toggle('on', b.dataset.tab === tab));
}

function focus(i, scrollTo) {
  if (active === i && !scrollTo) return;
  active = i;
  post('focus', { index: i + 1 });
  render();
  if (scrollTo) { const el = $('card-' + i); if (el) list.scrollTop = el.offsetTop - list.offsetTop - 4; }
}

async function call(name, data) {
  const r = await post(name, data);
  if (r.items) items = r.items;
  render();
}

function setTab(t) {
  tab = t;
  const first = items.findIndex(it => it.tab === t);
  list.scrollTop = 0;
  if (first >= 0) { active = -1; focus(first); } else render();
}

// ===== klik =====
document.querySelector('.tabs').addEventListener('click', e => { const b = e.target.closest('button'); if (b) setTab(b.dataset.tab); });
iconsEl.addEventListener('click', e => { const b = e.target.closest('button'); if (b) focus(+b.dataset.go, true); });
list.addEventListener('click', e => {
  const card = e.target.closest('.card');
  const b = e.target.closest('button');
  if (card && +card.dataset.i !== active) focus(+card.dataset.i);
  if (!b) return;
  if (b.dataset.reset !== undefined) return call('reset', { index: +b.dataset.reset + 1 });
  if (b.dataset.c !== undefined) return call('color', { index: +b.dataset.i + 1, slot: +b.dataset.slot, value: +b.dataset.c });
  if (b.dataset.d !== undefined) return call('change', { index: +b.dataset.i + 1, field: b.dataset.f, dir: +b.dataset.d });
});
list.addEventListener('change', e => {
  const inp = e.target.closest('input');
  if (!inp) return;
  const v = inp.value === '' ? -1 : parseInt(inp.value, 10);
  call('set', { index: +inp.dataset.i + 1, field: inp.dataset.f, value: isNaN(v) ? 0 : v });
});
$('undo').addEventListener('click', () => call('reset', {}));

// ===== taster =====
let rot = 0, rotTimer = null;
function rotLoop() { if (rot) post('rotate', { dir: rot }); }
window.addEventListener('keydown', e => {
  if (menu.classList.contains('hidden')) return;
  const typing = e.target && e.target.tagName === 'INPUT';
  if (e.key === 'Escape') { e.preventDefault(); post('save'); return; }
  if (typing) { if (e.key === 'Enter') e.target.blur(); return; }
  const k = e.key.toLowerCase();
  if ((k === 'a' || k === 'd') && !e.repeat) {
    rot = k === 'a' ? -1 : 1; rotLoop();
    clearInterval(rotTimer); rotTimer = setInterval(rotLoop, 60);
    e.preventDefault();
  }
});
window.addEventListener('keyup', e => {
  const k = e.key.toLowerCase();
  if ((k === 'a' && rot === -1) || (k === 'd' && rot === 1)) { rot = 0; clearInterval(rotTimer); }
});
window.addEventListener('blur', () => { rot = 0; clearInterval(rotTimer); });

// ===== beskeder fra spillet =====
window.addEventListener('message', e => {
  const d = e.data || {};
  if (d.action === 'open') {
    items = d.items || []; palette = d.palette || [];
    menu.classList.remove('hidden');
    active = -1; tab = 'toej';
    list.scrollTop = 0;
    if (d.tab && items.some(it => it.tab === d.tab)) { setTab(d.tab); return; }
    const first = items.findIndex(it => it.tab === 'toej' && it.kind === 'comp');
    focus(first >= 0 ? first : 0);
  }
  if (d.action === 'close') { menu.classList.add('hidden'); rot = 0; clearInterval(rotTimer); }
});
