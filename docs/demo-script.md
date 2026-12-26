# Live Demo Script (Basys3 + PCM5102A + USB-UART)

## Current proof status

The PCM5102A firmware image assembles and passes an integrated `emu_top` simulation with an I2S receiver decoding the sample words. After loading the framed image on the Basys3, the user reported approximately 440 Hz at LROUT relative to AGND. The [scope photo](evidence/pcm5102a-lrout-scope.png) shows 440.096 Hz on the display. The wiring is outside the photo.

## 1. Build and verify the I2S image

```bash
make pcm5102_i2s_test
python3 scripts/pcm5102_i2s.py \
  --program-bin-out /tmp/pcm5102_i2s.bin \
  --json-out /tmp/pcm5102_i2s.json
```

The assembler's 50-word image must match the generated binary. The simulation checks the programmed timer words, output routes, clock rates and decoded I2S samples over 3 ms. LRCK is divided from BCK. DIN carries 16-bit samples with a 440 Hz square test pattern on both channels.

## 2. Program the Basys3

Build the Basys3 bitstream with Vivado if the current image is not already programmed:

```bash
cd fpga/basys3
vivado -mode batch -source build_vivado.tcl
```

Program `basys3_protocol_emu.bit` using Vivado Hardware Manager. The board loader uses the USB-UART port, typically `/dev/ttyUSB1`.

## 3. Wire the PCM5102A

Remove the JA1–JA2 loopback jumper first. Connect:

| Basys3 | PCM5102A module |
|---|---|
| JA1 | BCK |
| JA2 | LCK/LRCK |
| JA3 | DIN |
| GND | GND |

Power the breakout only at the VCC voltage specified for that breakout. The PCM5102A IC uses 3.3 V analog/charge-pump rails and 1.8 V or 3.3 V digital logic; a module's VCC input may have its own regulator. The Basys3 I/O signals are 3.3 V. If exposed, strap `FMT` low for I2S, `SCK` low for internal PLL mode without MCLK, `FLT` and `DEMP` low, and `XSMT` high to unmute. See the [TI PCM5102A datasheet](https://www.ti.com/lit/ds/symlink/pcm5102a.pdf) and the module board's own supply notes.

## 4. Load the emulator program

From the repository root:

```bash
python3 scripts/uart_load_firmware.py \
  --port /dev/ttyUSB1 --firmware /tmp/pcm5102_i2s.bin
```

The program configures timer 0 for BCK, timer 1 for LRCK, and timer 2 for serialized DIN, then routes them to emulator pins 0–2 (JA1–JA3). Reload the firmware after resetting the Basys3.

## 5. Capture the hardware evidence

Probe JA1, JA2, and JA3 relative to board ground. Expected signals are approximately:

- BCK: 1.536 MHz
- LCK/LRCK: 48 kHz; 32 BCK cycles per LRCK period
- DIN: serial I2S sample data with a 440 Hz test pattern

Then probe the DAC's left analog output relative to module ground using the oscilloscope's high-impedance input and AC coupling. Do not connect the DAC analog output to a Basys3 input. Record the measured frequencies and a scope screenshot. Mark the real-peripheral proof complete only after the PCM5102A's output responds.

## 6. Other demo material

- `make demo` runs the discovery/configuration simulation and other prototype checks.
- `make stress` runs the ten jitter/glitch variants and reports ambiguity explicitly.
- `make hc_test` runs the Hardcaml-native test suite.
- For the architecture, compiler, test limitations, and AI-use notes, see [README.md](../README.md), [verification.md](../verification.md), and [ai-usage-log.md](../ai-usage-log.md).
