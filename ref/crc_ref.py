#!/usr/bin/env python3
"""Stretch A5 reference model: CRC computation & polynomial inference from frames."""

import sys
from typing import Dict, List, Optional, Tuple

# (name, width, poly, init, xor_out, reflect_in)
KNOWN_CRCS: List[Tuple[str, int, int, int, int, bool]] = [
    ("CRC-5-USB", 5, 0x05, 0x1F, 0x1F, True),
    ("CRC-8-SMBUS", 8, 0x07, 0x00, 0x00, False),
    ("CRC-8-MAXIM", 8, 0x31, 0x00, 0x00, True),
    ("CRC-15-CAN", 15, 0x4599, 0x0000, 0x0000, False),
    ("CRC-16-CCITT", 16, 0x1021, 0xFFFF, 0x0000, False),
    ("CRC-16-IBM", 16, 0x8005, 0x0000, 0x0000, True),
]


def _reflect(val: int, width: int) -> int:
    out = 0
    for _ in range(width):
        out = (out << 1) | (val & 1)
        val >>= 1
    return out


def compute_crc_bits(bits: List[int], width: int, poly: int,
                     init: int = 0, xor_out: int = 0) -> int:
    """Bit-serial MSB-first CRC over a list of 0/1 bits."""
    mask = (1 << width) - 1
    top = 1 << (width - 1)
    reg = init & mask
    for b in bits:
        fb = ((reg & top) != 0) ^ bool(b & 1)
        reg = (reg << 1) & mask
        if fb:
            reg ^= poly & mask
    return (reg ^ xor_out) & mask


def bytes_to_bits(data: bytes, lsb_first: bool = False) -> List[int]:
    bits: List[int] = []
    for byte in data:
        if lsb_first:
            for i in range(8):
                bits.append((byte >> i) & 1)
        else:
            for i in range(7, -1, -1):
                bits.append((byte >> i) & 1)
    return bits


def crc_for_spec(data: bytes, spec: Tuple[str, int, int, int, int, bool]) -> int:
    _, width, poly, init, xor_out, ref_in = spec
    bits = bytes_to_bits(data, lsb_first=ref_in)
    raw = compute_crc_bits(bits, width, poly, init=init, xor_out=0)
    if ref_in:
        raw = _reflect(raw, width)
    return (raw ^ xor_out) & ((1 << width) - 1)


def infer_crc(frames: List[Tuple[bytes, int]]) -> Dict:
    """Infer matching CRC spec from (payload, observed_crc) pairs.
    Never guesses silently: returns ambiguous=True if >1 matches, or unknown=True if 0.
    """
    matches = []
    for spec in KNOWN_CRCS:
        if all(crc_for_spec(payload, spec) == obs for payload, obs in frames):
            matches.append(spec[0])
    if len(matches) == 1:
        return {"status": "matched", "crc": matches[0], "ambiguous": False, "unknown": False}
    if len(matches) > 1:
        return {"status": "ambiguous", "candidates": matches, "ambiguous": True, "unknown": False}
    return {"status": "unknown", "candidates": [], "ambiguous": False, "unknown": True}


def _run_tests() -> int:
    payloads = [b"\x01\x02\x03\x04", b"\xDE\xAD\xBE\xEF", b"hello"]

    # CRC-8-SMBUS check (standard test vector for b"123456789" is 0xF4)
    smbus = KNOWN_CRCS[1]
    assert crc_for_spec(b"123456789", smbus) == 0xF4

    # CRC-16-CCITT check (standard test vector for b"123456789" is 0x29B1)
    ccitt = KNOWN_CRCS[4]
    assert crc_for_spec(b"123456789", ccitt) == 0x29B1

    # Infer CRC-8-SMBUS
    frames = [(p, crc_for_spec(p, smbus)) for p in payloads]
    res = infer_crc(frames)
    assert res["status"] == "matched" and res["crc"] == "CRC-8-SMBUS"

    # Infer CRC-15-CAN
    can = KNOWN_CRCS[3]
    frames_can = [(p, crc_for_spec(p, can)) for p in payloads]
    res_can = infer_crc(frames_can)
    assert res_can["status"] == "matched" and res_can["crc"] == "CRC-15-CAN"

    # Unknown CRC must report unknown=True (never guess)
    res_unk = infer_crc([(b"\xAA\x55", 0x123456)])
    assert res_unk["unknown"] is True

    print("PASS ref/crc_ref.py: CRC-8/CRC-16 vectors, CRC-15-CAN inference & unknown-reject verified")
    return 0


if __name__ == "__main__":
    if "--test" in sys.argv:
        sys.exit(_run_tests())
