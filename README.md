![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg) ![](../../workflows/fpga/badge.svg)

# Protocol Discovery + Emulator ASIC (Tiny Tapeout IHP CMOS5L)

**Nuntius speaks protocols you program. This chip figures out the ones you don't know, then speaks them.**

The design combines an 8-input discovery engine, a frozen 128-bit **Model Record** ([model-record.md](model-record.md)), a host-side Model Record-to-program compiler, and a programmable 16-bit emulator core. The compiler emits firmware for the real `emu_top`; its generated GPIO request/ack transaction passes integrated simulation. The Basys3 loader has also run that generated program with a JA1–JA2 loopback. This proves loading and pin-level transaction behavior, but no real peripheral transaction has been demonstrated yet. Discovery reports ambiguity through `unknown`, `ambig_flags`, and `confidence`.

- [Tiny Tapeout Datasheet](docs/info.md)
- [Model Record Spec (G0)](model-record.md)
- [Verification Log](verification.md)
- [Pre-Registered Hold-Out List (B4)](docs/holdout.md)
- [Hardcaml Adoption & Go/No-Go](hardcaml.md)
- [AI Usage Log](ai-usage-log.md)

## Quick Start (One-Command Demo)

```bash
make demo           # Simulation pipeline: discovery, config generation, UART fixture, trace tests
make host_trace_test # Compile CSV and replay it through a separate simulated host/player top
make disc           # A1/A2/A3 + C4 discovery testbenches (iverilog)
make stress         # 10-variant jitter/glitch/hold-out suite (0 silent-wrong)
make hc_test        # Hardcaml-native tests (dune runtest)
make nco_test       # NCO tuning-word, reference model, and compiler self-tests
make emu_config_test # Run generated configuration and a full GPIO transaction in emu_top
make basys3_loader_test # Verify Basys3 UART WRITE/START framing
make mutate         # M1 mutation testing
```

## Architecture

```
pin_in[7:0] ──► disc_top ──► 8x16-bit G0 Model Record ──► model_to_config.py
                                                                │
                                                                ▼
Host firmware loader ───────────────────────────────────────► emu_top
                                                        (CPU + timers + pin matrix)
```

| Layer | Location | Notes |
|---|---|---|
| Hardcaml discovery sources | `hc/` | `edge_interval`, `log_bucket`, `async_framer`, `clock_infer`, `pin_role_infer` |
| Committed generated Verilog | `rtl/gen/` | Synthesized directly by Tiny Tapeout & Vivado (no OCaml needed to build) |
| Top-level integration | `rtl/disc_top.v`, `rtl/emu_top.v`, `rtl/tt_um_protocol_emu.v` | `ihp-sg13cmos5l`, `8x4` tiles, 50 MHz |
| Reference model & traces | `ref/` | `model_record.py`, `trace_gen.py`, `encoding_ref.py` |
| Basys3 FPGA demo | `fpga/basys3/` | `build_vivado.tcl` + USB-UART `CMD 0x03` readout (`scripts/basys3_read_model.py`) |
| Formal properties | `formal/` | SymbiYosys `.sby` suites for `histogram` saturation and `pin_matrix` tri-state safety |

## Current Status (Honest)

- **Simulation verified:** `make emu_config_test`, `make basys3_loader_test`, `make nco_test`, and `make tt_host_test` pass on the merged integration. `make demo` also includes discovery/configuration examples; its standalone UART echo fixture is distinct from the new integrated module-transaction test.
- **Basys3 hardware proof (`D2`, partial):** The generated firmware was UART-loaded and executed with JA1 looped to JA2. It sampled low/high responses as `R5=0x00FC` and `R6=0x00FF`. This validates the loader and GPIO handshake; no real UART/SPI/I2C peripheral has been tested.
- **Tiny Tapeout physical-design flow:** GDS run [51350919527](https://github.com/AdakHaddad/progleprot/actions/runs/51350919527) passed GDS, precheck, gate-level simulation, and viewer on commit `95bee57`. The docs and RTL test jobs passed as well. This confirms the merged RTL builds and passes the Tiny Tapeout flow, not that a real peripheral has been emulated.

### Product completion status

The project has a passing Tiny Tapeout GDS/precheck and integrated emulator transaction simulation. Remaining product proof is a transaction against an actual peripheral, plus a polished end-to-end demonstration connecting a captured discovery Model Record to appropriate firmware and the target. The separate raw trace player remains a simulation prototype, limited to 64 recorded digital states, and is not included in the GDS source list. See [FIRMWARE_GUIDE.md](FIRMWARE_GUIDE.md) and [verification.md](verification.md) for precise limits.

![Routed Tiny Tapeout IHP GDS Render](docs/gds_render.png)
