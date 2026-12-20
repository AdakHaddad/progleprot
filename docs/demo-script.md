# Live Demo Script (Basys3 + PCM5102 + USB-UART)

## 1. Pitch (30 seconds)
> "Nuntius speaks protocols you program. This chip figures out the ones you don't know, then speaks them."

Show [docs/gds_render.png](gds_render.png): real **Tiny Tapeout IHP CMOS5L** silicon (`8x4` tiles, `40.32%` utilization, `fmax = 75.08 MHz` slow corner, **`0` DRC / `0` LVS / `0` antenna**, `16.11 mW`).

## 2. Build & Program Basys3 (one time before demo)
```bash
cd fpga/basys3
vivado -mode batch -source build_vivado.tcl
```
Program `basys3_proto_emu.runs/impl_1/basys3_protocol_emu.bit` via Vivado Hardware Manager or `djtgcfg`.

## 3. Wiring (PCM5102 DAC — no MCLK needed)
- **Power:** `JB12 (3.3V)` → `VCC`, `JB11 (GND)` → `GND`
- **Pads on PCM5102:** `SCK=GND`, `FMT=GND`, `FLT=GND`, `DEMP=GND`, `XSMT=3.3V` (unmute)
- **Signals:** `JA1` → `BCK`, `JA2` → `LCK`, `JA3` → `DIN` (for firmware drive) or jumper unknown source into `JA[7:0]` (for discovery)

## 4. Demo Flow
1. **Live Discovery (Simulation fallback or real hardware):**
   - Fallback (always works, zero wiring): `make demo`
     - Shows `emu_top + disc_top` discovering an unknown UART stream (`MR[0..7] = 9f00 0064 0000 0070 0800 0110 0000 0300`) and compiling it into `Timer0` (`NCO_CLK`, `tuning_word=0x028F5C`).
   - Hardware (Basys3 USB-UART readout):
     ```bash
     python3 scripts/basys3_read_model.py --port /dev/ttyUSB1
     ```
2. **Honest Failure Reporting:**
   - Run `make stress` to show all 10 variants passing with **0 silent-wrong** — including `ambig_tie_2pin`, which explicitly reports `unk=1 amb_clk=1 amb=0x05 conf=2` instead of guessing.
3. **Hardcaml Verification Story:**
   - Show `make hc_test` (`log_bucket` exhaustively tested on all 65,536 inputs; `A1/A2/A3` authored in OCaml/Hardcaml with committed Verilog in `rtl/gen/`).

## 5. Questions Judges Will Ask
- **Why not a separate `.v` for I2S?** Using the emulator chip's own `timer_coproc` (24-bit NCO) + CPU firmware proves the chip itself is programmable; `i2s_pcm5102_gen.v` would only be needed as an *external* test-signal generator.
- **How were AI tools used?** Point directly to [ai-usage-log.md](../ai-usage-log.md) — including bugs caught (wrong legacy NCO tuning words in `i2s_clocks.s`/`PROJECT_SUMMARY.md`, `A3` single-wire bug, Yosys multi-driver/latch errors).
