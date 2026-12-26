'use client';
import { useState } from 'react';
import { Copy, Check, Download, RotateCcw, Activity } from 'lucide-react';

export function CodeBlock({ code }: { code: string }) {
  const [copied, setCopied] = useState(false);
  async function copy() {
    try { await navigator.clipboard.writeText(code); setCopied(true); setTimeout(() => setCopied(false), 1800); }
    catch { setCopied(false); }
  }
  return <div className="code-block"><div className="code-bar"><span>EXAMPLE</span><button onClick={copy}>{copied ? <Check size={14}/> : <Copy size={14}/>} {copied ? 'Copied' : 'Copy'}</button></div><pre><code>{code}</code></pre></div>;
}

export function DiscoveryLab() {
  const [cycles, setCycles] = useState(100);
  const [clock, setClock] = useState(50);
  const [word, setWord] = useState('9f00');
  const parsed = /^[0-9a-fA-F]{4}$/.test(word) ? parseInt(word, 16) : null;
  const valid = parsed !== null && !!(parsed & 0x8000);
  const unknown = parsed !== null && !!(parsed & 0x4000);
  const classes = ['Unknown', 'Async', 'Clocked', 'Self-clocked'];
  const rate = clock * 1_000_000 / cycles;
  const points = Array.from({length: 9}, (_,i) => {
    const x = 14 + i * 47;
    return i === 0 ? 'M14 58' : `H${x} V${i % 2 ? 18 : 58}`;
  }).join(' ') + ' H410';
  return <section className="lab">
    <div className="lab-title"><span className="lab-icon"><Activity size={20}/></span><div><span className="eyebrow">INTERACTIVE LAB</span><h3>Explore a Model Record</h3></div></div>
    <p>Adjust the timing and decode a status word. This calculator illustrates the record format using your inputs.</p>
    <div className="lab-grid">
      <div><label htmlFor="cycles">Bit period <strong>{cycles} cycles</strong></label><input id="cycles" type="range" min="10" max="1000" step="10" value={cycles} onChange={e=>setCycles(+e.target.value)}/>
        <label htmlFor="clock">Clock frequency</label><select id="clock" value={clock} onChange={e=>setClock(+e.target.value)}><option value="25">25 MHz</option><option value="50">50 MHz</option><option value="100">100 MHz</option></select>
      </div>
      <div className="metric"><span>Estimated bit rate</span><strong>{rate.toLocaleString('en-US',{maximumFractionDigits: 1})} <small>bit/s</small></strong></div>
    </div>
    <svg className="wave" viewBox="0 0 424 80" aria-label="Illustrative alternating digital signal"><path d={points} fill="none" stroke="currentColor" strokeWidth="2.5"/></svg>
    <label htmlFor="word">Word 0 · hexadecimal</label><input id="word" className="hex-input" value={word} maxLength={4} onChange={e=>setWord(e.target.value)}/>
    {parsed === null ? <p className="warning">Enter exactly four hexadecimal digits.</p> :
      <div className="record-tags"><span>Valid: {valid ? 'yes' : 'no'}</span><span>Unknown: {unknown ? 'yes' : 'no'}</span><span>Class: {classes[(parsed >> 12) & 3]}</span><span>Confidence: {(parsed >> 8) & 15}/15</span><span>Flags: 0x{(parsed & 255).toString(16).padStart(2,'0')}</span></div>}
  </section>;
}

const initial = '; Configure timer 0 mode\nLUI R1, 0xF0\nORI R1, 0x00\nLUI R2, 0x00\nORI R2, 0x03\nSTORE R1, R2, 5\nHALT';
function assemble(source: string): number[] {
  const reg = (s: string) => { const m = /^[RX](\d|1[0-5])$/i.exec(s); if (!m) throw Error('Expected R0–R15'); return +m[1]; };
  const num = (s: string, min: number, max: number) => { if (!/^(?:0x[\da-f]+|-?\d+)$/i.test(s)) throw Error('Expected a number'); const n=Number(s); if(n<min || n>max) throw Error('Number outside allowed range'); return n; };
  return source.split('\n').flatMap((line, index) => {
    const clean=line.split(';')[0].trim(); if (!clean) return [];
    const [op,...rest]=clean.split(/\s+/); const args=rest.join(' ').split(',').map(x=>x.trim()).filter(Boolean);
    try {
      const name=op.toUpperCase();
      if(name==='HALT' && args.length===0) return [0xffff];
      if((name==='LUI'||name==='ORI'||name==='ADDI') && args.length===2) return [({LUI:0x9000,ORI:0x3000,ADDI:0x8000}[name]!) | reg(args[0]) << 8 | num(args[1],name==='ADDI'?-128:0,name==='ADDI'?127:255)&255];
      if(name==='STORE' && args.length===3) return [0x2000 | reg(args[0])<<8 | reg(args[1])<<4 | (num(args[2],-8,7)&15)];
      if(name==='LOAD' && args.length===3) return [0x1000 | reg(args[0])<<8 | reg(args[1])<<4 | (num(args[2],-8,7)&15)];
      throw Error('Unsupported instruction or operand count');
    } catch(e) { throw Error('Line '+(index+1)+': '+(e as Error).message); }
  });
}
export function FirmwareLab() {
  const [source,setSource]=useState(initial);
  const [words,setWords]=useState<number[] | null>(null);
  const [error,setError]=useState('');
  function compile() {
    try { const w=assemble(source); if(!w.length || w.length>128) throw Error('Use 1–128 words for this example.'); setWords(w); setError(''); }
    catch(e) {setWords(null);setError((e as Error).message);}
  }
  function download() {
    if(!words) return;
    const bytes=new Uint8Array(words.flatMap(w=>[w>>8,w&255]));
    const url=URL.createObjectURL(new Blob([bytes],{type:'application/octet-stream'}));
    const a=document.createElement('a');a.href=url;a.download='program.bin';a.click();URL.revokeObjectURL(url);
  }
  return <section className="lab">
    <div className="lab-title"><span className="lab-icon"><Activity size={20}/></span><div><span className="eyebrow">INTERACTIVE LAB</span><h3>Firmware scratchpad</h3></div></div>
    <p>Try a small subset of the assembler in your browser. The example writes timer 0’s mode register. It does not configure a full transaction.</p>
    <label htmlFor="source">Assembly source</label><textarea id="source" spellCheck={false} value={source} onChange={e=>{setSource(e.target.value);setWords(null);setError('');}}/>
    <div className="lab-actions"><button className="button primary" onClick={compile}>Assemble</button><button className="button subtle" onClick={()=>{setSource(initial);setWords(null);setError('');}}><RotateCcw size={15}/> Reset</button>
      {words && <button className="button subtle" onClick={download}><Download size={15}/> Download binary</button>}</div>
    {error && <p className="warning" role="alert">{error}</p>}
    {words && <div className="assembled"><strong>{words.length} words assembled</strong><pre>{words.map(w=>w.toString(16).padStart(4,'0')).join(' ')}</pre></div>}
    <p className="fine">Supported instructions are LUI, ORI, ADDI, LOAD, STORE and HALT. Use the repository assembler for the full instruction set.</p>
  </section>;
}
