import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ReadOnly

@cocotb.test()
async def test_uart_init(dut):
    # Start a 10ns clock
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    
        # Reset the uart
        