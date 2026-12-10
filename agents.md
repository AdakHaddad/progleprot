# agents.md — Rules for coding agents on this repo

Project: generic protocol discovery + emulator chip (Tiny Tapeout IHP CMOS5L, 8x4 tiles). Read plan.md, architecture.md, model-record.md and verification.md first.

## Ground rules
1. **Never claim something works without running it.** A block is done only when its testbench passes, a synthesis area number is recorded, and the result is written in the status log (verification.md).
2. **Interfaces are frozen:** model-record.md (the model record) and the event-stream format in architecture.md. Do not change them in a feature branch. Propose changes in a separate PR labelled `interface`.
3. **Stay in your lane.** Only edit files in your track's folders (see tasks.md). Shared files (Makefile, top-level RTL, docs) are edited only by the integration track.
4. **Report honestly.** If a test fails or the area is over budget, say so. Never weaken a test to make it pass; explain why instead.
5. **Silent-wrong is the worst failure.** Any ambiguous inference must set a flag in the model record, never guess.
6. **Area gate:** every PR states cells and flops for each block it changes (Yosys generic is fine until the IHP flow works). A change that grows its block by more than 20% needs an explicit note.

## Layout (target)
```
rtl/            synthesizable Verilog, one module per file (snake_case names)
sim/            testbenches (tb_<block>.v) and trace generators
ref/            Python reference model (generates traces + expected models)
scripts/        asm, tuning-word calc, flow helpers
firmware/       emulator CPU programs
formal/         SymbiYosys .sby files and properties
docs/           plan.md, architecture.md, model-record.md, verification.md, prior-art.md
```

## Commands (fill in the TT/IHP flow lines after week 1)
```
make sim        # all block testbenches (iverilog -g2012)
make noise      # jitter/glitch suite;  make stress / make limits for harder runs
make synth      # Yosys generic area report
make formal     # SymbiYosys properties
make mutate     # mutation testing on changed blocks
make demo       # end-to-end discovery -> config -> echo (simulation)
```
TT flow: <add the exact commands/CI workflow once the template builds>

## RTL style
- Verilog-2001/SV-light, synchronous logic, async active-low reset `rst_n`, no latches.
- Do not use SystemVerilog keywords as identifiers (`bins` broke Icarus once).
- Parameters for widths; avoid hidden magic numbers; comment the timing assumptions.
- Every module with state has a testbench; random tests print their seed.

## Hardcaml rules (if the week-1 go/no-go says go)
- Hardcaml sources live in hc/; generated Verilog goes to rtl/gen/ and is **committed** (the TT flow consumes Verilog). Never hand-edit generated files.
- Every Hardcaml block must pass the existing Verilog testbench on its generated output, in addition to any Hardcaml-native tests.
- Do not claim a Hardcaml library or function exists without checking the docs or compiling it. Record the exact versions (opam switch export) in the repo.
- If a Hardcaml task is blocked for more than half a day, report it and fall back to Verilog for that block.

## AI usage log
Competition rules require describing how AI tools were used. After every agent task append a line to ai-usage-log.md: date, track/task, tool, what it produced, what the human reviewed or changed.

## Testing standard
- Directed test for each behaviour, plus constrained-random with jitter and glitch injection for any inference block.
- A reference model (ref/) generates ground truth; compare, don't eyeball.
- New tests must be shown to FAIL on at least one injected bug (mutation) before they are trusted.
- Real-signal behaviour is unproven until the Basys3 demo; label simulation results as simulation.

## PR checklist
- [ ] testbench passes (paste the summary line)
- [ ] area numbers for changed blocks
- [ ] no edits outside my track's folders (or an `interface` label)
- [ ] verification.md status log updated
- [ ] limits and failures noted honestly
