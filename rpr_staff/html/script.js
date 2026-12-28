// Røde Pølse RP staff-panel. Serveren tjekker rank på alt; knapperne her låses kun for overblikkets skyld.
const res = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'rpr_staff';
const $ = (id) => document.getElementById(id);
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
let D = null, sel = null, tab = 'players';

function post(name, data = {}) {
  return fetch(`https://${res}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(data) }).catch(() => {});
}
const can = (a) => D && D.actions[a] !== undefined && D.me.level >= D.actions[a];
const NEED = { 1: 'Support', 2: 'Mod', 3: 'Admin', 4: 'Kun ejer', 5: 'en rettighed, din rank ikke har' };

function btn(a, label, extra = '') {
  return `<button class="act ${extra}" data-a="${a}" ${can(a) ? '' : `disabled title="Kræver ${NEED[D.actions[a]]}"`}>${label}</button>`;
}

function detailHTML(p) {
  const isMe = p.id === D.me.id;
  let h = `<div class="grid">
    ${btn('goto', '➡️ Gå til')}${btn('bring', '⬅️ Hent')}
    ${btn('heal', '❤️ Heal')}${btn('revive', '💉 Genopliv')}
    ${isMe ? '' : btn('freeze', '🧊 Frys / tø') + btn('spectate', '👁️ Se med')}
  </div>`;
  if (!isMe) h += `<div><div class="lab">Kick</div><div class="row"><input class="field" id="kickWhy" maxlength="120" placeholder="Grund" ${can('kick') ? '' : 'disabled'}>
    <button class="go" data-a="kick" ${can('kick') ? '' : 'disabled'}>Kick</button></div></div>`;
  if (can('setjob')) {
    const opts = D.jobs.map(j => `<option value="${esc(j.id)}" ${j.title === p.job ? 'selected' : ''}>${esc(j.title)}</option>`).join('');
    h += `<div><div class="lab">Job</div><div class="row"><select class="field" id="jobSel"><option value="">Intet job</option>${opts}</select>
      <button class="go" data-a="setjob">Sæt</button></div></div>`;
  }
  if (can('role') && D.roles && D.roles.length) {
    const has = new Set(p.groups || []);
    const TYPE = { job: 'Job (kun ét ad gangen)', gang: 'Bande (kun én ad gangen)', '': 'Andre roller' };
    let last = null, body = '';
    for (const r of D.roles) {
      if (r.gtype !== last) { body += `<div class="rh">${esc(TYPE[r.gtype] || r.gtype)}</div>`; last = r.gtype; }
      body += `<label class="pk"><input type="checkbox" data-role="${esc(r.id)}" ${has.has(r.id) ? 'checked' : ''}><span>${esc(r.title)}</span></label>`;
    }
    h += `<div><div class="lab">Roller</div><div class="roles">${body}</div></div>`;
  }
  if (D.editor && !isMe && p.level < 4) {
    const set = (D.editor.users && D.editor.users[String(p.id)]) || {};
    const all = D.editor.list.every(x => set[x.id]);
    h += `<div><div class="lab">Personlige rettigheder (kun ejer)</div><div class="roles">
      <label class="pk all" style="grid-column:1/-1"><input type="checkbox" data-up="*" ${all ? 'checked' : ''}><span>Alle</span></label>
      ${D.editor.list.map(x => `<label class="pk"><input type="checkbox" data-up="${esc(x.id)}" ${set[x.id] ? 'checked' : ''}><span>${esc(x.label)}</span></label>`).join('')}</div></div>`;
  }
  if (can('money')) h += `<div><div class="lab">Giv kontanter</div><div class="row"><input class="field" id="money" type="number" min="1" max="${D.maxMoney}" placeholder="Beløb i kr.">
    <button class="go" data-a="money">Giv</button></div></div>`;
  if (can('rank') && !isMe && p.level < 4) {
    const names = { support: 'Support', mod: 'Moderator', admin: 'Admin' };
    const opts = D.ranks.map(r => `<option value="${r}" ${names[r] === p.rank ? 'selected' : ''}>${names[r] || r}</option>`).join('');
    h += `<div><div class="lab">Staff-rank</div><div class="row"><select class="field" id="rankSel"><option value="">Ingen (spiller)</option>${opts}</select>
      <button class="go" data-a="rank">Sæt</button></div></div>`;
  }
  return `<div class="detail">${h}</div>`;
}

function renderPlayers() {
  const q = $('search').value.trim().toLowerCase();
  const list = D.players.filter(p => !q || String(p.cid ?? p.id).includes(q) || p.name.toLowerCase().includes(q));
  $('count').textContent = `${D.players.length} online`;
  if (!list.length) { $('players').innerHTML = `<div class="empty">Ingen spillere fundet.</div>`; return; }
  $('players').innerHTML = list.map(p => `
    <div class="card pl${p.id === sel ? ' on' : ''}" data-id="${p.id}">
      <div class="head"><div class="id">${esc(String(p.cid ?? p.id))}</div>
        <div class="nm"><b>${esc(p.name)}${p.id === D.me.id ? ' (dig)' : ''}</b><small>${esc(p.job || 'Arbejdsløs')}</small></div>
        ${p.rank ? `<span class="chip">${esc(p.rank)}</span>` : ''}<span class="ping">${p.ping} ms</span></div>
      ${p.id === sel ? detailHTML(p) : ''}
    </div>`).join('');
}

function renderCalls() {
  const list = (D && D.calls) || [];
  $('callN').textContent = list.length ? list.length : '';
  if (!list.length) { $('calls').innerHTML = `<div class="empty">Ingen har tilkaldt staff. 👌</div>`; return; }
  $('calls').innerHTML = list.map(c => `
    <div class="card call" data-n="${Number(c.n)}">
      <div class="head"><div class="id">${Number(c.cid ?? c.uid)}</div>
        <div class="nm"><b>${esc(c.name)}</b><small>${c.online ? 'I byen' : 'Ikke online'}</small></div>
        <span class="meta">${Number(c.mins) < 1 ? 'lige nu' : Number(c.mins) + ' min. siden'}</span></div>
      <div class="why">${esc(c.reason)}</div>
      ${c.claimed ? `<div class="claimed">✔ ${esc(c.claimed)} har sagen</div>` : ''}
      <div class="grid">
        <button class="act" data-c="goto" ${c.online ? '' : 'disabled'}>➡️ Gå til</button>
        <button class="act" data-c="claim">🙋 Tag sagen</button>
        <button class="act" data-c="close">✅ Luk sagen</button>
      </div>
    </div>`).join('');
}

function render() {
  if (!D) return;
  renderCalls();
  $('rank').textContent = D.me.rank;
  $('me').textContent = D.me.name;
  document.querySelectorAll('[data-need]').forEach(el => {
    const ok = can(el.dataset.need);
    if (el.classList.contains('card')) el.classList.toggle('locked', !ok); else el.disabled = !ok;
  });
  document.querySelectorAll('#p-self .act[data-a]').forEach(b => { b.disabled = !can(b.dataset.a); });
  renderPlayers();
  renderPerms();
  renderSpawn();
}

function setTab(t) {
  tab = t;
  document.querySelectorAll('.tabs button').forEach(b => b.classList.toggle('on', b.dataset.tab === t));
  ['players', 'self', 'calls', 'server', 'perms'].forEach(n => $('p-' + n).classList.toggle('hidden', n !== t));
}

function act(action, target, arg) { post('act', { action, target, arg }); }

// ===== Spawn (våben, ting, bil, penge) =====
const WEAPONS = [
  ['WEAPON_PISTOL','Pistol'],['WEAPON_COMBATPISTOL','Kamppistol'],['WEAPON_HEAVYPISTOL','Tung pistol'],['WEAPON_PISTOL50','Pistol .50'],
  ['WEAPON_SNSPISTOL','SNS-pistol'],['WEAPON_REVOLVER','Revolver'],['WEAPON_STUNGUN','Taser'],
  ['WEAPON_MICROSMG','Micro SMG'],['WEAPON_SMG','SMG'],['WEAPON_ASSAULTSMG','Assault SMG'],['WEAPON_MACHINEPISTOL','Maskinpistol'],
  ['WEAPON_ASSAULTRIFLE','AK (Assault rifle)'],['WEAPON_CARBINERIFLE','Karabin'],['WEAPON_SPECIALCARBINE','Special karabin'],['WEAPON_BULLPUPRIFLE','Bullpup'],
  ['WEAPON_PUMPSHOTGUN','Pumpgevær'],['WEAPON_SAWNOFFSHOTGUN','Oversavet haglgevær'],['WEAPON_SNIPERRIFLE','Snigskytteriffel'],['WEAPON_MUSKET','Musket'],
  ['WEAPON_KNIFE','Kniv'],['WEAPON_SWITCHBLADE','Springkniv'],['WEAPON_MACHETE','Machete'],['WEAPON_BAT','Bat'],['WEAPON_KNUCKLE','Knojern'],
  ['WEAPON_NIGHTSTICK','Politistav'],['WEAPON_FLASHLIGHT','Lommelygte'],['WEAPON_FIREEXTINGUISHER','Ildslukker'],['WEAPON_PETROLCAN','Benzindunk'],
];
$('wSel').innerHTML = WEAPONS.map(w => `<option value="${w[0]}">${esc(w[1])}</option>`).join('');
function itemId(v) {
  v = String(v || '').trim(); if (!v) return '';
  const list = (D && D.items) || [];
  const hit = list.find(i => i.name.toLowerCase() === v.toLowerCase()) || list.find(i => i.id === v);
  return hit ? hit.id : v;
}
function renderSpawn() {
  let any = false;
  document.querySelectorAll('[data-spawn]').forEach(el => { const ok = can(el.dataset.spawn); el.classList.toggle('hidden', !ok); any = any || ok; });
  $('spawnCard').classList.toggle('hidden', !any);
  $('iList').innerHTML = ((D && D.items) || []).map(i => `<option value="${esc(i.name)}">${esc(i.id)}</option>`).join('');
}
$('wGo').addEventListener('click', () => act('weapon', D.me.id, $('wSel').value + ':' + (parseInt($('wAmmo').value, 10) || 0)));
$('iGo').addEventListener('click', () => { const id = itemId($('iSel').value); if (id) act('item', D.me.id, id + ':' + (parseInt($('iAmt').value, 10) || 1)); });
$('mGo').addEventListener('click', () => { const n = parseInt($('selfMoney').value, 10); if (n > 0) act('money', D.me.id, n); });

// ===== Rettigheder (kun ejer) =====
function renderPerms() {
  const E = D && D.editor;
  $('permTab').classList.toggle('hidden', !E);
  if (!E) return;
  $('permgrid').innerHTML = E.groups.map(g => {
    const set = (E.perms && E.perms[g.id]) || {};
    const all = E.list.every(p => set[p.id]);
    return `<div class="pcol"><div class="ph">${esc(g.name)}</div>
      <label class="pk all"><input type="checkbox" data-g="${esc(g.id)}" data-p="*" ${all ? 'checked' : ''}><span>Alle rettigheder</span></label>
      ${E.list.map(p => `<label class="pk"><input type="checkbox" data-g="${esc(g.id)}" data-p="${esc(p.id)}" ${set[p.id] ? 'checked' : ''}><span>${esc(p.label)}</span></label>`).join('')}</div>`;
  }).join('');
  $('permnote').textContent = 'Kun ejeren: ' + E.ownerOnly.join(', ') + '. Ændringer gælder næste gang staff åbner F9.';
}
$('permgrid').addEventListener('change', e => {
  const c = e.target.closest('input[type=checkbox]');
  if (c) post('setperm', { group: c.dataset.g, perm: c.dataset.p, on: c.checked });
});

// ===== klik =====
document.querySelector('.tabs').addEventListener('click', e => { const b = e.target.closest('button'); if (b) setTab(b.dataset.tab); });
$('search').addEventListener('input', renderPlayers);
$('players').addEventListener('change', e => {
  const c = e.target.closest('input[data-role]');
  const card = e.target.closest('.pl');
  if (c && card) act('role', +card.dataset.id, c.dataset.role + ':' + (c.checked ? '1' : '0'));
  const up = e.target.closest('input[data-up]');
  if (up && card) post('setuperm', { uid: +card.dataset.id, perm: up.dataset.up, on: up.checked });
});
$('players').addEventListener('click', e => {
  const card = e.target.closest('.pl');
  if (!card) return;
  const id = +card.dataset.id;
  const b = e.target.closest('button[data-a]');
  if (!b) {
    if (e.target.closest('.detail')) return;
    sel = sel === id ? null : id; renderPlayers(); return;
  }
  const a = b.dataset.a;
  if (a === 'kick') {
    // FiveM-menuer har ikke confirm(): første klik spørger, andet klik kicker
    if (!b.dataset.sure) { b.dataset.sure = '1'; b.textContent = 'Sikker?'; setTimeout(() => { delete b.dataset.sure; b.textContent = 'Kick'; }, 3000); return; }
    return act('kick', id, ($('kickWhy') || {}).value || '');
  }
  if (a === 'setjob') return act('setjob', id, $('jobSel').value);
  if (a === 'money') { const n = parseInt($('money').value, 10); if (!n) return; return act('money', id, n); }
  if (a === 'rank') return act('rank', id, $('rankSel').value);
  act(a, id);
});
$('p-self').addEventListener('click', e => {
  const b = e.target.closest('button');
  if (!b || b.disabled) return;
  if (b.dataset.vrp) return post('vrpmenu', { which: b.dataset.vrp });
  if (b.dataset.a) act(b.dataset.a, b.dataset.me ? D.me.id : null);
});
$('calls').addEventListener('click', e => {
  const b = e.target.closest('button[data-c]');
  const card = e.target.closest('.call');
  if (!b || !card || b.disabled) return;
  post('call', { action: b.dataset.c, n: +card.dataset.n });
});
$('carGo').addEventListener('click', () => { const m = $('car').value.trim(); if (m) act('car', null, m); });
$('annGo').addEventListener('click', () => { const m = $('ann').value.trim(); if (m) { act('announce', null, m); $('ann').value = ''; } });
$('refresh').addEventListener('click', () => post('refresh'));

window.addEventListener('keydown', e => {
  if ($('menu').classList.contains('hidden')) return;
  if (e.key === 'Escape' || e.key === 'F9') { e.preventDefault(); post('close'); }
  if (e.key === 'Enter' && e.target.id === 'car') $('carGo').click();
});

// ===== beskeder fra spillet =====
window.addEventListener('message', e => {
  const m = e.data || {};
  if (m.action === 'open') {
    const first = !D || $('menu').classList.contains('hidden');
    D = m.data;
    if (first) { sel = null; $('search').value = ''; setTab('players'); }
    $('menu').classList.remove('hidden');
    render();
  } else if (m.action === 'players' && D) {
    D.players = m.players || []; renderPlayers();
  } else if (m.action === 'perms' && D) {
    D.editor = m.editor; renderPerms(); renderPlayers();
  } else if (m.action === 'calls' && D) {
    D.calls = m.calls || []; renderCalls();
  } else if (m.action === 'close') {
    $('menu').classList.add('hidden');
  }
});
