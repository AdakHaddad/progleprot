'use client';

function wave(values: number[], y: number, width: number) {
  let path = 'M 65 ' + (y + (values[0] ? 0 : 22));
  values.forEach((v, i) => {
    const x = 65 + i * width;
    path += ' H ' + x + ' V ' + (y + (v ? 0 : 22));
  });
  return path + ' H ' + (65 + values.length * width);
}

export function ProtocolDiagram({protocol}:{protocol:string}) {
  const rows = protocol === 'uart'
    ? [{label:'TX', values:[0,1,0,1,0,1,0,1,0,1], y:35, width:31}]
    : protocol === 'spi'
    ? [{label:'CS', values:[0,0,0,0,0,0,0,0],y:25,width:38},
       {label:'SCK', values:[0,1,0,1,0,1,0,1],y:70,width:38},
       {label:'MOSI', values:[1,1,0,0,1,1,0,0],y:115,width:38}]
    : [{label:'SCL',values:[1,1,0,1,0,1,0,1,1],y:25,width:32},
       {label:'SDA',values:[1,0,0,0,1,1,0,0,1],y:80,width:32}];
  return <figure className="protocol-diagram">
    <svg viewBox="0 0 410 165" role="img" aria-label={protocol.toUpperCase() + ' illustrative signal timing'}>
      {rows.map(row=><g key={row.label}><text x="5" y={row.y+16}>{row.label}</text><path d={wave(row.values,row.y,row.width)}/></g>)}
      {protocol==='uart' && <g className="diagram-labels"><text x="65" y="85">Start</text><text x="127" y="85">Data bits</text><text x="345" y="85">Stop</text></g>}
    </svg>
    <figcaption>Illustrative {protocol === 'spi' ? 'SPI mode 0 excerpt' : protocol === 'i2c' ? 'I²C START and data excerpt' : 'UART 8N1, 0x55 frame'} · not a hardware capture</figcaption>
  </figure>;
}
