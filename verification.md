# Verification Results — Protocol Discovery + Emulator ASIC

## Final framed I2S Tiny Tapeout flow

[Run 54](https://github.com/AdakHaddad/progleprot/actions/runs/51602599712) on `085832a` passed GDS, precheck, gate-level simulation, viewer, RTL tests and docs. The GDS job reported IHP mapped synthesis area `397,553.45 µm²` and global placement cell area `505,288.96 µm²` with `34.881%` utilization. The run includes downloadable precheck and gate-level artifacts. The RTL in this revision includes the framed I2S transmitter.

## C4/D2 Generated Program Integration (2026-12-23)

| Suite / Command | Description | Result |
|---|---|---|
| `make emu_config_test` | Compile a UART Model Record into an executable program, configure Timer 0 and the pin matrix, drive GPIO request low/high, and sample pin 1 after each transition | ✅ PASS (NCO `0x009701`; simulator observes ack low then high) |
| `make basys3_loader_test` | Timed UART frames into Basys3 RTL: five-byte WRITE followed by three-byte START and HALT execution | ✅ PASS |
| Basys3 rev B hardware, UART-loaded demo Model Record program | Synthetic `--demo-uart` image; Vivado 2024.2, `xc7a35tcpg236-1`; JA1-to-JA2 jumper; UART debug reads | ✅ PASS (`R5=0x00FC`, `R6=0x00FF`; ack bit 1 followed request low/high) |
| Vivado Basys3 implementation with discovery omitted | `ENABLE_DISCOVERY=0` only in Basys3 top; host compiles Model Record | ✅ PASS (1,896 LUTs, 1,833 registers, 1 BRAM tile, +7.899 ns WNS at 50 MHz, 0 DRC errors) |
| `make disc` | A1/A2/A3 and C4 discovery integration | ✅ PASS |
| `make nco_test` | Model Record, trace, NCO, and generated-program compiler self-tests | ✅ PASS |
| `make tt_host_test` | TT wrapper host SPI loading, WAIT timing, and run status | ✅ PASS (all three MOSI offsets) |
| Yosys generic integrated TT top | Yosys 0.33, `synth -top tt_um_protocol_emu`, includes discovery, CPU, timers, pin matrix, host, and default 2048×16 program RAM | ⚠ MEASURED (25,573 generic cells, 4,786 flops; program RAM mapped to flops) |

The generated image uses CPU load/store to access memory-mapped peripherals and LUI/ORI to form 16-bit register values. The physical transaction is a GPIO loopback: the program drives JA1 low/high and reads JA2 through the pin matrix. It proves the generated program, UART loader, CPU peripheral accesses, and real FPGA pins work together. It does not prove UART/SPI/I2C framing or arbitrary module transactions. Generic Yosys cell counts are not IHP-mapped area, and the Basys3 utilization numbers are for the Artix-7 FPGA, not the IHP ASIC. Tiny Tapeout discovery remains enabled by default; a post-change GDS run has not yet been submitted.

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

## UART Discovery-to-Echo Simulation (2026-12-22)

| Suite / Command | Description | Result |
|---|---|---|
| `make demo` | Discover synthetic UART 8N1, compile its Model Record, and feed compiled timing into standalone RTL echo block | ✅ PASS (`MR[0..7]=9f00 0064 0000 0070 0800 0110 0000 0300`, `tuning_word=0x028F5C`, echoed back-to-back bytes `0xA6`, `0x59` at 100 cycles/bit) |
| Temporary serializer bit-order mutation | Changed the transmitted bit selection from bit 0 to bit 1, then restored it | ✅ KILLED (echo regression failed at bit 0; restored RTL and reran `make demo` successfully) |
| `make disc` | A1/A2/A3 discovery tests and C4 Model Record integration test | ✅ PASS |
| `make nco_test` | Model Record, trace generator, NCO tuning, and config compiler checks | ✅ PASS |
| `make tt_sim` | Tiny Tapeout wrapper test compiled against the `emu_top` module actually instantiated by `rtl/tt_um_protocol_emu.v` | ✅ PASS (`uio_oe=0x78`, `disc_valid=1`) |
| Generic synthesis area for `uart_auto_echo` | Yosys 0.33, default `BIT_PERIOD=100`, hierarchy including `async_framer` | ✅ MEASURED (981 generic cells, 121 flops) |

This is a simulation-only 8N1 UART echo slice. The Model Record does not contain captured payload history, so the test echoes a fresh byte rather than replaying earlier traffic. Only the compiled bit period is consumed by the standalone echo block; it is not integrated into `emu_top`/`emu_top_ihp`, the pin matrix, or the Tiny Tapeout pads. Generic area is measured, but no IHP-mapped area or top-level integration has been verified. The `tt_sim` result exercises the generic core selected by the wrapper RTL, not the IHP SRAM core mentioned in the wrapper comment.

Clarification to the earlier `make tt_sim` entry: the current `rtl/tt_um_protocol_emu.v` instantiates `emu_top`, despite its header comment naming `emu_top_ihp`. The updated `tt_sim` recipe follows the actual instance; it does not validate the IHP SRAM core.

## Protocol-Neutral Raw Trace Capture/Replay (2026-12-22)

| Suite / Command | Description | Result |
|---|---|---|
| `make trace_test` | Timestamped 8-pin-vector capture and masked replay; UART-, SPI-, I2C-like, unnamed multi-pin traces, invalid operations, and capacity exhaustion | ✅ PASS (all six checks) |
| One-cycle replay timestamp mutation | Changed the event-time comparison to replay one cycle late | ✅ KILLED (UART-like trace failed at cycle 3); restored RTL and reran `make trace_test` successfully |
| `make demo` | Discovery/configuration, standalone UART echo, and generic trace fixtures | ✅ PASS |
| `make disc` | A1/A2/A3 discovery tests and C4 Model Record integration test | ✅ PASS |
| `make nco_test` | Model Record, trace generator, NCO tuning, and config compiler checks | ✅ PASS |
| Generic synthesis area for `trace_capture_replay` | Yosys 0.33; default `DEPTH=256`, `NUM_PINS=8`, `TIME_W=24` | ⚠ MEASURED (27,555 generic cells, 8,313 flops; 8,192 enabled flops for trace storage, no memories inferred) |
| Trace-buffer depth trade-off | Same synthesis flow, `DEPTH=64` and `DEPTH=32` | ⚠ MEASURED (`64`: 8,086 cells/2,165 flops; `32`: 4,839 cells/1,139 flops) |

The capture/replay block is a standalone simulation primitive, not an integrated product feature. It stores raw digital pin states and cycle timestamps; it does not use or alter the frozen G0 Model Record or implement the planned event-stream buffer. It does not infer protocol semantics, adapt the Model Record into a trace, connect to the product top or pads, or supply open-drain electrical behavior. Its default storage maps to 8,192 enabled flops in generic synthesis, so it must not be assumed to fit the product top without a more area-efficient storage strategy. These generic Yosys counts are not IHP-mapped area. The architecture document now labels the pre-existing event-entry layout as unresolved because its listed fields total 55 bits, not 48.

## Host-Assisted Trace Playback Prototype (2026-12-22)

| Suite / Command | Description | Result |
|---|---|---|
| `make host_trace_test` | Compile `sim/host_trace_fixture.csv`, load generated `CMD_WRITE`/`CMD_RUN` frames through simulated SPI and program RAM, then play the vectors | ✅ PASS (3 states, 100 cycles/state, 8-pin output masks) |
| `make host_trace_test` invalid cases | Reject a state shorter than 4 cycles and an odd program-word count | ✅ PASS (error asserted; outputs released) |
| `make demo`, `make disc`, `make nco_test`, `make tt_sim` | Broader discovery/configuration, trace, and wrapper regressions after integration | ✅ PASS |
| One-cycle playback timing mutation | Changed the pending-state countdown by one cycle | ✅ KILLED (`third trace state/timing mismatch at cycle 1823`) |
| Generic synthesis area for `host_trace_player` | Yosys 0.33, default parameters | ✅ MEASURED (1,057 generic cells, 120 flops) |
| Generic synthesis area for `host_trace_replay` | Yosys 0.33, includes host SPI logic and 128×16-bit `prog_ram` | ⚠ MEASURED (6,013 generic cells, 2,375 flops; 2,048 flops are the program RAM) |

The tested path is an externally compiled CSV uploaded in full to the existing on-chip program RAM; it is not real-time off-chip streaming or physical pin capture. The playback top is separate from the CPU, `emu_top`, Tiny Tapeout wrapper, and physical pads. It replays digital pin states only and does not interpret protocol transactions, respond to live inputs, or implement open-drain behavior. The program holds at most 64 states, each lasting 4–65,535 cycles. Generic Yosys results are not IHP-mapped area. The frozen Model Record and event-stream interfaces were not changed.

## TT Gate-Level Regression (2026-12-22)

| Suite / Run | Description | Result |
|---|---|---|
| GitHub Actions `gds` run 39, `gl_test` (commit `8be66d0`) | Gate-level cocotb test terminated while sending the two 64-bit SPI frames | ❌ FAIL at 1,100 ns; the Verilog testbench's fixed `#1000; $finish` stopped simulation early |
| Local `cd test && make` with current `test/tb.v` edit | Cocotb-driven RTL test of reset, SPI WRITE+RUN, and `STATUS_RUN` | ✅ PASS (`1/1` at 21,720 ns) |
| GitHub Actions `gds` run 41, `gl_test` (commit `e42e501`) | Gate-level cocotb test with the testbench lifecycle fix | ✅ PASS (`gl_test`, GDS build, viewer, and precheck all passed) |

The local run validates the RTL-level test flow; run 41 additionally validates the gate-level netlist and passes precheck. No RTL block changed, so no area delta applies.

## Tiny Tapeout Wrapper Discovery Test Extension (2026-12-22)

| Suite / Command | Description | Result |
|---|---|---|
| `cd test && make` | Cocotb 2.0.1 / Icarus 12.0 RTL test through `tt_um_protocol_emu`: SPI WRITE/RUN, then three 8N1 bytes at 100 cycles/bit on `ui_in[0]`; wait for auto-evaluation and check `DISC_VALID` | ✅ PASS (`1/1`, `DISC_VALID=1`, simulation time 1,401,720 ns) |
| Discovery-input mutation | Temporarily tied the interval measurement input high instead of connecting `pin_in[0]` | ✅ KILLED (test failed because `DISC_VALID` stayed low); restored RTL and clean-rebuilt to PASS |
| GitHub Actions GDS run 43, GL test (commit `77d767c`) | SPI WRITE/RUN passed; after discovery stimulus, the test attempted to convert the whole `uio_out` vector to an integer, which raised because at least one bit was unresolved | ❌ FAIL at 1,401,720 ns |
| Local `cd test && make` after bit-specific sampling change | Reads `STATUS_RUN` and `DISC_VALID` individually instead of converting the complete output bus | ✅ PASS (`1/1`, `DISC_VALID=1`, simulation time 1,401,720 ns) |
| GitHub Actions GDS run 44, GL test (commit `6c3d633`) | Routed-netlist regression with bit-specific status sampling | ✅ PASS |

This extends verification of the actual wrapper beyond CPU startup, but only checks the valid status bit for synthetic UART-like activity on input pin 0. The cocotb test now inspects only the two specified status bits, so unrelated unresolved output bits do not mask them; an unresolved status bit still fails its assertion. Run 44 passed the GDS build, gate-level test, precheck, viewer, test, and docs workflows. Full Model Record contents are checked by `sim/tb_c4_closed_loop.v`; this top-level test does not prove generic multi-pin inference, automatic model-to-emulator configuration, arbitrary protocol transactions, or behavior on physical hardware.

## Host SPI and CPU WAIT regression (2026-12-22)

| Suite / Command | Description | Result |
|---|---|---|
| `make tt_host_test` | Tiny Tapeout wrapper, documented SPI Mode 0 at MOSI TCO 0/2/5 ns; verifies program words, x1, CPU run duration, and `STATUS_RUN` | ✅ PASS (all offsets; 118 run/status cycles) |
| `tb_tt_wait` | Loads an 8-word program through Mode 0 and measures pin 0 around `WAIT 100` | ✅ PASS (pin high 113 cycles; `STATUS_RUN` high 134 cycles) |
| Original-RTL mutation | Ran `tb_tt_wait` against the pre-fix `cpu_core.v` from `HEAD` | ✅ KILLED (pin high only 12 cycles; test exits with `$fatal`) |
| `make tt_sim`, `make disc`, `make demo` | Wrapper smoke, discovery/C4, and integrated simulation demo | ✅ PASS |
| Yosys generic `cpu_core` synthesis | Yosys 0.33, `synth -top cpu_core`; compared with pre-fix `HEAD` source | ✅ MEASURED (3,137 generic cells, 481 flops; pre-fix 3,138 cells/481 flops) |
| `formal/host_if.sby` | SymbiYosys host-interface properties | ⏳ NOT RUN locally (`sby` is not installed) |
| Post-fix Tiny Tapeout gate-level run | Requires a new generated gate-level netlist/CI run | ⏳ NOT RUN |

The reported Mode 0 sampling and `STATUS_RUN` fixes were already present in the checkout and passed the new wrapper-level regressions. The remaining defect was the blocking assignment to `wait_stall` in the same sequential process as its nonblocking default; changing it to nonblocking makes RTL simulation hold the WAIT state as intended. No Model Record or event-stream interface changed. Results are simulation and generic synthesis only; no post-fix IHP area or gate-level result is claimed.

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
| No general-purpose data RAM | LOAD/STORE cover memory-mapped peripheral registers only | Keep runtime state in CPU registers or add a data-memory block |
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

# Product integration and submission check (2026-12-23)

| Check | Result |
|---|---|
| `make emu_config_test` | ✅ PASS — generated Model Record firmware ran in `emu_top`; GPIO low/high request/ack transaction completed |
| `make basys3_loader_test` | ✅ PASS — five-byte WRITE and three-byte START frames reached `emu_top` |
| `make nco_test` | ✅ PASS — Model Record, trace generation, compiler, NCO, and assembler checks |
| `make tt_host_test` | ✅ PASS — host SPI and WAIT tests at 0/2/5 ns TCO |
| Generic Yosys `tt_um_protocol_emu` | ✅ MEASURED — 25,571 generic cells, 4,787 flops; 2,048×16 program RAM mapped to generic logic; `check` found 0 problems |
| Basys3 physical jumper demo | ✅ PASS — JA1–JA2 loopback, generated UART-loaded firmware; R5=0x00FC and R6=0x00FF. This is a GPIO transaction proof, not a real peripheral protocol demo. |
| Tiny Tapeout GDS and precheck for this RTL revision | ⏳ PENDING — run 46 passed for the preceding documentation-only commit; this branch needs a fresh run |
| Actual UART/SPI/I2C peripheral transaction | ⏳ OPEN — no real module is connected |

Basys3 Vivado implementation for the tested image reported 1,896 LUTs, 1,833 registers, one BRAM tile, routed WNS +7.899 ns at 50 MHz, and zero setup/hold failing endpoints. These are FPGA results, not ASIC area or timing.

## PCM5102A I2S Firmware Simulation (2026-12-24)

| Suite / Command | Description | Result |
|---|---|---|
| `make pcm5102_i2s_test` | Generate a 50-word `emu_top` image, compare the assembler source, load through the external host port and decode I2S samples over 3 ms | ✅ PASS (BCK 4608, LCK 144, 287 decoded words) |
| Pin-route mutation | Changed the pin-matrix select word for BCK from Timer 0 to CPU | ✅ KILLED (`tb_pcm5102_i2s` reports unexpected BCK source) |

The programmed rates are BCK `1,535,987.85 Hz` and LCK `47,999.62 Hz`. The transmitter divides BCK by 32 for LCK and sends signed 16-bit samples with a nominal 440.18 Hz test pattern. DIN carries framed data. Earlier hardware measurements used the clock-only image and gave varying readings at LROUT.

After the framed bitstream and 50-word firmware were loaded onto the Basys3, the user reported approximately 440 Hz at PCM5102A LROUT relative to AGND. The [scope photo](docs/evidence/pcm5102a-lrout-scope.png) shows a square waveform and a 440.096 Hz frequency reading. The photo shows the scope display only. The probe connection was reported by the user. The display indicates DC coupling, 500 mV/div and 500 µs/div.

The framed Basys3 image built with Vivado 2024.2 used 1,943 LUTs, 1,862 registers and one BRAM tile. Routed timing met the constraints with +8.282 ns setup slack and +0.038 ns hold slack. These are FPGA results.


## Basys3 capture and generated replay (2026-12-27)

`make basys3_loader_test basys3_discovery_test basys3_i2s_uart_test i2s_discovery_replay_test`
passed. On the physical board, a host-assisted capture identified the fixture
roles and checked I2S slot alignment. The generated 50-word replay was loaded
and captured again. BCK measured approximately 1,535,960 Hz before replay and
1,536,145 Hz afterward. The user confirmed LROUT relative to AGND and the
[scope photo](docs/evidence/basys3-i2s-replay-scope.jpeg) displays 440.095 Hz.
The tone frequency was supplied to the generator. See the
[proof record](docs/evidence/basys3-i2s-replay-proof.json) and
[reproduction guide](docs/basys3-discovery.md).

This FPGA experiment does not change the ASIC GDS from
[run 54](https://github.com/AdakHaddad/progleprot/actions/runs/51602599712)
at `085832a0cb4828379939ea4d8f4ccfdc7263dc80`.
