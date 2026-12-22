#!/usr/bin/env python3
"""Simulation demo: discovery/configuration, UART echo, and generic trace playback."""

from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "ref"))
sys.path.insert(0, str(ROOT / "scripts"))

from model_record import EncMode, LinkClass, ModelRecord  # noqa: E402
from model_to_config import compile_model  # noqa: E402


def main() -> int:
    vvp = "/tmp/tb_c4_demo.vvp"
    srcs = [
        "sim/tb_c4_closed_loop.v",
        "rtl/emu_top.v",
        "rtl/cpu_core.v",
        "rtl/timer_coproc.v",
        "rtl/pin_matrix.v",
        "rtl/host_if.v",
        "rtl/prog_ram.v",
        "rtl/disc_top.v",
        "rtl/histogram.v",
        "rtl/peak_detect.v",
        "rtl/gen/edge_interval.v",
        "rtl/gen/log_bucket.v",
        "rtl/gen/async_framer.v",
        "rtl/gen/clock_infer.v",
        "rtl/gen/pin_role_infer.v",
    ]
    print("[1/6] Compiling emu_top + disc_top (Hardcaml-generated discovery RTL)...")
    c = subprocess.run(
        ["iverilog", "-g2012", "-o", vvp, "-Irtl", *srcs],
        cwd=ROOT,
        capture_output=True,
        text=True,
    )
    if c.returncode != 0:
        print(c.stderr, file=sys.stderr)
        return c.returncode

    print("[2/6] Running closed-loop discovery simulation on unknown pin_in[0] stream...")
    r = subprocess.run(["vvp", vvp], cwd=ROOT, capture_output=True, text=True)
    if r.returncode != 0 or "PASS C4" not in r.stdout:
        print(r.stdout)
        print(r.stderr, file=sys.stderr)
        return 1

    words = [0] * 8
    found = 0
    for line in r.stdout.splitlines():
        m = re.match(r"MR\[(\d)\]\s*=\s*0x([0-9a-fA-F]{4})", line.strip())
        if m:
            words[int(m.group(1))] = int(m.group(2), 16)
            found += 1
    assert found == 8, f"Expected 8 Model Record words, got {found}"

    rec = ModelRecord.from_words(words)
    print("      Read Model Record words:", " ".join(f"{w:04x}" for w in words))
    print(
        f"      Decoded: valid={rec.valid} unknown={rec.unknown} "
        f"link_class={rec.link_class} conf={rec.confidence}/15 "
        f"bit_period={rec.bit_period_cycles} cyc ({50e6/rec.bit_period_cycles:.0f} bps) "
        f"pin_tx={rec.pin_tx_mosi} frames={rec.frames_seen}"
    )

    print("[3/6] Compiling Model Record -> timer_coproc + pin_matrix settings (C3)...")
    cfg = compile_model(rec)
    t0 = cfg["timers"][0]
    print(
        f"      Timer0: mode=0x{t0['mode']:x} (NCO_CLK) "
        f"tuning_word=0x{t0['tuning_word']:06X} "
        f"word_bits={t0['word_bits']} stop_bits={t0['stop_bits']}"
    )
    print(f"      Pin0:   {cfg['pin_matrix'][0]}")

    supported = (
        rec.link_class == LinkClass.ASYNC
        and rec.enc_mode == EncMode.NRZ
        and rec.word_bits == 8
        and rec.parity_mode == 0
        and not rec.stop_bits_2
        and not rec.msb_first
        and rec.ambig_flags == 0
    )
    if not supported:
        print("FAIL make demo: UART echo fixture supports only unambiguous 8N1 NRZ")
        return 1

    nco_word = t0["tuning_word"]
    if not 0 < nco_word < (1 << 24):
        print(f"FAIL make demo: invalid compiled NCO tuning word {nco_word}")
        return 1
    bit_period = round((1 << 24) / nco_word)
    if bit_period != rec.bit_period_cycles:
        print(
            "FAIL make demo: compiled NCO period "
            f"{bit_period} does not match measured period {rec.bit_period_cycles}"
        )
        return 1
    if not 2 <= bit_period <= 65535:
        print(f"FAIL make demo: unsupported compiled bit period {bit_period}")
        return 1

    echo_vvp = "/tmp/tb_uart_auto_echo_demo.vvp"
    print("[4/6] Using compiled NCO timing in the standalone RTL echo test...")
    c = subprocess.run(
        [
            "iverilog",
            "-g2012",
            f"-Ptb_uart_auto_echo.BIT_PERIOD={bit_period}",
            "-Irtl",
            "-o",
            echo_vvp,
            "sim/tb_uart_auto_echo.v",
            "rtl/uart_auto_echo.v",
            "rtl/gen/async_framer.v",
        ],
        cwd=ROOT,
        capture_output=True,
        text=True,
    )
    if c.returncode != 0:
        print(c.stderr, file=sys.stderr)
        return c.returncode
    echo = subprocess.run(
        ["vvp", echo_vvp], cwd=ROOT, capture_output=True, text=True
    )
    if echo.returncode != 0 or "PASS UART auto echo" not in echo.stdout:
        print(echo.stdout)
        print(echo.stderr, file=sys.stderr)
        return 1
    print(echo.stdout.strip())

    print("[5/6] Running protocol-neutral timestamped trace capture/replay fixtures...")
    trace = subprocess.run(
        ["make", "trace_test"], cwd=ROOT, capture_output=True, text=True
    )
    if trace.returncode != 0 or "PASS protocol-neutral timestamped pin-trace capture and replay" not in trace.stdout:
        print(trace.stdout)
        print(trace.stderr, file=sys.stderr)
        return 1
    print(trace.stdout.strip())

    print("[6/6] Compiling and replaying a host-assisted pin trace through the SPI/program-RAM path...")
    host_trace = subprocess.run(
        ["make", "host_trace_test"], cwd=ROOT, capture_output=True, text=True
    )
    if host_trace.returncode != 0 or "PASS host-assisted trace playback: 3 states" not in host_trace.stdout:
        print(host_trace.stdout)
        print(host_trace.stderr, file=sys.stderr)
        return 1
    print(host_trace.stdout.strip())
    print(
        "PASS make demo: discovery -> Model Record -> compiled UART echo, "
        "protocol-neutral raw trace capture/replay, and host-assisted trace playback"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
