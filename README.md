![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg) ![](../../workflows/fpga/badge.svg)

# Protocol Discovery + Emulator ASIC (Tiny Tapeout IHP CMOS5L)

**Nuntius speaks protocols you program. This chip figures out the ones you don't know, then speaks them.**

Connect up to 8 unknown digital pins. The discovery engine infers **timing, framing, clock pin, sample edge, and pin roles** into a frozen 128-bit **Model Record** ([model-record.md](model-record.md)), and a compiler turns it into `timer_coproc` (24-bit NCO) and `pin_matrix` settings for the built-in 16-bit emulator core. Ambiguous or unknown links set explicit flags (`unknown`, `ambig_flags`, `confidence`) — never a silent guess.

- [Tiny Tapeout Datasheet](docs/info.md)
- [Model Record Spec (G0)](model-record.md)
- [Verification Log](verification.md)
- [Pre-Registered Hold-Out List (B4)](docs/holdout.md)
- [Hardcaml Adoption & Go/No-Go](hardcaml.md)
- [AI Usage Log](ai-usage-log.md)

## Quick Start (One-Command Demo)

```bash
make demo      # End-to-end: emu_top + disc_top -> 8x16b Model Record -> C3 config
make disc      # A1/A2/A3 + C4 discovery testbenches (iverilog)
make stress    # 10-variant jitter/glitch/hold-out suite (0 silent-wrong)
make hc_test   # Hardcaml-native tests (dune runtest)
make nco_test  # NCO tuning-word, reference model, and compiler self-tests
make mutate    # M1 mutation testing
```

## Architecture

```
pin_in[7:0] ──► disc_top (M1 + A1 + A2 + A3, Hardcaml -> rtl/gen/*.v)
                   │  8x16-bit G0 Model Record (dbg_reg_idx 0x8..0xF)
                   ▼
             model_to_config.py (C3) ──► timer_coproc (8x 24-bit NCO)
                                     └──► pin_matrix (8x8 crossbar)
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

- **Simulation verified:** `make demo`, `make disc`, `make stress` (10/10 variants, 0 silent-wrong), `make hc_test`, `make nco_test`, and `make tt_sim` pass.
- **Basys3 hardware demo (`D2`):** Pending board access; Vivado script and USB-UART host readout (`scripts/basys3_read_model.py`) are ready.
- **Tiny Tapeout GDS (`gds.yaml`, `docs.yaml`, `test.yaml`):** ✅ **ALL PASS** on `ihp-sg13cmos5l` (`gds` 94m, `precheck` 65m, `gl_test` 38s, `viewer` 31s, `docs` 51s, `test` 17s; `prog_ram` 128×16-bit, no external SRAM macro).

![Routed Tiny Tapeout IHP GDS Render](docs/gds_render.png)
- **Real-world signals:** All results above are **simulation** until proven on Basys3 hardware.
