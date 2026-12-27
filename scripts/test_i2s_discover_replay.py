#!/usr/bin/env python3
import unittest

from i2s_discover_replay import analyze, make_replay


def fixture(i2s=True, width=16):
    pairs = []
    for i in range(256):
        ws = (i // width) & 1
        bit_index = (i - int(i2s)) % 16
        bit = (0x4000 >> (15 - bit_index)) & 1
        pairs.append((ws << 1) | bit)
    words = []
    for start in range(0, 256, 8):
        word = 0
        for pair in pairs[start:start+8]:
            word = (word << 2) | pair
        words.append(word)
    return words


class ReplayTests(unittest.TestCase):
    def test_i2s_alignment_and_routes(self):
        result = analyze(fixture(), 8300)
        self.assertTrue(result["i2s_fixture_match"])
        self.assertFalse(result["left_justified_fixture_match"])
        self.assertEqual(result["bits_per_slot"], 16)
        self.assertEqual(make_replay(result, [4, 2, 7], 440)[-1], 0xFFFF)

    def test_left_justified_refused(self):
        result = analyze(fixture(i2s=False), 8300)
        self.assertTrue(result["left_justified_fixture_match"])
        with self.assertRaises(ValueError):
            make_replay(result, [0, 1, 2], 440)

    def test_wrong_width_and_span_refused(self):
        with self.assertRaises(ValueError):
            analyze(fixture(width=8), 8300)
        with self.assertRaises(ValueError):
            analyze(fixture(), 0)

    def test_invalid_replay_refused(self):
        result = analyze(fixture(), 8300)
        with self.assertRaises(ValueError):
            make_replay(result, [0, 0, 2], 440)
        with self.assertRaises(ValueError):
            make_replay(result, [0, 1, 2], 0)


if __name__ == "__main__":
    unittest.main()
