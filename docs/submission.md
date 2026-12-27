# Tiny Tapeout IHP Challenge — Submission Write-Up (Draft)

## Positioning
**ProgleProt is a programmable protocol emulator with an on-chip discovery path.**

The proof demonstrates Model Record–generated configuration running on the emulator CPU, a mock GPIO request/acknowledgement transaction, and a framed I2S test with a PCM5102A on Basys3. The Basys3 experiment adds host-assisted capture, framing checks and generated I2S replay for a known fixture. The I2S transmitter is configured by firmware. General automatic compilation on the chip is not implemented.

## Entry summary

**Project:** ProgleProt — Protocol Discovery + Emulator

**Repository:** https://github.com/AdakHaddad/progleprot

ProgleProt combines an eight-pin discovery engine with a programmable 16-bit CPU, timing coprocessor and pin matrix. Discovery produces a 128-bit Model Record with confidence and ambiguity indicators. A host-side compiler generates executable configuration firmware. The design includes simulation, formal checks, a Basys3 loader and a firmware-configured PCM5102A I2S demonstration. The current implementation does not automatically compile discovery results on-chip.

### Submission references

- [Architecture](../architecture.md) and [ISA](ISA.md)
- [Firmware guide](../FIRMWARE_GUIDE.md) and [I2S demo procedure](demo-script.md)
- [Verification log](../verification.md) and [AI usage log](../ai-usage-log.md)
- [Passing routed flow, run 54](https://github.com/AdakHaddad/progleprot/actions/runs/51602599712)

### Before entering

1. Judge commit `085832a0cb4828379939ea4d8f4ccfdc7263dc80` with its [passing GDS run](https://github.com/AdakHaddad/progleprot/actions/runs/51602599712). Later documentation and Basys3 work are separate from this routed GDS.
2. Use the public repository URL and this write-up in the official entry form when available.
3. Retain the scope photo and describe the dedicated I2S transmitter and host-assisted compilation accurately.

## What It Does
Connect up to 8 unknown digital pins (`ui_in[7:0]`). The on-chip discovery engine (`rtl/disc_top.v`) measures timing, framing, clock pin, sample edge, and pin roles into a frozen **128-bit (8 × 16-bit) Model Record** ([model-record.md](../model-record.md)):
- **M1 (`edge_interval` → `log_bucket` → `histogram` → `peak_detect`):** Measures edge intervals and finds dominant bit/clock periods.
- **A1 (`async_framer`):** Generic async framer parameterized by word bits (`1..16`), parity (`none/even/odd`), stop bits (`1/2`), and bit order (`LSB/MSB-first`), with glitch rejection.
- **A2 (`clock_infer`):** Scans all 8 pins to find the clock pin and sample edge, flagging ties rather than guessing.
- **A3 (`pin_role_infer`):** Assigns `clk`, `tx/mosi`, `rx/miso`, and `sel` (with polarity), outputs `confidence` (`0..15`) and `ambig_flags[7:0]`, and serves `MR[0..7]` over `dbg_reg_idx[3:0]`.
- **C3/C4 (`scripts/model_to_config.py`, `rtl/emu_top.v`):** Emits executable 16-bit CPU firmware that configures the pin matrix and performs a request/acknowledgement transaction. The integrated simulation checks request assertion, sampled input bits, and completion. The UART demo record is synthetic. Basys3 can read discovery records over UART for host compilation, while the I2S experiment uses an additional capture buffer and a fixture-specific replay generator.

## Hardcaml Adoption
- Toolchain (`hc/opam.export`): `ocaml 5.2.0`, `dune 3.24.2`, `hardcaml v0.17.0`, `ppx_hardcaml v0.17.0`.
- All 5 discovery modules (`edge_interval`, `log_bucket`, `async_framer`, `clock_infer`, `pin_role_infer`) are authored in OCaml/Hardcaml in `hc/`, with committed Verilog output in `rtl/gen/` so Tiny Tapeout and Vivado build without OCaml.
- Differential verification: `sim/tb_m1.v` passes identically on both hand-written and Hardcaml-generated `edge_interval` + `log_bucket`.

## Verification Summary (Simulation)
| Check | Result |
|---|---|
| `make demo` | PASS — `MR[0..7] = 9f00 0064 0000 0070 0800 0110 0000 0300` → `Timer0 tuning_word=0x028F5C` |
| `make disc` | PASS — `tb_disc_a1_a2`, `tb_disc_a3`, `tb_c4_closed_loop` |
| `make stress` | PASS — 10/10 variants (UART 8N1/9N2/7E1/8O2/MSB w/ jitter & glitches, SPI M0–M3, ambiguous tie → `unk=1 amb_clk=1 amb=0x05 conf=2`), **0 silent-wrong** |
| `make hc_test` | PASS — exhaustive 65,536-input `log_bucket` + `edge_interval` + `A1` + `A2` + `A3` |
| `make nco_test` | PASS — all 10 NCO presets `<= 1.49 Hz` (half-LSB @ 50 MHz) |
| `make mutate` | `edge_rst`: `7/8` (`87.5%`); `histogram`: `2/2` (`100%`); `peak_detect`: `7/7` (`100%`) |
| `make formal` | PASS — SymbiYosys BMC (`formal.yaml`): `histogram.sby` (20/20), `pin_matrix.sby` (16/16), `rc=0` |

## Physical Implementation & Hardware Demo
- **Target:** Tiny Tapeout IHP 130nm CMOS5L (`ihp-sg13cmos5l`, `8x4` tiles, 50 MHz)
- **Tiny Tapeout flow:** [Run 54](https://github.com/AdakHaddad/progleprot/actions/runs/51602599712) on commit `085832a0cb4828379939ea4d8f4ccfdc7263dc80` passed GDS, precheck, gate-level simulation and viewer. Matching RTL tests and docs passed.
- **IHP mapped synthesis area:** `397,553.45 µm²` for `tt_um_protocol_emu`. Global placement reported `505,288.96 µm²` placed cell area and `34.881%` utilization. These figures describe different stages of the flow.
- **Earlier render:** The image below comes from the earlier merged integration run. The run 54 artifacts contain the current routed design and precheck report.
- **Basys3 proof (D2 partial):** A generated test program was UART-loaded and run on a Basys3 with JA1 looped to JA2. The physical transaction sampled low/high request responses as `R5=0x00FC` and `R6=0x00FF`; Vivado implementation reported 1,896 LUTs, 1,833 registers, one BRAM tile, +7.899 ns routed WNS at 50 MHz, and zero setup/hold failing endpoints. This validates the board loader and GPIO handshake with a jumper, not emulation of a real UART/SPI/I2C peripheral. The board utilization is FPGA evidence, not ASIC area.
- **PCM5102A I2S proof:** The framed firmware passed the integrated receiver simulation. After programming the Basys3, the user reported the scope probe at LROUT relative to AGND. The [scope photo](evidence/pcm5102a-lrout-scope.png) shows 440.096 Hz, matching the nominal 440.18 Hz test pattern. The image shows the scope display and does not establish the probe wiring by itself. The framed FPGA build used 1,943 LUTs, 1,862 registers and one BRAM tile with +8.282 ns setup slack. See [verification.md](../verification.md).

## Basys3 discovery and replay experiment

The [hardware guide](basys3-discovery.md) describes the JA-to-JB observation
jumpers, PCM5102A wiring, capture and replay commands. A board-only capture
buffer records LRCK and DIN on BCK edges. The host uses the discovered pin
roles, checks 16-bit I2S alignment against the known fixture and generates
a 50-word replay program. The 440 Hz tone parameter is supplied to the
generator. This is a host-assisted, fixture-specific demonstration.

The original and replay captures measured BCK at approximately 1,535,960 Hz
and 1,536,145 Hz, and LRCK at 47,998.7 Hz and 48,004.5 Hz respectively.
Both matched the I2S fixture alignment. The user confirmed probing LROUT
relative to AGND; the [scope photo](evidence/basys3-i2s-replay-scope.jpeg)
shows 440.095 Hz. The photo does not show the wiring. See the
[proof record](evidence/basys3-i2s-replay-proof.json) and
[generated replay](../fpga/basys3/discovery_artifacts/basys3_i2s_generated_replay.bin).

The routed FPGA image used 3,745 LUTs and 3,355 registers, with +8.423 ns
setup and +0.029 ns hold slack. These figures describe the Basys3 image,
which includes the observation wrapper. They do not describe the submitted ASIC.

## Submission status

The public repository contains the RTL, tests, architecture and ISA
documentation, examples and verification notes. Run 54 passed GDS, precheck,
gate-level simulation and viewer for the commit above. Submit that exact
revision and its run link in the entry form. The later FPGA experiment is
supplementary evidence and is not included in that GDS.

![Routed Tiny Tapeout IHP GDS Render](gds_render.png)

## AI Usage Summary
Full chronological log in [ai-usage-log.md](../ai-usage-log.md). AI tools (Claude and Antigravity) assisted with RTL drafting, Hardcaml ports, testbenches, CI debugging, and docs. Examples of issues caught and fixed during verification:
- Incorrect NCO tuning-word table in the legacy docs (found by recomputing against `f_out = tuning * f_clk / 2^24`, fixed via `scripts/nco_tuning.py`).
- Single-wire async links misclassified as `CLOCKED` in `A3` during `C4` closed-loop sim (fixed in `hc/pin_role_infer.ml`).
- Yosys multi-driver (`ev_status` in `timer_coproc.v`), latch (`pull_data_reg` in `pin_matrix.v`), and undriven wires (`cpu_host_rd_data`, `timer_pwm_out` in `emu_top.v`) caught by `gds.yaml`.
- Weak reset-branch coverage exposed by `scripts/mutate.py` on `edge_interval` and `A1/A2`.
