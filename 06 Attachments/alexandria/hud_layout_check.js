// geometry model of 01 Projects/Alexandria HUD Layout.md
function layout(W,H){
  const s=Math.min(1.5,Math.max(1,H/600)), els=[];
  const add=(n,x,y,w,h,toast)=>els.push({n,x,y,w:w*s,h:h*s,toast});
  // TL: origin (12,64), list gap 8, content scaled from origin
  let y=64; const tl=(n,w,h)=>{add(n,12,y,w,h); y+=(h+8)*s;};
  const narrow=W<720; tl('coin',132,34); tl('rail',narrow?114:168,156); // narrow: 2 columns, MAP moves into MORE; quests is a tile in MORE (no chip)
  // TC: centre x, y 12
  const pillW=260*s; els.push({n:'pill',x:W/2-pillW/2,y:12,w:pillW,h:36*s});
  const cw=280*s; els.push({n:'coach',x:W/2-cw/2,y:12+(36+6)*s,w:cw,h:44*s,toast:true});
  // TR: right edge W-12
  const tr=(n,w,h,yy)=>els.push({n,x:W-12-w*s,y:yy,w:w*s,h:h*s});
  tr('minimap',84,84,12);
  ['gift','rush'].forEach((n,i)=>tr(n,140,26,12+(84+8+i*32)*s));
  // BL
  const bx=12, by=H-12; const bl=(n,w,h,dy)=>els.push({n,x:bx,y:by-(dy+h)*s,w:w*s,h:h*s});
  bl('speed',150,36,0); bl('fuel',150,14,40); bl('turbo',150,14,58);
  els.push({n:'radio',x:12+(150+8)*s,y:H-12-24*s,w:100*s,h:24*s});
  // BR touch buttons (from 60% height, width 0.36W)
  els.push({n:'touch',x:0.75*W,y:0.5*H,w:0.25*W-12,h:H-12-0.5*H});
  return els;
}
function check(W,H){
  const e=layout(W,H), mid={x:W*.25,y:H*.2,w:W*.5,h:H*.6};
  const hit=(a,b)=>a.x<b.x+b.w&&b.x<a.x+a.w&&a.y<b.y+b.h&&b.y<a.y+a.h;
  const inter=[],intr=[];
  for(let i=0;i<e.length;i++){ if(!e[i].toast&&hit(e[i],mid)) intr.push(e[i].n);
    for(let j=i+1;j<e.length;j++) if(!(e[i].toast||e[j].toast)&&hit(e[i],e[j])) inter.push(e[i].n+'x'+e[j].n);
    // toasts must not overlap other elements either
    if(e[i].toast) for(let j=0;j<e.length;j++) if(i!==j&&hit(e[i],e[j])) inter.push(e[i].n+'x'+e[j].n);
  }
  // quest badge: 18x18 inside the pill's top-right corner (4 px inset) must lie fully within the pill
  const pill=e.find(x=>x.n==='pill'), b={x:pill.x+pill.w-4*Math.min(1.5,Math.max(1,H/600))-18*Math.min(1.5,Math.max(1,H/600)),y:pill.y+4,w:18,h:18};
  const badgeOk=b.x>=pill.x&&b.y>=pill.y&&b.x+b.w<=pill.x+pill.w&&b.y+b.h<=pill.y+pill.h; if(!badgeOk) inter.push('badge-outside-pill');
  console.log(`${W}x${H} s=${Math.min(1.5,Math.max(1,H/600)).toFixed(2)} overlaps:${inter.length?inter:'0'} middle:${intr.length?intr:'0'}`);
}
[[667,375],[762,386],[844,390],[1046,542],[1920,1080]].forEach(([w,h])=>check(w,h));
