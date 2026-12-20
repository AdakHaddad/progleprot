# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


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
    dut.uio_in.value = 0x04  # SPI_CS_N = 1
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 5)

    # Check TT pin directions and initial idle outputs
    assert int(dut.uio_oe.value) == 0x78, f"Expected uio_oe=0x78, got {hex(int(dut.uio_oe.value))}"
    assert int(dut.uo_out.value) == 0x00, f"Expected uo_out=0x00, got {hex(int(dut.uo_out.value))}"
    assert int(dut.uio_out.value) == 0x00, f"Expected uio_out=0x00, got {hex(int(dut.uio_out.value))}"
    dut._log.info("PASS test_project: uio_oe=0x78, idle uo_out=0x00, uio_out=0x00")
