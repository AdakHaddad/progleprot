# Verification Results — Protocol Discovery + Emulator ASIC

## Discovery & Hardcaml Verification Status (2026-12-20)

| Suite / Command | Description | Result |
|---|---|---|
| `make demo` | Closed-loop `emu_top + disc_top` -> 8×16-bit Model Record -> `scripts/model_to_config.py` | ✅ PASS (`MR[0..7]=9f00 0064 0000 0070 0800 0110 0000 0300`, `Timer0 tuning_word=0x028F5C`) |
| `make disc` | `tb_disc_a1_a2`, `tb_disc_a3`, `tb_c4_closed_loop` (Hardcaml-generated RTL in `iverilog`) | ✅ PASS |
| `make stress` | 10-variant jitter/glitch/hold-out suite (UART 8N1/9N2/7E1/8O2/MSB, SPI M0–M3, ambiguous tie) | ✅ PASS (`0 silent-wrong`; tie reports `unk=1 amb_clk=1 amb=0x05 conf=2`) |
| `make hc_test` | Hardcaml-native `dune runtest` (65,536-input `log_bucket`, `edge_interval`, `async_framer`, `clock_infer`, `pin_role_infer`) | ✅ PASS |
| `make nco_test` | `nco_tuning.py`, `ref/model_record.py`, `ref/trace_gen.py`, `scripts/model_to_config.py` | ✅ PASS (all 10 NCO presets `<= 1.49 Hz`) |
| `make mutate` | M1 mutation testing (`scripts/mutate.py --suite m1`) | ✅ RUN (`12/17` killed = `70.6%`; `histogram` `2/2`, `peak_detect` `7/7`, `edge_interval` `3/8` — 5 reset-branch mutants survived) |
| `make tt_sim` | `tt_um_protocol_emu` + `emu_top_ihp` + `RM_IHPSG13_1P_1024x16_c2_bm_bist` | ✅ PASS (`uio_oe=0x78 disc_valid=1`) |
| `make formal` | SymbiYosys `formal/histogram.sby` (BMC 20) & `formal/pin_matrix.sby` (BMC 16) via `.github/workflows/formal.yaml` | ✅ PASS (`histogram` 20/20, `pin_matrix` 16/16, `rc=0`, <1s each) |
| TT GitHub Actions (`gds.yaml`, `docs.yaml`, `test.yaml`) | Full `ihp-sg13cmos5l` GDS build, Precheck, Gate-Level sim, Viewer, Docs, and cocotb RTL test | ✅ ALL PASS (`20,957` synth cells, `3,857` flops, `40.32%` util, `fmax=75.08 MHz` slow / `118.63 MHz` typ, `0` DRC/LVS/antenna, `16.11 mW`) |

## TT Gate-Level Regression (2026-12-22)

| Suite / Run | Description | Result |
|---|---|---|
| GitHub Actions `gds` run 39, `gl_test` (commit `8be66d0`) | Gate-level cocotb test terminated while sending the two 64-bit SPI frames | ❌ FAIL at 1,100 ns; the Verilog testbench's fixed `#1000; $finish` stopped simulation early |
| Local `cd test && make` with current `test/tb.v` edit | Cocotb-driven RTL test of reset, SPI WRITE+RUN, and `STATUS_RUN` | ✅ PASS (`1/1` at 21,720 ns) |
| GitHub Actions `gds` run 41, `gl_test` (commit `e42e501`) | Gate-level cocotb test with the testbench lifecycle fix | ✅ PASS (`gl_test`, GDS build, viewer, and precheck all passed) |

The local run validates the RTL-level test flow; run 41 additionally validates the gate-level netlist and passes precheck. No RTL block changed, so no area delta applies.

## Legacy Emulator Test Status Summary (All Passing ✅)

| Test | Description | Status |
|------|-------------|--------|
| **M3 Detection** | SPI/I²C protocol detection | ✅ PASS |
| **UART Firmware** | UART TX @ 3Mbps | ✅ PASS |
| **SPI Master Firmware** | SPI Master @ 25MHz (NCO clock) | ✅ PASS |
| **I²C Master Firmware** | I²C Master @ 100kHz | ✅ PASS |
| **HALT Test** | CPU HALT instruction | ✅ PASS |
| **Back-to-back WAIT** | Consecutive WAIT instructions | ✅ PASS |
| **Simple HALT** | Minimal HALT test | ✅ PASS |
| **Branch Instructions** | BEQZ, BNEZ, BLTZ, BGEZ, JAL, JALR | ✅ PASS (integrated, verified via firmware) |

## Simulation Commands

```bash
# M3 Detection (SPI/I²C)
cd /home/muqtada/Documents/progleprot
iverilog -g2012 -o sim_m3.vvp -Isim -Irtl sim/tb_m3.v rtl/edge_interval.v rtl/log_bucket.v rtl/histogram.v rtl/peak_detect.v rtl/encoding_layer.v rtl/spi_detect.v rtl/i2c_detect.v rtl/m3_top.v
vvp sim_m3.vvp

# UART Firmware Test
iverilog -g2012 -o sim_emu_uart.vvp -Isim -Irtl sim/tb_emu_uart.v rtl/emu_top.v rtl/cpu_core.v rtl/timer_coproc.v rtl/pin_matrix.v rtl/host_if.v rtl/prog_ram.v
vvp sim_emu_uart.vvp

# SPI Master Firmware Test
iverilog -g2012 -o sim_emu_spi_master.vvp -Isim -Irtl sim/tb_emu_spi_master.v rtl/emu_top.v rtl/cpu_core.v rtl/timer_coproc.v rtl/pin_matrix.v rtl/host_if.v rtl/prog_ram.v
vvp sim_emu_spi_master.vvp

# I²C Master Firmware Test (v2 - fixed)
iverilog -g2012 -o sim_emu_i2c_master_v2.vvp -Isim -Irtl sim/tb_emu_i2c_master_v2.v rtl/emu_top.v rtl/cpu_core.v rtl/timer_coproc.v rtl/pin_matrix.v rtl/host_if.v rtl/prog_ram.v
vvp sim_emu_i2c_master_v2.vvp

# HALT Test
iverilog -g2012 -o sim_halt_test.vvp -Isim -Irtl sim/tb_halt_test.v rtl/emu_top.v rtl/cpu_core.v rtl/timer_coproc.v rtl/pin_matrix.v rtl/host_if.v rtl/prog_ram.v
vvp sim_halt_test.vvp

# Back-to-back WAIT Test
iverilog -g2012 -o sim_wait_wait.vvp -Isim -Irtl sim/tb_wait_wait.v rtl/emu_top.v rtl/cpu_core.v rtl/timer_coproc.v rtl/pin_matrix.v rtl/host_if.v rtl/prog_ram.v
vvp sim_wait_wait.vvp
```

## Synthesis Results (Yosys)

| Module | Cells | Notes |
|--------|-------|-------|
| emu_top (total) | 1,248 | Well within 32K budget |
| cpu_core | 320 | Includes branch instructions |
| timer_coproc (8×) | 579 | 24-bit NCO × 8 |
| pin_matrix (8×8) | 217 | Crossbar + config |
| host_if | 119 | SPI slave |
| prog_ram | 1 ($mem_v2) | Block RAM inferred |
| **Total** | **~1,248** | **3.9% of 32K budget** |

## Key Fixes Applied

1. **M9 I²C Master WAIT/HALT Pipeline Bug** (cpu_core.v line ~435)
   - Fixed WAIT instruction completion to properly transition from S_STALL → S_EX → S_WB
   - HALT now properly propagates through EX → WB to trigger `wb_is_halt`

2. **Branch Instructions Added** (cpu_core.v)
   - BEQZ (0xA), BNEZ (0xB), BLTZ (0xC), BGEZ (0xD), JAL (0xE)
   - JALR via custom funct 0xC
   - Evaluated in ID stage for single-cycle branch resolution
   - No branch delay slots

3. **Program RAM Optimization**
   - Added `(* ram_style = "block" *)` attribute
   - Synthesis time: 87s → 5s
   - Cell count: 9,395 → 1,215

## Known Issues / Limitations

| Issue | Impact | Workaround |
|-------|--------|------------|
| `WAIT N` stalls for `N` cycles | Deterministic 20 ns/cycle @ 50 MHz (no drift) | Use `WAITE` when syncing to external edges or NCO events |
| No LOAD/STORE instructions yet (opcode 0xC) | Memory access via peripheral addresses | Memory-mapped I/O works for all peripherals |
| Branch offset limited to 8-bit (-128 to +127 instructions) | Limited jump range | Use JALR for far jumps |
| Synthesis infers prog_ram as distributed RAM without block attribute | Large area, slow synthesis | Added `(* ram_style = "block" *)` |

## Next Verification Steps

- [ ] Add directed test for branch instructions (BEQZ, BNEZ, BLTZ, BGEZ, JAL, JALR)
- [ ] Constrained-random test for CPU pipeline with branches
- [ ] Formal verification of CPU pipeline properties
- [ ] Gate-level simulation with SDF annotation
- [ ] IHP SRAM macro integration for program memory
- [ ] DRC/LVS clean verification
- [ ] Timing closure at 50 MHz

## Architecture Decision Log

| Decision | Rationale |
|----------|-----------|
| 16-bit fixed-width ISA | Simpler decode, denser code for small firmware |
| Branch in ID stage | Single-cycle resolution, no delay slots |
| Custom timing instructions (opcode 0xF) | Keeps base ISA clean, extensible |
| Single clock domain (50 MHz) | TT default, simplifies CDC |
| Block RAM for program memory | 10× synthesis speedup, 8× area reduction |
| NCO formula: f = tuning × 50MHz / 2^24 | 24-bit phase accumulator, cycle-accurate |

