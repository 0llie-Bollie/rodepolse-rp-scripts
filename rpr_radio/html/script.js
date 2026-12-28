// Røde Pølse RP radio. Serveren (pma-voice + vRP) bestemmer, hvem der må komme ind på låste kanaler.
const res = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'rpr_radio';
const $ = (id) => document.getElementById(id);
let S = { channel: 0, volume: 30, max: 500 }, access = [];

function post(name, data = {}) {
  return fetch(`https://${res}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(data) }).catch(() => {});
}

function lockOf(ch) { return access.find(a => a.ch === ch); }

function render() {
  const on = S.channel > 0, lock = lockOf(S.channel);
  $('ch').textContent = on ? S.channel : '--';
  $('status').textContent = on ? 'Forbundet' : 'Slukket';
  $('label').textContent = on ? (lock ? lock.label : 'Åben kanal') : 'Vælg en kanal';
  document.querySelector('.screen').classList.toggle('off', !on);
  $('led').className = 'led' + (on ? ' on' : '');
  $('vBar').style.width = S.volume + '%';
  $('vNum').textContent = S.volume;
  $('input').max = S.max;
  $('quick').innerHTML = Array.from({ length: 10 }, (_, i) => {
    const ch = i + 1, a = lockOf(ch);
    return `<button data-ch="${ch}" class="${ch === S.channel ? 'on' : ''}${a && !a.ok ? ' locked' : ''}" title="${a ? a.label : 'Åben kanal'}">${ch}</button>`;
  }).join('');
}

function join(ch) { ch = parseInt(ch, 10); if (ch >= 1 && ch <= S.max) post('join', { channel: ch }); }

$('go').addEventListener('click', () => { join($('input').value); $('input').value = ''; });
$('input').addEventListener('keydown', e => { if (e.key === 'Enter') $('go').click(); });
$('quick').addEventListener('click', e => { const b = e.target.closest('button'); if (b) join(b.dataset.ch); });
$('off').addEventListener('click', () => post('leave'));
$('vDown').addEventListener('click', () => post('volume', { volume: S.volume - 10 }));
$('vUp').addEventListener('click', () => post('volume', { volume: S.volume + 10 }));

window.addEventListener('keydown', e => {
  if ($('radio').classList.contains('hidden')) return;
  if (e.key === 'Escape' || (e.key.toLowerCase() === 'j' && e.target.id !== 'input')) { e.preventDefault(); post('close'); }
});

window.addEventListener('message', e => {
  const m = e.data || {};
  if (m.action === 'open') { $('radio').classList.remove('hidden'); setTimeout(() => $('input').focus(), 50); }
  else if (m.action === 'close') $('radio').classList.add('hidden');
  else if (m.action === 'state') { S = { ...S, channel: m.channel, volume: m.volume, max: m.max }; render(); }
  else if (m.action === 'access') { access = m.list || []; render(); }
  else if (m.action === 'rejected') { $('led').className = 'led bad'; $('label').textContent = `Kanal ${m.channel} er låst`; }
  else if (m.action === 'badge') {
    $('badge').classList.toggle('hidden', !(m.channel > 0));
    $('bCh').textContent = m.channel; $('bLab').textContent = m.label || '';
  }
});
render();
