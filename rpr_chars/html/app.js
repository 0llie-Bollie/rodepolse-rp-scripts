// Røde Pølse RP: karaktervælger (NUI)
const $ = (id) => document.getElementById(id);
const res = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'rpr_chars';
let state = { chars: [], slots: 3, limits: {} };
let pendingDelete = null;
let busy = false;

function post(name, data) {
  return fetch(`https://${res}/${name}`, { method: 'POST', body: JSON.stringify(data || {}) }).catch(() => {});
}

function esc(s) {
  return String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}

function showError(msg) {
  busy = false;
  const e = $('error');
  e.textContent = msg;
  e.classList.remove('hidden');
  clearTimeout(showError.t);
  showError.t = setTimeout(() => e.classList.add('hidden'), 4500);
}

function render() {
  const box = $('slots');
  box.innerHTML = '';
  for (let i = 0; i < state.slots; i++) {
    const c = state.chars[i];
    const el = document.createElement('div');
    if (c) {
      el.className = 'slot';
      el.innerHTML = `
        <div class="num">KARAKTER ${i + 1}</div>
        <div class="name">${esc(c.firstname)} ${esc(c.name)}</div>
        ${c.current ? '<div class="tag">Sidst spillet</div>' : ''}
        <div class="info">
          Alder: ${esc(c.age)} år<br>
          Højde: ${c.height ? esc(c.height) + ' cm' : 'ikke angivet'}<br>
          ${c.phone ? 'Telefon: ' + esc(c.phone) : ''}
        </div>
        <div class="grow"></div>
        <button data-play="${c.cid}">Spil</button>
        ${c.current ? '' : `<button class="small danger" data-del="${c.cid}">${pendingDelete === c.cid ? 'Tryk igen for at slette' : 'Slet'}</button>`}`;
    } else {
      el.className = 'slot empty';
      el.innerHTML = '<div class="plus">+</div><div>Ny karakter</div>';
      el.onclick = openForm;
    }
    box.appendChild(el);
  }
  box.querySelectorAll('[data-play]').forEach((b) => (b.onclick = () => {
    if (busy) return;
    busy = true;
    post('select', { cid: Number(b.dataset.play) });
  }));
  box.querySelectorAll('[data-del]').forEach((b) => (b.onclick = () => {
    const cid = Number(b.dataset.del);
    if (pendingDelete === cid) {
      pendingDelete = null;
      post('delete', { cid });
    } else {
      pendingDelete = cid;
      render();
    }
  }));
}

function openForm() {
  const L = state.limits;
  $('f-age').min = L.minAge; $('f-age').max = L.maxAge;
  $('f-height').min = L.minHeight; $('f-height').max = L.maxHeight;
  $('f-height').value = Math.min(180, L.maxHeight);
  $('h-val').textContent = $('f-height').value + ' cm';
  $('f-first').value = ''; $('f-last').value = ''; $('f-age').value = 25;
  $('slots').classList.add('hidden');
  $('form').classList.remove('hidden');
  $('title').textContent = 'Lav din karakter';
  $('sub').textContent = `Alder ${L.minAge}–${L.maxAge} år · højde ${L.minHeight}–${L.maxHeight} cm`;
  $('f-first').focus();
}

function closeForm() {
  $('form').classList.add('hidden');
  $('slots').classList.remove('hidden');
  $('title').textContent = 'Vælg din karakter';
  $('sub').textContent = `Du har ${state.slots} pladser. Vælg en karakter, eller lav en ny.`;
}

$('f-height').oninput = () => ($('h-val').textContent = $('f-height').value + ' cm');
$('f-cancel').onclick = closeForm;
$('f-ok').onclick = () => {
  if (busy) return;
  const L = state.limits;
  const first = $('f-first').value.trim(), last = $('f-last').value.trim();
  const age = Number($('f-age').value), height = Number($('f-height').value);
  const nameOk = (s) => s.length >= L.nameMin && s.length <= L.nameMax && /^[A-Za-zÆØÅæøåÉéÜüÖöÄä' -]+$/.test(s);
  if (!nameOk(first)) return showError(`Fornavnet skal være ${L.nameMin}–${L.nameMax} bogstaver.`);
  if (!nameOk(last)) return showError(`Efternavnet skal være ${L.nameMin}–${L.nameMax} bogstaver.`);
  if (!(age >= L.minAge && age <= L.maxAge)) return showError(`Alderen skal være ${L.minAge}–${L.maxAge} år.`);
  if (!(height >= L.minHeight && height <= L.maxHeight)) return showError(`Højden skal være ${L.minHeight}–${L.maxHeight} cm.`);
  busy = true;
  post('create', { firstname: first, name: last, age, height });
};

document.addEventListener('keydown', (e) => {
  if (e.key === 'Enter' && !$('form').classList.contains('hidden')) $('f-ok').click();
});

window.addEventListener('message', (ev) => {
  const d = ev.data || {};
  if (d.action === 'open') {
    state = { chars: d.chars || [], slots: d.slots || 3, limits: d.limits || {} };
    busy = false; pendingDelete = null;
    closeForm();
    render();
    $('app').classList.remove('hidden');
    if (state.chars.length === 0) openForm();
  } else if (d.action === 'close') {
    busy = false;
    $('app').classList.add('hidden');
  } else if (d.action === 'error') {
    showError(d.msg);
  }
});
