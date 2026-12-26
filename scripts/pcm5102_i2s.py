#!/usr/bin/env python3
"""Generate an emu_top program for a PCM5102A I2S test stream."""

import argparse
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

from model_to_config import compile_emu_program, program_bytes  # noqa: E402
from nco_tuning import DEFAULT_CLK_HZ, actual_freq_hz, tuning_word  # noqa: E402

MODE_NCO_CLK = 0x03
MODE_I2S_TX = 0x08
MODE_I2S_LRCK = 0x09
TARGETS_HZ = {"lck": 48_000, "din": 440}


def make_program(clk_hz: float = DEFAULT_CLK_HZ):
    lck_word = tuning_word(TARGETS_HZ["lck"], clk_hz)
    # Keep the clocks coherent: independent rounding of 1.536 MHz and 48 kHz
    # gives a small ratio error that accumulates into I2S frame slips.
    tone_phase_inc = round(TARGETS_HZ["din"] * (1 << 16) / TARGETS_HZ["lck"])
    words_by_timer = (lck_word * 32, lck_word, tone_phase_inc)
    targets = (1_536_000, TARGETS_HZ["lck"], TARGETS_HZ["din"])
    modes = (MODE_NCO_CLK, MODE_I2S_LRCK, MODE_I2S_TX)
    timers = {
        index: {
            "mode": modes[index],
            "tuning_word": word,
            "target_hz": freq,
            "actual_hz": (
                actual_freq_hz(word, clk_hz) if index == 0 else
                actual_freq_hz(words_by_timer[0], clk_hz) / 32 if index == 1 else
                tone_phase_inc * (actual_freq_hz(words_by_timer[0], clk_hz) / 32) / (1 << 16)
            ),
        }
        for index, (freq, word) in enumerate(zip(targets, words_by_timer))
    }
    pin_matrix = {
        pin: {
            "dir": int(pin < 3),
            "src": pin + 1 if pin < 3 else 0,
            "pullup": 0,
        }
        for pin in range(8)
    }
    config = {"timers": timers, "pin_matrix": pin_matrix}
    words = compile_emu_program(config)
    if len(words) > 128:
        raise ValueError(f"program is {len(words)} words; Basys3 proof image limit is 128")
    return config, words


def _run_tests() -> int:
    config, words = make_program()
    assert [config["timers"][i]["tuning_word"] for i in range(3)] == [
        0x07DD40, 0x003EEA, 0x000259
    ]
    assert config["timers"][0]["tuning_word"] == 32 * config["timers"][1]["tuning_word"]
    assert [config["timers"][i]["mode"] for i in range(3)] == [
        MODE_NCO_CLK, MODE_I2S_LRCK, MODE_I2S_TX
    ]
    assert [config["pin_matrix"][i]["src"] for i in range(3)] == [1, 2, 3]
    assert all(config["pin_matrix"][i]["dir"] == 1 for i in range(3))
    assert all(config["pin_matrix"][i]["dir"] == 0 for i in range(3, 8))
    assert words[-1] == 0xFFFF and len(words) <= 128
    image = program_bytes(words)
    assert len(image) == 2 * len(words)
    assert int.from_bytes(image[-2:], "big") == 0xFFFF
    print(f"PASS PCM5102A I2S image: {len(words)} words, BCK/LCK/DIN configured")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--test", action="store_true", help="check frequencies, routes, and image")
    parser.add_argument("--program-mem-out", help="write 16-bit $readmemh image")
    parser.add_argument("--program-bin-out", help="write big-endian Basys3 UART firmware")
    parser.add_argument("--json-out", help="write the generated clock and route configuration")
    args = parser.parse_args()
    if args.test:
        return _run_tests()

    config, words = make_program()
    if args.program_mem_out:
        Path(args.program_mem_out).write_text("".join(f"{word:04x}\n" for word in words))
    if args.program_bin_out:
        Path(args.program_bin_out).write_bytes(program_bytes(words))
    report = {
        "clk_hz": DEFAULT_CLK_HZ,
        "i2s": "PCM5102A, I2S, 16-bit stereo slots, 48 kHz",
        "pins": {"JA1": "BCK", "JA2": "LCK/LRCK", "JA3": "DIN"},
        "timers": config["timers"],
        "program_words": len(words),
    }
    if args.json_out:
        Path(args.json_out).write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps(report, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
