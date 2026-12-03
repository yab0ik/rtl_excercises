import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles, ReadOnly


@cocotb.test()
async def test_uart_tx(dut):
    # 1. Start a 10ns clock
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())

    # 2. Initialize ONLY the input ports and assert reset (rst_n = 0)
    dut.rst_n.value = 0
    dut.clks_per_bit.value = 16
    dut.tx_start.value = 0
    dut.tx_data.value = 0

    await ClockCycles(dut.clk, 2)

    # 3. Release reset (rst_n = 1) -> your RTL resets state, clk_cnt, tx_serial, etc.
    dut.rst_n.value = 1
    await RisingEdge(dut.clk)
    await ReadOnly()

    # Check resting state after reset
    assert dut.tx_serial.value == 1, "tx_serial must idle high after reset"
    assert dut.tx_busy.value == 0, "tx_busy must be 0 after reset"

    # 4. Trigger transmission of 0xA5 (0b1010_0101)
    test_byte = 0xA5
    await RisingEdge(dut.clk)
    dut.tx_data.value = test_byte
    dut.tx_start.value = 1
    await RisingEdge(dut.clk)
    dut.tx_start.value = 0

    # 5. Wait for START bit (tx_serial drops to 0)
    while int(dut.tx_serial.value) == 1:
        await RisingEdge(dut.clk)

    # Move 8 cycles (half a bit period) to land right in the middle of the START bit
    await ClockCycles(dut.clk, 8)
    assert dut.tx_serial.value == 0, "Expected START bit (0)"

    # 6. Sample all 8 DATA bits (LSB first), stepping 16 clocks per bit
    received_bits = 0
    for i in range(8):
        await ClockCycles(dut.clk, 16)
        bit = int(dut.tx_serial.value)
        received_bits |= (bit << i)

    # 7. Sample the STOP bit (16 clocks later)
    await ClockCycles(dut.clk, 16)
    assert dut.tx_serial.value == 1, "Expected STOP bit (1)"

    # 8. Verify the reconstructed byte matches what we sent
    assert received_bits == test_byte, f"Sent {hex(test_byte)}, but received {hex(received_bits)}"