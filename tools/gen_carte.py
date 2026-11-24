#!/usr/bin/env python3
"""Carte zoomable de Frouch City (HTML autonome, sans réseau) : bâtiments, routes, trottoirs, eau, forêts, arbres, voie ferrée, stade, carrière et lieux de mission.
Sert à repérer les incohérences de la carte : on clique, la page donne les coordonnées de jeu (x, z) à coller dans un message.

    python3 tools/gen_carte.py            ->  docs/carte/carte_zoomable.html
"""
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CITY = ROOT / "game/assets/city"


def r1(v):
    return round(float(v), 1)


def main():
    tiles = [json.loads(p.read_text(encoding="utf-8")) for p in sorted((CITY / "tiles").glob("*.json"))]
    poi = json.loads((CITY / "poi.json").read_text(encoding="utf-8"))["pois"]
    data = {"buildings": [], "roads": [], "veg": [], "trees": [], "pois": [], "tiles": []}
    for t in tiles:
        ox, oz = t["origin"]
        data["tiles"].append([r1(ox), r1(oz), r1(t["size"])])
        for b in t["buildings"]:
            data["buildings"].append({"id": b["id"], "t": b.get("typology", ""), "h": b.get("height", 0), "p": [[r1(x), r1(z)] for x, z in b["footprint"]]})
        for r in t["roads"]:
            data["roads"].append({"id": r["id"], "n": r.get("name") or "", "k": r["kind"], "w": r["width"], "s": r.get("sidewalk", 0), "p": [[r1(x), r1(z)] for x, z in r["points"]]})
        for v in t["vegetation"]:
            data["veg"].append({"k": v["kind"], "p": [[r1(x), r1(z)] for x, z in v["polygon"]]})
        data["trees"].extend([[r1(p[0]), r1(p[1])] for p in t.get("trees", [])])
    for p in poi:
        e = {"id": p["id"], "l": p.get("label", ""), "k": p.get("kind", ""), "x": r1(p["position"][0]), "z": r1(p["position"][1]), "f": p.get("facing", 0.0),
             "pr": p.get("prop", ""), "rad": p.get("radius", 0)}
        if "length" in p:
            e["len"] = p["length"]
        if "rect" in p:
            e["rect"] = p["rect"]
        data["pois"].append(e)
    out = ROOT / "docs/carte/carte_zoomable.html"
    html = TEMPLATE.replace("/*DATA*/null", json.dumps(data, ensure_ascii=False, separators=(",", ":")))
    out.write_text(html, encoding="utf-8")
    print(f"{out} : {len(html) // 1024} Ko, {len(data['buildings'])} bâtiments, {len(data['roads'])} routes, {len(data['trees'])} arbres, {len(data['pois'])} lieux")


TEMPLATE = r"""<!doctype html>
<html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<title>Frouch City — carte zoomable</title>
<style>
html,body{margin:0;height:100%;background:#1b2a1f;font-family:system-ui,Helvetica,Arial,sans-serif;overflow:hidden;touch-action:none}
canvas{display:block;width:100vw;height:100vh;touch-action:none}
#panel{position:fixed;top:8px;left:8px;background:#fffffff0;border-radius:10px;padding:8px 10px;font-size:13px;max-width:240px;box-shadow:0 2px 10px #0006}
#panel label{display:block;white-space:nowrap;cursor:pointer;line-height:1.55}
#panel b{display:block;margin:4px 0 2px}
#info{position:fixed;left:8px;bottom:8px;right:8px;background:#fffffff2;border-radius:10px;padding:8px 12px;font-size:14px;box-shadow:0 2px 10px #0006;max-height:30vh;overflow:auto}
#info code{background:#eee;padding:1px 5px;border-radius:4px;font-size:15px}
#btns{position:fixed;top:8px;right:8px;display:flex;flex-direction:column;gap:6px}
#btns button{width:42px;height:42px;font-size:22px;border:0;border-radius:10px;background:#fffffff0;box-shadow:0 2px 8px #0006}
#hide{font-size:12px;border:0;background:#ddd;border-radius:6px;margin-top:4px;padding:3px 8px}
#search{width:100%;box-sizing:border-box;margin-top:4px;padding:4px}
</style></head><body>
<canvas id="c"></canvas>
<div id="panel">
 <b>Frouch City — carte</b>
 <div id="opts">
 <label><input type="checkbox" id="l_veg" checked> Eau, forêts, prés</label>
 <label><input type="checkbox" id="l_side" checked> Trottoirs</label>
 <label><input type="checkbox" id="l_road" checked> Routes</label>
 <label><input type="checkbox" id="l_bld" checked> Bâtiments</label>
 <label><input type="checkbox" id="l_tree" checked> Arbres</label>
 <label><input type="checkbox" id="l_poi" checked> Lieux et décors (rail, stade, carrière…)</label>
 <label><input type="checkbox" id="l_names" checked> Noms de rues</label>
 <label><input type="checkbox" id="l_bid"> Numéros de bâtiments</label>
 <label><input type="checkbox" id="l_grid" checked> Quadrillage (m)</label>
 <input id="search" placeholder="Chercher un lieu ou une rue…" list="dl"><datalist id="dl"></datalist>
 </div>
 <button id="hide">masquer</button>
</div>
<div id="btns"><button id="zin">+</button><button id="zout">−</button><button id="home">⌂</button></div>
<div id="info">Touchez ou cliquez la carte : les coordonnées de jeu <code>x, z</code> s'affichent ici (x vers l'est, z vers le sud). Molette ou pincement pour zoomer, glisser pour déplacer.</div>
<script>
const D=/*DATA*/null;
const cv=document.getElementById('c'),ctx=cv.getContext('2d');
let W=0,H=0,dpr=Math.max(1,Math.min(2,window.devicePixelRatio||1));
let minx=1e9,minz=1e9,maxx=-1e9,maxz=-1e9;
for(const t of D.tiles){minx=Math.min(minx,t[0]);minz=Math.min(minz,t[1]);maxx=Math.max(maxx,t[0]+t[2]);maxz=Math.max(maxz,t[1]+t[2]);}
let S=1,OX=0,OZ=0;          // pixels par mètre ; coin haut-gauche visible (m)
let mark=null;
function fit(){const s=Math.min(W/(maxx-minx),H/(maxz-minz))*0.95;S=s;OX=(minx+maxx)/2-W/2/S;OZ=(minz+maxz)/2-H/2/S;}
function resize(){W=innerWidth;H=innerHeight;cv.width=W*dpr;cv.height=H*dpr;draw();}
const X=x=>(x-OX)*S, Z=z=>(z-OZ)*S;
const on=id=>document.getElementById(id).checked;
function poly(pts){ctx.beginPath();pts.forEach((p,i)=>i?ctx.lineTo(X(p[0]),Z(p[1])):ctx.moveTo(X(p[0]),Z(p[1])));}
function inView(b){return !(b[2]<OX||b[0]>OX+W/S||b[3]<OZ||b[1]>OZ+H/S);}
function bbox(p){let a=1e9,b=1e9,c=-1e9,d=-1e9;for(const q of p){if(q[0]<a)a=q[0];if(q[0]>c)c=q[0];if(q[1]<b)b=q[1];if(q[1]>d)d=q[1];}return [a,b,c,d];}
for(const o of [D.buildings,D.roads,D.veg]) for(const e of o) e.b=bbox(e.p);
const VEGC={water:'#6aa9e0',forest:'#4f8a43',park:'#8fc46b',garden:'#a5d27d',grass:'#a9d57f',farmland:'#cfd99a'};
const BLDC={commerce:'#e0954a',brique:'#c26b52',colombages:'#d8b678',pierre:'#aaa59b',public:'#b57fc2',annexe:'#9a9a9a'};
function draw(){
 ctx.setTransform(dpr,0,0,dpr,0,0);
 ctx.fillStyle='#b9d98f';ctx.fillRect(0,0,W,H);
 // emprise jouable
 ctx.fillStyle='#a8cf7e';ctx.fillRect(X(minx),Z(minz),(maxx-minx)*S,(maxz-minz)*S);
 if(on('l_veg')){
  for(const v of D.veg){if(!inView(v.b))continue;ctx.fillStyle=VEGC[v.k]||'#9c9';poly(v.p);ctx.closePath();ctx.fill();}
 }
 const roads=D.roads.filter(r=>inView(r.b)&&r.k!=='footway'&&r.k!=='track');
 const small=D.roads.filter(r=>inView(r.b)&&(r.k==='footway'||r.k==='track'));
 ctx.lineCap='butt';ctx.lineJoin='round';
 if(on('l_side')){ctx.strokeStyle='#e6dcc2';for(const r of roads){if(!r.s)continue;ctx.lineWidth=(r.w+2*r.s)*S;poly(r.p);ctx.stroke();}}
 if(on('l_road')){
  ctx.strokeStyle='#8f8a82';for(const r of small){ctx.lineWidth=Math.max(r.w*S,1);ctx.setLineDash(r.k==='footway'?[3*S,2*S]:[]);poly(r.p);ctx.stroke();}ctx.setLineDash([]);
  ctx.strokeStyle='#4a4a52';for(const r of roads){ctx.lineWidth=r.w*S;poly(r.p);ctx.stroke();}
  if(S>3){ctx.strokeStyle='#e9e9e9';ctx.lineWidth=Math.max(1,0.12*S);ctx.setLineDash([3*S,3*S]);for(const r of roads){if(r.w<4.5)continue;poly(r.p);ctx.stroke();}ctx.setLineDash([]);}
 }
 if(on('l_tree')){ctx.fillStyle='#2f6b2c';const rr=Math.max(1.2,2.2*S);for(const t of D.trees){const x=X(t[0]),z=Z(t[1]);if(x<-5||z<-5||x>W+5||z>H+5)continue;ctx.beginPath();ctx.arc(x,z,rr,0,6.3);ctx.fill();}}
 if(on('l_bld')){
  for(const b of D.buildings){if(!inView(b.b))continue;ctx.fillStyle=BLDC[b.t]||'#c9bba0';poly(b.p);ctx.closePath();ctx.fill();ctx.strokeStyle='#5a4a3a';ctx.lineWidth=Math.max(0.5,0.25*S);ctx.stroke();}
  if(on('l_bid')&&S>5){ctx.fillStyle='#111';ctx.font='10px sans-serif';ctx.textAlign='center';for(const b of D.buildings){if(!inView(b.b))continue;const c=[(b.b[0]+b.b[2])/2,(b.b[1]+b.b[3])/2];ctx.fillText(b.id.replace('b_',''),X(c[0]),Z(c[1]));}}
 }
 if(on('l_poi'))drawPois();
 if(on('l_names')&&S>1.6){
  ctx.font='11px sans-serif';ctx.fillStyle='#111';ctx.textAlign='center';ctx.strokeStyle='#fff';ctx.lineWidth=3;const seen={};
  for(const r of roads){if(!r.n||!inView(r.b))continue;const m=r.p[Math.floor(r.p.length/2)];const key=r.n+Math.round(X(m[0])/160)+Math.round(Z(m[1])/160);if(seen[key])continue;seen[key]=1;ctx.strokeText(r.n,X(m[0]),Z(m[1]));ctx.fillText(r.n,X(m[0]),Z(m[1]));}
 }
 if(on('l_grid'))drawGrid();
 if(mark){const x=X(mark.x),z=Z(mark.z);ctx.strokeStyle='#e00';ctx.lineWidth=2;ctx.beginPath();ctx.moveTo(x-14,z);ctx.lineTo(x+14,z);ctx.moveTo(x,z-14);ctx.lineTo(x,z+14);ctx.stroke();ctx.beginPath();ctx.arc(x,z,7,0,6.3);ctx.stroke();}
}
function drawGrid(){
 const step=S>8?10:S>3?50:S>1.2?100:250;
 ctx.strokeStyle='#00000026';ctx.lineWidth=1;ctx.fillStyle='#000a';ctx.font='10px sans-serif';ctx.textAlign='left';
 for(let x=Math.ceil(OX/step)*step;x<OX+W/S;x+=step){ctx.beginPath();ctx.moveTo(X(x),0);ctx.lineTo(X(x),H);ctx.stroke();ctx.fillText(x,X(x)+2,H-44);}
 for(let z=Math.ceil(OZ/step)*step;z<OZ+H/S;z+=step){ctx.beginPath();ctx.moveTo(0,Z(z));ctx.lineTo(W,Z(z));ctx.stroke();ctx.fillText(z,2,Z(z)-2);}
}
function drawPois(){
 for(const p of D.pois){
  const x=X(p.x),z=Z(p.z);
  if(p.pr==='rail'){ // voie droite : longueur len, cap f (direction (sin f, cos f))
   const dx=Math.sin(p.f),dz=Math.cos(p.f),h=p.len/2;
   ctx.strokeStyle='#222';ctx.lineWidth=Math.max(2,2.2*S);ctx.beginPath();ctx.moveTo(X(p.x-dx*h),Z(p.z-dz*h));ctx.lineTo(X(p.x+dx*h),Z(p.z+dz*h));ctx.stroke();
   ctx.strokeStyle='#e8e8e8';ctx.lineWidth=Math.max(1,0.9*S);ctx.setLineDash([4*S,4*S]);ctx.stroke();ctx.setLineDash([]);
   label(p,'Voie ferrée (m08)');continue;}
  if(p.pr==='stade'){ctx.strokeStyle='#d33';ctx.lineWidth=2;ctx.setLineDash([8,5]);ctx.beginPath();ctx.arc(x,z,p.rad*S,0,6.3);ctx.stroke();ctx.setLineDash([]);
   const w=105*S,h=68*S;ctx.save();ctx.translate(x,z);ctx.rotate(-p.f);ctx.fillStyle='#46a64a88';ctx.fillRect(-w/2,-h/2,w,h);ctx.strokeStyle='#fff';ctx.lineWidth=1.5;ctx.strokeRect(-w/2,-h/2,w,h);ctx.restore();label(p,'Stade');continue;}
  if(p.pr==='carriere'){ctx.strokeStyle='#8a6d3b';ctx.lineWidth=2;ctx.setLineDash([8,5]);ctx.beginPath();ctx.arc(x,z,p.rad*S,0,6.3);ctx.stroke();ctx.setLineDash([]);label(p,'Carrière');continue;}
  if(p.rect){ctx.save();ctx.translate(x,z);ctx.rotate(-p.f);ctx.strokeStyle='#7b2fbf';ctx.lineWidth=1.5;ctx.strokeRect(-p.rect[0]*S/2,-p.rect[1]*S/2,p.rect[0]*S,p.rect[1]*S);ctx.restore();}
  ctx.fillStyle=p.k==='shop'?'#e67e22':p.k==='landmark'?'#7b2fbf':'#c0392b';ctx.beginPath();ctx.arc(x,z,Math.max(2.5,0.9*S),0,6.3);ctx.fill();ctx.strokeStyle='#fff';ctx.lineWidth=1;ctx.stroke();
  if(S>2.5&&p.k!=='shop'||S>6)label(p,p.l||p.id);
 }
}
function label(p,txt){ctx.font='bold 11px sans-serif';ctx.textAlign='left';ctx.strokeStyle='#fff';ctx.lineWidth=3;const x=X(p.x)+6,z=Z(p.z)-6;ctx.strokeText(txt,x,z);ctx.fillStyle='#111';ctx.fillText(txt,x,z);}
// --- interactions ---
function setZoom(ns,cx,cz){ns=Math.max(0.2,Math.min(40,ns));const mx=OX+cx/S,mz=OZ+cz/S;S=ns;OX=mx-cx/S;OZ=mz-cz/S;draw();}
let drag=null,pts=new Map(),pinch=null,moved=0;
cv.addEventListener('pointerdown',e=>{cv.setPointerCapture(e.pointerId);pts.set(e.pointerId,{x:e.clientX,y:e.clientY});moved=0;
 if(pts.size===1)drag={x:e.clientX,y:e.clientY,ox:OX,oz:OZ};if(pts.size===2){const [a,b]=[...pts.values()];pinch={d:Math.hypot(a.x-b.x,a.y-b.y),s:S};drag=null;}});
cv.addEventListener('pointermove',e=>{if(!pts.has(e.pointerId))return;pts.set(e.pointerId,{x:e.clientX,y:e.clientY});
 if(pts.size===2&&pinch){const [a,b]=[...pts.values()];const d=Math.hypot(a.x-b.x,a.y-b.y);setZoom(pinch.s*d/pinch.d,(a.x+b.x)/2,(a.y+b.y)/2);moved=9;}
 else if(drag){const dx=e.clientX-drag.x,dy=e.clientY-drag.y;moved=Math.max(moved,Math.hypot(dx,dy));OX=drag.ox-dx/S;OZ=drag.oz-dy/S;draw();}});
cv.addEventListener('pointerup',e=>{if(pts.size===1&&moved<6)pick(e.clientX,e.clientY);pts.delete(e.pointerId);pinch=null;drag=null;});
cv.addEventListener('pointercancel',e=>{pts.delete(e.pointerId);pinch=null;drag=null;});
cv.addEventListener('wheel',e=>{e.preventDefault();setZoom(S*Math.exp(-e.deltaY*0.0015),e.clientX,e.clientY);},{passive:false});
document.getElementById('zin').onclick=()=>setZoom(S*1.6,W/2,H/2);
document.getElementById('zout').onclick=()=>setZoom(S/1.6,W/2,H/2);
document.getElementById('home').onclick=()=>{fit();draw();};
document.querySelectorAll('#opts input[type=checkbox]').forEach(i=>i.onchange=draw);
document.getElementById('hide').onclick=()=>{const o=document.getElementById('opts');o.style.display=o.style.display==='none'?'':'none';document.getElementById('hide').textContent=o.style.display==='none'?'options':'masquer';};
function distSeg(px,pz,a,b){const dx=b[0]-a[0],dz=b[1]-a[1],l=dx*dx+dz*dz;let t=l?((px-a[0])*dx+(pz-a[1])*dz)/l:0;t=Math.max(0,Math.min(1,t));return Math.hypot(px-(a[0]+t*dx),pz-(a[1]+t*dz));}
function inPoly(px,pz,p){let c=false;for(let i=0,j=p.length-1;i<p.length;j=i++){if(((p[i][1]>pz)!==(p[j][1]>pz))&&(px<(p[j][0]-p[i][0])*(pz-p[i][1])/(p[j][1]-p[i][1])+p[i][0]))c=!c;}return c;}
function pick(cx,cy){
 const x=OX+cx/S,z=OZ+cy/S;mark={x,z};const out=[`<b>x = <code>${x.toFixed(1)}</code> &nbsp; z = <code>${z.toFixed(1)}</code></b>`];
 let best=null,bd=1e9;for(const r of D.roads){if(!inView(r.b))continue;for(let i=0;i<r.p.length-1;i++){const d=distSeg(x,z,r.p[i],r.p[i+1]);if(d<bd){bd=d;best=r;}}}
 if(best&&bd<Math.max(best.w/2+best.s+2,6/S))out.push(`route : ${best.n||'(sans nom)'} — ${best.k}, ${best.w} m + trottoir ${best.s} m <small>(${best.id})</small>${bd<best.w/2?' — <b>sur la chaussée</b>':''}`);
 for(const b of D.buildings){if(inView(b.b)&&inPoly(x,z,b.p)){out.push(`bâtiment ${b.id} (${b.t}, ${b.h} m de haut)`);break;}}
 for(const v of D.veg){if(inView(v.b)&&inPoly(x,z,v.p)){out.push(`zone : ${v.k}`);break;}}
 const near=D.pois.map(p=>[Math.hypot(p.x-x,p.z-z),p]).sort((a,b)=>a[0]-b[0])[0];if(near&&near[0]<Math.max(25,12/S))out.push(`lieu le plus proche : ${near[1].l||near[1].id} <small>(${near[1].id}, à ${near[0].toFixed(0)} m)</small>`);
 document.getElementById('info').innerHTML=out.join('<br>');draw();
}
// recherche
const dl=document.getElementById('dl'),names=new Map();
for(const p of D.pois)names.set((p.l||p.id).toLowerCase(),[p.x,p.z]);
for(const r of D.roads)if(r.n&&!names.has(r.n.toLowerCase())){names.set(r.n.toLowerCase(),r.p[Math.floor(r.p.length/2)]);}
for(const k of names.keys()){const o=document.createElement('option');o.value=k;dl.appendChild(o);}
document.getElementById('search').onchange=e=>{const v=names.get(e.target.value.toLowerCase());if(v){S=6;OX=v[0]-W/2/S;OZ=v[1]-H/2/S;mark={x:v[0],z:v[1]};draw();}};
addEventListener('resize',resize);
resize();fit();draw();
</script></body></html>
"""

if __name__ == "__main__":
    main()
