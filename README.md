![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg) ![](../../workflows/fpga/badge.svg) [![Architecture diagram of adakhaddad/progleprot](https://gitdiagram.com/adakhaddad/progleprot/diagram.png)](https://gitdiagram.com/adakhaddad/progleprot?utm_source=readme&utm_medium=picture) [![Architecture diagram](https://gitdiagram.com/diagram-badge.svg)](https://gitdiagram.com/adakhaddad/progleprot?utm_source=readme&utm_medium=badge)

# Protocol Discovery + Emulator ASIC (Tiny Tapeout IHP CMOS5L)

**Nuntius speaks protocols you program. This chip figures out the ones you don't know, then speaks them.**

The design combines an 8-input discovery engine, a frozen 128-bit **Model Record** ([model-record.md](model-record.md)), and a programmable 16-bit emulator core. A host-side Model Record compiler emits executable firmware for `emu_top`. Automatic discovery-to-firmware integration remains open. Trace playback is a separate simulation prototype. Discovery reports ambiguity through `unknown`, `ambig_flags`, and `confidence`.

- [Tiny Tapeout Datasheet](docs/info.md)
- [Model Record Spec (G0)](model-record.md)
- [Verification Log](verification.md)
- [Pre-Registered Hold-Out List (B4)](docs/holdout.md)
- [Hardcaml Adoption & Go/No-Go](hardcaml.md)
- [AI Usage Log](ai-usage-log.md)

[Interactive documentation and hardware guides](https://adakhaddad.github.io/progleprot/) · [Website source and local setup](website/README.md)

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

[View full repository architecture diagram](https://gitdiagram.com/adakhaddad/progleprot)

```text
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

## Verification and hardware status

- **Simulation:** Discovery, stress, Hardcaml, NCO, generated configuration, Basys3 loader and framed I2S tests pass. The UART echo fixture and raw trace player are separate simulation prototypes.
- **Basys3:** The generated GPIO handshake ran on a JA1–JA2 loopback. A firmware-configured I2S transmitter also drove a PCM5102A. The [scope photo](docs/evidence/pcm5102a-lrout-scope.png) shows 440.096 Hz at the reported LROUT probe point.
- **Tiny Tapeout:** [Run 54](https://github.com/AdakHaddad/progleprot/actions/runs/51602599712) passed GDS, precheck, gate-level simulation and viewer for the framed I2S RTL. Matching tests and docs passed. IHP mapped synthesis area was 397,553.45 µm².
- **Limits:** The I2S test uses a dedicated transmitter configured by firmware. Discovery output is not automatically compiled into firmware on the chip. Arbitrary protocol behavior and physical UART/SPI/I2C peripheral transactions remain unverified. See [verification.md](verification.md) and the [submission write-up](docs/submission.md).

[Submission write-up](docs/submission.md) · [Current ISA](isa.md) · [Firmware guide](FIRMWARE_GUIDE.md) · [Hardware demo](docs/demo-script.md)

Earlier routed IHP render

![Routed Tiny Tapeout IHP GDS Render](docs/gds_render.png)

## Basys3 discovery experiment

The [discovery capture guide](docs/basys3-discovery.md) covers the separate JB observation inputs, UART readout, firmware export, and remaining physical checks.
