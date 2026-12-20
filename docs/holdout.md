# docs/holdout.md — Pre-Registered Hold-Out Trial (B4)

Status: **Frozen before A4/A5** (per `plan.md` & `tasks.md`).  
Rule: Develop only against the **Development** half (Variants 1–4). Run the **Hold-Out** half (Variants 5–10) untouched, with no templates, and report hits, misses, and silent-wrong answers (target: **0 silent-wrong**).

## Development Set (used during A1–A3 / A4–A5 tuning)
1. **UART 8N1** @ 115200 / 500 kbps (LSB-first, idle high, 1 stop)
2. **UART 9N2** @ 500 kbps (9-bit word, 2 stop bits, LSB-first)
3. **SPI Mode 0** (CPOL=0, CPHA=0, active-low `CS_N`, 8-bit MSB-first)
4. **SPI Mode 1** (CPOL=0, CPHA=1, active-low `CS_N`, 8-bit MSB-first)

## Hold-Out Set (untouched until G8 evaluation)
5. **UART 7E1** with ±5% bit-period jitter (7-bit, even parity, 1 stop)
6. **UART 8O2** with single-cycle glitch injection (8-bit, odd parity, 2 stop)
7. **UART 8N1 MSB-first** (inverted bit order, non-standard)
8. **SPI Mode 2** (CPOL=1, CPHA=0, active-low `CS_N`, 16-bit burst)
9. **SPI Mode 3** (CPOL=1, CPHA=1, active-high `CS`, 8-bit burst)
10. **Unknown / Ambiguous Tie** (two pins toggling at identical rate with no clear select pin → must report `unknown=1` or `AMBIG_PIN_ROLE`/`AMBIG_CLK_EDGE`, **never** a silent guess)

## Verification Target
- **0 silent-wrong** models across all 6 hold-out variants.
- Every hold-out run is executed by `scripts/stress_test.py` (and `ref/trace_gen.py`) without modifying `hc/` or `rtl/` after this file is committed.
