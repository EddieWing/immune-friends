(()=>{
 const $=id=>document.getElementById('transition-'+id),profiles=TRANSITION_DATA.profiles;
 for(const field of ['from','to'])for(const emotion of EMOTIONS){const o=document.createElement('option');o.value=emotion;o.textContent=LABELS[emotion]+' · '+emotion;$(field).append(o)}$('to').value='angry';
 let phase=0,playing=true,direction=1,hold=0,last=null;const bodies={};let notes={};const noteKey='primordial-eye-transition-v2';
 try{notes=JSON.parse(localStorage.getItem(noteKey)||'{}')}catch(e){}
 const key=()=>$('from').value+'>'+$('to').value;
 function loadNotes(){for(const f of ['cells','viruses'])$('note-'+f).value=notes[key()]?.[f]||'';}
 for(const f of ['cells','viruses'])$('note-'+f).oninput=()=>{notes[key()]={...(notes[key()]||{}),[f]:$('note-'+f).value};try{localStorage.setItem(noteKey,JSON.stringify(notes));$('save').textContent='Сохранено'}catch(e){$('save').textContent='Хранилище недоступно — скачай фидбек'}};
 $('export').onclick=()=>{let lines=['Фидбек по переходам эмоций Primordial Soup (ассеты v2). Игровую логику эмоций не менять.'];for(const [pair,entry]of Object.entries(notes))for(const f of ['cells','viruses'])if(entry[f]?.trim())lines.push(`${FAMILIES[f]} / ${pair.replace('>',' → ')}:\n${entry[f]}`);download(lines.join('\n\n'),'primordial-eye-transitions.txt','text/plain;charset=utf-8')};
 function paint(){const from=$('from').value,to=$('to').value,t=EyeTransition.smooth(phase);$('time').value=Math.round(phase*1000);$('position').textContent=`${LABELS[from]} → ${LABELS[to]} · ${Math.round(phase*100)}% · ${direction>0?'вперёд':'обратно'}`;
  for(const f of ['cells','viruses']){const c=$(f),ctx=c.getContext('2d'),dpr=Math.max(1,window.devicePixelRatio||1);if(c.width!==Math.round(320*dpr)){c.width=Math.round(320*dpr);c.height=Math.round(250*dpr)}ctx.setTransform(dpr,0,0,dpr,0,0);ctx.fillStyle='#100a19';ctx.fillRect(0,0,320,250);EyeTransition.draw(ctx,profiles[f],from,to,t,160,70,150,phase*Number($('duration').value));
   [24,30,32].forEach((size,i)=>{const x=70+i*90,y=210,extent=size*128/88,spec=TRANSITION_DATA.layout[f],face=spec.face;if(bodies[f]?.complete)ctx.drawImage(bodies[f],x-extent/2,y-extent/2,extent,extent);EyeTransition.draw(ctx,profiles[f],from,to,t,x+face[0]*size/spec.width,y+face[1]*size/spec.width,face[2]*size/spec.width,phase*Number($('duration').value));});
  }
 }
 function play(value){playing=value;$('play').textContent=playing?'Пауза':'Играть';}
 function reset(){phase=0;direction=1;hold=0;last=null;loadNotes();paint();}
 $('play').onclick=()=>{if(!playing&&phase>=1&&!$('loop').checked)reset();play(!playing)};
 $('restart').onclick=()=>{reset();play(true)};
 $('from').onchange=$('to').onchange=reset;
 $('swap').onclick=()=>{const a=$('from').value;$('from').value=$('to').value;$('to').value=a;reset()};
 $('time').oninput=()=>{play(false);phase=Number($('time').value)/1000;hold=0;paint()};
 $('duration').onchange=()=>{last=null;paint()};
 function frame(now){const dt=last===null?0:Math.min((now-last)/1000,.05);last=now;if(playing&&!document.hidden){if(hold>0)hold=Math.max(0,hold-dt);else{phase=Math.max(0,Math.min(1,phase+direction*dt/Number($('duration').value)));if(phase===1||phase===0){if($('loop').checked){direction*=-1;hold=.65}else play(false)}}paint()}requestAnimationFrame(frame)}
 document.addEventListener('visibilitychange',()=>last=null);
 for(const f of ['cells','viruses']){bodies[f]=new Image();bodies[f].onload=paint;bodies[f].src=TRANSITION_DATA.bodies[f]}
 loadNotes();paint();requestAnimationFrame(frame);
})();
