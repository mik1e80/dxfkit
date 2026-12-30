// Independent endpoint oracle for this single file; no production geometry helper imported.
const fs=require('node:fs'), path=require('node:path'), vm=require('node:vm'), assert=require('node:assert/strict');
const root=path.resolve(__dirname,'../..');
const data=fs.readFileSync(path.join(root,'testdata/ezdxf/valid_lineweights.dxf'));
const raw=data.toString('latin1').split(/\r?\n/);
let active=false, entity=null, text=0; const lines=[];
function close(){if(entity?.kind==='LINE') {
  assert.equal(entity.tags.get(8),'0'); assert.equal(+entity.tags.get(30),0); assert.equal(+entity.tags.get(31),0);
  lines.push([10,20,11,21].map(k=>+entity.tags.get(k)));
} if(entity?.kind==='TEXT')text++; entity=null;}
for(let i=0;i+1<raw.length;i+=2){
  const k=+raw[i].trim(), v=raw[i+1].trim();
  if(k===0){
    close();
    if(v==='SECTION'){active=raw[i+3]?.trim()==='ENTITIES'; continue;}
    if(v==='ENDSEC'){active=false;continue;}
    if(active)entity={kind:v,tags:new Map()};
  } else if(entity)entity.tags.set(k,v);
}
close();
assert.equal(lines.length,25); assert.equal(text,25);
for(let i=0;i<25;i++)assert.deepEqual(lines[i],[0,i,10,i]);
const sandbox=vm.createContext({console,Uint8Array,ArrayBuffer,JSON,TextEncoder,TextDecoder,btoa:s=>Buffer.from(s,'binary').toString('base64')});
vm.runInContext(fs.readFileSync(path.join(root,'web/dist/web.js'),'utf8'),sandbox);
const actual=JSON.parse(sandbox.analyze(data.toString('base64'),0,0.05));
const polylines=[...actual.svg.matchAll(/<polyline[^>]*\bpoints="([^"]+)"/g)].map(m=>m[1].trim().split(/[ ,]+/).map(Number));
assert.deepEqual(polylines,lines);
assert.equal(actual.strictPass,false);
console.log('25/25 LINE, 50/50 XY endpoints (100/100 components); TEXT 25 excluded, styling and whole-drawing geometry not verified');
