# Learn the protocol emulator

This is a study path for understanding the project well enough to explain its architecture, implementation, development history, and evidence. Read one section at a time, then close the page and explain the idea from memory. Use the website’s **Code walkthrough** presentation after the first RTL pass.

## The one-minute model

The chip has two related jobs. Its discovery block observes eight digital inputs and writes a compact Model Record describing measured signal properties. Separately, a small CPU runs firmware that configures eight timing channels and an eight-pin routing matrix. A host loads that firmware through SPI. A host-side Python compiler can turn supported Model Records into starter programs. The host compiler is software outside the chip; the RTL does not infer and synthesize a complete protocol implementation by itself.

```text
       external signals                         host computer
              │                                      │
      ui_in[7:0]                              SPI load / start
              │                                      │
   ┌──────────▼──────────┐                 ┌─────────▼─────────┐
   │   discovery RTL     │                 │ model_to_config.py│
   │ timing + inference  │                 │ record → firmware │
   └──────────┬──────────┘                 └─────────┬─────────┘
              │ Model Record                          │ program words
              │                                       │
   ┌──────────▼───────────────────────────────────────▼─────────┐
   │ emu_top: program RAM → CPU → timer/NCO channels → pin matrix│
   └──────────────────────────────────────────────┬─────────────┘
                                                  │
                                            uo_out[7:0]
```

The discovery path and execution path connect through a host workflow. They are not a magic automatic compiler loop inside the submitted ASIC.

## Read in this order

| Pass | Read | Your goal |
|---|---|---|
| 1. Boundary | [`rtl/tt_um_protocol_emu.v`](../rtl/tt_um_protocol_emu.v) | Explain every package bus and what the wrapper exposes. |
| 2. System | [`rtl/emu_top.v`](../rtl/emu_top.v) | Trace reset, program loading, CPU, timer, and pin output. |
| 3. Computation | [`rtl/cpu_core.v`](../rtl/cpu_core.v) and [`isa.md`](../isa.md) | Explain fetch/decode/execute/writeback and one firmware instruction. |
| 4. Timing and pins | [`rtl/timer_coproc.v`](../rtl/timer_coproc.v), [`rtl/pin_matrix.v`](../rtl/pin_matrix.v) | Explain how a timer signal becomes a selected output pin. |
| 5. Observation | [`rtl/disc_top.v`](../rtl/disc_top.v), [`model-record.md`](../model-record.md) | Explain what was measured and how uncertainty is represented. |
| 6. Host/build | [`rtl/host_if.v`](../rtl/host_if.v), [`scripts/model_to_config.py`](../scripts/model_to_config.py) | Separate the SPI loader from model compilation. |
| 7. Evidence | [Submission write-up](submission.md), [`verification.md`](../verification.md) | State exactly what passed and what each result does not prove. |

The architecture and verification docs contain historical material. Follow their links to current RTL and submission evidence when details disagree.

## 1. Start at the real chip boundary

Open `rtl/tt_um_protocol_emu.v`. This is the Tiny Tapeout wrapper and the best starting point for the submitted design.

- `ui_in[7:0]` carries eight protocol input bits into the core.
- `uo_out[7:0]` carries outputs masked by their output-enable bits.
- `uio_in[0:2]` are host SPI SCK, MOSI, and active-low CS.
- `uio_out[3]` is host SPI MISO. `uio_out[4]`, `[5]`, and `[6]` report CPU running, CPU error, and discovery valid.
- `uio[7]` is reserved. The wrapper drives status outputs with `uio_oe`.

Answer aloud: Which pins connect a target peripheral, and which pins are for loading firmware? What does the wrapper expose as status? Why can discovery inputs and host SPI exist at the same time?

## 2. Follow `emu_top` from load to output

In `rtl/emu_top.v`, find these named instances and trace their signals:

1. `host_if` converts SPI transactions into program-RAM writes and a start event.
2. `prog_ram` stores 16-bit instructions; the CPU fetches through `cpu_prog_addr` and `cpu_prog_data`.
3. `cpu_core` executes the program and writes memory-mapped timer and pin registers.
4. `timer_coproc` contains one timing channel per pin. A 24-bit phase accumulator produces NCO output; the tuning word controls its frequency.
5. `pin_matrix` chooses CPU or timer sources, pin direction, and pin input readback.
6. `disc_top` is instantiated as a separate measurement block. Its record is available through the debug selection.

Walk one output end to end: firmware writes a timer configuration; the timer produces a waveform; pin-matrix selection and direction choose where it goes; the wrapper masks that output with `pin_oe`.

Use `rg -n 'u_cpu|u_timers|u_pin_matrix|u_host_if|g_discovery|pin_out' rtl/emu_top.v` to jump between these blocks. Read the actual case statements and register decode in RTL instead of trusting every table in the older architecture document.

## 3. Understand discovery without overstating it

`disc_top` combines measurement and inference blocks. The Model Record is eight 16-bit words (128 bits total). Read [`model-record.md`](../model-record.md) alongside the record-writing RTL. Validity means the measurement completed; it does not mean every protocol property is known. Confidence and ambiguity fields matter. Capture representative traffic, including different values and idle intervals, before trusting a proposed role or timing.

The host tool `scripts/model_to_config.py` parses a record and emits a bounded configuration program for supported fields. It rejects records marked invalid or unknown and warns about ambiguity. It does not automatically synthesize a complete state machine for arbitrary protocols. A timed trace player, when used, is another bounded path and should not be described as general responsive firmware.

Practice explaining this distinction in one sentence: **discovery measures and reports; firmware configures the emulator; the host helps convert a reviewed record into a starter program.**

## 4. Read one firmware line into hardware

Open [`firmware/pcm5102_i2s.s`](../firmware/pcm5102_i2s.s) beside `rtl/cpu_core.v`, `rtl/timer_coproc.v`, and `rtl/pin_matrix.v`.

For each instruction, write down:

1. its 16-bit encoding (see `scripts/asm.py` and `isa.md`);
2. which CPU register or peripheral address it reads or writes;
3. what register changes in the timer or pin matrix;
4. what physical signal should change, and when.

`LUI`/`ORI` assemble constants. `STORE` writes to a memory-mapped peripheral address. A timer write sets timing state; a pin selection and direction route the generated signal. This is the core pattern to learn before attempting an unfamiliar protocol.

Then inspect [`scripts/pcm5102_i2s.py`](../scripts/pcm5102_i2s.py) and [`sim/tb_pcm5102_i2s.v`](../sim/tb_pcm5102_i2s.v). The generator builds an I²S program, and the testbench checks the emitted clocks and serialized fixture. The user also reported a 440 Hz analog PCM5102A LROUT measurement on the Basys3 proof. The Basys3 is an FPGA containing shared RTL; it is useful evidence for the RTL behavior, but it is not the fabricated ASIC.

## 5. Keep evidence categories separate

When presenting a result, name its evidence type and boundary:

| Evidence | What it supports | What it does not establish |
|---|---|---|
| RTL unit/integrated simulation | The tested logic and scenario behaved as asserted in simulation. | Untested peripherals, arbitrary protocols, or silicon operation. |
| GitHub Actions / physical-design run | The exact workflow artifacts and checks reported by that run. | Board-level analog behavior unless specifically measured there. |
| Basys3 + PCM5102A scope observation | The shared RTL programmed into an FPGA produced the observed I²S-related signal in that setup. | That the fabricated ASIC has already been measured. |
| GDS/layout explorer | The routed physical implementation and selected geometry/layers. | Functional correctness by itself. |
| Fabricated-device test | Behavior of the physical ASIC under stated setup and conditions. | Behavior beyond the tested cases and operating limits. |

The scope readout reported by the user is approximately 440.095–440.096 Hz at LROUT relative to AGND. Quote it as a reported board demonstration, with the photo and setup in [`docs/submission.md`](submission.md), not as post-fabrication silicon proof.

## 6. Reconstruct the development story

Read the repository history as a sequence of questions answered by code:

```bash
git log --oneline --decorate -20
git show --stat 84b44b2
git show --stat 95bee57
git show --stat f206be8
git show --stat d401c9f
```

Those milestones cover the CPU and early protocol work, generated emulator programs and the Basys3 loader, I²S/PCM5102A replay, and the presentation walkthrough. For each commit, say: **what problem was being solved, which files changed, what test or artifact demonstrates it, and what remains outside that proof?** Check the local log because abbreviated commit IDs can differ if history changes.

Useful commands to orient yourself:

```bash
git status -sb
git log --oneline -12
rg -n 'module |always @|case \(' rtl/cpu_core.v rtl/emu_top.v
rg -n 'emu_config_test|pcm5102_i2s_test|tt_host_test|host_trace_test' Makefile
```

Use the Makefile target descriptions as the source of truth for what a test exercises. `make host_trace_test` uses a distinct host/player simulation path. `make emu_config_test` generates a UART-derived configuration, loads it through `emu_top`’s board-style host write path, starts the CPU, checks timer and pin-matrix registers, then samples GPIO request low and high. Its acknowledgement is a testbench loopback model derived from the request output; it is not a real peripheral. Avoid turning a passing fixture into a broader claim than its assertions support.

## A four-session study plan

### Session 1 — draw the system (30–45 minutes)

Read the wrapper and `emu_top`. Draw the two paths: host-to-program-RAM-to-CPU, and input-pins-to-discovery-to-Model-Record. Add the timer-to-matrix-to-output path. Label every external bus. Explain the drawing without reading.

### Session 2 — trace a firmware write (45 minutes)

Choose one `STORE` in the I²S program. Follow decode, address generation, peripheral write enable, register update, waveform, and output pin. Mark each source file and module. If a step is unclear, trace the wire name with `rg` and read both its driver and receiver.

### Session 3 — learn discovery and the compiler boundary (30–45 minutes)

Read the record layout and inference RTL. Run `make emu_config_test` and inspect its recipe in the Makefile and assertions in `sim/tb_emu_generated_config.v`. List what the record says, what the compiler maps, and what still needs human firmware design or verification.

### Session 4 — rehearse claims with evidence (30 minutes)

Read the submission write-up and verification log. Make a three-column sheet: claim, evidence link/test, limitation. Practice the short explanation below, then open the website presenter’s **Code walkthrough** and talk through several source excerpts without reading the notes.

## Three-minute lecturer explanation

> This project combines digital protocol measurement with a small programmable emulator. At the Tiny Tapeout boundary, eight inputs observe a target and eight outputs can drive selected signals; a separate SPI interface loads firmware. The discovery RTL measures timing and framing clues and exposes them as a 128-bit Model Record with confidence and ambiguity information. A host-side compiler can translate supported, reviewed model fields into starter timer and pin configuration. The emulator core is a 16-bit CPU, program RAM, eight timer/NCO channels, and an eight-pin routing matrix. Firmware configures those blocks to generate or handle a transaction. We tested the RTL in simulation and demonstrated an I²S/PCM5102A tone through the same RTL on a Basys3 FPGA, with an approximately 440 Hz LROUT scope reading. That FPGA test supports the RTL path, but it is not a measurement of fabricated silicon. Discovery also does not auto-generate a complete arbitrary protocol state machine; that remains bounded by the compiler and firmware we implement.

Change the wording if the submitted revision or evidence links change. Do not memorize details you cannot trace to a source or result.

## Self-check questions

Try these from memory. If you cannot answer one, return to the named file and trace the signal rather than memorizing the paragraph.

1. What is the top module used by Tiny Tapeout, and what are its input/output buses?
2. How does firmware get into program RAM, and what event starts execution?
3. Which module turns a tuning word into an output clock?
4. How does the pin matrix select which timer reaches a pad?
5. What does the Model Record encode, and how does it report uncertainty?
6. Which part of the record-to-program flow runs on the host?
7. What exact transaction does the integrated configuration test exercise?
8. What did the Basys3/PCM5102A scope evidence show?
9. What does the FPGA evidence fail to prove about the ASIC?
10. What is required before claiming support for a new responsive protocol?

## My notes

Write in your own words after each study session:

- **Architecture I can now explain:**
- **One signal path I traced end to end:**
- **Evidence I can point to:**
- **Limit I need to state clearly:**
- **Question to investigate next:**
