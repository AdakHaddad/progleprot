# tasks.md — Parallel work split (agents + human)

Interfaces to freeze first (G0): model record (model-record.md), event stream {channel, type, timestamp, value}, histogram read port.
Deadline: **January 18th, 2027** (submit by Jan 16). Checkpoints at end of weeks 2 (Dec 20) and 3 (Dec 27) decide whether stretch tracks continue.

## Track A — Discovery blocks (agents; folders rtl/disc_*, sim/disc_*)
| Task | Depends on | Done when |
|---|---|---|
| A1 generic async framer (params: word_bits, order, parity, stop, idle gap) | G0 | Stress suite passes on UART + a non-standard format (9N2) |
| A2 clock-pin and sample-edge inference | G0 | Finds the clock among 8 pins on synthetic SPI-like/I2C-like traces |
| A3 pin-role discovery (clock/data/select/TX/RX) | A2 | Roles correct on traces with known truth; ambiguity flagged |
| A4 shared encoding layer (NRZ/NRZI/Manchester/stuffing) *stretch* | G0 | USB-LS-like and CAN-like traces described correctly |
| A5 field + CRC inference *stretch* | A1 | Correct CRC on traces with known truth |

## Track B — Verification (agents; folders ref/, formal/, sim/gen_*)
| Task | Depends on | Done when |
|---|---|---|
| B1 reference model + trace generator (async, clocked, jitter, glitches) | G0 | Generates traces + expected model records |
| B2 mutation-testing script for the block testbenches | none | Reports kill rate per block |
| B3 formal properties: handshake no-drop/no-dup, counters saturate, safety forces tri-state | none | `make formal` passes |
| B4 hold-out protocol list, committed with hash before A4 starts | none | List frozen in repo |

## Track C — Flow and integration (human-led; agents assist; folders rtl/top, flow/)
| Task | Depends on | Done when |
|---|---|---|
| C1 TT IHP template builds end to end (M0); record IO, clock, SRAM info | none | One P&R run complete |
| C2 area check of emu_top_ihp incl. SRAM macros | C1 | Budget table with real numbers |
| C3 model-to-config compiler + tuning-word script and test | G0 | Model -> NCO/pin settings, test checks every word |
| C4 integrate discovery into emu_top_ihp, re-run synthesis and timing | A1, C3 | Closed loop in simulation: detect UART, configure, echo |

## Track D — Demo and docs (agents + you; folders docs/, firmware/, fpga/)
| Task | Depends on | Done when |
|---|---|---|
| D1 update architecture.md and PROJECT_SUMMARY.md (discovery as headline, fix tuning table) | none | Merged |
| D2 Basys3 demo: real UART adapter, SPI/I2C device (you wire, agents script) | C4 | Works on real device or failure documented |
| D3 `make demo`, README, waveforms/screenshots | C4 | One command runs end to end |

## Track H — Hardcaml (human-led spike, then agents; folders hc/, hc_test/)
| Task | Depends on | Done when |
|---|---|---|
| H1 toolchain: OCaml, opam, dune, Hardcaml installed; hello-world circuit emits Verilog | none | Verilog file produced and simulated with iverilog |
| H2 port edge_interval + log_bucket to Hardcaml; run the existing Verilog testbenches against the generated Verilog | H1 | Same test results as the hand-written Verilog; area within 10% |
| H3 go/no-go decision (end of week 1) | H2 | Written in hardcaml.md with evidence |
| H4 new blocks (A1, A2, A3) written in Hardcaml if go | H3 | Generated Verilog passes the block testbenches |
| H5 Hardcaml-native tests (expect tests / waveforms) for ported blocks | H2 | Tests run in CI |

## Order
Week 1: G0, C1, C2, B2, B3, D1.  Week 2: A1, A2, B1, C3.  Week 3: A3, C4.  Week 4: D2, re-synthesis.  Week 5: verification pass, hold-out (3 protocols), D3.  Last week: submission files and buffer.
Stretch (A4, A5) start only after C4 is merged or if the week-2 checkpoint shows slack.

## Merge rules
One PR per task, per agents.md checklist. Integration track merges; no direct commits to main. If two tasks need the same file, split the file first.
