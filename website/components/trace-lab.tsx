'use client';

import { useState } from 'react';
import { Download, RotateCcw } from 'lucide-react';

const example = 'cycle,pins,oe\n0,0xA5,0xFF\n100,0x3C,0x0F\n200,0x55,0x0F';
type Event = {cycle:number; pins:number; oe:number};

function number(value:string, field:string) {
  const v=value.trim();
  if(!/^(?:0x[0-9a-f]+|[0-9]+)$/i.test(v)) throw Error('Invalid '+field+'. Use decimal or hexadecimal.');
  const n=Number(v);
  if(!Number.isSafeInteger(n)) throw Error('Invalid '+field+'.');
  return n;
}

function compile(source:string, endText:string) {
  const lines=source.trim().split(/\r?\n/);
  if(lines.shift()?.trim()!=='cycle,pins,oe') throw Error('First line must be cycle,pins,oe.');
  const events:Event[]=[];
  let previous=-1;
  for(const line of lines) {
    const fields=line.split(',');
    if(fields.length!==3) throw Error('Each row needs cycle, pins and oe.');
    const [cycle,pins,oe]=fields.map((v,i)=>number(v,['cycle','pins','oe'][i]));
    if(cycle<=previous) throw Error('Cycles must increase strictly.');
    if(pins>255 || oe>255) throw Error('Pins and oe must fit in 8 bits.');
    previous=cycle;
    const last=events[events.length-1];
    if(!last || last.pins!==pins || last.oe!==oe) events.push({cycle,pins,oe});
    if(events.length>64) throw Error('At most 64 distinct states are supported.');
  }
  if(!events.length || events[0].cycle!==0) throw Error('Start the trace at cycle 0.');
  const end=number(endText,'end cycle');
  if(end<=previous) throw Error('End cycle must follow the final row.');
  const hex=(n:number,width:number)=>n.toString(16).toUpperCase().padStart(width,'0');
  const frames=events.map((e,i)=>{
    const duration=(events[i+1]?.cycle??end)-e.cycle;
    if(duration<4 || duration>65535) throw Error('Each compressed state must last 4–65535 cycles.');
    return hex(e.pins,2)+hex(e.oe,2)+hex(duration,4)+hex(i*2,4)+'0100';
  });
  frames.push('00000000'+hex(events.length*2,4)+'0300');
  return frames;
}

export function TraceLab() {
  const [source,setSource]=useState(example);
  const [end,setEnd]=useState('300');
  const [frames,setFrames]=useState<string[]|null>(null);
  const [error,setError]=useState('');
  function run() {
    try { setFrames(compile(source,end)); setError(''); }
    catch(e) { setFrames(null); setError((e as Error).message); }
  }
  function reset() { setSource(example);setEnd('300');setFrames(null);setError(''); }
  function download() {
    const url=URL.createObjectURL(new Blob([source.trim()+'\n'],{type:'text/csv'}));
    const a=document.createElement('a'); a.href=url; a.download='trace.csv'; a.click();
    URL.revokeObjectURL(url);
  }
  return <section className="lab">
    <div className="lab-title"><div><span className="eyebrow">INTERACTIVE LAB</span><h3>Timed trace compiler</h3></div></div>
    <p>Edit the fixture and preview the 64-bit host frames for the separate trace player.</p>
    <label htmlFor="trace-source">Trace CSV</label>
    <textarea id="trace-source" value={source} spellCheck={false} onChange={e=>{setSource(e.target.value);setFrames(null);setError('');}}/>
    <label htmlFor="trace-end">End cycle</label>
    <input id="trace-end" type="number" min="1" value={end} onChange={e=>{setEnd(e.target.value);setFrames(null);setError('');}}/>
    <div className="lab-actions">
      <button className="button primary" onClick={run}>Compile trace</button>
      <button className="button subtle" onClick={reset}><RotateCcw size={15}/> Reset</button>
      <button className="button subtle" onClick={download}><Download size={15}/> Save CSV</button>
    </div>
    {error && <p className="warning" role="alert">{error}</p>}
    {frames && <div className="assembled" aria-live="polite"><strong>{frames.length-1} states · {frames.length} host frames</strong><pre>{frames.map(f=>'0x'+f).join('\n')}</pre></div>}
    <p className="fine">Frames target the trace-player simulation. They are not executable firmware for the Tiny Tapeout chip.</p>
  </section>;
}
