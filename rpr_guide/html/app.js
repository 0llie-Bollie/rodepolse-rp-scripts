const res = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'rpr_guide';
const panel = document.getElementById('panel');
const titles = { help: 'Hjælp', guide: 'Velkommen', board: 'Opslagstavle' };
let helpItems = [];
let view = null;

function post(name, data = {}) {
  return fetch(`https://${res}/${name}`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data)
  }).catch(() => {});
}

// Tekst indsættes altid som tekst, aldrig som HTML
function el(tag, cls, text) {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  if (text !== undefined) e.textContent = text;
  return e;
}

// søgning ignorerer store/små bogstaver og accepterer ae/oe/aa for æ/ø/å
function norm(s) {
  return String(s).toLowerCase().replace(/æ/g, 'ae').replace(/ø/g, 'oe').replace(/å/g, 'aa');
}

function renderHelp(q) {
  const list = document.getElementById('help-list');
  list.innerHTML = '';
  const words = norm(q).split(/\s+/).filter(Boolean);
  const hits = helpItems.filter(it => {
    const hay = norm(`${it.key} ${it.text} ${it.cat}`);
    return words.every(w => hay.includes(w));
  });
  if (!hits.length) { list.appendChild(el('div', 'empty', 'Ingen resultater. Prøv et andet ord.')); return; }
  let cat = null;
  hits.forEach(it => {
    if (it.cat !== cat) { cat = it.cat; list.appendChild(el('div', 'cat', cat)); }
    const row = el('div', 'item');
    row.appendChild(el('span', 'key', it.key));
    row.appendChild(el('span', null, it.text));
    list.appendChild(row);
  });
}

function renderGuide(d) {
  const goals = document.getElementById('goals');
  const rules = document.getElementById('rules');
  goals.innerHTML = ''; rules.innerHTML = '';
  d.goals.forEach(g => { const li = el('li'); li.appendChild(el('b', null, g.name + ': ')); li.appendChild(document.createTextNode(g.text)); goals.appendChild(li); });
  d.rules.forEach(r => { const li = el('li'); li.appendChild(el('b', null, r.name + ': ')); li.appendChild(document.createTextNode(r.text)); rules.appendChild(li); });
}

function renderBoard(d) {
  const box = document.getElementById('posts');
  box.innerHTML = '';
  if (!d.posts || !d.posts.length) {
    box.appendChild(el('div', 'empty', 'Ingen opslag lige nu. Ejeren kan tilføje arrangementer i rpr_guide/config.lua.'));
    return;
  }
  d.posts.forEach(p => {
    const c = el('div', 'post');
    c.appendChild(el('h4', null, p.title));
    c.appendChild(el('p', null, p.text));
    c.appendChild(el('small', null, `${p.from ? 'Fra ' + p.from + ' · ' : ''}Gælder til ${p.expires}`));
    box.appendChild(c);
  });
}

function show(v, data) {
  view = v;
  document.getElementById('title').textContent = titles[v];
  document.querySelectorAll('.view').forEach(s => s.classList.toggle('on', s.id === 'v-' + v));
  if (v === 'help') {
    helpItems = data.items || [];
    const q = document.getElementById('q');
    q.value = data.query || '';
    renderHelp(q.value);
    setTimeout(() => q.focus(), 50);
  }
  if (v === 'guide') renderGuide(data);
  if (v === 'board') renderBoard(data);
  panel.classList.remove('hidden');
}

function close() {
  if (view === 'guide') { post('guideDone', {}); } else { post('close'); }
  panel.classList.add('hidden');
  view = null;
}

document.getElementById('q').addEventListener('input', e => renderHelp(e.target.value));
document.getElementById('x').addEventListener('click', close);
document.getElementById('skip').addEventListener('click', () => { post('guideDone', {}); panel.classList.add('hidden'); view = null; });
document.getElementById('tour').addEventListener('click', () => { post('guideDone', { intro: true }); panel.classList.add('hidden'); view = null; });
window.addEventListener('keydown', e => { if (e.key === 'Escape' && view) close(); });

window.addEventListener('message', e => {
  const d = e.data;
  if (d.action === 'open') show(d.view, d.data || {});
  if (d.action === 'close') { panel.classList.add('hidden'); view = null; }
});
