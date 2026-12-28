'use client';

import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { Box, Maximize2, Minimize2, Layers3, Minus, Plus, RotateCcw } from 'lucide-react';
import manifest from '../public/layout/manifest.json';

const base = (process.env.NODE_ENV === 'production' ? '/progleprot' : '') + '/layout';
type Point = {x:number; y:number};
type Matrix = {a:number; b:number; c:number; d:number; e:number; f:number};
type Shape = {layer:number; points:number[]; box:[number,number,number,number]; rect:boolean; key:string};
type Size = {w:number; h:number; dpr:number};
type Selection = {layer:number; box:[number,number,number,number]; key:string};
const layerList = manifest.layers;
const tileSet = new Set(manifest.tiles);

function transform(m:Matrix, x:number, y:number):Point {
  return {x:m.a*x+m.c*y+m.e, y:m.b*x+m.d*y+m.f};
}
function inverse(m:Matrix, x:number, y:number):Point {
  const det=m.a*m.d-m.b*m.c;
  return {x:(m.d*(x-m.e)-m.c*(y-m.f))/det, y:(-m.b*(x-m.e)+m.a*(y-m.f))/det};
}
function plane(size:Size, zoom:number, pan:Point, angle:number, tilt:number, gap:number, index:number):Matrix {
  const r=angle*Math.PI/180, t=tilt*Math.PI/180;
  const co=Math.cos(r), si=Math.sin(r), ct=Math.cos(t), st=Math.sin(t);
  const w=manifest.widthNm, h=manifest.heightNm;
  const fit=Math.min(size.w*.88/(Math.abs(co)*w+Math.abs(si)*h),
    size.h*.82/((Math.abs(si)*w+Math.abs(co)*h)*ct+8*gap*st));
  const s=fit*zoom, z=(index-4+(layerList[index].name.includes("Via") ? .8 : 0))*gap;
  return {
    a:s*co, c:-s*si, b:-s*si*ct, d:-s*co*ct,
    e:size.w/2+pan.x+s*(-co*w/2+si*h/2),
    f:size.h/2+pan.y+s*((si*w/2+co*h/2)*ct-z*st),
  };
}
function worldBounds(m:Matrix, size:Size) {
  const p=[inverse(m,0,0),inverse(m,size.w,0),inverse(m,0,size.h),inverse(m,size.w,size.h)];
  return [Math.min(...p.map(v=>v.x)),Math.min(...p.map(v=>v.y)),
    Math.max(...p.map(v=>v.x)),Math.max(...p.map(v=>v.y))];
}
function parseTile(buffer:ArrayBuffer):Shape[] {
  const v=new DataView(buffer);
  if(v.getUint32(0,true)!==0x314c4750) throw Error('Invalid layout tile');
  const count=v.getUint32(4,true), shapes:Shape[]=[];
  let pos=8;
  for(let i=0;i<count;i++){
    const layer=v.getUint8(pos), n=v.getUint8(pos+1);pos+=4;
    const rect=n===0, length=rect?4:n*2, points:number[]=[];
    for(let j=0;j<length;j++){points.push(v.getUint32(pos,true));pos+=4;}
    let box:[number,number,number,number];
    if(rect) box=[points[0],points[1],points[2],points[3]];
    else {
      let x0=Infinity,y0=Infinity,x1=-Infinity,y1=-Infinity;
      for(let j=0;j<points.length;j+=2){x0=Math.min(x0,points[j]);x1=Math.max(x1,points[j]);y0=Math.min(y0,points[j+1]);y1=Math.max(y1,points[j+1]);}
      box=[x0,y0,x1,y1];
    }
    shapes.push({layer,points,rect,box,key:layer+':'+points.join(',')});
  }
  return shapes;
}
function vertices(s:Shape):number[] {
  if(!s.rect) return s.points;
  const [x,y,X,Y]=s.box;
  return [x,y,X,y,X,Y,x,Y];
}
function contains(s:Shape,p:Point) {
  const [x,y,X,Y]=s.box;
  if(p.x<x||p.x>X||p.y<y||p.y>Y)return false;
  if(s.rect)return true;
  const a=s.points;let inside=false;
  for(let i=0,j=a.length-2;i<a.length;j=i,i+=2){
    if((a[i+1]>p.y)!==(a[j+1]>p.y) && p.x<(a[j]-a[i])*(p.y-a[i+1])/(a[j+1]-a[i+1])+a[i])inside=!inside;
  }
  return inside;
}
function trace(ctx:CanvasRenderingContext2D, pts:number[]) {
  ctx.beginPath();ctx.moveTo(pts[0],pts[1]);
  for(let i=2;i<pts.length;i+=2)ctx.lineTo(pts[i],pts[i+1]);
  ctx.closePath();
}

export function LayoutExplorer() {
  const explorer=useRef<HTMLElement>(null);
  const [fullscreen,setFullscreen]=useState(false);
  const canvas=useRef<HTMLCanvasElement>(null);
  const viewport=useRef<HTMLDivElement>(null);
  const cache=useRef(new Map<string,Shape[]>());
  const pending=useRef(new Map<string,Promise<void>>());
  const images=useRef<HTMLImageElement[]>([]);
  const [size,setSize]=useState<Size>({w:800,h:440,dpr:1});
  const [zoom,setZoom]=useState(1);
  const [pan,setPan]=useState<Point>({x:0,y:0});
  const [angle,setAngle]=useState(-12);
  const [tilt,setTilt]=useState(52);
  const [spread,setSpread]=useState(35);
  const [visible,setVisible]=useState(layerList.map(l=>l.count>0));
  const [revision,setRevision]=useState(0);
  const [error,setError]=useState('');
  const [selected,setSelected]=useState<Selection|null>(null);
  const [position,setPosition]=useState<Point|null>(null);
  const drag=useRef<{x:number;y:number;pan:Point;moved:boolean}|null>(null);
  const matrices=useMemo(()=>layerList.map((_,i)=>plane(size,zoom,pan,angle,tilt,spread*1000,i)),
    [size,zoom,pan,angle,tilt,spread]);
  const detail=zoom>=8;
  const needed=useMemo(()=>{
    if(!detail)return [];
    const keys=new Set<string>();
    matrices.forEach((m,i)=>{
      if(!visible[i])return;
      const [x,y,X,Y]=worldBounds(m,size), tile=manifest.tileNm;
      for(let ty=Math.max(0,Math.floor(y/tile));ty<=Math.min(manifest.ny-1,Math.floor(Y/tile));ty++){
        for(let tx=Math.max(0,Math.floor(x/tile));tx<=Math.min(manifest.nx-1,Math.floor(X/tile));tx++){
          const key=tx+'-'+ty;if(tileSet.has(key))keys.add(key);
        }
      }
    });
    return [...keys];
  },[detail,matrices,size,visible]);
  useEffect(()=>{
    const update=()=>setFullscreen(document.fullscreenElement===explorer.current);
    document.addEventListener('fullscreenchange',update);
    return()=>document.removeEventListener('fullscreenchange',update);
  },[]);
  async function toggleFullscreen(){
    try {
      if(document.fullscreenElement===explorer.current) await document.exitFullscreen();
      else await explorer.current?.requestFullscreen();
    } catch { setError('Full-screen mode is unavailable in this browser.'); }
  }
  useEffect(()=>{
    const el=viewport.current;if(!el)return;
    const observer=new ResizeObserver(()=>{
      const r=el.getBoundingClientRect();
      if(r.width && r.height)setSize({w:r.width,h:r.height,dpr:Math.min(window.devicePixelRatio||1,2)});
    });
    observer.observe(el);return()=>observer.disconnect();
  },[]);
  useEffect(()=>{
    let alive=true;
    layerList.forEach((_,i)=>{
      const img=new Image();images.current[i]=img;
      img.onload=()=>{if(alive)setRevision(v=>v+1);};
      img.onerror=()=>{if(alive)setError('Could not load the layer overview.');};
      img.src=base+'/layer-'+i+'.png';
    });
    return()=>{alive=false;};
  },[]);
  useEffect(()=>{
    if(!needed.length)return;
    let alive=true;
    const timer=window.setTimeout(()=>{
      const tasks=needed.map(key=>{
        if(cache.current.has(key))return Promise.resolve();
        const existing=pending.current.get(key);if(existing)return existing;
        const task=(async()=>{
          const res=await fetch(base+'/tiles/'+key+'.bin.gz');
          if(!res.ok || !res.body)throw Error('Tile request failed');
          const stream=res.body.pipeThrough(new DecompressionStream('gzip'));
          const data=await new Response(stream).arrayBuffer();
          cache.current.set(key,parseTile(data));
        })().finally(()=>pending.current.delete(key));
        pending.current.set(key,task);return task;
      });
      Promise.all(tasks).then(()=>{if(alive){setError('');setRevision(v=>v+1);}})
        .catch(()=>{if(alive)setError('Could not load detailed geometry. Try resetting the view or using a current browser.');});
    },120);
    return()=>{alive=false;window.clearTimeout(timer);};
  },[needed]);
  const changeZoom=useCallback((next:number, at?:Point)=>{
    const z=Math.max(1,Math.min(256,next));
    const anchor=at??{x:size.w/2,y:size.h/2};
    setPan(p=>({x:anchor.x-size.w/2-(anchor.x-size.w/2-p.x)*z/zoom,
      y:anchor.y-size.h/2-(anchor.y-size.h/2-p.y)*z/zoom}));
    setZoom(z);setSelected(null);
  },[size,zoom]);
  useEffect(()=>{
    const el=viewport.current;if(!el)return;
    const wheel=(e:WheelEvent)=>{
      e.preventDefault();const r=el.getBoundingClientRect();
      changeZoom(zoom*Math.exp(-e.deltaY*.002),{x:e.clientX-r.left,y:e.clientY-r.top});
    };
    el.addEventListener('wheel',wheel,{passive:false});
    return()=>el.removeEventListener('wheel',wheel);
  },[changeZoom,zoom]);
  useEffect(()=>{
    const el=canvas.current;if(!el)return;
    const ctx=el.getContext('2d');if(!ctx)return;
    const {w,h,dpr}=size;
    ctx.setTransform(dpr,0,0,dpr,0,0);
    ctx.clearRect(0,0,w,h);
    const ready=detail && needed.length>0 && needed.every(k=>cache.current.has(k));
    const byLayer:Shape[][]=layerList.map(()=>[]);
    if(ready){
      const seen=new Set<string>();
      const bounds=matrices.map(m=>worldBounds(m,size));
      for(const key of needed){
        for(const shape of cache.current.get(key)??[]){
          if(!visible[shape.layer]||seen.has(shape.key))continue;
          seen.add(shape.key);
          const [x,y,X,Y]=shape.box, b=bounds[shape.layer];
          if(X<b[0]||Y<b[1]||x>b[2]||y>b[3])continue;
          byLayer[shape.layer].push(shape);
        }
      }
    }
    layerList.forEach((layer,i)=>{
      if(!visible[i]||!layer.count)return;
      const m=matrices[i];
      if(!ready){
        const image=images.current[i];
        if(image?.complete && image.naturalWidth){
          ctx.setTransform(dpr*m.a,dpr*m.b,dpr*m.c,dpr*m.d,dpr*m.e,dpr*m.f);
          ctx.translate(0,manifest.heightNm);ctx.scale(1,-1);
          ctx.drawImage(image,0,0,manifest.widthNm,manifest.heightNm);
        }
        return;
      }
      const shapes=byLayer[i];
      const isVia=layer.name.includes('Via');
      const scale=Math.hypot(m.a,m.b/Math.max(.001,Math.cos(tilt*Math.PI/180)));
      const dz=isVia ? 1.8*spread*1000 : spread*1000*.15;
      const dy=scale*dz*Math.sin(tilt*Math.PI/180);
      if(tilt>0 && spread>0 && zoom>=12){
        ctx.setTransform(dpr,0,0,dpr,0,0);ctx.fillStyle='#34485a';
        for(const shape of shapes){
          const pts=vertices(shape);
          for(let j=0;j<pts.length;j+=2){
            const k=(j+2)%pts.length;
            const p=transform(m,pts[j],pts[j+1]), q=transform(m,pts[k],pts[k+1]);
            ctx.beginPath();ctx.moveTo(p.x,p.y);ctx.lineTo(q.x,q.y);
            ctx.lineTo(q.x,q.y+dy);ctx.lineTo(p.x,p.y+dy);ctx.closePath();ctx.fill();
          }
        }
      }
      ctx.setTransform(dpr*m.a,dpr*m.b,dpr*m.c,dpr*m.d,dpr*m.e,dpr*m.f);
      ctx.fillStyle=layer.color;
      for(const shape of shapes){
        if(shape.rect){const [x,y,X,Y]=shape.box;ctx.fillRect(x,y,X-x,Y-y);}
        else{trace(ctx,shape.points);ctx.fill();}
      }
      if(selected?.layer===i){
        const shape=shapes.find(s=>s.key===selected.key);
        if(shape){trace(ctx,vertices(shape));ctx.strokeStyle='#ffffff';ctx.lineWidth=2/Math.max(.000001,scale);ctx.stroke();}
      }
    });
  },[size,detail,needed,matrices,visible,revision,tilt,spread,zoom,selected]);
  function pick(p:Point){
    const origin=inverse(matrices[0],p.x,p.y);
    setPosition(origin);
    if(!detail || !needed.every(k=>cache.current.has(k))){
      const next=Math.max(8,zoom*2), ratio=next/zoom;
      setPan(old=>({x:ratio*(old.x+size.w/2-p.x),y:ratio*(old.y+size.h/2-p.y)}));
      setZoom(next);setSelected(null);return;
    }
    for(let i=layerList.length-1;i>=0;i--){
      if(!visible[i])continue;
      const q=inverse(matrices[i],p.x,p.y);
      for(const key of needed){
        const shape=cache.current.get(key)?.find(s=>s.layer===i && contains(s,q));
        if(shape){setSelected({layer:i,box:shape.box,key:shape.key});return;}
      }
    }
    setSelected(null);
  }
  function reset(){setZoom(1);setPan({x:0,y:0});setAngle(-12);setTilt(52);setSpread(35);
    setVisible(layerList.map(l=>l.count>0));setSelected(null);setPosition(null);setError('');}
  function view(t:number){setTilt(t);setPan({x:0,y:0});setZoom(1);setSelected(null);if(t===0)setAngle(0);else setAngle(-12);}
  return <section ref={explorer} className="layout-explorer" aria-label="Interactive physical layout explorer">
    <div className="layout-heading"><div><span className="eyebrow">PHYSICAL LAYOUT</span><h3>Metal &amp; via explorer</h3></div>
      <div className="layout-heading-actions"><button className="button subtle" onClick={toggleFullscreen}>{fullscreen?<Minimize2 size={15}/>:<Maximize2 size={15}/>} {fullscreen?'Exit full screen':'Full screen'}</button>
        <button className="button subtle" onClick={reset}><RotateCcw size={15}/> Reset</button></div></div>
    <div className="layout-workspace">
      <div className="layout-main">
        <div className="layout-tools">
          <button className={'button '+(tilt===0?'primary':'subtle')} onClick={()=>view(0)}><Layers3 size={15}/> Plan</button>
          <button className={'button '+(tilt!==0?'primary':'subtle')} onClick={()=>view(52)}><Box size={15}/> 3D stack</button>
          <div className="gds-controls"><button aria-label="Zoom out" onClick={()=>changeZoom(zoom/2)}><Minus size={16}/></button>
            <span>{zoom.toFixed(1)}×</span><button aria-label="Zoom in" onClick={()=>changeZoom(zoom*2)}><Plus size={16}/></button></div>
        </div>
        <div className="layout-canvas" ref={viewport} tabIndex={0} role="region"
          aria-label="Physical layout. Drag to pan, scroll to zoom, or use arrow and plus or minus keys."
          onPointerDown={e=>{const r=e.currentTarget.getBoundingClientRect();drag.current={x:e.clientX-r.left,y:e.clientY-r.top,pan,moved:false};e.currentTarget.setPointerCapture(e.pointerId);}}
          onPointerMove={e=>{if(!drag.current)return;const r=e.currentTarget.getBoundingClientRect(),d=drag.current;
            const dx=e.clientX-r.left-d.x,dy=e.clientY-r.top-d.y;if(Math.hypot(dx,dy)>4)d.moved=true;
            if(d.moved)setPan({x:d.pan.x+dx,y:d.pan.y+dy});}}
          onPointerUp={e=>{const d=drag.current;drag.current=null;if(d&&!d.moved){const r=e.currentTarget.getBoundingClientRect();pick({x:e.clientX-r.left,y:e.clientY-r.top});}}}
          onPointerCancel={()=>{drag.current=null;}}
          onKeyDown={e=>{if(['+','=','-','ArrowLeft','ArrowRight','ArrowUp','ArrowDown'].includes(e.key))e.preventDefault();else return;
            if(e.key==='+'||e.key==='=')changeZoom(zoom*2);else if(e.key==='-')changeZoom(zoom/2);
            else setPan(p=>({x:p.x+(e.key==='ArrowLeft'?30:e.key==='ArrowRight'?-30:0),y:p.y+(e.key==='ArrowUp'?30:e.key==='ArrowDown'?-30:0)}));}}>
          <canvas ref={canvas} width={Math.round(size.w*size.dpr)} height={Math.round(size.h*size.dpr)}/>
          <span className="layout-overlay">{detail && needed.some(k=>!cache.current.has(k))?'Loading geometry…':detail?'Polygon detail':'Layer overview'}</span>
        </div>
        <p className="layout-caption">Drag to pan · scroll to zoom · click to inspect. At overview scale, click to zoom into the layout.</p>
        <div className="layout-sliders">
          <label>Rotation <strong>{angle}°</strong><input type="range" min="-180" max="180" value={angle} onChange={e=>setAngle(+e.target.value)}/></label>
          <label>Tilt <strong>{tilt}°</strong><input type="range" min="0" max="70" value={tilt} onChange={e=>setTilt(+e.target.value)}/></label>
          <label>Layer spread <strong>{spread} µm</strong><input type="range" min="0" max="80" value={spread} onChange={e=>setSpread(+e.target.value)}/></label>
        </div>
        {error && <p className="warning" role="alert">{error}</p>}
        <div className="layout-inspector" aria-live="polite">
          {selected ? <><strong>{layerList[selected.layer].name} · {layerList[selected.layer].gds}/0</strong>
            <span>Bounds: {selected.box.map(v=>(v/1000).toFixed(3)).join(', ')} µm</span>
            <span>Size: {((selected.box[2]-selected.box[0])/1000).toFixed(3)} × {((selected.box[3]-selected.box[1])/1000).toFixed(3)} µm</span></>
            : <span>{position?'No selected polygon. Zoom in and click a visible shape.':'Select a detailed shape to inspect its bounds.'}</span>}
        </div>
      </div>
      <aside className="layout-layers"><h4>Layers</h4>
        {layerList.map((l,i)=><div className="layer-row" key={l.name}>
          <label><input type="checkbox" checked={visible[i]} disabled={!l.count} onChange={e=>{setVisible(v=>v.map((x,j)=>j===i?e.target.checked:x));setSelected(null);}}/>
            <i style={{background:l.color}}/><span>{l.name}<small>{l.gds}/0 · {l.count?l.count.toLocaleString()+' shapes':'not present'}</small></span></label>
          {!!l.count && <button onClick={()=>{setVisible(layerList.map((_,j)=>j===i));setSelected(null);}} aria-label={'Isolate '+l.name}>Solo</button>}
        </div>)}
        <div className="layout-layer-actions"><button className="button subtle" onClick={()=>{setVisible(layerList.map(l=>l.count>0));setSelected(null);}}>Show all</button>
        <button className="button subtle" onClick={()=>{setVisible(layerList.map(l=>l.count>0 && l.name.includes('Via')));setSelected(null);}}>Vias only</button></div>
      </aside>
    </div>
    <div className="layout-provenance">
      <p>Published OAS snapshot · {manifest.top} · {(manifest.widthNm/1000).toFixed(2)} × {(manifest.heightNm/1000).toFixed(2)} µm.
        The stack spacing and thickness are exaggerated for inspection. Colors do not identify electrical nets.</p>
      <p>SHA-256 <code>{manifest.sha256}</code></p>
      <a href={base+'/published.oas'} download>Download OAS</a>
      <a href={manifest.layerMap} target="_blank" rel="noreferrer">IHP layer map ↗</a>
    </div>
  </section>;
}
