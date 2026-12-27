'use client';
import { useEffect, useState } from 'react';
import { ArrowLeft, ArrowRight, Pause, Play, Presentation, X } from 'lucide-react';
import { guides } from '../lib/guides';
import { SlideVisual, type VisualKind } from './slide-visual';

const slides = [
  { title:'Protocol Discovery + Emulator', text:'A programmable digital protocol engine with an eight-pin discovery path.', slug:'overview' },
  { title:'Architecture', text:'Eight digital inputs feed edge interval measurement, framing and clock inference, producing a 128-bit Model Record. A 16-bit CPU executes firmware compiled from that record.', slug:'architecture' },
  { title:'Discover the signal', text:'Measure timing and infer framing and pin roles. The Model Record exposes confidence and ambiguity when the evidence is insufficient.', slug:'discovery' },
  { title:'Read the Model Record', text:'Eight 16-bit words hold validity, link class, confidence, ambiguity, bit period and pin-role fields — the frozen interface between discovery and firmware.', slug:'architecture' },
  { title:'Program the engine', text:'Compile a Model Record on the host or write a program for the 16-bit CPU. Load it into program RAM and start execution.', slug:'firmware' },
  { title:'Instruction set', text:'LUI and ORI form 16-bit constants. STORE writes a register to a peripheral address plus a signed four-bit offset. Timer 0 begins at 0xF000.', slug:'firmware' },
  { title:'From pins to a DAC', text:'The Basys3 demonstration configures a dedicated I2S transmitter. A PCM5102A produced an approximately 440 Hz analog test tone.', slug:'pcm5102a' },
  { title:'Capture and replay I2S', text:'The Basys3 captured a known I2S fixture. Host software generated replay firmware, and the PCM5102A output measured 440.095 Hz. The tone parameter was supplied to the generator.', slug:'pcm5102a' },
  { title:'Verify the boundaries', text:'Directed tests, stress cases, mutation testing and bounded formal checks complement the hardware demonstration.', slug:'verification' },
  { title:'Tiny Tapeout', text:'Run 54 passed GDS, precheck, gate-level simulation and viewer for the framed I2S RTL. IHP mapped synthesis area was 397,553.45 µm².', slug:'verification' },
  { title:'Limits and roadmap', text:'Physical UART, SPI and I2C peripheral transactions and general automatic discovery-to-firmware compilation remain unverified.', slug:'overview' },
];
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
  const deck=guide ? guide.steps.map(s=>({title:s.title,text:s.body,slug})) : slides;
  const [index,setIndex]=useState(0);
  const [auto,setAuto]=useState(false);
  const [motion,setMotion]=useState(true);
  useEffect(()=>{
    if(!auto) return;
    const timer=window.setTimeout(()=>{
      if(index===deck.length-1) setAuto(false);
      else setIndex(i=>i+1);
    },8000);
    return ()=>window.clearTimeout(timer);
  },[auto,index,deck.length]);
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
    <div className="present-top"><span><Presentation size={18}/> Presentation mode</span><span className="deck-hint">← → · Home · End · Esc</span><button className="button ghost" onClick={close}><X size={16}/> Exit</button></div>
    <div className="presentation-stage" key={index}>
      <div className="slide"><span className="hero-kicker">PROTOCOL EMULATOR / {String(index+1).padStart(2,'0')}</span><h1>{slide.title}</h1><p>{slide.text}</p></div>
      <SlideVisual kind={visualFor(slide.slug,slide.title,index)}/>
    </div>
    <div className="present-bottom"><button className="button ghost" disabled={index===0} onClick={()=>go(index-1)}><ArrowLeft size={16}/> Back</button>
      <div className="presentation-progress"><span>{index+1} / {deck.length}</span><div><i style={{transform:`scaleX(${(index+1)/deck.length})`}}/></div></div>
      <button className="button ghost" aria-pressed={motion} onClick={()=>setMotion(m=>!m)}>{motion?<Pause size={15}/>:<Play size={15}/>} {motion?'Pause motion':'Resume motion'}</button>
      <button className="button ghost" aria-pressed={auto} onClick={()=>setAuto(a=>!a)}>{auto?<Pause size={15}/>:<Play size={15}/>} {auto?'Stop auto':'Auto advance'}</button>
      <button className="button ghost" disabled={index===deck.length-1} onClick={()=>go(index+1)}>Next <ArrowRight size={16}/></button>
    </div>
  </div>;
}
