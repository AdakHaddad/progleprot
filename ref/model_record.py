#!/usr/bin/env python3
"""B1: Frozen G0 Model Record (128-bit / 8x16-bit words) reference representation."""

from dataclasses import dataclass, asdict
from enum import IntEnum, IntFlag
import json
import sys
from typing import List, Optional


class LinkClass(IntEnum):
    UNKNOWN = 0
    ASYNC = 1
    CLOCKED = 2
    SELF_CLOCKED = 3


class EncMode(IntEnum):
    NRZ = 0
    NRZI = 1
    MANCHESTER = 2
    RESERVED = 3


class ParityMode(IntEnum):
    NONE = 0
    EVEN = 1
    ODD = 2
    MARK_SPACE = 3


class AmbigFlags(IntFlag):
    NONE = 0
    RATE = 1 << 0
    FRAME_FMT = 1 << 1
    CLK_EDGE = 1 << 2
    PIN_ROLE = 1 << 3
    BIT_ORDER = 1 << 4
    ENCODING = 1 << 5
    CRC = 1 << 6
    OVERFLOW = 1 << 7


class CrcLen(IntEnum):
    NONE = 0
    CRC5 = 1
    CRC8 = 2
    CRC15 = 3
    CRC16 = 4
    CRC32 = 5


def _pack_pin(pin: Optional[int]) -> int:
    if pin is None:
        return 0
    if not (0 <= pin <= 7):
        raise ValueError(f"pin index {pin} out of 0..7")
    return 0x8 | (pin & 0x7)


def _unpack_pin(nibble: int) -> Optional[int]:
    return (nibble & 0x7) if (nibble & 0x8) else None


@dataclass
class ModelRecord:
    # Word 0
    valid: bool = False
    unknown: bool = True
    link_class: int = LinkClass.UNKNOWN
    confidence: int = 0
    ambig_flags: int = 0
    # Word 1
    bit_period_cycles: int = 0
    # Word 2
    idle_gap_bits: int = 0
    jitter_pct: int = 0  # units of 0.5%
    # Word 3
    enc_mode: int = EncMode.NRZ
    stuff_after: int = 0
    idle_polarity: int = 1
    sample_edge: int = 0
    word_bits: int = 8  # 1..16 (encoded as word_bits - 1)
    parity_mode: int = ParityMode.NONE
    stop_bits_2: bool = False
    msb_first: bool = False
    # Word 4
    pin_clk: Optional[int] = None
    pin_tx_mosi: Optional[int] = None
    pin_rx_miso: Optional[int] = None
    pin_sel: Optional[int] = None
    # Word 5
    active_pins: int = 0
    sel_active_high: bool = False
    n_data_pins: int = 0
    frame_words: int = 0
    # Word 6
    crc_len: int = CrcLen.NONE
    fixed_hdr_bytes: int = 0
    label_id: int = 0
    # Word 7
    frames_seen: int = 0
    edges_pow2: int = 0

    def to_words(self) -> List[int]:
        if not (1 <= self.word_bits <= 16):
            raise ValueError(f"word_bits={self.word_bits} out of 1..16")
        w0 = (
            ((1 if self.valid else 0) << 15)
            | ((1 if self.unknown else 0) << 14)
            | ((self.link_class & 0x3) << 12)
            | ((self.confidence & 0xF) << 8)
            | (self.ambig_flags & 0xFF)
        )
        w1 = self.bit_period_cycles & 0xFFFF
        w2 = ((self.idle_gap_bits & 0xFF) << 8) | (self.jitter_pct & 0xFF)
        w3 = (
            ((self.enc_mode & 0x3) << 14)
            | ((self.stuff_after & 0xF) << 10)
            | ((self.idle_polarity & 0x1) << 9)
            | ((self.sample_edge & 0x1) << 8)
            | (((self.word_bits - 1) & 0xF) << 4)
            | ((self.parity_mode & 0x3) << 2)
            | ((1 if self.stop_bits_2 else 0) << 1)
            | (1 if self.msb_first else 0)
        )
        w4 = (
            (_pack_pin(self.pin_clk) << 12)
            | (_pack_pin(self.pin_tx_mosi) << 8)
            | (_pack_pin(self.pin_rx_miso) << 4)
            | _pack_pin(self.pin_sel)
        )
        w5 = (
            ((self.active_pins & 0xFF) << 8)
            | ((1 if self.sel_active_high else 0) << 7)
            | ((self.n_data_pins & 0x7) << 4)
            | (self.frame_words & 0xF)
        )
        w6 = (
            ((self.crc_len & 0xF) << 12)
            | ((self.fixed_hdr_bytes & 0xF) << 8)
            | (self.label_id & 0xFF)
        )
        w7 = ((self.frames_seen & 0xFF) << 8) | (self.edges_pow2 & 0xFF)
        return [w0, w1, w2, w3, w4, w5, w6, w7]

    @classmethod
    def from_words(cls, words: List[int]) -> "ModelRecord":
        if len(words) != 8:
            raise ValueError(f"Expected 8 words, got {len(words)}")
        w0, w1, w2, w3, w4, w5, w6, w7 = [w & 0xFFFF for w in words]
        return cls(
            valid=bool((w0 >> 15) & 1),
            unknown=bool((w0 >> 14) & 1),
            link_class=(w0 >> 12) & 0x3,
            confidence=(w0 >> 8) & 0xF,
            ambig_flags=w0 & 0xFF,
            bit_period_cycles=w1,
            idle_gap_bits=(w2 >> 8) & 0xFF,
            jitter_pct=w2 & 0xFF,
            enc_mode=(w3 >> 14) & 0x3,
            stuff_after=(w3 >> 10) & 0xF,
            idle_polarity=(w3 >> 9) & 0x1,
            sample_edge=(w3 >> 8) & 0x1,
            word_bits=((w3 >> 4) & 0xF) + 1,
            parity_mode=(w3 >> 2) & 0x3,
            stop_bits_2=bool((w3 >> 1) & 1),
            msb_first=bool(w3 & 1),
            pin_clk=_unpack_pin((w4 >> 12) & 0xF),
            pin_tx_mosi=_unpack_pin((w4 >> 8) & 0xF),
            pin_rx_miso=_unpack_pin((w4 >> 4) & 0xF),
            pin_sel=_unpack_pin(w4 & 0xF),
            active_pins=(w5 >> 8) & 0xFF,
            sel_active_high=bool((w5 >> 7) & 1),
            n_data_pins=(w5 >> 4) & 0x7,
            frame_words=w5 & 0xF,
            crc_len=(w6 >> 12) & 0xF,
            fixed_hdr_bytes=(w6 >> 8) & 0xF,
            label_id=w6 & 0xFF,
            frames_seen=(w7 >> 8) & 0xFF,
            edges_pow2=w7 & 0xFF,
        )

    def to_json(self) -> str:
        return json.dumps(asdict(self), indent=2)


def _run_tests() -> int:
    uart_8n1 = ModelRecord(
        valid=True,
        unknown=False,
        link_class=LinkClass.ASYNC,
        confidence=14,
        ambig_flags=AmbigFlags.NONE,
        bit_period_cycles=434,  # 115200 @ 50MHz
        idle_gap_bits=2,
        jitter_pct=2,
        enc_mode=EncMode.NRZ,
        idle_polarity=1,
        word_bits=8,
        parity_mode=ParityMode.NONE,
        stop_bits_2=False,
        msb_first=False,
        pin_tx_mosi=0,
        active_pins=0b00000001,
        n_data_pins=1,
        frames_seen=12,
        edges_pow2=64,
    )
    words = uart_8n1.to_words()
    rt = ModelRecord.from_words(words)
    assert rt == uart_8n1, f"Round-trip mismatch:\n{rt}\nvs\n{uart_8n1}"

    spi_m0 = ModelRecord(
        valid=True,
        unknown=False,
        link_class=LinkClass.CLOCKED,
        confidence=15,
        bit_period_cycles=50,  # 1 MHz SCK @ 50 MHz
        enc_mode=EncMode.NRZ,
        idle_polarity=0,
        sample_edge=0,
        word_bits=8,
        msb_first=True,
        pin_clk=0,
        pin_tx_mosi=1,
        pin_rx_miso=2,
        pin_sel=3,
        active_pins=0b00001111,
        sel_active_high=False,
        n_data_pins=2,
        frame_words=2,
        frames_seen=8,
    )
    assert ModelRecord.from_words(spi_m0.to_words()) == spi_m0
    print("PASS ref/model_record.py: 128-bit pack/unpack round-trips verified")
    return 0


if __name__ == "__main__":
    if "--test" in sys.argv:
        sys.exit(_run_tests())
