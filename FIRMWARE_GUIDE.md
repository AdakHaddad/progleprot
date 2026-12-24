# End-to-End Module Usage Guide

This guide is for the point where you have a real peripheral or module (for example, an I2C sensor, SPI display, UART device, or I2S codec) and want the emulator to communicate with it. The emulator is a programmable CPU, timers, and pin matrix; it is not a collection of ready-to-enable UART/SPI/I2C controllers. Firmware must implement the exact transactions the module expects.

## Important: current readiness

The repository has a working **simulation demo** for discovery, configuration generation, a UART echo fixture, raw trace capture/replay, and a host-assisted trace-playback prototype:

```bash
make demo
```

It feeds a synthetic UART trace through discovery, prints the eight-word Model Record, compiles timer/pin settings, then uses the compiled bit period to echo fresh 8N1 bytes through a standalone RTL block. It also tests the separate protocol-neutral raw trace capture/replay primitive and compiles a CSV trace into host SPI frames that load and play through a dedicated simulation top. Run the focused tests with `make trace_test` and `make host_trace_test`.

These are simulation-only building blocks, not yet an end-to-end generic emulator. Neither the raw trace engine nor the host-assisted player infers or implements protocol meaning, translates the Model Record into a trace, integrates with the shipping emulator top, produces module-specific firmware, or loads settings onto a physical board. Host-assisted playback uploads the complete compiled trace to the existing 128×16-bit program RAM; it is not real-time streaming from off-chip storage. It supports at most 64 states, each lasting 4–65,535 clock cycles. Its I2C-like and host-trace fixtures model digital pin vectors only, not open-drain electrical behavior or responses to a live module. The UART fixture echoes fresh bytes and is not a generic protocol emulator.

Generic Yosys area measurements show the raw trace buffer is expensive: its default 256-entry depth uses 27,555 cells and 8,313 flops, with trace storage mapped to flops rather than inferred memory. The host player alone uses 1,057 cells and 120 flops; its standalone top, including the 128×16-bit program RAM, uses 6,013 cells and 2,375 flops. These are generic counts, not IHP-mapped area or integrated-top measurements. See [verification.md](verification.md) for the configurations and caveats.

The C4/D2 path has `make emu_config_test`: it compiles a Model Record into executable `emu_top` instructions, loads them through the external host port, configures a timer and pin matrix, drives a GPIO request low and high, and samples the acknowledgement input after each transition. `make basys3_loader_test` sends timed UART bytes through the Basys3 receiver/parser and verifies a program write and start.

The synthetic 50-word `--demo-uart` Model Record image was loaded onto a Basys3 rev B through USB-UART. With a jumper from PMOD JA1 (request) to JA2 (acknowledgement), debug reads returned R5=`0x00FC` with request low and R6=`0x00FF` with request high; bit 1 followed the electrical loopback. Vivado 2024.2 implementation used 1,896 LUTs, 1,833 registers, and one BRAM tile, with +7.899 ns setup slack at 50 MHz and zero DRC errors. The Basys3 build omits the unused on-chip discovery block (`ENABLE_DISCOVERY=0`) because Model Record compilation runs on the host; the normal emulator and Tiny Tapeout top keep discovery enabled by default. This is a real integrated GPIO loopback proof, not a transaction with a peripheral module or a demonstration of UART/SPI/I2C protocol emulation.

To emit a deployable big-endian image from eight Model Record words, use `scripts/model_to_config.py --words ... --program-bin-out /tmp/model_program.bin`; pass that file to `scripts/uart_load_firmware.py` after programming the Basys3 bitstream.

Several legacy `.s` examples still use unsupported assembler directives and are not validated firmware. The PCM5102A example is now a supported exception: `firmware/pcm5102_i2s.s` assembles to the same image as `scripts/pcm5102_i2s.py`, and `make pcm5102_i2s_test` checks the generated program and its I2S clocks/routes in `emu_top`. The Basys3 UART loader and parser agree on three-byte START and five-byte WRITE commands, and the parser is connected to the emulator's program RAM/start interface. The CPU supports LOAD/STORE against memory-mapped peripherals, but has no general data RAM. The JA1–JA2 physical loopback verified the integrated host/configuration/GPIO path; the PCM5102A module has not yet been wired or tested.

## 1. Gather the module requirements

Before wiring or writing firmware, use the module datasheet and record:

| Question | What to record |
|---|---|
| Exact module and revision | Manufacturer, part number, board revision |
| Supply and I/O voltage | Voltage range and logic level; confirm compatibility with the board |
| Protocol | I2C, SPI mode, UART settings, I2S format, or other |
| Emulator's role | Master, slave, transmitter, receiver, or clock source |
| Signals | Signal name, direction relative to the module, idle level, and pin number |
| Timing | Clock/baud rate, edge, setup/hold time, timeout, and required idle gap |
| Startup | Reset/power-up delay, enable pins, straps, and required initialization commands |
| Transactions | Exact command/address bytes, ACK behavior, response bytes, and expected result |

Do not infer missing protocol settings from the module's name. If the datasheet is ambiguous, identify the ambiguity and resolve it with a logic analyzer or a known-good controller before coding.

### Example transaction worksheet

For an I2C sensor, write down its 7-bit address, register address width, whether reads require a repeated START, ACK/NACK rules, supported clock rate, and the expected value for one known register. For an SPI peripheral, record CPOL/CPHA mode, bit order, chip-select polarity, word length, and the exact transfer that should return a recognizable response.

## 2. Choose the platform and map the wires

### Basys3 development board

The Basys3 top-level exposes eight bidirectional PMOD JA signals through FPGA I/O buffers. Map the module's signals to `JA[0]` through `JA[7]` and keep the mapping in your test notes. The board's UART over USB is a separate firmware-loading interface; it is not the module's protocol connection.

Check the Basys3 constraint file and board documentation before connecting hardware. Confirm voltage compatibility, connect grounds, and use appropriate pull-ups for open-drain buses such as I2C. Never connect a 5 V signal directly to a 3.3 V FPGA I/O.

### Tiny Tapeout wrapper

The Tiny Tapeout wrapper has separate protocol input and output buses: `ui_in[7:0]` is input to the design and `uo_out[7:0]` is output from it. Host programming/status uses `uio`: SCK on bit 0, MOSI on bit 1, chip-select on bit 2, MISO on bit 3, and status on bits 4–6. Account for the separate input/output pads when mapping a module; do not assume each protocol signal is a single bidirectional pad.

### Pin map worksheet

| Module signal | Direction at module | Emulator pin | Pull/idle | Verified |
|---|---|---:|---|---|
| Example: SCL | Input | JA[1] / protocol pin 1 | Pull-up | ☐ |
| Example: SDA | Bidirectional/open-drain | JA[0] / protocol pin 0 | Pull-up | ☐ |

Replace the examples with the module's actual signals. Check the module and emulator pin directions independently; a pin configured as an output must never be wired against another actively driven output.

## 3. Define the transaction before implementing it

Write the expected exchange as an ordered sequence, including who drives each signal. For example:

```text
power-up wait
START
device address + write
register address
repeated START
device address + read
read response byte(s), ACK all but final byte
STOP
compare response with expected value
```

For SPI, include chip-select assertion/deassertion and the sampling edge. For UART, include idle polarity, start/data/parity/stop bits, and how received data is checked. Include a timeout or other defined failure path; a test that only observes clock activity does not prove the module transaction succeeded.

## 4. Check what the current tools can do

The assembler accepts a limited instruction/directive syntax. It supports basic instructions such as `LDI`, `ADD`, branches, `JMP`, `HALT`, and custom peripheral instructions, plus `.org`, `.word`, and simple `NAME = VALUE` constants. It is not a GNU assembler and does not expand macros.

For any firmware source, assemble it and reject errors **and empty output**:

```bash
python3 scripts/asm.py firmware/my_module.s -o /tmp/my_module.bin
test -s /tmp/my_module.bin || { echo "firmware binary is empty"; exit 1; }
```

An assembler success message alone is not sufficient: check the generated bytes and program word count. The binary stores 16-bit words big-endian. The emulator implementation and the assembler must agree on each instruction's behavior before treating a binary as usable firmware.

Do not use the current `firmware/i2c.s`, `firmware/spi.s`, `firmware/uart.s`, or `firmware/can.s` files as known-good programs without first making them compatible with the assembler and validating their behavior. They currently contain unsupported assembler directives.

## 5. Simulate against a model of the module

Create or extend an Icarus Verilog testbench for the exact module transaction:

1. Instantiate the emulator and drive reset, clock, and module-side inputs.
2. Model the target module from its datasheet, or connect a behavioral model with the expected responses.
3. Observe the emulator outputs and assert the complete transaction: address/command, clock mode/rate, data, ACK/response, and termination.
4. Add timeout assertions so a stuck wait fails instead of hanging.
5. Test at least one negative case, such as a missing ACK, wrong response, or held-low bus.

The existing `sim/tb_emu_i2c_master_v2.v` and `sim/tb_emu_spi_master.v` are useful examples of testbench organization, not proof that the corresponding checked-in firmware can be assembled or that a real module has been tested.

The protocol-neutral waveform primitive can be checked separately with:

```bash
make trace_test
```

It captures the initial pin state and subsequent digital pin-vector changes with cycle timestamps, then replays them using an explicit output-enable mask. Its tests cover UART-, SPI-, and I2C-like waveforms, an unnamed multi-pin waveform, invalid operations, and buffer overflow. Raw waveform replay is not semantic protocol emulation: it does not decode addresses or commands, respond to new inputs, or guarantee safe electrical behavior for bidirectional/open-drain buses. It is not currently connected to `emu_top` or the Tiny Tapeout pads.

Before any hardware test, run the repository checks relevant to your change:

```bash
make demo
make disc
python3 scripts/nco_tuning.py --test
```

The demo uses generated synthetic traces and checks one UART byte on the standalone echo block; it does not replace the module-specific transaction test above.

## 6. Load and test on hardware

### Basys3

The documented board flow is to build `fpga/basys3/build_vivado.tcl`, program the resulting bitstream, and load firmware through the USB-UART interface. The current UART loader/parser mismatch noted above must be fixed before relying on `scripts/uart_load_firmware.py` to start a program. Do not connect the module and interpret LED activity as success. First verify the load/start path, then connect the module, run one known transaction, and inspect the signals with a logic analyzer or oscilloscope.

Record the exact board, bitstream, module, wiring, firmware hash, observed timing, returned data, and failures. Hardware behavior is not verified until the transaction is observed on the actual module.

### Tiny Tapeout

The host SPI interface receives 64-bit, MSB-first Mode 0 frames. The fields used by the current test are:

```text
[63:32] data word(s) | [31:16] address | [15:8] command
```

`CMD_WRITE` is `0x01`; with the current 16-bit program memory, each write frame stores the lower 16 data bits at the supplied address and the upper 16 bits at the next address. `CMD_RUN` is `0x03`; its address field supplies the program length. The checked-in cocotb test in `test/test.py` demonstrates this framing in simulation. It is not a host-side loader for a physical chip; no production SPI firmware-loading utility is provided here.

The Tiny Tapeout wrapper configures the program memory for 128 16-bit words. Keep a TT firmware image within that depth.

### Host-assisted raw trace playback prototype

This is a separate simulation path for replaying an already captured digital
waveform, not for implementing a module's request/response protocol. The input
CSV must have `cycle,pins,oe` columns, start at cycle 0, and use 8-bit pin and
output-enable values. Supply an end cycle later than the final event:

```bash
python3 scripts/trace_to_program.py capture.csv --end-cycle 1000 \
  --output /tmp/trace_program.json --frames-mem /tmp/trace_frames.mem
```

The compiler merges adjacent identical states and emits two 16-bit program
words per state in the existing 64-bit `CMD_WRITE` framing, followed by
`CMD_RUN`. The optional frames file contains one MSB-first host frame per line;
it is useful to a host loader, but this repository does not yet provide a
physical-chip loader for these frames. For an end-to-end simulation using the
checked-in fixture, run `make host_trace_test`. The test checks three output
states at 100 cycles each and rejects unsupported short durations and malformed
program lengths.

Because the RAM read is synchronous, each state must last at least 4 cycles and
no more than 65,535 cycles. A 128-word program RAM limits traces to 64 states.
The player drives digital pin vectors through an explicit `oe` mask; it does
not emulate open-drain buses, decode protocol semantics, adapt to live module
inputs, or connect to the product top or physical pads. Do not treat a passing
simulation as evidence of a working hardware module integration.

On hardware, verify the host interface and program startup first, then connect the module using the wrapper's separate input/output pins and run the same known transaction used in simulation.

## 7. Completion checklist for a module

- [ ] Datasheet requirements and unresolved ambiguities recorded
- [ ] Voltage-safe wiring and signal-direction map reviewed
- [ ] Transaction sequence and expected response written down
- [ ] Firmware assembles to a non-empty binary within program memory limits
- [ ] Module-specific simulation test checks the full exchange and failure cases
- [ ] Relevant project checks pass
- [ ] Board/host loading path verified
- [ ] Actual module transaction observed and results recorded

Until all items are checked, describe the result as a simulation or work-in-progress—not as a working module integration.

## PCM5102A I2S Basys3 proof

The generated firmware configures three emulator NCOs and routes them through the pin matrix: BCK is about 1.536 MHz, LRCK is about 48 kHz, and DIN is a 441 Hz square test signal. BCK is generated as 32 times the LRCK tuning word so the frame ratio stays coherent. This is an I2S/DAC bring-up stream, not music. The target is the PCM5102A in I2S mode; see the [TI datasheet](https://www.ti.com/lit/ds/symlink/pcm5102a.pdf).

First run the integrated simulator and build both binary forms:

```bash
make pcm5102_i2s_test
python3 scripts/pcm5102_i2s.py \
  --program-bin-out /tmp/pcm5102_i2s.bin \
```

Remove the prior JA1–JA2 jumper. Connect Basys3 JA1 to PCM5102A BCK, JA2 to LCK/LRCK, JA3 to DIN, and connect board ground to module ground. Power the breakout only at the VCC voltage its own board specifies; do not infer the VCC range from the PCM5102A chip number alone. Basys3 signal levels are 3.3 V. If the PCM5102A control pads are exposed, set FMT low for I2S, SCK low for the internal PLL/no-MCLK mode, FLT and DEMP low, and XSMT high to unmute.

With the Basys3 bitstream programmed and the module wiring checked, load the program through the board USB-UART (typically `/dev/ttyUSB1`):

```bash
python3 scripts/uart_load_firmware.py \
  --port /dev/ttyUSB1 --firmware /tmp/pcm5102_i2s.bin
```

On the oscilloscope, check the digital signals first: JA1 ≈ 1.536 MHz, JA2 ≈ 48 kHz, with 32 BCK cycles per LRCK period, and JA3 ≈ 441 Hz. Then measure the PCM5102A left analog output relative to module ground using a high-impedance scope input; use AC coupling to inspect the test tone. Do not connect the DAC analog output to a Basys3 input. Record scope observations before marking the physical module transaction as passed.

## Related files

- Discovery and model format: [model-record.md](model-record.md), [architecture.md](architecture.md)
- Demonstration and validation status: [verification.md](verification.md), [`make demo`](Makefile)
- Assembler and current firmware loader: [scripts/asm.py](scripts/asm.py), [scripts/uart_load_firmware.py](scripts/uart_load_firmware.py)
- Basys3 integration: [fpga/basys3/](fpga/basys3/)
- Existing firmware and testbench examples: [firmware/](firmware/), [sim/](sim/)
