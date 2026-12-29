#!/usr/bin/env python3
"""Build presentation excerpts directly from the checked-in source files."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# Each anchor is the first line shown. Notes describe the implementation at that location.
SLIDES = [
    ("Start at the package pins", "rtl/tt_um_protocol_emu.v", "module tt_um_protocol_emu (", 18,
     "First identify the external interface before following internal wires.",
     "This is the Tiny Tapeout top module. ui_in carries eight protocol input bits and uo_out carries driven protocol outputs. uio_in carries the host SPI controls. clk and rst_n clock and reset every block. The package wrapper translates these fixed pins into the core's simpler interface.",
     "Which pins carry the host link, and which carry the device signals?"),
    ("Connect the core to the package", "rtl/tt_um_protocol_emu.v", "    assign uo_out =", 12,
     "The wrapper connects emulator signals to Tiny Tapeout pins and status bits.",
     "The emu_top instance receives ui_in and returns pin_out and pin_oe. The wrapper masks outputs with pin_oe. SPI uses uio_in bits zero through two. Status bits expose CPU and discovery state. This is the fabricated ASIC wrapper.",
     "Why does the output need both a value and an output enable?"),
    ("Define the emulator boundary", "rtl/emu_top.v", "module emu_top #(", 20,
     "emu_top brings together the CPU, peripherals, host and protocol pins.",
     "These parameters select program memory size, host type and discovery inclusion. The ports carry protocol pins and SPI host signals. Optional external host ports support the Basys3 loader and testbench. Tiny Tapeout uses SPI.",
     "Which parameter controls memory depth in the tapeout wrapper?"),
    ("Wire the CPU and peripherals", "rtl/emu_top.v", "    // CPU interface", 19,
     "Internal buses connect instruction fetch and memory-mapped blocks.",
     "The CPU emits write enables, addresses and values for timer and pin registers. The program address reads instruction memory. These wires are the core control path. Follow a write enable from the CPU into a peripheral to trace execution.",
     "How does one CPU store reach the timer block?"),
    ("Choose the discovery hardware", "rtl/emu_top.v", "    // Basys3 compiles Model Records on the host", 20,
     "A generate condition decides whether discovery hardware is present.",
     "The Tiny Tapeout wrapper leaves ENABLE_DISCOVERY at its default value of one. The Basys3 configuration can omit the block because its FPGA wrapper has a separate board discovery instance. This is an elaboration choice, not a runtime switch.",
     "Why does the board build have a separate discovery instance?"),
    ("Measure edge intervals", "rtl/disc_top.v", "    // M1: edge_interval", 17,
     "M1 measures transitions on the first protocol input.",
     "edge_interval counts clock cycles between transitions on pin_in zero. log_bucket maps each interval into a histogram bin, and peak_detect searches for the dominant timing. This measurement path is tied to pin zero. It is not a full eight-pin capture buffer.",
     "What timing information does a histogram retain?"),
    ("Frame asynchronous bits", "rtl/disc_top.v", "    // A1: Generic async framer", 17,
     "A1 checks an asynchronous frame using the measured interval.",
     "This instance is configured for eight data bits, no parity, one stop bit and least-significant-bit first. The Hardcaml framer synchronizes the input, aligns from the start edge, samples data, then records good or bad frames. The integrated instance uses fixed 8N1 settings.",
     "Which part of the frame sets the sampling phase?"),
    ("Infer a shared clock", "hc/clock_infer.ml", "  let pin_rise =", 16,
     "A2 compares transitions and candidate sampling edges across pins.",
     "The input passes through synchronizer registers before rise and fall masks are formed. Per-pin counters compare edge activity and coincidence. The module can flag ties. This Hardcaml source generates the checked-in Verilog under rtl/gen.",
     "What evidence would distinguish a clock from a data pin?"),
    ("Assign protocol roles", "hc/pin_role_infer.ml", "  let is_clocked =", 15,
     "A3 combines clock evidence and active pins into role hypotheses.",
     "A clocked classification requires valid, unambiguous clock evidence and enough active pins. The surrounding logic ranks data and select candidates and produces confidence and ambiguity flags. The result describes a measured hypothesis, not a device state machine.",
     "What does an ambiguity flag tell the host?"),
    ("Pack the Model Record", "hc/pin_role_infer.ml", "  let w0 =", 18,
     "Eight 16-bit words form the fixed discovery-to-host interface.",
     "Word zero concatenates valid, unknown, class, confidence and ambiguity. Word one stores the period. Word four packs pin roles. The host reads one word at a time using a debug index. Compare this implementation with model-record.md before interpreting optional fields.",
     "Why is a stable record layout useful between RTL and Python?"),
    ("Receive a host SPI frame", "rtl/host_if.v", "                        if (bit_cnt == 7'd64) begin", 15,
     "The host interface collects 64 bits and extracts command fields.",
     "Mode 0 samples synchronized MOSI on each rising SCK edge. After 64 bits, the frame contains a 32-bit data field, 16-bit address and 8-bit command with padding. This SPI host interface loads firmware. It is separate from a protocol observed on ui_in.",
     "How are the 64 frame bits divided into fields?"),
    ("Write and start a program", "rtl/host_if.v", "                        CMD_WRITE: begin", 20,
     "WRITE sends instruction words to program RAM; RUN starts the CPU.",
     "In 16-bit mode, one 32-bit data payload is split across two sequential 16-bit writes. The decoder raises RAM write controls and tracks the loaded program length. RUN generates the start signal. Firmware loading is an explicit host-to-memory path.",
     "What must the host do before sending RUN?"),
    ("Store instructions in RAM", "rtl/prog_ram.v", "    // Host write (synchronous)", 16,
     "Program RAM has a host write port and a registered CPU read port.",
     "A host write stores one 16-bit instruction at the selected address. The CPU read is registered and has one-cycle latency. Reset does not clear this array in this module. Load the program after reset before starting execution.",
     "How does registered read timing affect instruction fetch?"),
    ("Decode CPU instructions", "rtl/cpu_core.v", "    // ISA Opcodes", 20,
     "The high instruction nibble selects the operation.",
     "LUI and ORI form register constants, LOAD and STORE access memory-mapped blocks, branch operations change control flow, and custom instructions control timing and pins. Read the decoder and execute logic together to trace an instruction.",
     "Which instruction family writes timer registers?"),
    ("Step the CPU pipeline", "rtl/cpu_core.v", "    // Pipeline control", 24,
     "The CPU advances through fetch, decode, execute and writeback states.",
     "Decode can wait for an instruction dependency or a timing operation. WAIT holds the pipeline until its event completes. Branches redirect the program counter. Peripheral effects and register writes occur over several cycles.",
     "Where does the pipeline go while a WAIT condition remains active?"),
    ("Generate programmable timing", "rtl/timer_coproc.v", "                // NCO phase accumulator", 18,
     "Each timer adds a 24-bit tuning word to its phase accumulator.",
     "In standard NCO mode, the top phase bit supplies the output clock. At 50 MHz, nominal frequency is tuning word times 50 MHz divided by 2 to the 24th. Timer modes also include counters, PWM, capture and I2S-specific logic.",
     "How does doubling the tuning word change NCO frequency?"),
    ("Route signals to pins", "rtl/pin_matrix.v", "    // Combinational output mux", 20,
     "The pin matrix selects CPU or timer sources for enabled outputs.",
     "Each pin has a direction bit and source selector. Output pins can use CPU data or timer clock and PWM sources. Input pins have output enable cleared. The wrapper maps the resulting value and enable to package pins.",
     "How do direction and source selection work together?"),
    ("Compile record settings", "scripts/model_to_config.py", "def compile_emu_program(", 18,
     "Host Python emits 16-bit stores for timer and pin configuration.",
     "This code writes timer tuning and mode registers, then builds pin direction, source and pull-up settings. With the transaction option it appends request and acknowledgement sampling. The host does the compilation. The CPU executes the generated words.",
     "Which work runs on the host and which runs on the CPU?"),
    ("Follow the integrated test", "sim/tb_emu_generated_config.v", "    emu_top #(", 18,
     "The test loads generated firmware through emu_top's external host port.",
     "The testbench sends generated words through the program RAM write path. It starts the CPU and waits for completion. Its simulated module response follows the request. This checks one integrated GPIO transaction, including both sampled states.",
     "What additional cases would strengthen this transaction test?"),
    ("Read the proof boundaries", "sim/tb_emu_generated_config.v", "        dbg_idx = 5;", 17,
     "Assertions check outputs, timer configuration and both sampled responses.",
     "The test checks timer tuning and mode, pin direction and source, then samples low and high acknowledgement states. This is simulation evidence for emu_top. Basys3 adds physical evidence for shared RTL with board-specific support. Silicon needs its own bring-up.",
     "Which proof comes from simulation, and which from physical hardware?"),
]

def main():
    result = []
    for title, path, anchor, count, summary, notes, question in SLIDES:
        lines = (ROOT / path).read_text().splitlines()
        matches = [i for i, line in enumerate(lines) if line == anchor or line.startswith(anchor)]
        if len(matches) != 1:
            raise ValueError(f"{path}: expected one anchor {anchor!r}, found {len(matches)}")
        start = matches[0]
        excerpt = lines[start:start + count]
        result.append(dict(title=title, path=path, start=start + 1, end=start + len(excerpt),
                           code="\n".join(excerpt), text=summary, notes=notes, question=question))
    out = ROOT / "website/lib/rtl-excerpts.json"
    out.write_text(json.dumps(result, indent=2, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
