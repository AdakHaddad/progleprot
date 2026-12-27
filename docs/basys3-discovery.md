# Basys3 discovery capture

This board demonstration observes physical digital signals on JB. JA remains
the emulator output/input connector. The PCM5102A receives I2S; it does not
transmit BCK, LRCK or DIN. The FPGA supplies those signals in this demonstration.

## Routed build evidence

The provided [discovery bitstream](../fpga/basys3/discovery_artifacts/basys3_discovery.bit)
was built with Vivado 2024.2. The routed [timing report](../fpga/basys3/discovery_artifacts/timing.txt)
reports +8.423 ns worst setup slack and +0.022 ns worst hold slack.
The [utilization report](../fpga/basys3/discovery_artifacts/utilization.txt)
reports 3,468 LUTs and 2,688 registers. These are FPGA results.
Bitstream SHA-256 is `9a16e32ed0640774ecad25b09bcdcf12493837b9ad03baade78755b866ddaab7`.

## Build and program

From the repository root, with Vivado available:

```bash
cd fpga/basys3
vivado -mode batch -source build_vivado.tcl
```

Program `basys3_proto_emu/basys3_proto_emu.runs/impl_1/basys3_protocol_emu.bit`
using Hardware Manager, or use the provided `discovery_artifacts/basys3_discovery.bit`. Return to the repository root for the commands below.

## Wire with power off

Remove the old JA1–JA2 loopback. For the PCM demo, connect JA1 to BCK,
JA2 to LCK, JA3 to DIN and board GND to module GND. Use the module's verified
supply voltage on VIN. Its control straps must already select I2S and unmute.

Add three jumpers from the same JA signal pins to the JB observation pins:

| Source | Observation |
| --- | --- |
| JA1 (BCK) | JB1 |
| JA2 (LCK) | JB2 |
| JA3 (DIN) | JB3 |

JB is input-only in this bitstream. Check physical pin numbering against the
[Basys3 manual](https://digilent.com/reference/programmable-logic/basys-3/reference-manual).
Never join two driven outputs. Do not connect analog outputs to FPGA pins.
The observation test also works without the DAC connected.

## Capture

Power on and load the existing I2S stimulus:

```bash
python3 scripts/pcm5102_i2s.py --program-bin-out /tmp/i2s.bin
python3 scripts/uart_load_firmware.py --port /dev/ttyUSB1 --firmware /tmp/i2s.bin
python3 scripts/basys3_read_model.py --port /dev/ttyUSB1 --capture
```

Replace the serial port with your actual port. Capture arms a 2^19-cycle
window at 25 MHz (about 21 ms). The host converts measured periods to the
50 MHz emulator clock before compiling. The script prints the eight words, decoded fields and,
if the record is usable, a host-generated configuration. The timing estimator
uses JB1 as its interval source, so connect BCK there. Compare the result
against approximately 1.536 MHz BCK and 48 kHz LRCK. Record uncertainty
and mismatches. I2S recognition and complete I2S firmware synthesis are
not guaranteed by the current inference/compiler implementation.

To export setup firmware for a supported, unambiguous record:

```bash
python3 scripts/basys3_read_model.py --port /dev/ttyUSB1 --capture \
  --program-bin-out /tmp/discovered.bin
```

Clocked captures require an independently measured full clock period, expressed
in 50 MHz cycles via `--clock-period-cycles`. The raw detector interval can
represent half a clock period. Export is refused for unknown or ambiguous
records by default. Review pin directions and the generated program before loading it. The compiler emits
configuration firmware, which is not a full implementation of arbitrary
protocol behavior. Loading it replaces the running I2S stimulus.

## Verification

```bash
make basys3_discovery_test basys3_loader_test emu_config_test pcm5102_i2s_test
python3 scripts/basys3_read_model.py --test
```

The board-wrapper simulation exercises UART capture, JB input and all eight
UART readout words using a synthetic asynchronous stimulus, then compiles the
captured record into a firmware image. The separate integrated
configuration test checks generated firmware and a GPIO transaction.
The idle capture establishes the readout path only. See the physical I2S capture and replay results below.

## Hardware status

Vivado Hardware Manager successfully programmed the volatile XC7A35T
configuration with the provided bitstream. A USB-UART capture with no
verified stimulus returned `c205 0000 0000 0070 0000 0000 0000 0000`.
It reported unknown, zero active pins and zero measured period, and the
host refused compilation. This verifies the idle readout path only.
The idle capture predates the wired stimulus test below. After power
cycling, program the bitstream again before running the capture. Check the
PCM wiring and JA-to-JB jumpers first.

## Physical I2S capture

After wiring JA1–JA3 to JB1–JB3 and loading the PCM stimulus, four captures
returned `af00 0008 0000 0171 8a09 0790 0000 ff00`.
The inferred clock, select and data indices matched JB1, JB2 and JB3.
The minimum interval was 8 cycles at 25 MHz, or 320 ns. Twice that interval
suggests 1.5625 MHz, compared with the nominal 1.536 MHz BCK. The detector
reported 8-bit words, so it has not established the 16-bit I2S framing.
Its confidence field does not establish correctness. See the
[physical capture](evidence/basys3-discovery-i2s.json).

The host requires a measured full clock period before compiling clocked
records. Even with that override, the generated setup is not a complete
I2S transmitter and should not be loaded as one.

## I2S framing and replay experiment

The board-only capture buffer records 256 pairs of LRCK and DIN at rising
BCK edges. The host first reads the discovery record and uses its clock,
select and data roles to arm the buffer. It measures elapsed 50 MHz cycles
between the first and last BCK rising edges. The analyzer checks 16-bit
slot widths and compares I2S one-bit-delayed alignment with left-justified
alignment against the known PCM test values `0x4000` and `0xC000`.
This is a fixture-assisted check. Arbitrary audio can be ambiguous.

Build the current board image with `fpga/basys3/build_vivado.tcl` or use the
provided [I2S capture bitstream](../fpga/basys3/discovery_artifacts/basys3_i2s_capture.bit). After programming, retain
the JA1→JB1, JA2→JB2 and JA3→JB3 wiring and PCM connections described above.
Load the PCM stimulus as in the capture section, then run from the repo root

```bash
python3 scripts/i2s_discover_replay.py --port /dev/ttyUSB1 \
  --raw-out /tmp/i2s_capture.json --tone-hz 440 \
  --program-bin-out /tmp/i2s_replay.bin
python3 scripts/uart_load_firmware.py --port /dev/ttyUSB1 \
  --firmware /tmp/i2s_replay.bin
python3 scripts/i2s_discover_replay.py --port /dev/ttyUSB1 \
  --raw-out /tmp/i2s_replayed_capture.json
```

The tone frequency is supplied from the known stimulus. A 256-bit capture
cannot establish a 440 Hz tone. The generated program configures the existing
I2S transmitter, clock divider and pin routes. Check the analog output at
LROUT relative to AGND with the scope for the tone. This demonstrates a
supported I2S fixture replay, not automatic synthesis of arbitrary protocols.

Run `make i2s_discovery_replay_test` for the simulated capture → analysis →
generated firmware → decoded I2S replay path. Negative tests reject wrong
slot widths, left-justified alignment and invalid replay parameters.

## Physical replay result

The [routed I2S image](../fpga/basys3/discovery_artifacts/basys3_i2s_capture.bit)
has SHA-256 `50f7f12cf169d8c20e8d9c81b898cec74bb35ba3a9e65ccc3cf569ff69086293`.
Vivado 2024.2 reports +8.423 ns setup and +0.029 ns hold slack, with 3,745
LUTs and 3,355 registers on the Basys3. See the
[I2S timing report](../fpga/basys3/discovery_artifacts/i2s_timing.txt)
and [utilization report](../fpga/basys3/discovery_artifacts/i2s_utilization.txt).

The board was programmed, the original stimulus loaded, and the captured
record used to generate a 50-word replay program. The original and replay
captures both had 16-bit slots and matched the I2S fixture alignment.
Measured BCK estimates were 1,535,960 Hz and 1,536,145 Hz respectively.
See the [physical result](evidence/basys3-i2s-replay-proof.json),
[original samples](evidence/basys3-i2s-original-capture.json),
[replay samples](evidence/basys3-i2s-replayed-capture.json), and
[generated firmware](../fpga/basys3/discovery_artifacts/basys3_i2s_generated_replay.bin).

The board remains running the generated replay. The user-supplied
[scope photo](evidence/basys3-i2s-replay-scope.jpeg) displays 440.095 Hz.
The user confirmed the probe tip was on PCM5102A LROUT and the ground clip
on AGND. The photo shows the scope display; the wiring is outside the frame. The 440 Hz value was
supplied as a fixture parameter.
