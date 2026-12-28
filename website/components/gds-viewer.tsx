'use client';
import { useRef, useState } from 'react';
import { Download, Maximize2, Minus, Plus } from 'lucide-react';
import { LayoutExplorer } from './layout-explorer';

const base = process.env.NODE_ENV === 'production' ? '/progleprot' : '';
function RenderViewer() {
  const [zoom,setZoom] = useState(1);
  const [pan,setPan] = useState({x:0,y:0});
  const drag = useRef<{x:number;y:number;px:number;py:number}|null>(null);
  const viewport = useRef<HTMLDivElement>(null);
  function changeZoom(value:number) {
    setZoom(Math.min(4,Math.max(1,value)));
    setPan({x:0,y:0});
  }
  function move(x:number,y:number) {
    const rect=viewport.current?.getBoundingClientRect();
    if (!rect) return;
    const mx=rect.width*(zoom-1)/2, my=rect.height*(zoom-1)/2;
    setPan({x:Math.max(-mx,Math.min(mx,x)),y:Math.max(-my,Math.min(my,y))});
  }
  return <figure className="gds-viewer">
    <div className="gds-toolbar"><div><strong>Routed GDS render</strong><small>IHP CMOS5L · earlier integration snapshot</small></div>
      <div className="gds-controls">
        <button aria-label="Zoom out" disabled={zoom<=1} onClick={()=>changeZoom(zoom-.5)}><Minus size={16}/></button>
        <span aria-live="polite">{Math.round(zoom*100)}%</span>
        <button aria-label="Zoom in" disabled={zoom>=4} onClick={()=>changeZoom(zoom+.5)}><Plus size={16}/></button>
        <button aria-label="Fit image" onClick={()=>changeZoom(1)}><Maximize2 size={16}/></button>
      </div>
    </div>
    <div className={'gds-viewport '+(zoom>1?'zoomed':'')} ref={viewport} tabIndex={0} role="region"
      aria-label="GDS image viewer. Use zoom controls and arrow keys to pan."
      onPointerDown={e=>{if(zoom<=1)return;drag.current={x:e.clientX,y:e.clientY,px:pan.x,py:pan.y};e.currentTarget.setPointerCapture(e.pointerId);}}
      onPointerMove={e=>{if(drag.current)move(drag.current.px+e.clientX-drag.current.x,drag.current.py+e.clientY-drag.current.y);}}
      onPointerUp={()=>{drag.current=null;}} onPointerCancel={()=>{drag.current=null;}}
      onKeyDown={e=>{if(zoom<=1)return;const delta:Record<string,[number,number]>={ArrowLeft:[30,0],ArrowRight:[-30,0],ArrowUp:[0,30],ArrowDown:[0,-30]};if(delta[e.key]){e.preventDefault();move(pan.x+delta[e.key][0],pan.y+delta[e.key][1]);}}}>
      <img src={base+'/gds_render.png'} alt="Earlier routed Tiny Tapeout IHP chip layout, showing dense colored standard-cell and routing geometry" draggable={false}
        style={{transform:`translate(${pan.x}px, ${pan.y}px) scale(${zoom})`}}/>
    </div>
    <figcaption><span>Earlier routed render. The passing run 54 artifacts provide the final framed I2S revision.</span>
      <a href={base+'/gds_render.png'} download><Download size={14}/> Save PNG</a></figcaption>
    {zoom>1 && <p className="gds-hint">Drag the image or use the arrow keys to pan.</p>}
  </figure>;
}

export function GdsViewer() {
  return <div className="physical-exploration">
    <LayoutExplorer/>
    <details className="render-reference"><summary>View earlier GDS render</summary><RenderViewer/></details>
  </div>;
}
