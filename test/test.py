# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge


def _make_cmd(data: int, addr: int, cmd: int) -> int:
    return ((data & 0xFFFFFFFF) << 32) | ((addr & 0xFFFF) << 16) | ((cmd & 0xFF) << 8)


async def _send_spi_mode0(dut, word: int):
    """Send 64-bit MSB-first SPI Mode 0 frame (CPOL=0, CPHA=0) on uio_in[2:0]."""
    # uio_in[0]=SCK, uio_in[1]=MOSI, uio_in[2]=CS_N
    dut.uio_in.value = 0x00  # CS_N=0, SCK=0, MOSI=0
    await ClockCycles(dut.clk, 6)
    for i in range(63, -1, -1):
        bit = (word >> i) & 1
        dut.uio_in.value = (bit << 1)  # SCK=0, CS_N=0
        await ClockCycles(dut.clk, 4)
        dut.uio_in.value = (bit << 1) | 0x01  # SCK=1 (sample on rising edge)
        await ClockCycles(dut.clk, 4)
        dut.uio_in.value = (bit << 1)  # SCK=0
    await ClockCycles(dut.clk, 8)
    dut.uio_in.value = 0x04  # CS_N=1, SCK=0
    await ClockCycles(dut.clk, 8)


async def _send_uart_byte(dut, value: int, bit_cycles: int = 100):
    """Drive one 8N1 byte on protocol input pin 0."""
    idle_pins = int(dut.ui_in.value) & 0xFE
    await FallingEdge(dut.clk)
    dut.ui_in.value = idle_pins
    await ClockCycles(dut.clk, bit_cycles)
    for bit in range(8):
        await FallingEdge(dut.clk)
        dut.ui_in.value = idle_pins | ((value >> bit) & 1)
        await ClockCycles(dut.clk, bit_cycles)
    await FallingEdge(dut.clk)
    dut.ui_in.value = idle_pins | 1
    await ClockCycles(dut.clk, bit_cycles)


@cocotb.test()
async def test_project(dut):
    dut._log.info("Start")

    # 50 MHz system clock (20 ns period)
    clock = Clock(dut.clk, 20, unit="ns")
    cocotb.start_soon(clock.start())

    # Reset
    dut._log.info("Reset")
    dut.ena.value = 1
    dut.ui_in.value = 0xFF
    dut.uio_in.value = 0x04  # SPI_CS_N = 1, SCK = 0 (Mode 0)
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 5)

    # Check TT pin directions and initial idle outputs
    assert int(dut.uio_oe.value) == 0x78, f"Expected uio_oe=0x78, got {hex(int(dut.uio_oe.value))}"
    assert int(dut.uo_out.value) == 0x00, f"Expected uo_out=0x00, got {hex(int(dut.uo_out.value))}"
    assert int(dut.uio_out.value) == 0x00, f"Expected uio_out=0x00, got {hex(int(dut.uio_out.value))}"

    # Load NOPs via SPI Mode 0 WRITE (0x01) and start CPU via RUN (0x03)
    await _send_spi_mode0(dut, _make_cmd(0x00000000, 0x0000, 0x01))
    await _send_spi_mode0(dut, _make_cmd(0x00000000, 0x0002, 0x03))

    # STATUS_RUN (uio_out[4]) must be high while CPU runs
    await ClockCycles(dut.clk, 4)
    status_run = str(dut.uio_out.value[4])
    assert status_run == "1", (
        "Expected STATUS_RUN (uio_out[4]) == 1 after RUN; "
        f"got uio_out[4]={status_run} (uio_out={dut.uio_out.value})"
    )
    dut._log.info("PASS test_project: uio_oe=0x78, SPI Mode 0 WRITE+RUN, STATUS_RUN=1")

    # Exercise discovery through the shipping Tiny Tapeout wrapper.
    dut._log.info("Send synthetic UART 8N1 traffic on protocol input pin 0")
    for value in (0x55, 0xA3, 0x3C):
        await _send_uart_byte(dut, value)
    await ClockCycles(dut.clk, 66000)
    disc_valid = str(dut.uio_out.value[6])
    assert disc_valid == "1", (
        "Expected DISC_VALID (uio_out[6]) after UART-like pin activity; "
        f"got uio_out[6]={disc_valid} (uio_out={dut.uio_out.value})"
    )
    dut._log.info("PASS test_project: DISC_VALID=1 after synthetic UART-like input")
