export type Step = { title: string; body: string; code?: string; note?: string; table?: { headers: string[]; rows: string[][] } };
export type Guide = { slug: string; title: string; category: string; description: string; steps: Step[] };
export const guides: Guide[] = [
  {
    slug: 'architecture', title: 'Architecture', category: 'Reference',
    description: 'Follow the path from digital inputs to a Model Record and executable firmware.',
    steps: [
      { title: 'Observe the pins', body: 'The discovery engine samples eight digital inputs. Edge intervals feed timing histograms, while framing and clock inference estimate the structure of the signals. Ambiguity is exposed when the evidence is insufficient.' },
      { title: 'Read the Model Record', body: 'The frozen interface contains eight 16-bit words. Word 0 holds validity, link class, confidence and ambiguity flags. Word 1 holds the bit period in clock cycles. Other words describe framing and pin roles.', code: 'MR[0..7]\n9f00 0064 0000 0070 0800 0110 0000 0300' },
      { title: 'Configure and execute', body: 'The host-side model_to_config.py compiler emits 16-bit CPU instructions that configure the timer and pin matrix. The host loads the program into program RAM and starts execution. Automatic compilation on the chip is not implemented.' },
      { title: 'Map the package pins', body: 'The Tiny Tapeout wrapper separates dedicated inputs and outputs from the SPI host interface. The output bus is masked by the pin direction setting. Check the wrapper before connecting a peripheral.', table: {headers:['Pins','Role'],rows:[['ui[7:0]','Discovery and protocol inputs'],['uo[7:0]','Protocol outputs, masked by direction'],['uio[0:2]','SPI SCK, MOSI and active-low CS'],['uio[3]','SPI MISO'],['uio[4:6]','CPU running, CPU error, discovery valid'],['uio[7]','Reserved input']] } },
      { title: 'Understand the timing path', body: 'The timing coprocessor has eight channels. A 24-bit phase accumulator generates NCO clocks. At a 50 MHz system clock, frequency equals tuning word × 50 MHz / 2²⁴. Clock coherence matters for framed protocols. The I2S demonstration divides BCK to produce LRCK.' },

    ],
  },
  {
    slug: 'discovery', title: 'Discovery guide', category: 'Guides',
    description: 'Inspect a signal model, interpret its confidence and compile a configuration.',
    steps: [
      { title: 'Start with a known signal', body: 'Connect compatible digital signals to the discovery inputs and share ground. Confirm voltage levels first. For a reproducible starting point, use the synthetic UART trace in the repository.', code: 'make demo' },
      { title: 'Inspect the record', body: 'Read the eight words from the debug interface or use the demo output. Check valid and unknown before interpreting the model. The interactive example below lets you explore the timing calculation.' },
      { title: 'Compile on the host', body: 'Use the demo fixture or replace the eight hexadecimal words with a measured record. Check warnings and pin assignments before loading the program.', code: 'python3 scripts/model_to_config.py --demo-uart --transaction \\\n  --program-bin-out /tmp/model.bin', note: 'The demo is a synthetic record. A generated GPIO transaction needs distinct request and acknowledgement pins.' },
      { title: 'Capture and replay the I2S fixture', body: 'On the Basys3, connect JA1 to JB1, JA2 to JB2 and JA3 to JB3 while driving the PCM5102A. The board capture records LRCK and DIN on BCK edges. The host checks the known 16-bit I2S fixture and generates a replay program. The 440 Hz tone is supplied to the generator.', code: 'python3 scripts/i2s_discover_replay.py --port /dev/ttyUSB1 --raw-out /tmp/capture.json --tone-hz 440 --program-bin-out /tmp/replay.bin\npython3 scripts/uart_load_firmware.py --port /dev/ttyUSB1 --firmware /tmp/replay.bin', note: 'This experiment uses a board-only capture buffer and host software. It does not establish general automatic protocol synthesis.' },
      { title: 'Resolve ambiguous evidence', body: 'A valid record means a measurement pass completed. Unknown and ambiguity flags indicate insufficient evidence or tied hypotheses. Capture more representative traffic, check clock and data wiring, and compare the new record before choosing a configuration.', table:{headers:['Flag bit','Meaning'],rows:[['0','Bit-period ambiguity'],['1','Frame-format ambiguity'],['2','Clock-edge ambiguity'],['3','Pin-role ambiguity'],['4','Bit-order ambiguity'],['5','Encoding ambiguity'],['6','CRC ambiguity'],['7','Counter overflow']]} },
      { title: 'Inspect the generated program', body: 'Use the emitted hex words or binary to inspect the program before loading. The compiler rejects invalid or unknown records and reports unresolved ambiguity. A generated configuration alone does not implement every transaction of an arbitrary device.', code: 'python3 scripts/model_to_config.py --demo-uart --program-mem-out /tmp/model.mem' },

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
      { title: 'Check register writes', body: 'Timer 0 begins at 0xF000 and each subsequent timer begins 0x10 addresses later. The pin matrix begins at 0xF100. Write direction bits and source selectors deliberately before expecting a signal on an output.', table:{headers:['Address','Purpose'],rows:[['0xF000','Timer 0 tuning low byte'],['0xF001','Timer 0 tuning high 16 bits'],['0xF005','Timer 0 mode'],['0xF100','Set pin direction bits'],['0xF101–0xF102','Pin source selectors'],['0xF104','CPU output bits'],['0xF105','Read pin inputs'],['0xF106','Clear direction bits']]} },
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
      { title: 'Review the generated replay', body: 'The original and replay captures matched the known 16-bit I2S fixture. BCK measured approximately 1.536 MHz and LRCK approximately 48 kHz. The user confirmed probing LROUT relative to AGND after loading the generated replay. The scope displayed 440.095 Hz.', note: 'The tone was supplied to the host generator. The photo shows the scope display, and the wiring was confirmed separately.' },
    ],
  },
  {
    slug: 'physical-design', title: 'Physical design & artifacts', category: 'Reference',
    description: 'Inspect the routed layout, hardware evidence and exact flow results.',
    steps: [
      { title: 'Inspect the routed layout', body: 'The image is an earlier routed IHP layout snapshot. Zoom in to inspect the geometry, drag to pan, or use the arrow keys while the viewer is focused. The image is a raster render, so it cannot identify individual nets or replace the GDS database.' },
      { title: 'Read the flow results', body: 'Run 54 on commit 085832a passed GDS, precheck, gate-level simulation and viewer for the framed I2S RTL. The mapped synthesis area and placement utilization describe different flow stages.', table:{headers:['Measurement','Run 54'],rows:[['Mapped synthesis area','397,553.45 µm²'],['Global placement cell area','505,288.96 µm²'],['Global placement utilization','34.881%'],['Target','IHP CMOS5L · 8 × 4 tiles · 50 MHz']]} },
      { title: 'Review hardware evidence', body: 'The Basys3 experiment captured a known I2S fixture, generated firmware on the host and replayed it through the dedicated transmitter. The user confirmed LROUT relative to AGND and the scope displayed 440.095 Hz. This FPGA experiment is separate from the routed ASIC.' },
      { title: 'Open the source artifacts', body: 'Use the passing Actions run to inspect the GDS, precheck and gate-level jobs. The chip viewer link opens the latest published OAS model when Pages has deployed it. Keep the run and commit paired when citing evidence.', code:'git show 085832a:info.yaml' },
    ],
  },
  {
    slug: 'programming-reference', title: 'Programming reference', category: 'Reference',
    description: 'Look up instruction formats, peripheral registers and the host loading sequence.',
    steps: [
      { title: 'Instruction formats', body: 'Instructions are 16 bits. The repository assembler emits big-endian words. LUI followed by ORI constructs a 16-bit value. LOAD and STORE address memory-mapped peripherals with a signed four-bit offset.', table:{headers:['Instruction','Encoding'],rows:[['LUI rd, imm8','0x9 · rd · imm8'],['ORI rd, imm8','0x3 · rd · imm8'],['ADDI rd, imm8','0x8 · rd · imm8'],['LOAD rd, base, off4','0x1 · rd · base · off4'],['STORE base, src, off4','0x2 · base · src · off4'],['HALT','0xFFFF']]} },
      { title: 'Timer register map', body: 'Each timer occupies a 0x10-address range starting at 0xF000. Timer 0 uses the offsets below. NCO clock mode is 0x3; the dedicated I2S proof uses modes 0x8 and 0x9 for its framed data and divided LRCK.', table:{headers:['Offset','Register'],rows:[['0','Tuning low 8 bits'],['1','Tuning high 16 bits'],['2','Counter'],['3','Capture'],['4','Compare'],['5','Mode'],['6','Event enable'],['7','Event status']]} },
      { title: 'Pin matrix', body: 'The pin matrix starts at 0xF100. Each source selector uses four bits. Source 0 selects CPU output, 1–8 select timer outputs. Set direction with REG_DIR and clear bits with REG_DIR_CLR.', table:{headers:['Offset','Register'],rows:[['0','Set direction bits'],['1–2','Source selectors, pins 0–3 and 4–7'],['3','Pull configuration'],['4','CPU output bits'],['5','Input bits'],['6','Clear direction bits']]} },
      { title: 'Load through the SPI host', body: 'The Tiny Tapeout host interface accepts 64-bit, MSB-first SPI Mode 0 frames. Data occupies bits 63:32, address bits 31:16, command bits 15:8 and padding bits 7:0. WRITE stores the low 16-bit word at the address and the high word at the next address. RUN uses the address field as program length.', code:'[ data:32 ][ address:16 ][ command:8 ][ pad:8 ]', note:'The physical Tiny Tapeout SPI loader is not included as a production utility. The repository test/test.py demonstrates framing in simulation. The Basys3 USB-UART loader uses a different protocol.' },
      { title: 'Build a known example', body: 'Start with the checked-in PCM5102A source. Assemble it, run the example regression, then load it using the Basys3 walkthrough. The browser scratchpad supports only a subset of the assembler.', code:'python3 scripts/asm.py firmware/pcm5102_i2s.s -o /tmp/i2s.bin\nmake pcm5102_i2s_test' },
    ],
  },
  {
    slug: 'verification', title: 'Verification', category: 'Reference',
    description: 'Explore reproducible tests, evidence and the boundaries of the current proof.',
    steps: [
      { title: 'Run the simulations', body: 'Run the directed discovery and configuration checks with Icarus Verilog installed. The stress suite exercises multiple formats and ambiguous cases.', code: 'make demo\nmake disc\nmake stress\nmake emu_config_test\nmake pcm5102_i2s_test' },
      { title: 'Check independent evidence', body: 'Hardcaml tests compare generated logic against reference behavior. Mutation tests introduce faults to check whether tests detect them. Bounded formal checks cover histogram and pin-matrix properties.', code: 'make hc_test\nmake nco_test\nmake mutate\nmake formal' },
      { title: 'Review the limits', body: 'The Tiny Tapeout flow checks GDS and precheck, with a gate-level simulation. The Basys3 demonstration verifies GPIO loopback and a PCM5102A output. The host-assisted I2S fixture replay is verified on Basys3. Physical UART, SPI and I2C peripheral transactions and general automatic discovery-to-firmware compilation remain unverified.' },
    ],
  },
];
export const repo = 'https://github.com/AdakHaddad/progleprot';
