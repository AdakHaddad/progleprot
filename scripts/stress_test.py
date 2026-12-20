#!/usr/bin/env python3
"""Checkpoint 1 Stress Suite: drives ref/trace_gen.py jittered & glitch-injected
traces through Hardcaml-generated RTL (async_framer, clock_infer, pin_role_infer)
using iverilog and checks for zero silent-wrong answers.
"""

from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "ref"))

from model_record import LinkClass, ParityMode  # noqa: E402
from trace_gen import gen_async_trace, gen_spi_trace  # noqa: E402


def _write_hex_trace(path: Path, samples):
    with open(path, "w") as f:
        for s in samples:
            f.write(f"{s:02x}\n")


def run_async_stress(tmpdir: Path, name: str, payloads, bit_cycles: int,
                     word_bits: int, parity: int, stop_bits: int,
                     msb_first: bool, jitter: float, glitch: float):
    samples, exp = gen_async_trace(
        payloads,
        bit_cycles=bit_cycles,
        word_bits=word_bits,
        parity=parity,
        stop_bits=stop_bits,
        msb_first=msb_first,
        jitter_frac=jitter,
        glitch_prob=glitch,
        seed=101,
    )
    hex_path = tmpdir / f"{name}.hex"
    _write_hex_trace(hex_path, samples)
    tb_path = tmpdir / f"tb_{name}.v"
    tb_path.write_text(f"""`timescale 1ns/1ps
module tb;
    localparam N = {len(samples)};
    reg [7:0] mem [0:N-1];
    reg clk = 0, rst_n = 0;
    reg sig = 1;
    wire wv, fe;
    wire [15:0] wd;
    wire [7:0] ok_c, er_c;
    always #5 clk = ~clk;
    async_framer dut (
        .clk(clk), .rst_n(rst_n), .signal_in(sig), .clear(1'b0),
        .bit_period(16'd{bit_cycles}), .word_bits_m1(4'd{word_bits - 1}),
        .parity_en(1'b{1 if parity != ParityMode.NONE else 0}),
        .parity_odd(1'b{1 if parity == ParityMode.ODD else 0}),
        .stop_bits_2(1'b{1 if stop_bits == 2 else 0}),
        .msb_first(1'b{1 if msb_first else 0}),
        .word_valid(wv), .word_data(wd), .frame_err(fe),
        .frames_ok(ok_c), .frames_err(er_c)
    );
    integer k, got_cnt = 0;
    reg [15:0] got [0:31];
    always @(posedge clk) if (wv) begin
        got[got_cnt] = wd;
        got_cnt = got_cnt + 1;
    end
    initial begin
        $readmemh("{hex_path}", mem);
        rst_n = 1; #1; rst_n = 0; repeat (2) @(posedge clk); rst_n = 1;
        for (k = 0; k < N; k = k + 1) begin
            sig = mem[k][0];
            @(posedge clk);
        end
        repeat (10) @(posedge clk);
        $display("STRESS {name}: ok=%0d err=%0d", ok_c, er_c);
        for (k = 0; k < got_cnt; k = k + 1)
            $display("WORD[%0d]=0x%04x", k, got[k]);
        $finish;
    end
endmodule
""")
    vvp = tmpdir / f"{name}.vvp"
    subprocess.run(
        ["iverilog", "-g2012", "-o", str(vvp), str(tb_path), str(ROOT / "rtl/gen/async_framer.v")],
        check=True,
    )
    res = subprocess.run(["vvp", str(vvp)], check=True, capture_output=True, text=True)
    got_words = []
    for line in res.stdout.splitlines():
        if line.startswith("WORD["):
            got_words.append(int(line.split("=")[1], 16))
    assert got_words == payloads, f"{name}: got {[hex(x) for x in got_words]} != {[hex(x) for x in payloads]}"
    print(f"PASS stress {name}: {len(got_words)}/{len(payloads)} frames (jitter={jitter*100:.0f}%, glitch={glitch*100:.1f}%)")


def run_spi_stress(tmpdir: Path, name: str, cpol: int, cpha: int,
                   pin_clk: int, pin_mosi: int, pin_sel: int):
    samples, exp = gen_spi_trace(
        [0xA5, 0x3C],
        half_clk_cycles=10,
        cpol=cpol,
        cpha=cpha,
        pin_clk=pin_clk,
        pin_mosi=pin_mosi,
        pin_sel=pin_sel,
    )
    hex_path = tmpdir / f"{name}.hex"
    _write_hex_trace(hex_path, samples)
    tb_path = tmpdir / f"tb_{name}.v"
    tb_path.write_text(f"""`timescale 1ns/1ps
module tb;
    localparam N = {len(samples)};
    reg [7:0] mem [0:N-1];
    reg clk = 0, rst_n = 0, ci_eval = 0, pr_eval = 0;
    reg [7:0] pins = 8'h00;
    always #5 clk = ~clk;
    wire ci_done, ci_valid, ci_edge, ci_amb_clk, ci_amb_edge;
    wire [2:0] ci_clk_pin;
    wire [7:0] ci_active;
    clock_infer u_ci (
        .clk(clk), .rst_n(rst_n), .pins_in(pins), .clear(1'b0), .eval_start(ci_eval),
        .done(ci_done), .valid(ci_valid), .clk_pin(ci_clk_pin), .sample_edge(ci_edge),
        .ambig_clk(ci_amb_clk), .ambig_edge(ci_amb_edge), .active_pins(ci_active)
    );
    wire pr_done, pr_valid, pr_unk, pr_sel_hi;
    wire [1:0] pr_cls;
    wire [3:0] pr_conf, pr_pclk, pr_pmosi, pr_pmiso, pr_psel;
    wire [7:0] pr_amb;
    wire [2:0] pr_ndat;
    wire [15:0] pr_mr;
    pin_role_infer u_pr (
        .clk(clk), .rst_n(rst_n), .clear(1'b0), .eval_start(pr_eval), .pins_in(pins),
        .ci_valid(ci_valid), .ci_clk_pin(ci_clk_pin), .ci_sample_edge(ci_edge),
        .ci_ambig_clk(ci_amb_clk), .ci_ambig_edge(ci_amb_edge), .ci_active_pins(ci_active),
        .bit_period_cycles(16'd20), .af_frames_ok(8'd0), .af_frames_err(8'd0), .mr_rd_idx(3'd0),
        .done(pr_done), .valid(pr_valid), .unknown(pr_unk), .link_class(pr_cls),
        .confidence(pr_conf), .ambig_flags(pr_amb), .pin_clk(pr_pclk),
        .pin_tx_mosi(pr_pmosi), .pin_rx_miso(pr_pmiso), .pin_sel(pr_psel),
        .sel_active_high(pr_sel_hi), .n_data_pins(pr_ndat), .mr_rd_data(pr_mr)
    );
    integer k;
    initial begin
        $readmemh("{hex_path}", mem);
        rst_n = 1; #1; rst_n = 0; repeat (2) @(posedge clk); rst_n = 1;
        for (k = 0; k < N; k = k + 1) begin
            pins = mem[k];
            @(posedge clk);
        end
        repeat (4) @(posedge clk);
        ci_eval = 1; @(posedge clk); ci_eval = 0; @(posedge clk);
        pr_eval = 1; @(posedge clk); pr_eval = 0; @(posedge clk);
        $display("SPI_RES valid=%b unk=%b cls=%0d clk=%0d edge=%0d mosi=%0d sel=%0d amb=0x%02x",
                 pr_valid, pr_unk, pr_cls, pr_pclk[2:0], ci_edge, pr_pmosi[2:0], pr_psel[2:0], pr_amb);
        $finish;
    end
endmodule
""")
    vvp = tmpdir / f"{name}.vvp"
    subprocess.run(
        [
            "iverilog", "-g2012", "-o", str(vvp), str(tb_path),
            str(ROOT / "rtl/gen/clock_infer.v"),
            str(ROOT / "rtl/gen/pin_role_infer.v"),
        ],
        check=True,
    )
    res = subprocess.run(["vvp", str(vvp)], check=True, capture_output=True, text=True)
    line = [l for l in res.stdout.splitlines() if l.startswith("SPI_RES ")][0]
    kv = dict(tok.split("=") for tok in line.split()[1:])
    assert kv["valid"] == "1" and kv["unk"] == "0"
    assert int(kv["cls"]) == LinkClass.CLOCKED
    assert int(kv["clk"]) == pin_clk, f"{name}: clk={kv['clk']} != {pin_clk}"
    assert int(kv["mosi"]) == pin_mosi, f"{name}: mosi={kv['mosi']} != {pin_mosi}"
    assert int(kv["sel"]) == pin_sel, f"{name}: sel={kv['sel']} != {pin_sel}"
    assert int(kv["edge"]) == exp.sample_edge, f"{name}: edge={kv['edge']} != {exp.sample_edge}"
    print(f"PASS stress {name}: clk={pin_clk} mosi={pin_mosi} sel={pin_sel} sample_edge={exp.sample_edge}")


def run_ambig_tie_stress(tmpdir: Path, name: str):
    """Variant 10: two pins toggle at identical rate with no select pin.
    Must flag ambiguity or unknown — never a silent confident clocked guess.
    """
    tb_path = tmpdir / f"tb_{name}.v"
    tb_path.write_text("""`timescale 1ns/1ps
module tb;
    reg clk = 0, rst_n = 0, ci_eval = 0, pr_eval = 0;
    reg [7:0] pins = 8'h00;
    always #5 clk = ~clk;
    wire ci_done, ci_valid, ci_edge, ci_amb_clk, ci_amb_edge;
    wire [2:0] ci_clk_pin;
    wire [7:0] ci_active;
    clock_infer u_ci (
        .clk(clk), .rst_n(rst_n), .pins_in(pins), .clear(1'b0), .eval_start(ci_eval),
        .done(ci_done), .valid(ci_valid), .clk_pin(ci_clk_pin), .sample_edge(ci_edge),
        .ambig_clk(ci_amb_clk), .ambig_edge(ci_amb_edge), .active_pins(ci_active)
    );
    wire pr_done, pr_valid, pr_unk, pr_sel_hi;
    wire [1:0] pr_cls;
    wire [3:0] pr_conf, pr_pclk, pr_pmosi, pr_pmiso, pr_psel;
    wire [7:0] pr_amb;
    wire [2:0] pr_ndat;
    wire [15:0] pr_mr;
    pin_role_infer u_pr (
        .clk(clk), .rst_n(rst_n), .clear(1'b0), .eval_start(pr_eval), .pins_in(pins),
        .ci_valid(ci_valid), .ci_clk_pin(ci_clk_pin), .ci_sample_edge(ci_edge),
        .ci_ambig_clk(ci_amb_clk), .ci_ambig_edge(ci_amb_edge), .ci_active_pins(ci_active),
        .bit_period_cycles(16'd20), .af_frames_ok(8'd0), .af_frames_err(8'd0), .mr_rd_idx(3'd0),
        .done(pr_done), .valid(pr_valid), .unknown(pr_unk), .link_class(pr_cls),
        .confidence(pr_conf), .ambig_flags(pr_amb), .pin_clk(pr_pclk),
        .pin_tx_mosi(pr_pmosi), .pin_rx_miso(pr_pmiso), .pin_sel(pr_psel),
        .sel_active_high(pr_sel_hi), .n_data_pins(pr_ndat), .mr_rd_data(pr_mr)
    );
    integer k;
    initial begin
        rst_n = 1; #1; rst_n = 0; repeat (2) @(posedge clk); rst_n = 1;
        // Pins 0 and 1 toggle identically 20 times
        for (k = 0; k < 20; k = k + 1) begin
            pins = 8'b0000_0011; repeat (8) @(posedge clk);
            pins = 8'b0000_0000; repeat (8) @(posedge clk);
        end
        ci_eval = 1; @(posedge clk); ci_eval = 0; @(posedge clk);
        pr_eval = 1; @(posedge clk); pr_eval = 0; @(posedge clk);
        $display("TIE_RES valid=%b unk=%b cls=%0d amb_clk=%b amb=0x%02x conf=%0d",
                 pr_valid, pr_unk, pr_cls, ci_amb_clk, pr_amb, pr_conf);
        $finish;
    end
endmodule
""")
    vvp = tmpdir / f"{name}.vvp"
    subprocess.run(
        [
            "iverilog", "-g2012", "-o", str(vvp), str(tb_path),
            str(ROOT / "rtl/gen/clock_infer.v"),
            str(ROOT / "rtl/gen/pin_role_infer.v"),
        ],
        check=True,
    )
    res = subprocess.run(["vvp", str(vvp)], check=True, capture_output=True, text=True)
    line = [l for l in res.stdout.splitlines() if l.startswith("TIE_RES ")][0]
    kv = dict(tok.split("=") for tok in line.split()[1:])
    assert kv["unk"] == "1" or kv["amb_clk"] == "1" or int(kv["amb"], 16) != 0, (
        f"{name}: SILENT-WRONG on ambiguous tie: {line}"
    )
    print(f"PASS stress {name}: honest ambiguity/unknown reported ({line})")


def main() -> int:
    with tempfile.TemporaryDirectory() as td:
        tmpdir = Path(td)
        run_async_stress(tmpdir, "uart_8n1_jitter5", [0x55, 0xA3, 0x00, 0xFF, 0x42],
                         40, 8, ParityMode.NONE, 1, False, 0.05, 0.0)
        run_async_stress(tmpdir, "uart_9n2_jitter5", [0x155, 0x0A3, 0x1FF],
                         40, 9, ParityMode.NONE, 2, False, 0.05, 0.0)
        run_async_stress(tmpdir, "uart_7e1_glitch", [0x53, 0x2A, 0x7F],
                         40, 7, ParityMode.EVEN, 1, False, 0.02, 0.01)
        run_async_stress(tmpdir, "uart_8o2_glitch", [0x55, 0x96, 0xC3],
                         40, 8, ParityMode.ODD, 2, False, 0.02, 0.01)
        run_async_stress(tmpdir, "uart_8n1_msb", [0x5A, 0xA5, 0x1E],
                         40, 8, ParityMode.NONE, 1, True, 0.02, 0.0)
        run_spi_stress(tmpdir, "spi_m0", cpol=0, cpha=0, pin_clk=0, pin_mosi=1, pin_sel=3)
        run_spi_stress(tmpdir, "spi_m1", cpol=0, cpha=1, pin_clk=2, pin_mosi=5, pin_sel=7)
        run_spi_stress(tmpdir, "spi_m2", cpol=1, cpha=0, pin_clk=1, pin_mosi=4, pin_sel=6)
        run_spi_stress(tmpdir, "spi_m3", cpol=1, cpha=1, pin_clk=3, pin_mosi=6, pin_sel=0)
        run_ambig_tie_stress(tmpdir, "ambig_tie_2pin")
    print("ALL CHECKPOINT 1 STRESS TESTS PASSED (0 silent-wrong)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
