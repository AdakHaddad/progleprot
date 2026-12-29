'use client';
import { useEffect, useState } from 'react';
import { ArrowLeft, ArrowRight, NotebookText, Pause, Play, Presentation, X } from 'lucide-react';
import { guides } from '../lib/guides';
import { projectDeck } from '../lib/project-deck';
import excerpts from '../lib/rtl-excerpts.json';
import { SlideVisual, type VisualKind } from './slide-visual';

function visualFor(slug:string, title:string, index:number):VisualKind {
  const t=title.toLowerCase();
  if(t.includes('hardware evidence') || t.includes('generated replay') || t.includes('capture and replay i2s')) return 'scope';
  if(t.includes('routed') || t.includes('tapeout') || t.includes('physical') || slug==='physical-design') return 'physical';
  if(t.includes('record') || t.includes('fields')) return 'record';
  if(t.includes('timing') || t.includes('signal') || t.includes('discover')) return 'timing';
  if(t.includes('i2s') || t.includes('dac') || slug==='pcm5102a') return 'i2s';
  if(t.includes('verify') || t.includes('verification') || slug==='verification') return 'verify';
  if(t.includes('instruction') || t.includes('firmware') || t.includes('program') || slug==='firmware' || slug==='programming-reference') return 'code';
  if(slug==='discovery' && index===1) return 'record';
  return 'flow';
}
export function Presenter({slug, close}:{slug:string;close:()=>void}) {
  const guide=guides.find(g=>g.slug===slug);
  const [mode,setMode]=useState<'project'|'code'>('project');
  const codeMode=!guide && mode==='code';
  const deck=guide ? guide.steps.map(s=>({title:s.title,text:s.body,slug}))
    : codeMode ? excerpts.map(s=>({title:s.title,text:s.text,slug:'overview'}))
    : projectDeck.map(s=>({...s,slug:'overview'}));
  const [index,setIndex]=useState(0);
  const [auto,setAuto]=useState(false);
  const [motion,setMotion]=useState(true);
  const [notes,setNotes]=useState(!guide);
  useEffect(()=>{
    if(!auto) return;
    const timer=window.setTimeout(()=>{
      if(index===deck.length-1) setAuto(false);
      else setIndex(i=>i+1);
    },codeMode ? 30000 : 8000);
    return ()=>window.clearTimeout(timer);
  },[auto,index,deck.length,codeMode]);
  useEffect(()=>{
    function key(e:KeyboardEvent) {
      if(e.key==='Escape') close();
      if(['ArrowRight','ArrowLeft','Home','End'].includes(e.key)) {
        e.preventDefault();setAuto(false);
        if(e.key==='ArrowRight') setIndex(i=>Math.min(i+1,deck.length-1));
        if(e.key==='ArrowLeft') setIndex(i=>Math.max(i-1,0));
        if(e.key==='Home') setIndex(0);
        if(e.key==='End') setIndex(deck.length-1);
      }
    }
    window.addEventListener('keydown',key);return()=>window.removeEventListener('keydown',key);
  },[close,deck.length]);
  function go(i:number) {setAuto(false);setIndex(Math.min(deck.length-1,Math.max(0,i)));}
  const slide=deck[index];
  return <div className="presenter" role="dialog" aria-modal="true" aria-label="Presentation mode" data-motion={motion?'on':'off'}>
    <div className="present-top"><span><Presentation size={18}/> Presentation mode</span>
      {!guide && <div className="deck-switch" aria-label="Presentation deck">
        <button aria-pressed={!codeMode} onClick={()=>{setMode('project');setIndex(0);setAuto(false);}}>Project overview</button>
        <button aria-pressed={codeMode} onClick={()=>{setMode('code');setIndex(0);setAuto(false);}}>Code walkthrough</button>
      </div>}
      <span className="deck-hint">← → · Home · End · Esc</span><button className="button ghost" onClick={close}><X size={16}/> Exit</button></div>
    <div className="presentation-stage" key={index}>
      <div className="slide"><span className="hero-kicker">{codeMode ? 'RTL CODE WALKTHROUGH' : 'PROJECT OVERVIEW'} / {String(index+1).padStart(2,'0')}</span><h1>{slide.title}</h1><p>{slide.text}</p>
        {!guide && !codeMode && projectDeck[index].visual==='physical' && <a className="button ghost" href={(process.env.NODE_ENV==='production'?'/progleprot':'')+'/guide/physical-design/'} target="_blank" rel="noreferrer">Explore metal &amp; via layers ↗</a>}
      </div>
      {codeMode ? <div className="source-excerpt">
        <div className="source-excerpt-head"><span>{excerpts[index].path}:{excerpts[index].start}–{excerpts[index].end}</span>
          <a href={'https://github.com/AdakHaddad/progleprot/blob/main/'+excerpts[index].path+'#L'+excerpts[index].start+'-L'+excerpts[index].end} target="_blank" rel="noreferrer">Open source ↗</a></div>
        <pre><code>{excerpts[index].code.split('\n').map((line,i)=><span className="source-line" key={i}><span className="line-number" aria-hidden="true">{excerpts[index].start+i}</span>{line || ' '}</span>)}</code></pre>
      </div> : <SlideVisual kind={!guide ? projectDeck[index].visual : visualFor(slide.slug,slide.title,index)}/>}
    </div>
    {!guide && notes && <aside className="speaker-notes" aria-label={codeMode?'Code walkthrough speaker notes':'Project speaker notes'}>
      <span className="eyebrow"><NotebookText size={15}/> {codeMode?'CODE EXPLANATION · advance when ready':'SPEAKER NOTES · visible on this screen'}</span>
      <p>{codeMode ? excerpts[index].notes : projectDeck[index].notes}</p>
      {codeMode && <p className="discussion-question"><strong>Discussion question</strong> · {excerpts[index].question}</p>}
    </aside>}
    <div className="present-bottom"><button className="button ghost" disabled={index===0} onClick={()=>go(index-1)}><ArrowLeft size={16}/> Back</button>
      <div className="presentation-progress"><span>{index+1} / {deck.length}</span><div><i style={{transform:`scaleX(${(index+1)/deck.length})`}}/></div></div>
      {!guide && <button className="button ghost" aria-pressed={notes} onClick={()=>setNotes(n=>!n)}><NotebookText size={15}/> {notes?'Hide notes':'Speaker notes'}</button>}
      <button className="button ghost" aria-pressed={motion} onClick={()=>setMotion(m=>!m)}>{motion?<Pause size={15}/>:<Play size={15}/>} {motion?'Pause motion':'Resume motion'}</button>
      <button className="button ghost" aria-pressed={auto} onClick={()=>setAuto(a=>!a)}>{auto?<Pause size={15}/>:<Play size={15}/>} {auto?'Stop auto':'Auto advance'}</button>
      <button className="button ghost" disabled={index===deck.length-1} onClick={()=>go(index+1)}>Next <ArrowRight size={16}/></button>
    </div>
  </div>;
}
