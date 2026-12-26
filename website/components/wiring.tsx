'use client';
import { useState } from 'react';
import { Check, Cable } from 'lucide-react';

const wires = [
  { from:'JA1', to:'BCK', color:'#2c9b85', detail:'Bit clock' },
  { from:'JA2', to:'LCK / LRCK', color:'#7864ba', detail:'Frame clock' },
  { from:'JA3', to:'DIN', color:'#c38a37', detail:'Serial data' },
  { from:'GND', to:'GND', color:'#526477', detail:'Common ground' },
];
export function WiringChecklist() {
  const [checked,setChecked]=useState<number[]>([]);
  return <section className="lab wiring">
    <div className="lab-title"><span className="lab-icon"><Cable size={20}/></span><div><span className="eyebrow">WIRING CHECKLIST</span><h3>Basys3 to PCM5102A</h3></div></div>
    <div className="wire-list">{wires.map((w,i)=><button key={w.from} className={checked.includes(i)?'wire checked':'wire'} onClick={()=>setChecked(c=>c.includes(i)?c.filter(n=>n!==i):[...c,i])} aria-pressed={checked.includes(i)}>
      <strong>{w.from}</strong><span className="wire-line" style={{background:w.color}}/><strong>{w.to}</strong><small>{w.detail}</small><span className="wire-check">{checked.includes(i)&&<Check size={13}/>}</span>
    </button>)}</div>
    <p className="fine">{checked.length} of {wires.length} connections checked. Power and strap settings must be verified separately.</p>
  </section>;
}
