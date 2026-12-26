export function ChipArt() {
  return <svg className="chip-art" viewBox="0 0 520 310" role="img" aria-label="Diagram of a programmable chip connected to digital signals">
    <defs>
      <linearGradient id="chipfill" x1="0" y1="0" x2="1" y2="1"><stop stopColor="#254b65"/><stop offset="1" stopColor="#102237"/></linearGradient>
      <linearGradient id="edge" x1="0" y1="0" x2="1" y2="1"><stop stopColor="#85f5e0"/><stop offset="1" stopColor="#4a84be"/></linearGradient>
      <radialGradient id="halo"><stop stopColor="#36c6b0" stopOpacity=".24"/><stop offset="1" stopColor="#36c6b0" stopOpacity="0"/></radialGradient>
      <pattern id="dots" width="18" height="18" patternUnits="userSpaceOnUse"><circle cx="2" cy="2" r="1" fill="#94b7c9" opacity=".25"/></pattern>
    </defs>
    <rect width="520" height="310" fill="url(#dots)"/>
    <ellipse cx="280" cy="154" rx="220" ry="150" fill="url(#halo)"/>
    <g fill="none" stroke="#5ba9b8" strokeWidth="1.5" opacity=".65">
      <path d="M0 84 H74 L99 109 H173"/><path d="M0 112 H55 L83 140 H168"/>
      <path d="M0 185 H68 L98 155 H167"/><path d="M8 227 H91 L123 195 H177"/>
      <path d="M349 99 H404 L433 70 H520"/><path d="M360 132 H434 L460 106 H520"/>
      <path d="M358 174 H416 L451 209 H520"/><path d="M347 205 H389 L430 246 H510"/>
    </g>
    <g fill="#82e9d5">{[[74,84],[55,112],[68,185],[91,227],[404,99],[434,132],[416,174],[389,205]].map(([x,y])=><circle key={x} cx={x} cy={y} r="3"/>)}</g>
    <g transform="translate(260 154) rotate(-12)">
      <rect x="-99" y="-91" width="204" height="190" rx="20" fill="#071522" opacity=".8" transform="translate(5 8)"/>
      {Array.from({length:8},(_,i)=> <g key={i} fill="#6fa4b6" stroke="#92c6cb" strokeWidth=".5">
        <rect x={-75+i*21} y="-108" width="10" height="23" rx="2"/><rect x={-75+i*21} y="85" width="10" height="23" rx="2"/>
        <rect x="-116" y={-71+i*20} width="24" height="9" rx="2"/><rect x="92" y={-71+i*20} width="24" height="9" rx="2"/>
      </g>)}
      <rect x="-98" y="-91" width="196" height="182" rx="17" fill="url(#chipfill)" stroke="url(#edge)" strokeWidth="2.2"/>
      <rect x="-80" y="-73" width="160" height="146" rx="9" fill="#122c3e" stroke="#4e8194"/>
      <g stroke="#67d6c4" fill="none" strokeWidth="1.8" opacity=".8">
        <path d="M-72 -45 H-48 L-33 -30 H-18 M-72 42 H-51 L-32 23 H-17 M18 -31 H39 L54 -48 H72 M18 30 H39 L56 47 H72"/>
        <path d="M-47 0 H-31 M31 0 H52 M0 -55 V-33 M0 33 V55"/>
      </g>
      <rect x="-32" y="-32" width="64" height="64" rx="9" fill="#1d5360" stroke="#8ce8d6" strokeWidth="1.5"/>
      <path d="M-22 5 H-15 V-10 H-5 V12 H5 V-12 H15 V3 H23" fill="none" stroke="#a8ffe8" strokeWidth="2.6" strokeLinejoin="round"/>
      <circle cx="-84" cy="-78" r="3" fill="#a4efdf"/>
    </g>
    <g fill="#88b8c6" fontFamily="monospace" fontSize="9" letterSpacing="1"><text x="12" y="72">INPUTS</text><text x="443" y="58">OUTPUTS</text><text x="203" y="295">FIG. 01 / CHIP CORE</text></g>
  </svg>;
}
