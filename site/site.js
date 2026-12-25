'use strict';
const $ = selector => document.querySelector(selector);
const $$ = selector => Array.from(document.querySelectorAll(selector));
const menu = $('#menu');
function setMenu(open) {
  menu.setAttribute('aria-expanded', String(open));
  $('#nav').classList.toggle('open', open);
}
menu.onclick = () => setMenu(menu.getAttribute('aria-expanded') !== 'true');
$('#nav').onclick = () => setMenu(false);
document.addEventListener('keydown', event => {
  if (event.key === 'Escape' && $('#nav').classList.contains('open')) {
    setMenu(false);
    menu.focus();
  }
});

// Contour lines orbit the handset and fade before reaching the copy.
const canvas = $('#terrain');
function drawContours() {
  const {width:w, height:h, x:left, y:top} = canvas.getBoundingClientRect();
  const bounds = $('.phone').getBoundingClientRect();
  const cx = bounds.x + bounds.width/2 - left, cy = bounds.y + bounds.height/2 - top;
  const px = Math.min(devicePixelRatio || 1, 2);
  canvas.width = Math.round(w*px);
  canvas.height = Math.round(h*px);
  const ctx = canvas.getContext('2d');
  ctx.scale(px,px);
  const mobile = w <= 760;
  const radius = mobile ? Math.min(w,480) : Math.max(w*.43,495);
  const ink = ctx.createRadialGradient(0,0,0,0,0,radius);
  ink.addColorStop(0,'#84f6a380');
  ink.addColorStop(.36,'#84f6a36b');
  ink.addColorStop(.72,'#84f6a32c');
  ink.addColorStop(1,'#84f6a300');
  ctx.strokeStyle = ink;
  ctx.lineWidth = .9;
  ctx.translate(cx,cy);
  for(let i=0; i<66; i++) {
    const r=64+i*(mobile?7:9);
    ctx.beginPath();
    for(let j=0; j<=560; j++) {
      const a=2*Math.PI*j/560;
      const d=r*(1+.118*Math.cos(a*3+.8+r*.005)+.079*Math.sin(a*5+r*.006)+.044*Math.cos(a*7+.7-r*.008)+.014*Math.cos(a*13+r*.002));
      const x=1.1*d*Math.cos(a)+.23*d*Math.sin(a), y=.9*d*Math.sin(a);
      if(j===0)ctx.moveTo(x,y);else ctx.lineTo(x,y);
    }
    ctx.closePath();ctx.stroke();
  }
}
new ResizeObserver(drawContours).observe($('.hero'));
document.fonts.ready.then(drawContours);
const shots = [
  ['talk','Talk','Talk screen with the Hold to Talk button and host controls'],
  ['received','Receive','Received radio check on the Android host'],
  ['messages','Messages','Messages screen showing a radio check from Base']
];
let current=0;
function slide(delta) {
  current=(current+delta+shots.length)%shots.length;
  const [file,label,description]=shots[current];
  $('#screen').src='media/'+file+'.png';
  $('#screen').alt=description;
  $('#shot').textContent='0'+(current+1)+' / 03  '+label;
}
$('#prev').onclick=()=>slide(-1);
$('#next').onclick=()=>slide(1);
const examples=[
  [$('#example').textContent,$('#detail').textContent],
  ['Speech becomes text.','The phone runs the selected recognition model locally. The recording stays on the sending phone.'],
  ['A text packet crosses the network.','The host forwards the message to other participants on port 7070. The packet can include a callsign and optional GPS coordinates.'],
  ['“Radio check. Team Alpha, stand by.”','The receiver sees the same words in Messages. An installed voice can read them aloud, even without internet.']
];
const buttons=$$('.steps button');
const bars=Array.from({length:64},()=>$('.signal').appendChild(document.createElement('i')));
let active=0;
function showStep(i) {
  active=i;
  buttons.forEach((button,j)=>button.setAttribute('aria-pressed',String(j===i)));
  $('#example').textContent=examples[i][0];
  $('#detail').textContent=examples[i][1];
  $('#counter').textContent='0'+(i+1)+' / 04';
  $('#advance').firstChild.textContent=i===3?'Start over ':'Next step ';
  bars.forEach((bar,j)=>{
    const env=Math.sin(Math.PI*j/63);
    bar.style.height=(i===2? (j%5===0?5:34) : 4+env*72*Math.abs(Math.sin(j*.92+i*5)*Math.sin(j*.16+i)))+'px';
  });
}
buttons.forEach((button,i)=>button.onclick=()=>showStep(i));
$('#advance').onclick=()=>showStep((active+1)%4);
$('#demo').onclick=()=>{
  showStep(0);
  $('#how').scrollIntoView({block:'start'});
  buttons[0].focus({preventScroll:true});
};
showStep(0);

// Decimal MB from the Android manifest. Count the shared Indic tokenizer once.
const packs=[
  ['EN','English',131652171],['HI','Hindi',197595593],
  ['GU','Gujarati',197595461],['MR','Marathi',197595593],
  ['KN','Kannada',197595728],['ML','Malayalam',197595555],
  ['TA','Tamil',197595513],['TE','Telugu',197595693],
  ['BN','Bengali',197595578],['OR','Odia',197584928]
];
const selected=new Set([0]);
const mb=bytes=>(bytes/1e6).toFixed(1)+' MB';
function updateSize(){
  let total=0,indic=false;
  $('#breakdown').replaceChildren();
  $$('.meter i').forEach(bar=>bar.style.width='0');
  $$('.options button').forEach((button,i)=>button.setAttribute('aria-pressed',String(selected.has(i))));
  [...selected].forEach((i,j)=>{
    const [,name,size]=packs[i];
    const bytes=size+(i===0?9953:indic?0:67605);
    if(i!==0)indic=true;
    total+=bytes;
    $$('.meter i')[j].style.width=(bytes/4000000)+'%';
    const line=document.createElement('div');
    line.className='line';
    for(const value of [name,mb(bytes)])line.appendChild(document.createElement('span')).textContent=value;
    $('#breakdown').append(line);
  });
  $('#total').textContent=mb(total);
  $('#hint').textContent='English includes its own tokenizer. Indic packs share one.';
}
packs.forEach(([code,name],i)=>{
  const button=document.createElement('button');
  button.appendChild(document.createElement('span')).textContent=code;
  button.append(name);
  button.onclick=()=>{
    if(selected.has(i)){
      if(selected.size===1){$('#hint').textContent='Choose another language before removing this one.';return;}
      selected.delete(i);
    }else{
      if(selected.size===2){$('#hint').textContent='Two packs selected. Remove one before adding another.';return;}
      selected.add(i);
    }
    updateSize();
  };
  $('.options').append(button);
});
updateSize();
$('#copy').onclick=async()=>{
  try {
    await navigator.clipboard.writeText($('#commands').textContent);
    $('#copy').textContent='Copied';
  }catch{
    const range=document.createRange();
    range.selectNodeContents($('#commands'));
    const selection=window.getSelection();
    selection.removeAllRanges();selection.addRange(range);
    $('#copy').textContent='Commands selected. Copy to continue.';
  }
  setTimeout(()=>$('#copy').textContent='Copy commands',3000);
};
