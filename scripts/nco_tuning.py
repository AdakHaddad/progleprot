#!/usr/bin/env python3
"""Compute and verify 24-bit NCO tuning words for timer_coproc.v.

Formula (from rtl/timer_coproc.v):
    phase_acc[23:0] <= phase_acc[23:0] + tuning_word[23:0]
    nco_clk_out     <= phase_acc[23]
    f_out           = (tuning_word * f_clk) / 2^24
    tuning_word     = round(f_out * 2^24 / f_clk)
"""

import argparse
import sys

ACC_BITS = 24
DEFAULT_CLK_HZ = 50_000_000

PRESETS_HZ = [
    ("25 MHz SPI", 25_000_000),
    ("12.5 MHz", 12_500_000),
    ("12.288 MHz I2S MCLK", 12_288_000),
    ("3.072 MHz I2S BCLK", 3_072_000),
    ("3 Mbps UART", 3_000_000),
    ("500 kbps CAN", 500_000),
    ("400 kHz I2C", 400_000),
    ("115200 baud UART", 115_200),
    ("100 kHz I2C", 100_000),
    ("48 kHz I2S LRCK", 48_000),
]


def tuning_word(f_out_hz: float, f_clk_hz: float = DEFAULT_CLK_HZ) -> int:
    if f_out_hz < 0 or f_out_hz > f_clk_hz / 2.0:
        raise ValueError(f"f_out={f_out_hz} Hz out of Nyquist range [0, {f_clk_hz/2}]")
    return round(f_out_hz * (1 << ACC_BITS) / f_clk_hz)


def actual_freq_hz(word: int, f_clk_hz: float = DEFAULT_CLK_HZ) -> float:
    return (word * f_clk_hz) / (1 << ACC_BITS)


def run_tests() -> int:
    for name, f_target in PRESETS_HZ:
        w = tuning_word(f_target, DEFAULT_CLK_HZ)
        assert 0 <= w < (1 << ACC_BITS), f"{name}: {w:#x} overflows 24 bits"
        f_act = actual_freq_hz(w, DEFAULT_CLK_HZ)
        err_hz = abs(f_act - f_target)
        max_step_hz = DEFAULT_CLK_HZ / (1 << ACC_BITS)
        assert err_hz <= max_step_hz / 2.0 + 1e-9, (
            f"{name}: error {err_hz} Hz exceeds half-LSB {max_step_hz/2} Hz"
        )
    assert tuning_word(25_000_000, 50_000_000) == 0x800000
    assert tuning_word(12_500_000, 50_000_000) == 0x400000
    print(f"PASS nco_tuning.py: all {len(PRESETS_HZ)} presets verified within <= 1.49 Hz (half-LSB)")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="NCO tuning-word calculator & verifier")
    ap.add_argument("--clk", type=float, default=DEFAULT_CLK_HZ, help="System clock Hz (default 50e6)")
    ap.add_argument("--freq", type=float, help="Target frequency Hz")
    ap.add_argument("--test", action="store_true", help="Run self-tests")
    args = ap.parse_args()

    if args.test:
        return run_tests()

    if args.freq is not None:
        w = tuning_word(args.freq, args.clk)
        f_act = actual_freq_hz(w, args.clk)
        print(f"target={args.freq:g} Hz -> tuning=0x{w:06X} ({w}) -> actual={f_act:.3f} Hz")
        return 0

    print(f"@ {args.clk/1e6:g} MHz clock (24-bit NCO):")
    for name, f_target in PRESETS_HZ:
        w = tuning_word(f_target, args.clk)
        f_act = actual_freq_hz(w, args.clk)
        print(f"- {name:22s}: tuning = 0x{w:06X} ({w:8d})  actual = {f_act:12.3f} Hz")
    return 0


if __name__ == "__main__":
    sys.exit(main())
