export type Step = { title: string; body: string; code?: string; note?: string };
export type Guide = { slug: string; title: string; category: string; description: string; steps: Step[] };
export const guides: Guide[] = [
  {
    slug: 'architecture', title: 'Architecture', category: 'Reference',
    description: 'Follow the path from digital inputs to a Model Record and executable firmware.',
    steps: [
      { title: 'Observe the pins', body: 'The discovery engine samples eight digital inputs. Edge intervals feed timing histograms, while framing and clock inference estimate the structure of the signals. Ambiguity is exposed when the evidence is insufficient.' },
      { title: 'Read the Model Record', body: 'The frozen interface contains eight 16-bit words. Word 0 holds validity, link class, confidence and ambiguity flags. Word 1 holds the bit period in clock cycles. Other words describe framing and pin roles.', code: 'MR[0..7]\n9f00 0064 0000 0070 0800 0110 0000 0300' },
      { title: 'Configure and execute', body: 'The host-side model_to_config.py compiler emits 16-bit CPU instructions that configure the timer and pin matrix. The host loads the program into program RAM and starts execution. Automatic compilation on the chip is not implemented.' },
    ],
  },
  {
    slug: 'discovery', title: 'Discovery guide', category: 'Guides',
    description: 'Inspect a signal model, interpret its confidence and compile a configuration.',
    steps: [
      { title: 'Start with a known signal', body: 'Connect compatible digital signals to the discovery inputs and share ground. Confirm voltage levels first. For a reproducible starting point, use the synthetic UART trace in the repository.', code: 'make demo' },
      { title: 'Inspect the record', body: 'Read the eight words from the debug interface or use the demo output. Check valid and unknown before interpreting the model. The interactive example below lets you explore the timing calculation.' },
      { title: 'Compile on the host', body: 'Use the demo fixture or replace the eight hexadecimal words with a measured record. Check warnings and pin assignments before loading the program.', code: 'python3 scripts/model_to_config.py --demo-uart --transaction \\\n  --program-bin-out /tmp/model.bin', note: 'The demo is a synthetic record. A generated GPIO transaction needs distinct request and acknowledgement pins.' },
    ],
  },
  {
    slug: 'firmware', title: 'Write firmware', category: 'Guides',
    description: 'Edit a small program, inspect its instruction words and load it onto the board.',
    steps: [
      { title: 'Choose a starting program', body: 'The PCM5102A example configures the timer modes and pin routes, then halts the CPU while the configured hardware continues running. Copy the example before editing.', code: 'cp firmware/pcm5102_i2s.s /tmp/my_i2s.s' },
      { title: 'Understand the instructions', body: 'LUI and ORI form a 16-bit constant. STORE writes a register to a peripheral address plus a signed four-bit offset. Timer 0 begins at 0xF000. Check the ISA and register map before changing values.', code: 'LUI R1, 0xF0\nORI R1, 0x00\nLUI R2, 0x00\nORI R2, 0x40\nSTORE R1, R2, 0' },
      { title: 'Assemble and verify', body: 'Assemble the edited source into big-endian 16-bit words. The example regression checks the checked-in source against the generator and decodes the resulting I2S stream.', code: 'python3 scripts/asm.py /tmp/my_i2s.s -o /tmp/my_i2s.bin\nmake pcm5102_i2s_test', note: 'The regression tests the checked-in example. Recheck your modified binary and timing separately.' },
      { title: 'Load on Basys3', body: 'Program the Basys3 bitstream first, then use the USB-UART loader. Replace the serial port with the one on your machine. The loader writes words and sends START.', code: 'python3 scripts/uart_load_firmware.py --port /dev/ttyUSB1 \\\n  --firmware /tmp/my_i2s.bin' },
    ],
  },
  {
    slug: 'pcm5102a', title: 'PCM5102A walkthrough', category: 'Guides',
    description: 'Reproduce the real hardware I2S demonstration, from wiring to scope readings.',
    steps: [
      { title: 'Prepare the board', body: 'Use a Basys3, a PCM5102A breakout, jumper wires and an oscilloscope. Build and program the FPGA using fpga/basys3/build_vivado.tcl. Check the breakout supply rating before connecting power. Power off before wiring.' },
      { title: 'Connect the signals', body: 'Remove any JA1–JA2 loopback jumper. Connect JA1 to BCK, JA2 to LCK/LRCK, JA3 to DIN and GND to GND. Connect the specified supply only after checking the breakout documentation. Check FMT, SCK and XSMT straps if exposed.', note: 'Use a common ground and compatible 3.3 V logic. Avoid shorting adjacent supply and ground pins.' },
      { title: 'Generate and load', body: 'Generate the verified 50-word image. After programming the FPGA, load it over USB-UART. Adjust the serial port to match your system.', code: 'python3 scripts/pcm5102_i2s.py --program-bin-out /tmp/i2s.bin\npython3 scripts/uart_load_firmware.py --port /dev/ttyUSB1 \\\n  --firmware /tmp/i2s.bin' },
      { title: 'Measure the output', body: 'Expect BCK near 1.536 MHz and LRCK near 48 kHz. Probe LROUT relative to AGND with a high-impedance scope input. The demonstrated square-wave test pattern produced approximately 440 Hz. DIN carries framed samples from a dedicated firmware-configured I2S transmitter.', note: 'The scope measurement is a hardware observation. It does not establish arbitrary protocol support.' },
    ],
  },
  {
    slug: 'verification', title: 'Verification', category: 'Reference',
    description: 'Explore reproducible tests, evidence and the boundaries of the current proof.',
    steps: [
      { title: 'Run the simulations', body: 'Run the directed discovery and configuration checks with Icarus Verilog installed. The stress suite exercises multiple formats and ambiguous cases.', code: 'make demo\nmake disc\nmake stress\nmake emu_config_test\nmake pcm5102_i2s_test' },
      { title: 'Check independent evidence', body: 'Hardcaml tests compare generated logic against reference behavior. Mutation tests introduce faults to check whether tests detect them. Bounded formal checks cover histogram and pin-matrix properties.', code: 'make hc_test\nmake nco_test\nmake mutate\nmake formal' },
      { title: 'Review the limits', body: 'The Tiny Tapeout flow checks GDS and precheck, with a gate-level simulation. The Basys3 demonstration verifies GPIO loopback and a PCM5102A output. Physical UART, SPI and I2C peripheral transactions and automatic discovery-to-firmware compilation remain unverified.' },
    ],
  },
];
export const repo = 'https://github.com/AdakHaddad/progleprot';
