'use client';
import Link from 'next/link';
import { useEffect, useState } from 'react';
import { Activity, ArrowDown, ArrowLeft, ArrowRight, AudioLines, BookOpen, Check, ChevronRight, CircuitBoard, Code2, Cpu, FileCheck2, GitBranch, Layers3, Menu, PanelTop, Play, Presentation, Search, X } from 'lucide-react';
import { guides, protocols, repo } from '../lib/guides';
import { ProtocolDiagram } from './protocol-diagram';
import { TraceLab } from './trace-lab';
import { CodeBlock, DiscoveryLab, FirmwareLab } from './labs';
import { ChipArt } from './chip-art';
import { WiringChecklist } from './wiring';
import { GdsViewer } from './gds-viewer';
import { Presenter } from './presenter';

const icons = { protocols: Activity, 'custom-protocol': Activity, uart: Code2, spi: CircuitBoard, i2c: Activity, 'physical-design': CircuitBoard, 'programming-reference': Code2, architecture: Layers3, discovery: Activity, firmware: Code2, pcm5102a: AudioLines, verification: FileCheck2, 'learning-path': BookOpen };
type GuideKey = keyof typeof icons;
const getIcon = (slug: string) => icons[slug as GuideKey] || BookOpen;
const href = (slug: string) => slug === 'overview' ? '/' : '/guide/' + slug + '/';
const overview = { slug:'overview', title:'Overview', category:'Start here', description:'Introduction to ProgleProt.' };
const items = [overview, ...guides];
const reading: Record<string, {label:string; path:string}[]> = {
  'learning-path': [{label:'Full study and rehearsal guide',path:'docs/learning-guide.md'}, {label:'Architecture RTL',path:'rtl/emu_top.v'}, {label:'Evidence and limits',path:'docs/submission.md'}],
  'custom-protocol': [{label:'Basys3 discovery guide',path:'docs/basys3-discovery.md'}, {label:'Trace compiler',path:'scripts/trace_to_program.py'}, {label:'Model Record specification',path:'model-record.md'}],
  protocols: [{label:'Model Record specification',path:'model-record.md'}, {label:'Verification log',path:'verification.md'}],
  uart: [{label:'Trace generator',path:'ref/trace_gen.py'}, {label:'Configuration compiler',path:'scripts/model_to_config.py'}, {label:'Stress suite',path:'scripts/stress_test.py'}],
  spi: [{label:'Host interface RTL',path:'rtl/host_if.v'}, {label:'Host wrapper test',path:'sim/tb_tt_hostspi.v'}, {label:'Stress suite',path:'scripts/stress_test.py'}],
  i2c: [{label:'Trace compiler',path:'scripts/trace_to_program.py'}, {label:'Example trace',path:'sim/host_trace_fixture.csv'}, {label:'Verification log',path:'verification.md'}],
  'physical-design': [{label:'Layout explorer guide',path:'docs/layout-explorer.md'}, {label:'Submission write-up',path:'docs/submission.md'}, {label:'Verification log',path:'verification.md'}],
  'programming-reference': [{label:'ISA reference',path:'isa.md'}, {label:'Timer RTL',path:'rtl/timer_coproc.v'}, {label:'Pin matrix RTL',path:'rtl/pin_matrix.v'}, {label:'Host interface RTL',path:'rtl/host_if.v'}],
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
      <div className="section-heading"><div><span className="eyebrow">LEARNING PATHS</span><h2>Start exploring</h2></div><span className="section-count">05 guides</span></div>
      <div className="card-grid">
        {[
          {slug:'learning-path', title:'Catch up on the project', desc:'Study the architecture, follow the development, and rehearse the evidence.', icon:BookOpen, color:'violet', label:'00 / STUDY PLAN'},
          {slug:'discovery', title:'Discover a signal', desc:'Read a Model Record and explore timing, framing and confidence.', icon:Activity, color:'teal', label:'01 / DISCOVERY'},
          {slug:'firmware', title:'Write firmware', desc:'Edit instructions, inspect the binary and load a program onto the board.', icon:Code2, color:'violet', label:'02 / FIRMWARE'},
          {slug:'protocols', title:'Protocol library', desc:'Explore UART, SPI, I²C and I²S walkthroughs.', icon:Activity, color:'teal', label:'03 / PROTOCOLS'},
          {slug:'pcm5102a', title:'Connect a real device', desc:'Follow the PCM5102A I2S walkthrough from wiring to scope evidence.', icon:AudioLines, color:'amber', label:'04 / HARDWARE'},
        ].map(c=><Link className={'guide-card '+c.color} href={href(c.slug)} key={c.slug}>
          <div className="card-top"><span className="card-icon"><c.icon size={23} strokeWidth={1.8}/></span><ArrowRight size={18} className="card-arrow"/></div>
          <span className="card-label">{c.label}</span><h3>{c.title}</h3><p>{c.desc}</p>
        </Link>)}
      </div>
    </section>
    <ArchitecturePanel/>
    <section className="architecture-section">
      <div className="section-heading"><div><span className="eyebrow">PHYSICAL IMPLEMENTATION</span><h2>Explore the routed chip</h2></div>
        <Link className="text-link" href={href('physical-design')}>Evidence guide <ArrowRight size={16}/></Link></div>
      <GdsViewer/>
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
        {current.table && <div className="reference-table"><table><thead><tr>{current.table.headers.map(h=><th key={h} scope="col">{h}</th>)}</tr></thead>
          <tbody>{current.table.rows.map((row,i)=><tr key={i}>{row.map((cell,j)=>j===0?<th key={j} scope="row">{cell}</th>:<td key={j}>{cell}</td>)}</tr>)}</tbody></table></div>}
        {current.note && <div className="callout">{current.note}</div>}
        {slug==='physical-design' && step===0 && <GdsViewer/>}
        {slug==='protocols' && step===0 && <div className="protocol-grid">{protocols.map(p=><Link className="guide-card" href={href(p.slug)} key={p.slug}><h3>{p.title} <ArrowRight size={15}/></h3><p>{p.description}</p></Link>)}</div>}
        {['uart','spi','i2c'].includes(slug) && step===0 && <ProtocolDiagram protocol={slug}/>}
        {slug==='custom-protocol' && step===3 && <TraceLab/>}
        {slug==='discovery' && step===1 && <DiscoveryLab/>}
        {slug==='firmware' && step===1 && <FirmwareLab/>}
        {slug==='pcm5102a' && step===1 && <WiringChecklist/>}
        {slug==='physical-design' && step===1 && <div className="artifact-links">
          <a href="https://github.com/AdakHaddad/progleprot/actions/runs/51602599712" target="_blank" rel="noreferrer">Open passing run 54 <ArrowRight size={15}/></a>
          <a href="https://github.com/AdakHaddad/progleprot/commit/085832a0cb4828379939ea4d8f4ccfdc7263dc80" target="_blank" rel="noreferrer">View submitted revision <ArrowRight size={15}/></a>
        </div>}
        {(slug==='pcm5102a' && step===3) && <figure className="evidence"><img src={(process.env.NODE_ENV==='production'?'/progleprot':'')+'/pcm5102a-scope.png'} alt="Oscilloscope display showing approximately 440 Hz"/><figcaption>Reported PCM5102A LROUT measurement. The display reads 440.096 Hz; the wiring is outside the photo.</figcaption></figure>}
        {(slug==='pcm5102a' && step===4 || slug==='physical-design' && step===2) && <>
          <figure className="evidence"><img src={(process.env.NODE_ENV==='production'?'/progleprot':'')+'/i2s-replay-scope.jpeg'} alt="Oscilloscope showing the generated I2S replay at 440.095 Hz"/><figcaption>Generated replay at PCM5102A LROUT relative to AGND, as reported by the user. The photo shows the scope display.</figcaption></figure>
          <div className="artifact-links"><a href="https://github.com/AdakHaddad/progleprot/blob/main/docs/basys3-discovery.md" target="_blank" rel="noreferrer">Replay guide <ArrowRight size={15}/></a><a href="https://github.com/AdakHaddad/progleprot/blob/main/docs/evidence/basys3-i2s-replay-proof.json" target="_blank" rel="noreferrer">Replay evidence <ArrowRight size={15}/></a></div>
        </>}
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
      <Link className="brand" href="/" onClick={()=>setMenu(false)}><span className="brand-mark"><CircuitBoard size={25}/></span><span><strong>ProgleProt</strong><small>Documentation</small></span></Link>
      <div className="sidebar-divider"/>
      <nav aria-label="Documentation navigation">
        {['Start here','Guides','Protocols','Reference'].map(category=><div className="nav-group" key={category}>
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
