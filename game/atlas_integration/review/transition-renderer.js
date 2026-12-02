/* Preview uses the game's sampled contours and pupil clipping, not sprite crossfades. */
const EyeTransition=(()=>{
 const mix=(a,b,t)=>a+(b-a)*t, smooth=t=>t*t*(3-2*t),tau=Math.PI*2;
 function geometry(profile,from,to,t,key,side){const a=side==null?profile.poses[from][key]:profile.poses[from][key][side],b=side==null?profile.poses[to][key]:profile.poses[to][key][side];return a.map((p,i)=>[mix(p[0],b[i][0],t),mix(p[1],b[i][1],t)]);}
 function weights(from,to,t){const w={[from]:1-t};w[to]=(w[to]||0)+t;return w;}
 function resolve(profile,emotion){return (profile.excluded_emotions||[]).includes(emotion)?'calm':emotion;}
 function gaze(x,y){const n=Math.max(1,Math.hypot(x,y));return [x/n,y/n];}
 function draw(ctx,profile,from,to,t,x,y,width,time,look=[.7,-.2]){
  from=resolve(profile,from);to=resolve(profile,to);
  const w=weights(from,to,t),angry=w.angry||0,spiral=w.spiral||0,hurt=w.hurt||0,cry=w.cry||0,sx=profile.eye_scale[0],sy=profile.eye_scale[1],ink='#573b31';
  ctx.save();ctx.translate(x,y);ctx.scale(width,width);ctx.lineWidth=Math.max(.55/width,.02);ctx.lineJoin='round';ctx.lineCap='round';
  function path(points,closed=false){ctx.beginPath();points.forEach((p,i)=>i?ctx.lineTo(...p):ctx.moveTo(...p));if(closed)ctx.closePath();}
  function stroke(points,alpha=1,closed=false){path(points,closed);ctx.globalAlpha=alpha;ctx.strokeStyle=ink;ctx.stroke();ctx.globalAlpha=1;}
  function ellipse(x,y,rx,ry,color,alpha=1){if(rx<=0||ry<=0)return;ctx.beginPath();ctx.ellipse(x,y,rx,ry,0,0,tau);ctx.globalAlpha=alpha;ctx.fillStyle=color;ctx.fill();ctx.globalAlpha=1;}
  const area=p=>Math.abs(p.reduce((v,a,i)=>{const b=p[(i+1)%p.length];return v+a[0]*b[1]-b[0]*a[1]},0)/2);
  for(let i=0;i<2;i++){
   const side=i?1:-1;ctx.save();ctx.translate(side*.215,side===1?-.025:0);
   const eye=geometry(profile,from,to,t,'eyes',i);
   if(spiral<.999){
    if(area(eye)*width*width>.01){path(eye,true);ctx.globalAlpha=1-spiral;ctx.fillStyle='#fff2d6';ctx.fill();
     let gx=look[0]*.174*.48,ey=.221*Math.sqrt(Math.max(0,1-(gx/.174)**2)),top=Math.max(-ey,-side*angry*.32*gx+mix(-.221*1.2,-.221*.42,angry));
     let gy=mix(look[1]*.221*.43,(top+ey)*.5+look[1]*(ey-top)*.36,smooth(angry));
     for(let iteration=0;iteration<16;iteration++){let fits=true;for(let j=0;j<24;j++){const a=j*tau/24;if((gx/.174+Math.cos(a)*.47)**2+(gy/.221+Math.sin(a)*.61)**2>.86**2){fits=false;break}}if(fits)break;gx*=.9;gy*=.9;}
     ctx.save();path(eye,true);ctx.clip();ellipse(gx*sx,gy*sy,.174*.47*sx,.221*.61*sy,ink,1-spiral);ctx.restore();ctx.globalAlpha=1;
    }stroke(eye,1-spiral,true);
   }
   if(spiral>.001)stroke(Array.from({length:73},(_,j)=>{const u=j/72,a=u*tau*1.8+time*.8;return [Math.cos(a)*u*.174*1.14,Math.sin(a)*u*.174*1.14]}),spiral);
   if(profile.show_brows!==false)stroke(geometry(profile,from,to,t,'brows',i),1-angry);
   if(hurt>.001)stroke(Array.from({length:17},(_,j)=>{const u=j/16,a=(1-u)**2,b=2*(1-u)*u,c=u*u;return [-side*(a*.104+b*(.104-.12*hurt)+c*(.104-.235*hurt))*sx,(a*.009+b*.115+c*.11)*sy]}),hurt);
   if(cry>.001){ellipse(0,.193*sy,.15*sx,.046*cry*sy,'#b8e9f0');ellipse(side*.115*sx,(.30+((time*.8+(side+1)*.21)%1)*.27)*sy,.035*cry,.07*cry,'#b8e9f0');}
   ctx.restore();
  }
  const blush=(w.blush||0)+(w.kiss||0);if(blush>.001)for(const side of [-1,1])ellipse(side*.35,.25,.11,.045,'#d65e78',blush*.45);
  const mouth=geometry(profile,from,to,t,'mouth');path(mouth,true);ctx.fillStyle=ink;if(area(mouth)*width*width>.01)ctx.fill();stroke(mouth,1,true);ctx.restore();
 }
 return {geometry,weights,draw,smooth,resolve,gaze};
})();
if(typeof module!=='undefined')module.exports=EyeTransition;
