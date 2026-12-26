# plan.md — Protocol Discovery + Emulator (Tiny Tapeout IHP challenge)

## Submission readiness update (2026-12-26)

- **C4:** Host-generated firmware runs in `emu_top`; the compiler uses a synthetic Model Record. Automatic discovery-to-compiler hookup remains open.
- **D2 / G9:** Basys3 GPIO loopback and the framed PCM5102A I2S demonstration ran on hardware. The user reported LROUT at 440 Hz; the [scope photo](docs/evidence/pcm5102a-lrout-scope.png) reads 440.096 Hz.
- **G6 / ASIC area:** [Run 54](https://github.com/AdakHaddad/progleprot/actions/runs/51602599712) passed GDS, precheck, gate-level simulation and viewer on the I2S RTL. IHP mapped synthesis area was 397,553.45 µm².
- **Submission:** Review the public repository and submit the competition form when available. The official deadline is January 18, 2027. The [competition page](https://www.tinytapeout.com/competitions/jane-street-tt-protocol-emulator/) gives the current requirements.

## Positioning
Nuntius speaks protocols you program. This chip figures out the ones you don't know, then speaks them.
Do not compete on protocol count, formal proofs, or engine design; compete on discovery, real-hardware proof, and honest failure reporting.

## Who it helps (user story)
An engineer has an unknown board with no documentation. They connect up to 8 pins. The chip reports which pin is clock/data/select/TX/RX, the bit rate, encoding, and frame format, with a confidence, and can replay or bridge the link without hand-written firmware. If it cannot decide, it says so and shows what it measured.
Today's alternative: logic analyzer + sigrok + manual guessing. The demo must show this saving time.

## Design decision: generic inference, not per-protocol detectors
- Infer **properties** (timing, encoding, framing, fields, pin roles) with parametric blocks.
- Output a **model record** (see model-record.md); a compiler turns it into timer/pin/program settings.
- An optional **label ROM** only names or disambiguates a model (e.g. 7E1 vs 8O1). Labels never gate whether a protocol works.
- Unknown protocol -> report the unnamed model, never a silent guess.

## Work breakdown
**Keep:** edge_interval, log_bucket, histogram, peak_detect (M1); period refinement + subharmonic check (M2); noise testbench harness.
**Redevelop:**
1. uart_framer + six-hypothesis scorer -> generic async framer (idle gap, word length, bit order, parity, stop as parameters)
2. repo spi_detect / i2c_detect -> generic clocked-link inference (clock pin, sample edge, idle polarity, select/idle-gap framing)
3. CPU/timer firmware flow -> add model-to-config step (no hand-written firmware)
4. NCO tuning-word table (wrong in PROJECT_SUMMARY.md) -> computed from target frequency by a script + test
5. architecture.md, PROJECT_SUMMARY.md headline -> discovery as the differentiator
6. timing story: replace "WAIT is less precise" with a measured per-instruction timing guarantee
**Build new:**
1. model record (central interface)
2. shared encoding layer (NRZ, NRZI, Manchester, bit-stuffing inference)
3. pin-role discovery
4. field + CRC inference
5. model-to-config compiler (the closed loop)
6. optional label ROM
7. integration into emu_top_ihp with real area (SRAM macros counted)

## Milestones
| # | Milestone | Done when |
|---|---|---|
| G0 | Model record spec frozen | model-record.md reviewed; fields and widths fixed |
| G1 | Generic async framer | Noise suite (stress) passes on UART + a non-standard async format (e.g. 9N2) |
| G2 | Clock + pin-role inference | Finds clock/data/select among 8 pins on synthetic SPI-like and I2C-like traces |
| G3 | Model -> config compiler, first closed loop | **Partial:** compiler emits runnable emulator programs; actual discovery-generated record is not yet automatically fed into a real-device echo |
| G4 | Encoding layer | NRZI+stuffing and Manchester inferred; USB-LS-like and CAN-like traces described |
| G5 | Field + CRC inference | Finds fixed fields and the right CRC on traces with known ground truth |
| G6 | Integrate into emu_top_ihp, recount area | **Done for the current RTL:** run 54 passed GDS/precheck; mapped area is recorded in verification.md |
| G7 | Verification pass | Reference model, mutation kill rate, formal properties on handshake/safety logic |
| G8 | Hold-out trial | See below |
| G9 | Real-hardware demo | **Demonstrated:** Basys3 GPIO loopback and PCM5102A I2S output; other physical protocols remain unverified |
| G10 | One-command demo + README | `make demo` runs end to end; screenshots/waveforms |

## Hold-out trial (pre-registered, like Nuntius's random trial)
1. Before building G4, write down a list of 8-10 protocols/variants and commit it (hash in the repo).
2. Develop only against half of them.
3. Run the rest, untouched, with no templates. Pass = chip produces a model that replays correctly or an honest "unknown" with correct measured properties.
4. Report hits, misses, and silent-wrong answers (target: zero silent-wrong).

## Verification plan (see verification.md)
Reference model + constrained-random + noise/jitter/glitch suites on every inference block; mutation testing; formal on handshake/safety/sequencer; hold-out trial; real devices.

## Risks
- Deadline unknown: confirm the submission date and TT area/IO limits first; finish a smaller chip rather than start a bigger one.
- Real signals are messier than synthetic jitter; hardware demo may expose new failures.
- Generic inference cannot resolve every ambiguity (7E1 vs 8O1, 1 vs 2 stop bits, I2C ACK direction); label ROM and honest "ambiguous" outputs cover this.
- Area: CPU + timers + SRAM + discovery must fit 32 tiles; not yet measured together.
- Only the excerpt of the brief is known; scoring weights are unknown.

## Open questions
- Exact TT IHP IO count, clock limit, SRAM macro area
- Full brief and scoring criteria
- Hardcaml: one block or none? (prototype edge_interval both ways first)
- How the model record leaves the chip (SPI readout format)

## Dated schedule (Dec 7, 2026 to Jan 18, 2027)
| Week | Dates | Focus | Exit check |
|---|---|---|---|
| 1 | Dec 7-13 | G0 interfaces frozen; TT template builds once through P&R (C1); area check incl. SRAM (C2); Hardcaml spike (edge_interval + log_bucket); mutation + formal scaffolding; doc fixes | Go/no-go on Hardcaml; real area number |
| 2 | Dec 14-20 | Generic async framer (A1), clock-pin inference (A2), reference model (B1), model-to-config compiler (C3) | **Checkpoint 1:** stress suite passes; decide whether stretch tracks run |
| 3 | Dec 21-27 | Pin-role discovery (A3), integrate discovery into emu_top_ihp (C4) | **Checkpoint 2:** closed loop in simulation (detect UART, configure, echo) |
| 4 | Dec 28-Jan 3 | Re-synthesis and timing with everything; Basys3 hardware demo (D2); stretch A4 only if ahead | Works on a real device, or failure documented |
| 5 | Jan 4-10 | Verification pass (mutation, formal, hold-out of 3 protocols); README, `make demo`; write-up incl. AI usage | Numbers for the write-up; repo public |
| 6 | Jan 11-18 | Passing GDS/precheck from the TT flow, fixes, submission | Submit by Jan 16; Jan 17-18 is buffer only |

Submission requirement (from the competition page): public repo with RTL, tests, and a passing GDS/precheck from the Tiny Tapeout flow. AI tools are allowed; the write-up must describe how they were used (keep ai-usage-log.md current).
Novelty is what Jane Street says it funds: lead the write-up with discovery.
