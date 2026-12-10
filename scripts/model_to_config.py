#!/usr/bin/env python3
"""C3: Model-to-Config Compiler.

Converts a frozen G0 ModelRecord (or 8x16-bit hex words) into timer_coproc
and pin_matrix settings without hand-written firmware. Refuses to silently
configure when valid=0 or unknown=1, and flags any unresolved ambiguities.
"""

import argparse
from pathlib import Path
import sys
from typing import Dict, List

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "ref"))
sys.path.insert(0, str(ROOT / "scripts"))

from model_record import AmbigFlags, LinkClass, ModelRecord  # noqa: E402
from nco_tuning import DEFAULT_CLK_HZ, tuning_word  # noqa: E402

MODE_OFF = 0x0
MODE_NCO_CLK = 0x3


def compile_model(model: ModelRecord, clk_hz: float = DEFAULT_CLK_HZ) -> Dict:
    if not model.valid:
        raise ValueError("Refusing to compile: ModelRecord.valid is 0 (no measurement)")
    if model.unknown:
        raise ValueError("Refusing to compile: ModelRecord.unknown is 1 (honest unknown)")
    if model.bit_period_cycles <= 0:
        raise ValueError("Refusing to compile: bit_period_cycles == 0")

    warnings: List[str] = []
    for flag in AmbigFlags:
        if flag != AmbigFlags.NONE and (model.ambig_flags & flag):
            warnings.append(f"AMBIGUOUS: {flag.name} is set in model record")

    bit_freq_hz = clk_hz / model.bit_period_cycles
    nco_word = tuning_word(bit_freq_hz, clk_hz)

    pin_cfg = {p: {"src": 0, "dir": 0, "pullup": 0} for p in range(8)}
    timers = {}

    if model.link_class == LinkClass.ASYNC:
        timers[0] = {
            "mode": MODE_NCO_CLK,
            "tuning_word": nco_word,
            "bit_freq_hz": bit_freq_hz,
            "word_bits": model.word_bits,
            "parity_mode": model.parity_mode,
            "stop_bits": 2 if model.stop_bits_2 else 1,
            "msb_first": model.msb_first,
        }
        if model.pin_tx_mosi is not None:
            pin_cfg[model.pin_tx_mosi] = {"src": 0, "dir": 1, "pullup": 1}
        if model.pin_rx_miso is not None:
            pin_cfg[model.pin_rx_miso] = {"src": 0, "dir": 0, "pullup": 1}
    elif model.link_class == LinkClass.CLOCKED:
        timers[0] = {
            "mode": MODE_NCO_CLK,
            "tuning_word": nco_word,
            "bit_freq_hz": bit_freq_hz,
            "cpol": model.idle_polarity,
            "sample_edge": model.sample_edge,
            "word_bits": model.word_bits,
            "msb_first": model.msb_first,
        }
        if model.pin_clk is not None:
            pin_cfg[model.pin_clk] = {"src": 1, "dir": 1, "pullup": 0}  # Timer 0 NCO
        if model.pin_tx_mosi is not None:
            pin_cfg[model.pin_tx_mosi] = {"src": 0, "dir": 1, "pullup": 0}
        if model.pin_rx_miso is not None:
            pin_cfg[model.pin_rx_miso] = {"src": 0, "dir": 0, "pullup": 1}
        if model.pin_sel is not None:
            pin_cfg[model.pin_sel] = {
                "src": 0,
                "dir": 1,
                "pullup": 0 if model.sel_active_high else 1,
            }
    else:
        raise ValueError(f"Unsupported link_class={model.link_class}")

    return {
        "timers": timers,
        "pin_matrix": pin_cfg,
        "warnings": warnings,
    }


def _run_tests() -> int:
    # 1. UART 115200 (434 cycles @ 50 MHz)
    m_uart = ModelRecord(
        valid=True,
        unknown=False,
        link_class=LinkClass.ASYNC,
        confidence=14,
        bit_period_cycles=434,
        word_bits=8,
        pin_tx_mosi=0,
        pin_rx_miso=1,
    )
    cfg_u = compile_model(m_uart)
    assert cfg_u["timers"][0]["tuning_word"] == tuning_word(50_000_000 / 434)
    assert cfg_u["pin_matrix"][0]["dir"] == 1
    assert cfg_u["pin_matrix"][1]["dir"] == 0

    # 2. SPI Mode 0 @ 1 MHz (50 cycles @ 50 MHz)
    m_spi = ModelRecord(
        valid=True,
        unknown=False,
        link_class=LinkClass.CLOCKED,
        confidence=15,
        bit_period_cycles=50,
        pin_clk=0,
        pin_tx_mosi=1,
        pin_sel=3,
    )
    cfg_s = compile_model(m_spi)
    assert cfg_s["pin_matrix"][0]["src"] == 1  # Timer 0 NCO
    assert cfg_s["pin_matrix"][3]["dir"] == 1

    # 3. Unknown model must refuse to compile
    m_unk = ModelRecord(valid=True, unknown=True, bit_period_cycles=100)
    try:
        compile_model(m_unk)
        raise AssertionError("Expected ValueError for unknown=True")
    except ValueError:
        pass

    # 4. Ambiguous model compiles with explicit warning
    m_amb = ModelRecord(
        valid=True,
        unknown=False,
        link_class=LinkClass.ASYNC,
        ambig_flags=AmbigFlags.FRAME_FMT,
        bit_period_cycles=100,
        pin_tx_mosi=0,
    )
    cfg_a = compile_model(m_amb)
    assert any("FRAME_FMT" in w for w in cfg_a["warnings"])

    print("PASS scripts/model_to_config.py: UART, SPI, unknown-reject, and ambig-warn verified")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Compile ModelRecord to timer/pin config")
    ap.add_argument("--words", nargs=8, help="8x 16-bit hex words from Basys3/SPI readout")
    ap.add_argument("--test", action="store_true", help="Run self-tests")
    args = ap.parse_args()

    if args.test:
        return _run_tests()

    if args.words:
        words = [int(w, 16) for w in args.words]
        m = ModelRecord.from_words(words)
        import json
        print(json.dumps(compile_model(m), indent=2))
        return 0

    ap.print_help()
    return 0


if __name__ == "__main__":
    sys.exit(main())
