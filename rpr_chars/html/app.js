// Røde Pølse RP: karaktervælger (NUI). Info til venstre, rombe-pladser nederst.
const $ = (id) => document.getElementById(id);
const res = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'rpr_chars';
let state = { chars: [], slots: 3, limits: {} };
let sel = 0;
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

const formOpen = () => !$('form').classList.contains('hidden');
const confirmOpen = () => !$('confirm').classList.contains('hidden');

function renderSlots() {
  const box = $('slots');
  box.innerHTML = '';
  for (let i = 0; i < state.slots; i++) {
    const c = state.chars[i];
    const el = document.createElement('div');
    el.className = 'slot' + (c ? '' : ' empty') + (i === sel ? ' sel' : '');
    el.innerHTML = `<b>${c ? i + 1 : '+'}</b>`;
    el.onclick = () => choose(i);
    el.ondblclick = () => { choose(i); play(); };
    box.appendChild(el);
  }
}

function renderInfo() {
  const c = state.chars[sel];
  const info = $('info');
  info.classList.remove('hidden');
  // genstart animationen ved hvert skift
  info.style.animation = 'none'; void info.offsetWidth; info.style.animation = '';
  $('i-num').textContent = `KARAKTER ${sel + 1}`;
  if (c) {
    info.classList.remove('empty');
    $('i-name').textContent = `${c.firstname} ${c.name}`;
    $('i-tag').classList.toggle('hidden', !c.current);
    $('i-lines').innerHTML = `
      <div><span>Alder</span>${esc(c.age)} år</div>
      <div><span>Højde</span>${c.height ? esc(c.height) + ' cm' : 'ikke angivet'}</div>
      ${c.phone ? `<div><span>Telefon</span>${esc(c.phone)}</div>` : ''}`;
    $('play').textContent = 'Spil';
    $('del').classList.toggle('hidden', !!c.current);
  } else {
    info.classList.add('empty');
    $('i-name').textContent = 'Tom plads';
    $('i-tag').classList.add('hidden');
    $('i-lines').innerHTML = '<div>Lav en ny karakter på denne plads.</div>';
    $('play').textContent = 'Opret karakter';
    $('del').classList.add('hidden');
  }
}

function choose(i) {
  if (busy || i < 0 || i >= state.slots) return;
  sel = i;
  renderSlots();
  renderInfo();
}

function play() {
  if (busy) return;
  const c = state.chars[sel];
  if (!c) return openForm();
  busy = true;
  post('select', { cid: c.cid });
}

function openForm() {
  const L = state.limits;
  $('f-age').min = L.minAge; $('f-age').max = L.maxAge;
  $('f-height').min = L.minHeight; $('f-height').max = L.maxHeight;
  $('f-height').value = Math.min(180, L.maxHeight);
  $('h-val').textContent = $('f-height').value + ' cm';
  $('f-first').value = ''; $('f-last').value = ''; $('f-age').value = 25;
  $('f-hint').textContent = `Alder ${L.minAge}–${L.maxAge} år · højde ${L.minHeight}–${L.maxHeight} cm. Navnet er dit RP-navn, ikke dit rigtige navn eller kendte personer.`;
  $('info').classList.add('hidden');
  $('picker').classList.add('hidden');
  $('form').classList.remove('hidden');
  // første karakter: ingen tilbage-knap, der er intet at gå tilbage til
  $('f-cancel').classList.toggle('hidden', state.chars.length === 0);
  $('f-first').focus();
}

function closeForm() {
  $('form').classList.add('hidden');
  $('picker').classList.remove('hidden');
  renderInfo();
}

$('play').onclick = play;
$('del').onclick = () => {
  const c = state.chars[sel];
  if (!c || c.current) return;
  $('c-name').textContent = `${c.firstname} ${c.name}`;
  $('confirm').classList.remove('hidden');
};
$('c-no').onclick = () => $('confirm').classList.add('hidden');
$('c-yes').onclick = () => {
  const c = state.chars[sel];
  $('confirm').classList.add('hidden');
  if (c) post('delete', { cid: c.cid });
};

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
  if ($('app').classList.contains('hidden')) return;
  if (confirmOpen()) {
    if (e.key === 'Escape') $('c-no').click();
    return;
  }
  if (formOpen()) {
    if (e.key === 'Enter') $('f-ok').click();
    else if (e.key === 'Escape' && state.chars.length > 0) closeForm();
    return;
  }
  if (e.key === 'ArrowLeft' || e.key === 'a') choose(sel - 1);
  else if (e.key === 'ArrowRight' || e.key === 'd') choose(sel + 1);
  else if (e.key === 'Enter') play();
});

window.addEventListener('message', (ev) => {
  const d = ev.data || {};
  if (d.action === 'entering') {
    $('app').classList.add('hidden');
    const cover=arrivalTemplate.cloneNode(true);
    cover.querySelector('strong').textContent='Gør din karakter klar';
    finishArrival();
    document.body.appendChild(cover);
    arrivalTimeout=setTimeout(finishArrival,14000);
    return;
  }
  if (d.action === 'arrivalSpawn') {
    clearTimeout(arrivalTimeout);
    arrivalTimeout = setTimeout(finishArrival, 20000);
  }
  if (d.action === 'open' || d.action === 'close') finishArrival();
  if (d.action === 'open') {
    state = { chars: d.chars || [], slots: d.slots || 3, limits: d.limits || {} };
    busy = false;
    $('confirm').classList.add('hidden');
    // start på den karakter man sidst spillede, ellers den første
    const cur = state.chars.findIndex((c) => c && c.current);
    sel = cur >= 0 ? cur : 0;
    $('app').classList.remove('hidden');
    $('form').classList.add('hidden');
    $('picker').classList.remove('hidden');
    renderSlots();
    renderInfo();
    if (state.chars.length === 0) openForm();
  } else if (d.action === 'close') {
    busy = false;
    $('app').classList.add('hidden');
  } else if (d.action === 'error') {
    showError(d.msg);
  }
});

function finishArrival() {
  clearTimeout(arrivalTimeout);
  $('arrival')?.remove();
}
const arrivalTemplate=$('arrival').cloneNode(true);
let arrivalTimeout = setTimeout(finishArrival, 90000);
post('arrivalReady').then(r=>r?.json()).then(data=>{
  if(data?.skip) finishArrival();
}).catch(()=>{});
