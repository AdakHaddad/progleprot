'use client';
import Link from 'next/link';
import { useEffect, useState } from 'react';
import { Activity, ArrowDown, ArrowLeft, ArrowRight, AudioLines, BookOpen, Check, ChevronRight, CircuitBoard, Code2, Cpu, FileCheck2, GitBranch, Layers3, Menu, PanelTop, Play, Presentation, Search, X } from 'lucide-react';
import { guides, repo } from '../lib/guides';
import { CodeBlock, DiscoveryLab, FirmwareLab } from './labs';
import { ChipArt } from './chip-art';
import { WiringChecklist } from './wiring';

const icons = { architecture: Layers3, discovery: Activity, firmware: Code2, pcm5102a: AudioLines, verification: FileCheck2 };
type GuideKey = keyof typeof icons;
const getIcon = (slug: string) => icons[slug as GuideKey] || BookOpen;
const href = (slug: string) => slug === 'overview' ? '/' : '/guide/' + slug + '/';
const overview = { slug:'overview', title:'Overview', category:'Start here', description:'Introduction to the protocol emulator.' };
const items = [overview, ...guides];
const slides = [
  { title:'Protocol Discovery + Emulator', text:'A programmable digital protocol engine with an eight-pin discovery path.', slug:'overview' },
  { title:'Architecture', text:'Eight digital inputs feed edge interval measurement, framing and clock inference, producing a 128-bit Model Record. A 16-bit CPU executes firmware compiled from that record.', slug:'architecture' },
  { title:'Discover the signal', text:'Measure timing and infer framing and pin roles. The Model Record exposes confidence and ambiguity when the evidence is insufficient.', slug:'discovery' },
  { title:'Read the Model Record', text:'Eight 16-bit words hold validity, link class, confidence, ambiguity, bit period and pin-role fields — the frozen interface between discovery and firmware.', slug:'architecture' },
  { title:'Program the engine', text:'Compile a Model Record on the host or write a program for the 16-bit CPU. Load it into program RAM and start execution.', slug:'firmware' },
  { title:'Instruction set', text:'LUI and ORI form 16-bit constants. STORE writes a register to a peripheral address plus a signed four-bit offset. Timer 0 begins at 0xF000.', slug:'firmware' },
  { title:'From pins to a DAC', text:'The Basys3 demonstration configures a dedicated I2S transmitter. A PCM5102A produced an approximately 440 Hz analog test tone.', slug:'pcm5102a' },
  { title:'Verify the boundaries', text:'Directed tests, stress cases, mutation testing and bounded formal checks complement the hardware demonstration.', slug:'verification' },
  { title:'Tiny Tapeout', text:'Run 54 passed GDS, precheck, gate-level simulation and viewer for the framed I2S RTL. IHP mapped synthesis area was 397,553.45 µm².', slug:'verification' },
  { title:'Limits and roadmap', text:'Physical UART, SPI and I2C peripheral transactions and automatic discovery-to-firmware compilation remain unverified. Integration is open.', slug:'overview' },
];
const reading: Record<string, {label:string; path:string}[]> = {
  architecture: [{label:'Architecture specification',path:'architecture.md'}, {label:'ISA reference',path:'isa.md'}, {label:'Model Record specification',path:'model-record.md'}],
  discovery: [{label:'Model Record specification',path:'model-record.md'}, {label:'Configuration compiler',path:'scripts/model_to_config.py'}],
  firmware: [{label:'ISA reference',path:'isa.md'}, {label:'Firmware guide',path:'FIRMWARE_GUIDE.md'}, {label:'Example source',path:'firmware/pcm5102_i2s.s'}],
  pcm5102a: [{label:'Hardware demo script',path:'docs/demo-script.md'}, {label:'Basys3 build',path:'fpga/basys3/build_vivado.tcl'}],
  verification: [{label:'Verification log',path:'verification.md'}, {label:'AI usage log',path:'ai-usage-log.md'}],
};
const blocks = [
  { title:'Discovery', text:'Eight digital inputs feed interval measurement, framing and clock inference. The resulting Model Record includes confidence and ambiguity flags.', tag:'RTL · disc_top' },
  { title:'Host compiler', text:'The Python compiler translates a valid Model Record into timer and pin settings and emits executable firmware. The host performs this compilation.', tag:'Host · model_to_config.py' },
  { title:'Execution', text:'The 16-bit CPU configures timing channels and the pin matrix through memory-mapped registers. Firmware is loaded into program RAM through the host interface.', tag:'RTL · emu_top' },
];

function ArchitecturePanel() {
  const [active,setActive] = useState(0);
  return <section className="architecture-section" id="architecture">
    <div className="section-heading"><div><span className="eyebrow">SYSTEM MAP</span><h2>Inside the chip</h2></div><Link className="text-link" href={href('architecture')}>Architecture guide <ArrowRight size={16}/></Link></div>
    <div className="system-panel"><div className="system-tabs" role="tablist" aria-label="System components">
      {blocks.map((b,i)=><button key={b.title} role="tab" aria-selected={active===i} className={active===i?'selected':''} onClick={()=>setActive(i)}><span>0{i+1}</span>{b.title}</button>)}
    </div><div className="system-detail" role="tabpanel"><span className="tag">{blocks[active].tag}</span><h3>{blocks[active].title}</h3><p>{blocks[active].text}</p></div></div>
  </section>;
}

function Overview({ present }: {present:()=>void}) {
  return <>
    <section className="hero">
      <div className="hero-copy">
        <div className="hero-kicker"><span className="pulse"/> TINY TAPEOUT <i/> IHP 130 NM</div>
        <h1>Protocol Discovery<br/><span>+ Emulator</span></h1>
        <p>Explore a programmable chip that measures digital signals, describes their structure and runs firmware to interact with them.</p>
        <div className="hero-actions"><Link className="button primary" href={href('discovery')}>Start exploring <ArrowRight size={17}/></Link>
          <button className="button ghost" onClick={present}><Presentation size={17}/> Present</button></div>
      </div>
      <div className="hero-visual"><ChipArt/></div>
      <div className="hero-footer"><span><span className="tiny-square"/> 16-bit CPU</span><span><span className="tiny-square"/> 8 digital inputs</span><span><span className="tiny-square"/> 50 MHz target</span></div>
    </section>
    <section className="explore-section">
      <div className="section-heading"><div><span className="eyebrow">LEARNING PATHS</span><h2>Start exploring</h2></div><span className="section-count">03 guides</span></div>
      <div className="card-grid">
        {[
          {slug:'discovery', title:'Discover a signal', desc:'Read a Model Record and explore timing, framing and confidence.', icon:Activity, color:'teal', label:'01 / DISCOVERY'},
          {slug:'firmware', title:'Write firmware', desc:'Edit instructions, inspect the binary and load a program onto the board.', icon:Code2, color:'violet', label:'02 / FIRMWARE'},
          {slug:'pcm5102a', title:'Connect a real device', desc:'Follow the PCM5102A I2S walkthrough from wiring to scope evidence.', icon:AudioLines, color:'amber', label:'03 / HARDWARE'},
        ].map(c=><Link className={'guide-card '+c.color} href={href(c.slug)} key={c.slug}>
          <div className="card-top"><span className="card-icon"><c.icon size={23} strokeWidth={1.8}/></span><ArrowRight size={18} className="card-arrow"/></div>
          <span className="card-label">{c.label}</span><h3>{c.title}</h3><p>{c.desc}</p>
        </Link>)}
      </div>
    </section>
    <ArchitecturePanel/>
    <section className="evidence" style={{marginTop:'40px'}}>
      <img src={(process.env.NODE_ENV==='production'?'/progleprot':'')+'/gds_render.png'} alt="Routed Tiny Tapeout IHP GDS render" style={{width:'100%',maxWidth:'900px',borderRadius:'13px',border:'1px solid var(--line)',display:'block',margin:'0 auto'}}/>
      <figcaption style={{textAlign:'center',color:'var(--muted)',fontSize:'13px',marginTop:'8px'}}>Earlier routed Tiny Tapeout IHP GDS render (CMOS5L). See <a href="https://github.com/AdakHaddad/progleprot/blob/main/docs/gds_render.png" target="_blank" rel="noreferrer" style={{color:'var(--teal)',fontWeight:600}}>source render ↗</a>.</figcaption>
    </section>
    <div className="bottom-note"><BookOpen size={18}/> Built for reading, experimenting and presenting. <button onClick={present}>Open presentation <ArrowRight size={15}/></button></div>
  </>;
}

function GuideContent({ slug, present }: {slug:string;present:()=>void}) {
  const guide=guides.find(g=>g.slug===slug)!;
  const [step,setStep]=useState(0);
  const current=guide.steps[step];
  const idx=guides.indexOf(guide);
  return <>
    <div className="guide-header"><span className="eyebrow">{guide.category.toUpperCase()} / PROTOCOL EMULATOR</span>
      <h1>{guide.title}</h1><p>{guide.description}</p>
      <button className="button subtle" onClick={present}><Presentation size={16}/> Present guide</button></div>
    <div className="step-layout">
      <div className="step-list"><span className="eyebrow">IN THIS GUIDE</span>
        {guide.steps.map((s,i)=><button key={s.title} onClick={()=>setStep(i)} className={step===i?'current':''} aria-current={step===i?'step':undefined}><span>{i<step?<Check size={13}/>:String(i+1).padStart(2,'0')}</span>{s.title}</button>)}
      </div>
      <article className="step-content">
        <div className="progress-line"><span>STEP {step+1} OF {guide.steps.length}</span><div><i style={{width:((step+1)/guide.steps.length*100)+'%'}}/></div></div>
        <h2>{current.title}</h2><p>{current.body}</p>
        {current.code && <CodeBlock code={current.code}/>}
        {current.note && <div className="callout">{current.note}</div>}
        {slug==='discovery' && step===1 && <DiscoveryLab/>}
        {slug==='firmware' && step===1 && <FirmwareLab/>}
        {slug==='pcm5102a' && step===1 && <WiringChecklist/>}
        {slug==='pcm5102a' && step===3 && <figure className="evidence"><img src={(process.env.NODE_ENV==='production'?'/progleprot':'')+'/pcm5102a-scope.png'} alt="Oscilloscope display showing approximately 440 Hz"/><figcaption>Reported PCM5102A LROUT measurement. The display reads 440.096 Hz; the wiring is outside the photo.</figcaption></figure>}
        <div className="step-actions"><button className="button subtle" disabled={step===0} onClick={()=>setStep(s=>s-1)}><ArrowLeft size={16}/> Previous</button>
          {step<guide.steps.length-1 ? <button className="button primary" onClick={()=>setStep(s=>s+1)}>Next step <ArrowRight size={16}/></button> :
          <Link className="button primary" href={href(guides[(idx+1)%guides.length].slug)}>Next guide <ArrowRight size={16}/></Link>}</div>
      </article>
    </div>
    <div className="reading-links"><span className="eyebrow">FURTHER READING</span>
      {reading[slug].map(r=><div className="source-link" key={r.path}><GitBranch size={15}/><a href={repo+'/blob/main/'+r.path} target="_blank" rel="noreferrer">{r.label} ↗</a></div>)}
    </div>
  </>;
}

function Presenter({slug, close}:{slug:string;close:()=>void}) {
  const guide=guides.find(g=>g.slug===slug);
  const deck=guide ? guide.steps.map(s=>({title:s.title,text:s.body,slug})) : slides;
  const [index,setIndex]=useState(0);
  useEffect(()=>{
    function key(e:KeyboardEvent) {
      if(e.key==='Escape') close();
      if(e.key==='ArrowRight') setIndex(i=>Math.min(i+1,deck.length-1));
      if(e.key==='ArrowLeft') setIndex(i=>Math.max(i-1,0));
      if(e.key==='Home') setIndex(0);
      if(e.key==='End') setIndex(deck.length-1);
    }
    window.addEventListener('keydown',key);return()=>window.removeEventListener('keydown',key);
  },[close,deck.length]);
  const progress=deck.length>0?Math.round((index+1)/deck.length*100):0;
  return <div className="presenter" role="dialog" aria-modal="true" aria-label="Presentation mode">
    <div className="present-top"><span><Presentation size={18}/> Presentation mode</span><span className="deck-hint">← → • Home • End • Esc to exit</span><button className="button ghost" onClick={close}><X size={16}/> Exit</button></div>
    <div className="slide"><span className="hero-kicker">PROTOCOL EMULATOR / {String(index+1).padStart(2,'0')}</span><h1>{deck[index].title}</h1><p>{deck[index].text}</p><div className="slide-progress"><span>{index+1} / {deck.length}</span><div><i style={{width:progress+'%'}}/></div></div></div>
    <div className="present-bottom"><button className="button ghost" disabled={index===0} onClick={()=>setIndex(i=>i-1)}><ArrowLeft size={16}/> Back</button>
      <span>{index+1} / {deck.length}</span><button className="button ghost" disabled={index===deck.length-1} onClick={()=>setIndex(i=>i+1)}>Next <ArrowRight size={16}/></button></div>
  </div>;
}

export function DocsApp({slug}:{slug:string}) {
  const [present,setPresent]=useState(false);
  const [menu,setMenu]=useState(false);
  const [search,setSearch]=useState(false);
  const [query,setQuery]=useState('');
  const current=items.find(i=>i.slug===slug) || overview;
  useEffect(()=>{
    function key(e:KeyboardEvent) {
      if((e.metaKey||e.ctrlKey)&&e.key.toLowerCase()==='k'){e.preventDefault();setSearch(s=>!s);}
      if(e.key==='Escape'){setSearch(false);setMenu(false);}
    }
    window.addEventListener('keydown',key);return()=>window.removeEventListener('keydown',key);
  },[]);
  return <div className="app-shell">
    {menu && <button className="menu-scrim" aria-label="Close navigation" onClick={()=>setMenu(false)}/>}
    <aside className={'sidebar '+(menu?'open':'')}>
      <Link className="brand" href="/" onClick={()=>setMenu(false)}><span className="brand-mark"><CircuitBoard size={25}/></span><span><strong>Protocol Emulator</strong><small>Documentation</small></span></Link>
      <div className="sidebar-divider"/>
      <nav aria-label="Documentation navigation">
        {['Start here','Guides','Reference'].map(category=><div className="nav-group" key={category}>
          <div className="nav-label">{category}</div>
          {items.filter(i=>i.category===category).map(i=>{const Icon=i.slug==='overview'?PanelTop:getIcon(i.slug);return <Link key={i.slug} href={href(i.slug)} onClick={()=>setMenu(false)} className={'nav-link '+(slug===i.slug?'active':'')} aria-current={slug===i.slug?'page':undefined}><Icon size={18} strokeWidth={1.8}/>{i.title}</Link>;})}
        </div>)}
      </nav>
      <div className="sidebar-bottom"><div className="project-label"><span className="status-dot"/> Open-source ASIC</div><a href={repo} target="_blank" rel="noreferrer"><GitBranch size={17}/> View repository <ChevronRight size={15}/></a><a className="viewer-link" href={(process.env.NODE_ENV==='production'?'/progleprot':'')+'/chip-viewer.html'}><CircuitBoard size={17}/> Chip viewer <ChevronRight size={15}/></a></div>
    </aside>
    <div className="workspace">
      <header className="topbar"><div className="crumb"><button className="mobile-menu" aria-label="Open navigation" onClick={()=>setMenu(true)}><Menu size={20}/></button><span>Documentation</span><ChevronRight size={14}/><strong>{current.title}</strong></div>
        <div className="top-actions"><button className="search-button" onClick={()=>{setQuery('');setSearch(true);}}><Search size={16}/><span>Search</span><kbd>⌘ K</kbd></button>
          <a className="repo-button" href={repo} target="_blank" rel="noreferrer" aria-label="GitHub repository"><GitBranch size={19}/></a></div>
      </header>
      <main className="main-content" key={slug}>{slug==='overview'?<Overview present={()=>setPresent(true)}/>:<GuideContent slug={slug} present={()=>setPresent(true)}/>}</main>
      <footer className="page-footer"><span>Protocol Discovery + Emulator</span><a href={repo} target="_blank" rel="noreferrer">GitHub repository ↗</a></footer>
    </div>
    {search && <div className="modal-backdrop" onMouseDown={()=>setSearch(false)}><div className="search-modal" role="dialog" aria-modal="true" aria-label="Search documentation" onMouseDown={e=>e.stopPropagation()}>
      <div className="search-field"><Search size={19}/><input autoFocus placeholder="Search documentation…" value={query} onChange={e=>setQuery(e.target.value)}/><button onClick={()=>setSearch(false)} aria-label="Close search"><X size={18}/></button></div>
      <div className="search-results">{items.filter(i=>(i.title+' '+i.description+' '+i.category).toLowerCase().includes(query.toLowerCase())).map(i=><Link key={i.slug} href={href(i.slug)} onClick={()=>setSearch(false)}><BookOpen size={16}/><span>{i.title}<small>{i.category}</small></span><ArrowRight size={15}/></Link>)}
      {!items.some(i=>(i.title+' '+i.description+' '+i.category).toLowerCase().includes(query.toLowerCase())) && <p>No matching guides.</p>}</div>
    </div></div>}
    {present && <Presenter slug={slug} close={()=>setPresent(false)}/>}
  </div>;
}
