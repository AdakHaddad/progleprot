#!/usr/bin/env python3
"""Capture I2S candidate roles on Basys3, analyze framing, and build fixture replay."""
import argparse
import json
from pathlib import Path
import sys
import time

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "ref"))
sys.path.insert(0, str(ROOT / "scripts"))

from basys3_read_model import read_model_words
from model_record import LinkClass, ModelRecord
from model_to_config import compile_emu_program, program_bytes

CLK_HZ = 50_000_000


def command(serial, cmd, arg):
    serial.write(bytes([cmd, (arg >> 8) & 255, arg & 255]))


def read_capture(serial, roles):
    clk, ws, data = roles
    command(serial, 5, (clk << 6) | (ws << 3) | data)
    serial.flush()
    time.sleep(0.1)
    def read_word(index):
        command(serial, 6, index)
        response = serial.read(2)
        if len(response) != 2:
            raise TimeoutError(f"short capture read at {index}")
        return int.from_bytes(response, "big")
    status = read_word(32)
    if not status & 0x8000:
        raise ValueError(f"I2S capture incomplete (status 0x{status:04x}); check BCK")
    words = [read_word(i) for i in range(32)]
    span = read_word(33) | (read_word(34) << 16)
    return words, span


def unpack(words):
    if len(words) != 32:
        raise ValueError("expected 32 packed sample words")
    return [((word >> shift) & 3) for word in words for shift in range(14, -1, -2)]


def bits_to_word(bits):
    result = 0
    for bit in bits:
        result = (result << 1) | (bit & 1)
    return result


def analyze(words, span):
    samples = unpack(words)
    transitions = [i for i in range(1, len(samples))
                   if samples[i] >> 1 != samples[i-1] >> 1]
    widths = [b-a for a, b in zip(transitions, transitions[1:])]
    if len(widths) < 6 or any(width != 16 for width in widths):
        raise ValueError(f"not a stable 16-bit stereo candidate: widths={widths}")
    if span <= 0:
        raise ValueError("invalid BCK measurement span")
    def decode(offset):
        return [{"ws": samples[a] >> 1,
                 "word": bits_to_word(samples[a+offset:a+offset+16])}
                for a in transitions[:-1]]
    i2s = decode(1)
    left_justified = decode(0)
    fixture_values = {0x4000, 0xC000}
    i2s_match = all(w["word"] in fixture_values for w in i2s)
    lj_match = all(w["word"] in fixture_values for w in left_justified)
    return {"bck_hz": CLK_HZ * 255 / span,
            "lrck_hz": CLK_HZ * 255 / span / 32,
            "bits_per_slot": 16, "complete_slots": len(i2s),
            "i2s_fixture_match": i2s_match,
            "left_justified_fixture_match": lj_match,
            "decoded_slots": i2s}


def make_replay(result, roles, tone_hz):
    if not result["i2s_fixture_match"] or result["left_justified_fixture_match"]:
        raise ValueError("I2S alignment is not uniquely supported by the test fixture")
    if not 0 < tone_hz < result["lrck_hz"] / 2:
        raise ValueError("tone must be positive and below the sample Nyquist frequency")
    clk, ws, data = roles
    if len(set(roles)) != 3 or any(p not in range(8) for p in roles):
        raise ValueError("three distinct pin indices are required")
    # Timer 1 divides timer 0 by 32. Keep their tuning words coherent.
    lck_word = round((1 << 24) * result["lrck_hz"] / CLK_HZ)
    phase = round(tone_hz / result["lrck_hz"] * (1 << 16))
    if not 0 < lck_word * 32 < (1 << 24) or not 0 < phase < (1 << 16):
        raise ValueError("measured clock or tone is outside the supported NCO range")
    timers = {
        0: {"mode": 3, "tuning_word": lck_word * 32},
        1: {"mode": 9, "tuning_word": lck_word},
        2: {"mode": 8, "tuning_word": phase},
    }
    pins = {i: {"src": 0, "dir": 0, "pullup": 0} for i in range(8)}
    for pin, src in zip((clk, ws, data), (1, 2, 3)):
        pins[pin] = {"src": src, "dir": 1, "pullup": 0}
    return compile_emu_program({"timers": timers, "pin_matrix": pins})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--port", help="Basys3 serial port")
    source.add_argument("--capture-file", type=Path, help="Offline JSON capture")
    parser.add_argument("--raw-out", type=Path, help="Save raw samples and role indices")
    parser.add_argument("--tone-hz", type=float, help="Known fixture tone for replay")
    parser.add_argument("--program-bin-out", type=Path)
    parser.add_argument("--program-mem-out", type=Path)
    args = parser.parse_args()
    if (args.program_bin_out or args.program_mem_out) and args.tone_hz is None:
        parser.error("--program-bin-out requires the known --tone-hz")
    try:
        if args.port:
            import serial
            with serial.Serial(args.port, 115200, timeout=1) as ser:
                ser.reset_input_buffer()
                command(ser, 4, 0)
                ser.flush()
                time.sleep(0.1)
                rec = ModelRecord.from_words(read_model_words(ser))
                if not rec.valid or rec.unknown or rec.link_class != LinkClass.CLOCKED:
                    raise ValueError("no valid clocked discovery record")
                roles = [rec.pin_clk, rec.pin_sel, rec.pin_tx_mosi]
                if None in roles or len(set(roles)) != 3:
                    raise ValueError("clock, select and data roles must be distinct")
                words, span = read_capture(ser, roles)
            capture = {"roles": roles, "words": words, "span_cycles": span}
        else:
            capture = json.loads(args.capture_file.read_text())
            roles, words, span = (capture[k] for k in ("roles", "words", "span_cycles"))
        if args.raw_out:
            args.raw_out.write_text(json.dumps(capture, indent=2) + "\n")
        result = analyze(words, span)
        print(json.dumps(result, indent=2))
        if args.program_bin_out or args.program_mem_out:
            program = make_replay(result, roles, args.tone_hz)
            if args.program_bin_out:
                args.program_bin_out.write_bytes(program_bytes(program))
            if args.program_mem_out:
                args.program_mem_out.write_text("".join(f"{word:04x}\n" for word in program))
            print(f"Generated replay setup ({len(program)} words)", file=sys.stderr)
        return 0
    except (ValueError, OSError, TimeoutError, ImportError, KeyError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
