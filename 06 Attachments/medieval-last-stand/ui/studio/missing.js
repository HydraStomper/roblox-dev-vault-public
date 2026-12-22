// Design elements (spec) that have no element of the same name in the Studio dump (newest MLSR dump in the log).
const fs=require('fs'),path=require('path');
const logDir=path.join(process.env.LOCALAPPDATA,'Roblox','logs');
const f=fs.readdirSync(logDir).filter(f=>f.endsWith('.log')).map(f=>({f,t:fs.statSync(path.join(logDir,f)).mtimeMs})).sort((a,b)=>b.t-a.t)[0].f;
const names={};
for(const l of fs.readFileSync(path.join(logDir,f),'utf8').split(/\r?\n/)){const i=l.indexOf('MLSR|');if(i<0)continue;const p=l.slice(i).split('|');if(p.length<11)continue;(names[p[1]]=names[p[1]]||new Set()).add(p[2]);}
for(const s of Object.keys(names)){const spec=JSON.parse(fs.readFileSync('spec_'+s+'.json','utf8'));const miss=[];
const walk=(n,d)=>{ if(d>0&&!names[s].has(n.n)) miss.push(n.n+(n.t==='TEXT'?' "'+n.s+'"':'')+(n.strokes?' [stroke '+n.sw+']':'')+(n.fills?' ['+n.fills.map(x=>x.t+(x.mode?':'+x.mode:'')).join(',')+']':'')); (n.k||[]).forEach(c=>walk(c,d+1)); };
walk(spec,0); if(miss.length) console.log('== '+s+': '+miss.join(' | '));}
