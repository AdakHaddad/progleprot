'use client';
export type VisualKind = 'flow'|'timing'|'record'|'code'|'i2s'|'physical'|'scope'|'verify';
export const assetBase = process.env.NODE_ENV === 'production' ? '/progleprot' : '';

export function SlideVisual({kind}:{kind:VisualKind}) {
  if(kind==='scope') return <figure className="slide-art slide-photo"><img src={assetBase+'/i2s-replay-scope.jpeg'} alt="Oscilloscope display reading approximately 440 Hz"/><figcaption>Generated replay · reported PCM5102A LROUT measurement</figcaption></figure>;
  if(kind==='physical') return <figure className="slide-art slide-photo"><img src={assetBase+'/gds_render.png'} alt="Earlier routed IHP GDS render"/><figcaption>Earlier routed GDS snapshot</figcaption></figure>;
  if(kind==='code') return <div className="slide-art slide-code" aria-label="Example instructions loading a timer address">
    <div className="visual-caption">CPU / INSTRUCTION TRACE</div>
    {['LUI R1, 0xF0','ORI R1, 0x00','LUI R2, 0x00','ORI R2, 0x03','STORE R1, R2, 5','HALT'].map((line,i)=><div className="trace-line" key={line} style={{animationDelay:`${i*.45}s`}}><span>{String(i).padStart(2,'0')}</span>{line}</div>)}
  </div>;
  if(kind==='record') return <div className="slide-art record-visual">
    <div className="visual-caption">MODEL RECORD / 128 BITS</div>
    {['Status + flags','Bit period','Jitter + gap','Frame format','Pin roles','Active pins','Optional fields','Evidence'].map((label,i)=><div className="record-row" key={label} style={{animationDelay:`${i*.3}s`}}><span>W{i}</span><strong>{label}</strong><small>16 bits</small></div>)}
  </div>;
  if(kind==='timing'||kind==='i2s') return <div className="slide-art timing-visual">
    <div className="visual-caption">{kind==='i2s'?'I2S / SIGNAL RELATIONSHIP':'SIGNAL / TIMING EXAMPLE'}</div>
    <svg viewBox="0 0 420 205" role="img" aria-label={kind==='i2s'?'Illustrative BCK, LRCK and serial data signals':'Illustrative digital signal with measured bit periods'}>
      <g stroke="#416079" strokeWidth="1" opacity=".65">{Array.from({length:15},(_,i)=><path key={i} d={`M${56+i*25} 10 V190`}/>)}</g>
      {kind==='i2s'? <>
        <g className="visual-label"><text x="4" y="44">BCK</text><text x="4" y="104">LRCK</text><text x="4" y="164">DIN</text></g>
        <path className="signal-line" d="M56 48 H68 V22 H81 V48 H93 V22 H106 V48 H118 V22 H131 V48 H143 V22 H156 V48 H168 V22 H181 V48 H193 V22 H206 V48 H218 V22 H231 V48 H243 V22 H256 V48 H268 V22 H281 V48 H293 V22 H306 V48 H318 V22 H331 V48 H343 V22 H356 V48 H368 V22 H381 V48 H410"/>
        <path className="signal-line secondary" d="M56 108 H220 V80 H410"/>
        <path className="signal-line amber-line" d="M56 168 H94 V140 H143 V168 H195 V140 H246 V168 H295 V140 H345 V168 H410"/>
      </>:<>
        <g className="visual-label"><text x="4" y="70">PIN</text><text x="4" y="145">Δt</text></g>
        <path className="signal-line" d="M56 82 H96 V40 H156 V82 H216 V40 H276 V82 H336 V40 H396 V82 H410"/>
        <path d="M96 110 V142 M156 110 V142 M96 130 H156 M216 110 V142 M276 110 V142 M216 130 H276" stroke="#88e2cb" strokeWidth="1.5" fill="none"/>
        <g className="visual-label"><text x="103" y="161">T bit</text><text x="223" y="161">T bit</text></g>
      </>}
      <path className="scan-line" d="M56 10 V190"/>
    </svg>
    <p>{kind==='i2s'?'Illustrative timing, not a captured waveform.':'Edge intervals estimate the bit period.'}</p>
  </div>;
  if(kind==='verify') return <div className="slide-art record-visual">
    <div className="visual-caption">VERIFICATION / EVIDENCE</div>
    {['Directed RTL tests','Stress and mutation','Bounded formal checks','Hardware measurement'].map((label,i)=><div className="record-row" key={label} style={{animationDelay:`${i*.5}s`}}><span>0{i+1}</span><strong>{label}</strong><small>✓</small></div>)}
  </div>;
  return <div className="slide-art flow-visual">
    <div className="visual-caption">SYSTEM / SIGNAL FLOW</div>
    <svg viewBox="0 0 420 230" role="img" aria-label="Discovery creates a model record, the host compiles firmware, and the CPU executes it">
      <path className="flow-line" d="M105 75 H162 M258 75 H315 M363 105 V158 H210"/>
      {[[8,45,97,'Discovery'],[162,45,96,'Model'],[315,45,97,'Compiler'],[115,158,95,'CPU']].map(([x,y,w,label],i)=><g key={String(label)} className="flow-node" style={{animationDelay:`${i*.6}s`}}>
        <rect x={Number(x)} y={Number(y)} width={Number(w)} height="60" rx="10"/><text x={Number(x)+Number(w)/2} y={Number(y)+35} textAnchor="middle">{label}</text>
      </g>)}
      <text className="visual-label" x="268" y="182">Firmware</text>
    </svg>
  </div>;
}
