# hardcaml.md — Hardcaml adoption plan

Why: the competition page says Jane Street uses Hardcaml and wants to see the languages and verification techniques entrants use. It is encouraged, not required. The Tiny Tapeout template takes Verilog, so Hardcaml must emit Verilog.

## Week-1 spike (Dec 7-13)
1. Install OCaml via opam, plus dune and Hardcaml (and its test/waveform libraries). Record the opam switch export. TO VERIFY: exact package names and versions in the current Hardcaml docs.
2. Hello-world: a small circuit (counter) that generates Verilog; simulate with iverilog.
3. Port edge_interval and log_bucket. Generate Verilog.
4. Differential test: run the existing tb_m1.v against the generated modules (swap files, same module names/ports).
5. Compare cells/flops with the hand-written Verilog via Yosys.
6. Write a Hardcaml-native test for log_bucket (all 65K inputs vs a reference function).

## Go/no-go criteria (decide by Dec 13)
GO if: toolchain works on your machine, ported blocks pass the existing testbenches, area within 10%, and the spike took no more than about 2 working days.
NO-GO if: toolchain issues or learning curve eat more than 3 days. Then stay in Verilog, keep the spike as a documented experiment, and say so honestly in the write-up.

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
