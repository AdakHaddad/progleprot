# formal/ — B3 Formal Properties (SymbiYosys)

Properties for handshake/safety/saturation invariants per `tasks.md` (B3) and `agents.md`:

| Suite | Target RTL | Properties |
|---|---|---|
| `histogram.sby` | `rtl/histogram.v` | Counters saturate at `2^CNT_W - 1` (never wrap on `inc_valid`), `clear` zeroes addressed bin, `rst_n` zeroes addressed bin |
| `pin_matrix.sby` | `rtl/pin_matrix.v` | Tri-state safety: when `pin_dir[i] == 0`, `pin_oe[i] == 0` and `pin_out[i] == 0`; after `rst_n == 0`, all pins default to high-Z input (`pin_oe == 0`) |

## Running

```bash
cd formal
sby -f histogram.sby
sby -f pin_matrix.sby
```

*(SymbiYosys `sby` and a solver such as `z3` or `yices` are required; they are not installed in this local shell.)*
