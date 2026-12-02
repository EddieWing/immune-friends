const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const render=require('../atlas_integration/review/transition-renderer.js');
for(const family of ['cells','viruses']){
 const p=JSON.parse(fs.readFileSync(path.join(__dirname,'../assets/atlas_integration/faces-'+family+'.json'))),names=Object.keys(p.poses);
 for(const a of names)for(const b of names){
  for(const key of ['eyes','brows','mouth'])for(const side of key==='mouth'?[undefined]:[0,1]){
   assert.deepEqual(render.geometry(p,a,b,0,key,side),side===undefined?p.poses[a][key]:p.poses[a][key][side]);
   const end=render.geometry(p,a,b,1,key,side),expected=side===undefined?p.poses[b][key]:p.poses[b][key][side];
   end.forEach((v,i)=>v.forEach((x,j)=>assert.ok(Math.abs(x-expected[i][j])<1e-12)));
   for(const t of [.1,.5,.9])assert.ok(render.geometry(p,a,b,t,key,side).flat().every(Number.isFinite));
  }
  for(const t of [0,.5,1])assert.ok(Math.abs(Object.values(render.weights(a,b,t)).reduce((x,y)=>x+y,0)-1)<1e-12);
 }
}
console.log('PASS: all 648 directed family transitions: endpoints, topology, finite intermediate geometry, normalized weights');

const virus=JSON.parse(fs.readFileSync(path.join(__dirname,'../assets/atlas_integration/faces-viruses.json')));
assert.equal(virus.show_brows,false);
for(const e of virus.excluded_emotions)assert.equal(render.resolve(virus,e),'calm');
assert.equal(render.resolve(virus,'smirk'),'smirk');
for(const [x,y] of [[-2,3],[0,0],[1,1],[-1,-1]])assert.ok(Math.hypot(...render.gaze(x,y))<=1.00001);
console.log('PASS: forbidden virus expressions resolve to calm; hostile smirk retained; cursor gaze bounded');
