![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg) ![](../../workflows/fpga/badge.svg)

# Protocol Discovery + Emulator ASIC (Tiny Tapeout IHP CMOS5L)

**Nuntius speaks protocols you program. This chip figures out the ones you don't know, then speaks them.**

The design combines an 8-input discovery engine, a frozen 128-bit **Model Record** ([model-record.md](model-record.md)), and a programmable 16-bit emulator core. The repository has simulation prototypes for model-to-config compilation and trace playback; the discovery result is **not yet automatically compiled into and applied by the on-chip emulator**. Discovery reports ambiguity through `unknown`, `ambig_flags`, and `confidence`.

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
make mutate         # M1 mutation testing
```

## Architecture

```
pin_in[7:0] ──► disc_top ──► 8x16-bit G0 Model Record
                                  │
                                  ▼
                         model_to_config.py ──► host-side config output
                                                (not applied on-chip yet)

Host-loaded program ──► emu_top (CPU + timers + pin matrix)
                        (separate from the demo's standalone UART fixture)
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

- **Simulation verified:** `make demo`, `make disc`, `make stress` (10/10 variants, 0 silent-wrong), `make hc_test`, `make nco_test`, and `make tt_sim` pass. The UART discovery-to-echo portion uses a standalone echo fixture; it is not an integrated protocol emulator.
- **Basys3 hardware demo (`D2`):** Pending board access; Vivado script and USB-UART host readout (`scripts/basys3_read_model.py`) are ready.
- **Tiny Tapeout physical-design flow:** GDS generation, precheck, gate-level simulation, viewer, docs, and RTL test previously passed for the configured `tt_um_protocol_emu` sources on `ihp-sg13cmos5l`. This means the submitted RTL can be synthesized and routed under the flow; it does **not** mean the complete protocol-emulation product is implemented or hardware-validated. The current cocotb test now checks SPI WRITE/RUN and discovery-valid after synthetic UART-like input on pin 0. That expanded test passed locally against RTL; it has **not yet been rerun against the gate-level netlist**. The design uses generic `emu_top` and 128×16-bit program RAM, not the separate host trace-player prototype or an IHP SRAM macro.

### Product completion status

The project is **not complete** against its stated goal yet. The shipped Tiny Tapeout wrapper includes discovery RTL, but the asynchronous interval/framing path in `disc_top` is currently connected to input pin 0 with fixed 8N1 settings. The Python Model Record compiler is not integrated into an automatic on-chip configure-and-replay flow. The host trace player is a separate simulation top, limited to 64 recorded digital states, and is not included in the GDS source list. Generic request/response behavior for arbitrary protocols, a verified target-module transaction, gate-level verification of the expanded discovery test, and a real-board demo remain unfinished. A green workflow badge or routed GDS render means only that the configured RTL passed that particular flow; it is not the product-completion checklist. See [FIRMWARE_GUIDE.md](FIRMWARE_GUIDE.md) and [verification.md](verification.md) for precise limits.

![Routed Tiny Tapeout IHP GDS Render](docs/gds_render.png)
- **Real-world signals:** All results above are **simulation** until proven on Basys3 hardware.
