const $=s=>document.querySelector(s),list=$('#list'),compare=$('#compare');
const price=n=>n.toLocaleString('da-DK')+' kr.';
let mode,rows=[],chosen=[];
function send(action,fields={}){
  if(document.body.hidden)return;
  document.body.hidden=true;
  fetch('https://'+GetParentResourceName()+'/action',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({action,...fields})}).catch(()=>{document.body.hidden=false});
}
function el(parent,tag,text,cls){
  const node=document.createElement(tag);node.textContent=text||'';if(cls)node.className=cls;parent.append(node);return node;
}
function btn(parent,text,fn,primary){const b=el(parent,'button',text,primary?'primary':'');b.onclick=fn;}
function choose(row){
  if(chosen.includes(row))chosen=chosen.filter(x=>x!==row);
  else chosen=[...chosen.slice(-1),row];
  render();
}
function render(){
  list.replaceChildren();compare.replaceChildren();compare.hidden=!chosen.length;
  for(const r of chosen){
    const a=el(compare,'article'),left=el(a,'div');
    el(left,'strong',r.name);
    el(left,'p',price(r.price)+' · '+(r.seats||'–')+' sæder · '+r.kg+' kg');
    btn(a,'Fjern',()=>choose(r));
  }
  const q=$('#query').value.toLowerCase().trim(),kind=$('#kind').value;
  rows.forEach((r,i)=>{
    const index=i+1;
    if(mode==='catalog'&&(!(r.name+' '+r.code).toLowerCase().includes(q)||(kind!=='Alle'&&kind!==r.kind)))return;
    const a=el(list,'article'),left=el(a,'div');
    el(left,'strong',r.name);
    if(mode==='catalog'){
      el(left,'p',r.kind+'  /  '+r.code);
      const right=el(a,'div','','actions');
      el(right,'b',price(r.price));
      btn(right,chosen.includes(r)?'Valgt ✓':'Sammenlign',()=>choose(r));
      if(r.kind!=='Båd'){
        btn(right,'Prøv',()=>send('trial',{index}));
      }
      btn(right,r.kind==='Båd'?'GPS havn':'Premium Deluxe i Los Santos',()=>send('gps',{index}),true);
    }else if(mode==='mine'){
      el(left,'p',(r.rent?'Lejet':'Ejet')+' · '+(r.parked?'Parkeret':'Ude')+' · '+r.code);
      if(r.syn)el(left,"p","Syn · "+r.syn+"   /   Forsikring · "+r.cover);
      if(r.history)el(left,'p','Senest parkeret '+r.history.stamp);
      const right=el(a,'div','','actions');
      if(!r.parked&&r.history)btn(right,'Sidste garage',()=>send('history',{index}));
      if(r.point)btn(right,r.parked?'GPS til garage':'Seneste position',()=>send('gps',{index}),true);
      else el(right,'p','Ingen gemt position');
    }else btn(a,'Åbn / luk',()=>send('door',{index:r.index}),true);
  });
  $('#count').textContent=list.childElementCount+' af '+rows.length;
  if(!list.childElementCount)el(list,'p',mode==='mine'?'Du har ingen køretøjer.':mode==='doors'?'Ingen brugbare døre.':'Ingen match. Prøv en anden søgning.');
}
function labels(){$('#scale').value=$('#size').value+' %';$('#margin').value=$('#edge').value+' % af højden';}
function fill(p){for(const k of ['bank','cash','speed'])$('#'+k).checked=p[k]!==false;$('#size').value=p.size??100;$('#edge').value=p.edge??0;labels();}
$('#query').oninput=$('#kind').onchange=()=>{list.scrollTop=0;render()};
$('#close').onclick=()=>send('close');
document.onkeydown=e=>{if(e.key==='Escape')send('close')};
$('form').oninput=labels;
$('#reset').onclick=()=>fill({});
$('form').onsubmit=e=>{e.preventDefault();send('save',{size:+$('#size').value,edge:+$('#edge').value,bank:$('#bank').checked,cash:$('#cash').checked,speed:$('#speed').checked})};
window.onmessage=({data})=>{
  mode=data.mode;
  list.className="";
  if(cityPanel(data))return;
  const title={prefs:'HUD-indstillinger',catalog:'Bilkatalog',mine:'Mine køretøjer',doors:'Døre og klapper'}[mode];
  document.body.hidden=!title;if(!title)return;
  $('main').className=['prefs','doors'].includes(mode)?'compact':'';
  $('h1').textContent=title;$('form').hidden=mode!=='prefs';$('nav').hidden=mode!=='catalog';
  $('#query').value='';$('#kind').value='Alle';chosen=[];list.scrollTop=0;
  rows=Array.isArray(data.rows)?data.rows:[];render();list.hidden=mode==='prefs';
  if(mode==='prefs')fill(data.rows);
  if(mode==='catalog')$('#query').focus();
};

let puzzleTimer;
function cityPanel(data){
  const k=data.mode,r=data.rows||{};
  clearTimeout(puzzleTimer);
  const title={bank:'Bank',radio:'Bilradio',tuning:'Værksted',puzzle:'Signalspil'}[k];
  $('header small').lastChild.textContent=' RØDE PØLSE RP   /   '+({bank:'BANK'}[k]||'MOTOR');
  if(!title)return false;
  document.body.hidden=false;$('main').className='compact';$('h1').textContent=title;
  $('form').hidden=$('nav').hidden=compare.hidden=true;list.hidden=false;
  list.replaceChildren();list.scrollTop=0;list.className='city';
  if(k==='bank'){
    const a=el(list,'div','','balance');
    el(a,'small','PÅ KONTOEN');el(a,'h2',price(r.bank));el(a,'p','Kontant  ·  '+price(r.cash));
    const label=el(list,'label','Beløb i kroner');
    const input=el(label,'input');input.type='number';input.inputMode='numeric';input.min=1;input.max=100000000;input.step=1;input.required=true;input.placeholder='0';
    const choices=el(list,'div','','choices');
    for(const n of [100,500,1000,5000])btn(choices,price(n),()=>{input.value=n});
    const foot=el(list,'footer');
    for(const [kind,text] of [['withdraw','Hæv'],['deposit','Sæt ind']])btn(foot,text,()=>{
      if(input.reportValidity())send('transfer',{kind,amount:input.valueAsNumber});
    },kind==='deposit');
    input.focus();
  }else if(k==='puzzle'){
    const signs=['◆','●','▲','■'];
    el(list,'p','Gentag de fem symboler inden tiden løber ud.');
    el(list,'h2',r.map(n=>signs[n-1]).join('   '),'symbols');
    const progress=el(list,'progress');progress.max=5;progress.value=0;
    const choices=el(list,'div','','choices');let answer='';
    signs.forEach((s,i)=>btn(choices,s,()=>{answer+=i+1;progress.value=answer.length;if(answer.length===5){clearTimeout(puzzleTimer);send('finish',{answer})}}));
    puzzleTimer=setTimeout(()=>{if(mode==='puzzle')send('finish',{answer:''})},12000);
  }else if(Array.isArray(r)){
    r.forEach((o,i)=>{
      const a=el(list,'article');el(a,'strong',o.name);
      if(k==='radio')btn(a,'Vælg',()=>send('select',{index:i+1}));
      else{
        const pick=el(a,'select');pick.setAttribute('aria-label',o.name);
        for(let n=-1;n<o.count;n++){const opt=el(pick,'option',n<0?'Standard':'Trin '+(n+1));opt.value=n;opt.selected=n===o.current}
        btn(a,'Montér',()=>send('tune',{slot:o.slot,level:+pick.value}),true);
      }
    });
  }else el(list,'p','Ingen tilgængelige valg.');
  return true;
}


