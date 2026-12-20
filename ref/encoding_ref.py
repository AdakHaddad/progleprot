#!/usr/bin/env python3
"""Stretch A4 reference model: NRZI, Manchester, and bit-stuffing encode/decode."""

import sys
from typing import List, Tuple


def nrzi_encode(bits: List[int], init: int = 1) -> List[int]:
    """USB-style NRZI: 0 toggles line level, 1 holds level."""
    out: List[int] = []
    cur = init & 1
    for b in bits:
        if (b & 1) == 0:
            cur ^= 1
        out.append(cur)
    return out


def nrzi_decode(levels: List[int], init: int = 1) -> List[int]:
    out: List[int] = []
    prev = init & 1
    for lv in levels:
        cur = lv & 1
        out.append(1 if cur == prev else 0)
        prev = cur
    return out


def bit_stuff(bits: List[int], stuff_after: int = 6, stuff_val: int = 1) -> List[int]:
    """Insert inverse bit after `stuff_after` consecutive `stuff_val` bits (USB: 6 ones, CAN: 5 same)."""
    out: List[int] = []
    run = 0
    for b in bits:
        bit = b & 1
        out.append(bit)
        if bit == (stuff_val & 1):
            run += 1
            if run == stuff_after:
                out.append((stuff_val & 1) ^ 1)
                run = 0
        else:
            run = 0
    return out


def bit_unstuff(bits: List[int], stuff_after: int = 6, stuff_val: int = 1) -> Tuple[List[int], int]:
    """Returns (unstuffed_bits, error_count)."""
    out: List[int] = []
    run = 0
    errs = 0
    skip_next = False
    for b in bits:
        bit = b & 1
        if skip_next:
            if bit == (stuff_val & 1):
                errs += 1
            skip_next = False
            continue
        out.append(bit)
        if bit == (stuff_val & 1):
            run += 1
            if run == stuff_after:
                skip_next = True
                run = 0
        else:
            run = 0
    return out, errs


def manchester_encode(bits: List[int]) -> List[int]:
    """IEEE 802.3 Manchester: 0 -> 1,0 (high-to-low), 1 -> 0,1 (low-to-high)."""
    out: List[int] = []
    for b in bits:
        if (b & 1) == 0:
            out.extend([1, 0])
        else:
            out.extend([0, 1])
    return out


def manchester_decode(chips: List[int]) -> Tuple[List[int], int]:
    """Returns (decoded_bits, violation_count)."""
    out: List[int] = []
    errs = 0
    for i in range(0, len(chips) - 1, 2):
        a, b = chips[i] & 1, chips[i + 1] & 1
        if (a, b) == (1, 0):
            out.append(0)
        elif (a, b) == (0, 1):
            out.append(1)
        else:
            errs += 1
            out.append(0)
    return out, errs


def _run_tests() -> int:
    msg = [1, 1, 1, 1, 1, 1, 1, 0, 1, 0, 0, 1, 1, 1, 1, 1, 1]
    # USB-like: bit stuff 6 ones + NRZI
    stuffed = bit_stuff(msg, stuff_after=6, stuff_val=1)
    assert len(stuffed) == len(msg) + 2
    line = nrzi_encode(stuffed, init=1)
    dec_stuffed = nrzi_decode(line, init=1)
    unstuffed, errs = bit_unstuff(dec_stuffed, stuff_after=6, stuff_val=1)
    assert errs == 0 and unstuffed == msg

    # Corrupt a stuff bit and verify error detection
    bad = list(stuffed)
    bad[6] = 1
    _, bad_errs = bit_unstuff(bad, stuff_after=6, stuff_val=1)
    assert bad_errs == 1

    # Manchester round-trip + violation check
    chips = manchester_encode(msg)
    m_dec, m_errs = manchester_decode(chips)
    assert m_errs == 0 and m_dec == msg
    bad_chips = list(chips)
    bad_chips[0] = bad_chips[1]
    _, bm_errs = manchester_decode(bad_chips)
    assert bm_errs == 1

    print("PASS ref/encoding_ref.py: NRZI, USB bit-stuffing, Manchester & error detect verified")
    return 0


if __name__ == "__main__":
    if "--test" in sys.argv:
        sys.exit(_run_tests())
