# Protocol Discovery + Emulator

## How it works

This chip figures out unknown digital protocols on up to 8 input pins and configures its built-in emulator engine to speak them without hand-written firmware:

1. **Histogram-based timing analysis (`M1`)** — `edge_interval` → `log_bucket` → `histogram` → `peak_detect` measures edge intervals and finds dominant bit/clock periods (Hardcaml-generated Verilog in `rtl/gen/`).
2. **Generic async framer (`A1`)** — Runtime-configurable word length (`1..16` bits), parity (`none/even/odd`), stop bits (`1/2`), and bit order (`LSB/MSB-first`) with glitch rejection.
3. **Clock-pin & sample-edge inference (`A2`)** — Scans all 8 pins to find the clock pin and sample edge, flagging ties rather than guessing.
4. **Pin-role discovery & 128-bit Model Record (`A3`)** — Assembles timing, framing, pin roles (`clk`, `tx/mosi`, `rx/miso`, `sel`), confidence, and ambiguity flags into the frozen 8 × 16-bit G0 Model Record (`model-record.md`).
5. **Model-to-config compiler (`C3`) & Emulator (`emu_top`)** — Converts the Model Record into 24-bit NCO `timer_coproc` and 8×8 `pin_matrix` settings for the 16-bit CPU.

For Tiny Tapeout (`ihp-sg13cmos5l`, 8×4 tiles, 50 MHz), `src/project.v` instantiates `tt_um_protocol_emu` wrapping `emu_top` with synthesizable `prog_ram` (`128 × 16`-bit). Unknown protocols report their measured model and ambiguity flags — never a silent guess.

## How to test

```bash
make demo      # End-to-end discovery -> Model Record -> config compiler (simulation)
make disc      # A1/A2/A3 + C4 closed-loop discovery testbenches
make stress    # 10-variant jitter/glitch/hold-out suite (0 silent-wrong)
make hc_test   # Hardcaml-native tests (dune runtest)
make nco_test  # NCO tuning-word, reference model, and compiler self-tests
make mutate    # M1 mutation testing
```

## External hardware

- **Target:** Tiny Tapeout IHP 130nm CMOS5L (`8x4` tiles, 50 MHz)
- **FPGA demo:** Digilent Basys3 (Artix-7) via `fpga/basys3/build_vivado.tcl` and USB-UART `CMD 0x03` readout (`ADDR = 0x0008..0x000F`)
- **Test signals:** USB-UART adapter, SPI flash, I²C sensor, and unknown devices

## Pinout (`info.yaml`)

| Pin | Function |
|-----|----------|
| `ui[7:0]` | `PIN0`..`PIN7` (8 protocol inputs) |
| `uo[7:0]` | `PIN0_OUT`..`PIN7_OUT` (8 protocol outputs when OE=1) |
| `uio[0]` | `SPI_SCK` (in) |
| `uio[1]` | `SPI_MOSI` (in) |
| `uio[2]` | `SPI_CS_N` (in) |
| `uio[3]` | `SPI_MISO` (out) |
| `uio[4]` | `STATUS_RUN` (out: `cpu_running`) |
| `uio[5]` | `STATUS_ERR` (out: `cpu_error`) |
| `uio[6]` | `DISC_VALID` (out: discovery Model Record valid) |
| `uio[7]` | `RESERVED` |
