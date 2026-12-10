#!/usr/bin/env python3
"""B1: Constrained-random trace generator (async & clocked) with jitter & glitches.

Produces 8-pin cycle-by-cycle traces plus the expected ModelRecord ground truth.
"""

import random
import sys
from typing import List, Tuple

from model_record import (
    AmbigFlags,
    EncMode,
    LinkClass,
    ModelRecord,
    ParityMode,
)


def _parity_bit(val: int, width: int, mode: int) -> int:
    ones = bin(val & ((1 << width) - 1)).count("1")
    if mode == ParityMode.EVEN:
        return ones & 1
    if mode == ParityMode.ODD:
        return (ones & 1) ^ 1
    return 0


def gen_async_trace(
    payloads: List[int],
    bit_cycles: int = 100,
    word_bits: int = 8,
    parity: int = ParityMode.NONE,
    stop_bits: int = 1,
    msb_first: bool = False,
    idle_gap_bits: int = 2,
    pin: int = 0,
    jitter_frac: float = 0.0,
    glitch_prob: float = 0.0,
    seed: int = 42,
) -> Tuple[List[int], ModelRecord]:
    rng = random.Random(seed)
    samples: List[int] = []

    def emit_level(level: int, cycles: int):
        bit_mask = (level & 1) << pin
        idle_mask = 1 << pin
        for c in range(cycles):
            val = bit_mask
            if glitch_prob > 0.0 and 1 <= c < cycles - 1 and rng.random() < glitch_prob:
                val ^= idle_mask
            samples.append(val)

    def jittered(base: int) -> int:
        if jitter_frac <= 0.0:
            return base
        delta = round(base * jitter_frac * rng.uniform(-1.0, 1.0))
        return max(2, base + delta)

    # Initial idle
    emit_level(1, bit_cycles * max(2, idle_gap_bits))

    for word in payloads:
        # Start bit (0)
        emit_level(0, jittered(bit_cycles))
        # Data bits
        indices = range(word_bits - 1, -1, -1) if msb_first else range(word_bits)
        for b in indices:
            emit_level((word >> b) & 1, jittered(bit_cycles))
        # Optional parity
        if parity != ParityMode.NONE:
            emit_level(_parity_bit(word, word_bits, parity), jittered(bit_cycles))
        # Stop bit(s) (1)
        for _ in range(stop_bits):
            emit_level(1, jittered(bit_cycles))
        # Inter-frame idle gap
        if idle_gap_bits > 0:
            emit_level(1, bit_cycles * idle_gap_bits)

    expected = ModelRecord(
        valid=True,
        unknown=False,
        link_class=LinkClass.ASYNC,
        confidence=14 if glitch_prob == 0.0 else 10,
        ambig_flags=AmbigFlags.NONE,
        bit_period_cycles=bit_cycles,
        idle_gap_bits=idle_gap_bits,
        jitter_pct=min(255, round(jitter_frac * 200)),
        enc_mode=EncMode.NRZ,
        idle_polarity=1,
        word_bits=word_bits,
        parity_mode=parity,
        stop_bits_2=(stop_bits == 2),
        msb_first=msb_first,
        pin_tx_mosi=pin,
        active_pins=(1 << pin),
        n_data_pins=1,
        frames_seen=min(255, len(payloads)),
    )
    return samples, expected


def gen_spi_trace(
    tx_bytes: List[int],
    half_clk_cycles: int = 25,
    cpol: int = 0,
    cpha: int = 0,
    pin_clk: int = 0,
    pin_mosi: int = 1,
    pin_sel: int = 3,
    seed: int = 7,
) -> Tuple[List[int], ModelRecord]:
    _ = seed
    samples: List[int] = []

    def pack(sck: int, mosi: int, cs_n: int) -> int:
        return ((sck & 1) << pin_clk) | ((mosi & 1) << pin_mosi) | ((cs_n & 1) << pin_sel)

    # Idle with CS_N high
    for _ in range(half_clk_cycles * 4):
        samples.append(pack(cpol, 0, 1))

    # Assert CS_N low
    for _ in range(half_clk_cycles):
        samples.append(pack(cpol, (tx_bytes[0] >> 7) & 1, 0))

    for byte_val in tx_bytes:
        for bit_idx in range(7, -1, -1):
            b = (byte_val >> bit_idx) & 1
            first_clk = cpol ^ 1
            second_clk = cpol
            if cpha == 0:
                for _ in range(half_clk_cycles):
                    samples.append(pack(cpol, b, 0))
                for _ in range(half_clk_cycles):
                    samples.append(pack(first_clk, b, 0))
            else:
                for _ in range(half_clk_cycles):
                    samples.append(pack(first_clk, b, 0))
                for _ in range(half_clk_cycles):
                    samples.append(pack(second_clk, b, 0))

    # Deassert CS_N high
    for _ in range(half_clk_cycles * 4):
        samples.append(pack(cpol, 0, 1))

    expected = ModelRecord(
        valid=True,
        unknown=False,
        link_class=LinkClass.CLOCKED,
        confidence=15,
        ambig_flags=AmbigFlags.NONE,
        bit_period_cycles=half_clk_cycles * 2,
        enc_mode=EncMode.NRZ,
        idle_polarity=cpol,
        sample_edge=cpol ^ cpha,
        word_bits=8,
        msb_first=True,
        pin_clk=pin_clk,
        pin_tx_mosi=pin_mosi,
        pin_sel=pin_sel,
        active_pins=(1 << pin_clk) | (1 << pin_mosi) | (1 << pin_sel),
        sel_active_high=False,
        n_data_pins=1,
        frame_words=min(15, len(tx_bytes)),
        frames_seen=1,
    )
    return samples, expected


def _run_tests() -> int:
    s_uart, exp_uart = gen_async_trace([0x55, 0xA3], bit_cycles=100, jitter_frac=0.05)
    assert len(s_uart) > 2000 and exp_uart.bit_period_cycles == 100

    s_9n2, exp_9n2 = gen_async_trace([0x155], bit_cycles=50, word_bits=9, stop_bits=2)
    assert exp_9n2.word_bits == 9 and exp_9n2.stop_bits_2 is True

    s_spi, exp_spi = gen_spi_trace([0xA5, 0x3C], half_clk_cycles=20, cpol=0, cpha=0)
    assert len(s_spi) > 600 and exp_spi.pin_clk == 0 and exp_spi.pin_sel == 3

    print("PASS ref/trace_gen.py: UART 8N1 (jitter), 9N2, and SPI Mode 0 traces generated")
    return 0


if __name__ == "__main__":
    if "--test" in sys.argv:
        sys.exit(_run_tests())
