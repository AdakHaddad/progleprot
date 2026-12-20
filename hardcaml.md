# hardcaml.md — Hardcaml adoption plan

Why: the competition page says Jane Street uses Hardcaml and wants to see the languages and verification techniques entrants use. It is encouraged, not required. The Tiny Tapeout template takes Verilog, so Hardcaml must emit Verilog.

## Week-1 spike (Dec 7-13)
1. Install OCaml via opam, plus dune and Hardcaml (and its test/waveform libraries). Record the opam switch export. TO VERIFY: exact package names and versions in the current Hardcaml docs.
2. Hello-world: a small circuit (counter) that generates Verilog; simulate with iverilog.
3. Port edge_interval and log_bucket. Generate Verilog.
4. Differential test: run the existing tb_m1.v against the generated modules (swap files, same module names/ports).
5. Compare cells/flops with the hand-written Verilog via Yosys.
6. Write a Hardcaml-native test for log_bucket (all 65K inputs vs a reference function).

## Week-1 spike status (2026-12-20)
1. **Toolchain (`H1`):** Installed & exported in `hc/opam.export` (`ocaml 5.2.0`, `dune 3.24.2`, `hardcaml v0.17.0`, `hardcaml_waveterm v0.17.0`, `ppx_hardcaml v0.17.0`).
2. **Hello-world (`H1`):** `hc/hello_counter.ml` -> `rtl/gen/hello_counter.v`, passed `hc_test/tb_hello_counter.v` (`count = 5`).
3. **Ported M1 blocks (`H2`):** `hc/edge_interval.ml` and `hc/log_bucket.ml` -> `rtl/gen/*.v` with parameter-compatible wrappers.
4. **Differential test (`H2`):** `sim/tb_m1.v` passes identically on both hand-written Verilog and Hardcaml-generated Verilog (PASS A–E).
5. **Hardcaml-native tests (`H5`):** `hc_test/test_m1_hc.ml` passes all 65,536 `log_bucket` inputs vs reference & monotonicity, plus `edge_interval` measurement.
6. **New blocks built in Hardcaml (`A1–A3`):** `async_framer.ml`, `clock_infer.ml`, `pin_role_infer.ml` all emit clean Verilog in `rtl/gen/` and pass `make hc_test`, `make disc`, `make stress` (10/10), and `make demo`.
7. **Area gate (`H3` — recorded from TT `gds.yaml`):** Full chip (`tt_um_protocol_emu` incl. `disc_top` Hardcaml blocks + `emu_top` + `prog_ram(128)`) synthesizes to `20,957` cells (`385,397 µm²`, `3,857` flops) and places at **`40.32%` utilization** (`27,689` stdcells, `487,081 µm²`) with **`fmax = 75.08 MHz`** (slow corner), `0` DRC, `0` LVS, `0` antenna.

## Go/no-go criteria (decide by Dec 13)
GO if: toolchain works on your machine, ported blocks pass the existing testbenches, area within 10%, and the spike took no more than about 2 working days.
NO-GO if: toolchain issues or learning curve eat more than 3 days. Then stay in Verilog, keep the spike as a documented experiment, and say so honestly in the write-up.

**Final status:** **GO** — all 5 discovery blocks authored in Hardcaml, committed Verilog in `rtl/gen/`, differential + 10-variant stress tests pass, and full TT `ihp-sg13cmos5l` GDS/precheck/GL test pass cleanly at `40.32%` utilization (`75.08 MHz` slow corner).

## If GO
- New blocks (generic framer, clock/pin-role inference, compiler) are written in Hardcaml.
- Existing M1/M2 Verilog stays as the reference implementation; port only if time allows.
- Generated Verilog is committed in rtl/gen/ with the generator, so the repo builds without OCaml (CI can regenerate and diff).

## Verification story to tell
- Differential testing: hand-written Verilog vs generated Verilog on the same constrained-random and noise suites
- Hardcaml-native tests on ported blocks
- Formal properties on generated Verilog (SymbiYosys)
- Mutation testing on the testbenches
- AI-assisted: agent-written tests accepted only after they fail on an injected bug; every use logged in ai-usage-log.md

## Risks
- Learning curve and toolchain setup (cannot be rushed)
- Hardcaml-generated Verilog may name signals awkwardly and complicate debugging; keep waveforms and the model record names readable
- Time: every hour on Hardcaml is an hour not spent on the TT flow, which is the true bottleneck
