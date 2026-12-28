import type { VisualKind } from '../components/slide-visual';

export type ProjectSlide = {
  title: string;
  text: string;
  notes: string;
  visual: VisualKind;
};

export const projectDeck: ProjectSlide[] = [
  {
    title: 'ProgleProt',
    text: 'A programmable protocol discovery and emulation chip.',
    notes: 'Hi, I’m presenting ProgleProt. The idea is to observe digital signals, describe their timing and pin roles, and configure a programmable engine to interact with them. I’ll show the architecture and the evidence we have so far.',
    visual: 'flow',
  },
  {
    title: 'The problem',
    text: 'Digital devices use different clocks, framing rules and pin assignments.',
    notes: 'When a device exposes several digital signals, the first questions are which line is the clock, where a frame begins, and what timing it uses. A fixed protocol controller needs those details in advance. We wanted a reusable way to measure and configure them.',
    visual: 'timing',
  },
  {
    title: 'Observe eight inputs',
    text: 'The discovery engine measures transitions and estimates framing, clock and pin roles.',
    notes: 'The chip samples up to eight digital inputs. Edge intervals feed timing measurements, while the inference blocks estimate roles and framing. These are hypotheses. Quiet signals or identical patterns can leave the result ambiguous.',
    visual: 'timing',
  },
  {
    title: 'The Model Record',
    text: 'Eight 16-bit words describe timing, roles, confidence and ambiguity.',
    notes: 'The discovery engine exposes a 128-bit Model Record. Word zero carries status and confidence, word one carries the measured period, and other words describe framing and pin roles. We check the flags and compare against observed traffic before using the record.',
    visual: 'record',
  },
  {
    title: 'From record to program',
    text: 'Host software converts a reviewed record into configuration firmware.',
    notes: 'The host runs the Python compiler and loads instructions through the chip’s SPI host interface. The chip does not compile the record itself. The current compiler emits timer and pin configuration; a complete device interaction may require additional firmware.',
    visual: 'flow',
  },
  {
    title: 'Inside the emulator',
    text: 'A 16-bit CPU configures timing channels and the pin matrix.',
    notes: 'The CPU executes the loaded program. Memory-mapped registers control the timing coprocessor and pin matrix. In our integrated simulation, generated firmware drives a GPIO request, samples the acknowledgement and completes the transaction.',
    visual: 'code',
  },
  {
    title: 'The I²S demonstration',
    text: 'A Basys3 and PCM5102A produced a measured 440.095 Hz output.',
    notes: 'On the Basys3, we captured a known I²S fixture, checked its 16-bit alignment and generated replay firmware on the host. We measured about 1.536 MHz BCK and 48 kHz LRCK. The scope showed 440.095 Hz at LROUT relative to AGND. The tone parameter was supplied to the generator.',
    visual: 'scope',
  },
  {
    title: 'How we verified it',
    text: 'Simulation, stress tests, bounded formal checks and FPGA measurements provide complementary evidence.',
    notes: 'Directed tests check the integrated transaction and I2S stream. Stress tests vary framing and clock modes, and mutation tests check whether selected faults are caught. Formal checks cover selected properties within their bounds. The FPGA adds board-specific capture and loading circuitry.',
    visual: 'verify',
  },
  {
    title: 'The submitted ASIC',
    text: 'Tiny Tapeout routes the digital design for IHP CMOS5L.',
    notes: 'The hosted GDS flow, precheck and gate-level test provide evidence for a particular commit. The earlier run 54 passed for commit 085832a. The FPGA test exercises shared RTL with different board interfaces. Fabricated silicon still needs bring-up and measurement.',
    visual: 'physical',
  },
  {
    title: 'What comes next',
    text: 'Bring up the returned chip and verify additional peripherals.',
    notes: 'After fabrication, we would reset the chip, load a known program over SPI, check GPIO and discovery status, then repeat peripheral tests. Physical UART, SPI and I²C transactions and general automatic protocol synthesis remain unverified. Thank you for listening.',
    visual: 'verify',
  },
];
