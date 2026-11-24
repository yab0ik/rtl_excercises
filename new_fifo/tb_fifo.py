import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ReadOnly

@cocotb.test()
async def test_fifo_init(dut):
    # Start a 10ns clock
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())

    # Reset the FIFO
    dut.rst_n.value = 0
    dut.wr_en.value = 0
    dut.rd_en.value = 0
    await RisingEdge(dut.clk)
    dut.rst_n.value = 1
    await RisingEdge(dut.clk)

    # Write 55
    dut.wr_en.value = 1
    dut.wr_data.value = 55
    await RisingEdge(dut.clk)
    dut.wr_en.value = 0

    # Read 55
    dut.rd_en.value = 1
    await RisingEdge(dut.clk)
    dut.rd_en.value = 0

    # Let the register update, then check
    await ReadOnly()
    assert dut.rd_data.value == 55