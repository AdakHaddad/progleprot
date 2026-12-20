# Tiny Tapeout IHP Challenge — Submission Write-Up (Draft)

## Positioning
**Nuntius speaks protocols you program. This chip figures out the ones you don't know, then speaks them.**

Instead of competing on protocol count, we compete on **generic property-based discovery**, **honest failure reporting (zero silent-wrong)**, and **closed-loop emulation without hand-written firmware**.

## What It Does
Connect up to 8 unknown digital pins (`ui_in[7:0]`). The on-chip discovery engine (`rtl/disc_top.v`) measures timing, framing, clock pin, sample edge, and pin roles into a frozen **128-bit (8 × 16-bit) Model Record** ([model-record.md](../model-record.md)):
- **M1 (`edge_interval` → `log_bucket` → `histogram` → `peak_detect`):** Measures edge intervals and finds dominant bit/clock periods.
- **A1 (`async_framer`):** Generic async framer parameterized by word bits (`1..16`), parity (`none/even/odd`), stop bits (`1/2`), and bit order (`LSB/MSB-first`), with glitch rejection.
- **A2 (`clock_infer`):** Scans all 8 pins to find the clock pin and sample edge, flagging ties rather than guessing.
- **A3 (`pin_role_infer`):** Assigns `clk`, `tx/mosi`, `rx/miso`, and `sel` (with polarity), outputs `confidence` (`0..15`) and `ambig_flags[7:0]`, and serves `MR[0..7]` over `dbg_reg_idx[3:0]`.
- **C3 (`scripts/model_to_config.py`):** Compiles the Model Record into 24-bit NCO `timer_coproc` tuning words (`scripts/nco_tuning.py`) and 8×8 `pin_matrix` configuration for the 16-bit CPU emulator (`rtl/emu_top.v`).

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
| `make formal` | SymbiYosys `.sby` properties scaffolded in `formal/` (`histogram` saturation, `pin_matrix` tri-state safety) |

## Physical Implementation & Hardware Demo
- **Target:** Tiny Tapeout IHP 130nm CMOS5L (`ihp-sg13cmos5l`, `8x4` tiles, 50 MHz)
- **GitHub Actions TT Flow:** ✅ **ALL PASS** — `gds` (94m), `precheck` (65m), `gl_test` (38s), `viewer` (31s), `docs` (51s), `test` (17s)
- **Die / Core area:** `1724.16 × 710.64 µm` (`1,225,260 µm²` die / `1,208,170 µm²` core)
- **Yosys synthesis:** `20,957` cells (`385,397 µm²`), `3,857` flip-flops (`188,950 µm²`, `49.03%`), `0` latches, `0` check errors
- **Post-P&R stdcells & utilization:** `27,689` stdcells (`487,081 µm²`), **`40.32%`** utilization (`99,068` total instances incl. fill)
- **Timing @ 50 MHz (20 ns):** `0` setup violations, `0` hold violations
  - Slow (`1.08V, 125°C`): **`fmax = 75.08 MHz`** (setup slack `+6.68 ns`, hold slack `+0.606 ns`)
  - Typ (`1.20V, 25°C`): **`fmax = 118.63 MHz`** (setup slack `+11.57 ns`, hold slack `+0.286 ns`)
  - Fast (`1.32V, -40°C`): **`fmax = 182.29 MHz`** (setup slack `+13.81 ns`, hold slack `+0.108 ns`)
- **Power / IR drop:** `16.11 mW` total (`13.47 mW` internal, `2.59 mW` switching, `48.7 µW` leakage); worst IR drop `0.316 mV` (`VPWR`) / `0.203 mV` (`VGND`)
- **Routing & Signoff:** `1,556,438 µm` wirelength, `178,608` vias, **`0` route DRC**, **`0` antenna**, **`0` Magic DRC**, **`0` LVS** errors *(minor non-fatal DRVs: `0` slew, `28` fanout, `2` cap)*
- **Basys3 demo (`D2`):** Pending board access (`fpga/basys3/build_vivado.tcl` + `scripts/basys3_read_model.py`).

![Routed Tiny Tapeout IHP GDS Render](gds_render.png)

## AI Usage Summary
Full chronological log in [ai-usage-log.md](../ai-usage-log.md). AI tools (Claude and Antigravity) assisted with RTL drafting, Hardcaml ports, testbenches, CI debugging, and docs. Examples of issues caught and fixed during verification:
- Incorrect NCO tuning-word table in the legacy docs (found by recomputing against `f_out = tuning * f_clk / 2^24`, fixed via `scripts/nco_tuning.py`).
- Single-wire async links misclassified as `CLOCKED` in `A3` during `C4` closed-loop sim (fixed in `hc/pin_role_infer.ml`).
- Yosys multi-driver (`ev_status` in `timer_coproc.v`), latch (`pull_data_reg` in `pin_matrix.v`), and undriven wires (`cpu_host_rd_data`, `timer_pwm_out` in `emu_top.v`) caught by `gds.yaml`.
- Weak reset-branch coverage exposed by `scripts/mutate.py` on `edge_interval` and `A1/A2`.
