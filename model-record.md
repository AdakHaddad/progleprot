# model-record.md — Frozen G0 Interface Specification

Status: **G0 Frozen (v1.0)** — 2026-12-10.  
Per `agents.md`, do not modify field widths or bit positions in a feature branch; propose changes in a separate `interface`-labelled PR.

---

## 1. Design Principles
- **Protocol-agnostic:** Describes measured physical, timing, encoding, framing, and structural properties — never gated on a protocol name.
- **No silent-wrong:** Every ambiguous or under-determined property sets an explicit ambiguity/confidence bit. Unknown protocols emit an unnamed model with measured properties.
- **Fixed-width 128-bit (8 × 16-bit words) record:** Fits directly in `dbg_reg_idx[3:0]` / `dbg_reg_data[15:0]`, SPI `host_if` readout, Basys3 USB-UART readout, and the `ref/` Python reference model.

---

## 2. Model Record Layout (8 × 16-bit words = 128 bits)

### Word 0 (`0x00`): Status, Confidence, and Flags
| Bits | Field | Width | Description |
|---|---|---|---|
| `[15]` | `valid` | 1 | `1` when discovery has completed at least one measurement pass |
| `[14]` | `unknown` | 1 | `1` if no coherent frame/clock model could be formed |
| `[13:12]` | `link_class` | 2 | `00` = unknown, `01` = async (no shared clock), `10` = clocked (shared clock), `11` = differential/self-clocked |
| `[11:8]` | `confidence` | 4 | Overall confidence `0..15` (`15` = highest; `< 4` = low confidence) |
| `[7:0]` | `ambig_flags` | 8 | Bitmask of unresolved ambiguities (see below) |

`ambig_flags` bit definitions:
- `[0]` `AMBIG_RATE`: Subharmonic or bimodal bit-period ambiguity
- `[1]` `AMBIG_FRAME_FMT`: Multiple framing hypotheses tie (e.g., `7E1` vs `8O1`, `1` vs `2` stop bits)
- `[2]` `AMBIG_CLK_EDGE`: Both clock edges look equally plausible
- `[3]` `AMBIG_PIN_ROLE`: Two or more pins have indistinguishable roles
- `[4]` `AMBIG_BIT_ORDER`: LSB-first vs MSB-first unresolved
- `[5]` `AMBIG_ENCODING`: NRZ vs NRZI vs Manchester unresolved
- `[6]` `AMBIG_CRC`: CRC polynomial/width not uniquely determined
- `[7]` `AMBIG_OVERFLOW`: Histogram or event counter saturated during capture

### Word 1 (`0x01`): Timing (Bit / Clock Period)
| Bits | Field | Width | Description |
|---|---|---|---|
| `[15:0]` | `bit_period_cycles` | 16 | Refined bit/clock period in `clk` (50 MHz) cycles; `0` = invalid |

*(Note: `nco_word` is derived by the model-to-config compiler C3 from `bit_period_cycles` and `clk_hz`, not stored in the chip's raw model record.)*

### Word 2 (`0x02`): Timing Jitter & Idle Gap
| Bits | Field | Width | Description |
|---|---|---|---|
| `[15:8]` | `idle_gap_bits` | 8 | Measured minimum inter-frame idle gap in bit times (`0` = continuous / none) |
| `[7:0]` | `jitter_pct` | 8 | Measured peak-to-mean interval spread (`0..255` in units of 0.5%, i.e., `2` = 1%) |

### Word 3 (`0x03`): Encoding & Clocking
| Bits | Field | Width | Description |
|---|---|---|---|
| `[15:14]` | `enc_mode` | 2 | `00` = NRZ, `01` = NRZI, `10` = Manchester, `11` = reserved/other |
| `[13:10]` | `stuff_after` | 4 | Bit-stuffing run length (`0` = none, `5` = CAN-like, `6` = USB-like) |
| `[9]` | `idle_polarity` | 1 | Idle / CPOL level (`0` = low, `1` = high) |
| `[8]` | `sample_edge` | 1 | Clocked links: `0` = rising edge, `1` = falling edge |
| `[7:4]` | `word_bits` | 4 | Payload bits per word/frame (`1..16`, encoded as `word_bits - 1`, e.g. `7` = 8 bits) |
| `[3:2]` | `parity_mode` | 2 | `00` = none, `01` = even, `10` = odd, `11` = mark/space or unknown |
| `[1]` | `stop_bits_2` | 1 | Async: `0` = 1 stop bit, `1` = 2 stop bits |
| `[0]` | `msb_first` | 1 | `0` = LSB-first, `1` = MSB-first |

### Word 4 (`0x04`): Pin Roles — Part A (Primary 4 Roles, 3-bit pin index `0..7` + valid bit)
Each 4-bit nibble is `{role_valid[3], pin_idx[2:0]}`:
| Bits | Field | Width | Description |
|---|---|---|---|
| `[15:12]` | `pin_clk` | 4 | Clock pin (`SCK` / `SCL` / `BCLK`), if `link_class == 10` |
| `[11:8]` | `pin_tx_mosi` | 4 | Primary data / `TX` / `MOSI` / `SDA` |
| `[7:4]` | `pin_rx_miso` | 4 | Secondary data / `RX` / `MISO` |
| `[3:0]` | `pin_sel` | 4 | Chip-select / frame-sync (`CS_N` / `LRCK`), if present |

### Word 5 (`0x05`): Pin Roles — Part B (Active Mask & Select Polarity)
| Bits | Field | Width | Description |
|---|---|---|---|
| `[15:8]` | `active_pins` | 8 | Bitmask of pins (`pin_in[7:0]`) with observed edge activity |
| `[7]` | `sel_active_high` | 1 | `0` = active-low select (`CS_N`), `1` = active-high |
| `[6:4]` | `n_data_pins` | 3 | Number of active data/signal pins detected (`0..7`) |
| `[3:0]` | `frame_words` | 4 | Estimated words per frame/burst (`0` = single/stream, `1..15`) |

### Word 6 (`0x06`): Field & CRC Inference (G5 / Stretch A5; `0` when unused)
| Bits | Field | Width | Description |
|---|---|---|---|
| `[15:12]` | `crc_len` | 4 | `0` = none/unknown, `4` = CRC-4, `8` = CRC-8, `12` = CRC-12, `15` = CRC-15, `16` (encoded as `15`? no: use `0`=none, `1`=CRC-5, `2`=CRC-8, `3`=CRC-15, `4`=CRC-16, `5`=CRC-32) |
| `[11:8]` | `fixed_hdr_bytes` | 4 | Leading constant/sync bytes detected (`0..15`) |
| `[7:0]` | `label_id` | 8 | Optional Label ROM ID (`0x00` = unnamed; informational only, never gates operation) |

*(Clarification on `crc_len[15:12]` enum: `0` = none/unknown, `1` = CRC-5, `2` = CRC-8, `3` = CRC-15, `4` = CRC-16, `5` = CRC-32, `6..15` = reserved.)*

### Word 7 (`0x07`): Evidence / Frame Counter
| Bits | Field | Width | Description |
|---|---|---|---|
| `[15:8]` | `frames_seen` | 8 | Saturating count of valid frames matched (`0..255`) |
| `[7:0]` | `edges_pow2` | 8 | Total edges observed (`min(255, log2_count * 16)` or saturating `/ 16`) |

---

## 3. Event Stream Interface (Frozen G0)

Discovery blocks and the capture/analysis pipeline communicate via a uniform 1-cycle-pulse event stream:

```verilog
// Event types
localparam [1:0] EVT_EDGE = 2'd0;  // value = {15'd0, new_level} (interval in timestamp or delta)
localparam [1:0] EVT_IDLE = 2'd1;  // counter saturated (idle gap / frame boundary hint)
localparam [1:0] EVT_WORD = 2'd2;  // decoded word/symbol (value = payload)
localparam [1:0] EVT_ERR  = 2'd3;  // framing/parity/stuffing error
```

| Signal | Width | Direction | Description |
|---|---|---|---|
| `evt_valid` | 1 | source → sink | 1-cycle pulse when event fields are valid |
| `evt_channel` | 3 | source → sink | Pin/channel index `0..7` |
| `evt_type` | 2 | source → sink | `EVT_EDGE`, `EVT_IDLE`, `EVT_WORD`, `EVT_ERR` |
| `evt_timestamp` | 16 | source → sink | Cycle delta (from `edge_interval`) or free-running cycle count |
| `evt_value` | 16 | source → sink | Level (`[0]`), decoded word, or error code |

---

## 4. Histogram Read Port (Frozen G0)

Matches `rtl/histogram.v` and `rtl/peak_detect.v`:

| Signal | Width | Direction | Description |
|---|---|---|---|
| `hist_clear` | 1 | ctrl → hist | Synchronous clear of all `2^IDX_W` bins |
| `hist_rd_idx` | `IDX_W` | reader → hist | Combinational bin address (`IDX_W = $clog2(CNT_W) + FRAC`, default `6` for `CNT_W=16, FRAC=2` or `5` for `FRAC=1`) |
| `hist_rd_data` | `BIN_W` | hist → reader | Combinational saturating bin count (`BIN_W = 8` or `12`) |

---

## 5. Readout Formats (Chip & Basys3 Demo)

### A. ASIC / `emu_top_ihp` Debug & SPI Readout
- **Debug port (`dbg_reg_idx[3:0]` → `dbg_reg_data[15:0]`):**
  - `0x0..0x7` (or `0x8..0xF` when muxed with CPU regs): reads Model Record words `0..7`.
- **SPI `host_if`:**
  - Read Model Record command returns Words `0..7` sequentially (MSB-first, 16-bit per word).

### B. Basys3 USB-UART Readout (`fpga/basys3/basys3_protocol_emu.v`)
- Existing `uart_rx` / `uart_tx` (115200 baud, 8N1) supports:
  - `CMD 0x01`: Write Program RAM
  - `CMD 0x02`: Start CPU
  - `CMD 0x03`: Read Debug / Model Record (`ADDR_L[3:0]` selects word `0..7`; FPGA transmits `[DATA_H:8][DATA_L:8]` over `uart_tx`).
