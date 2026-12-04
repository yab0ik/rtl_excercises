import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles


async def send_uart_frame(dut, byte_val, clks_per_bit=16, stop_bit=1):
    """Helper coroutine: acts like an external TX driving rx_serial."""
    # 1. Start bit (0)
    dut.rx_serial.value = 0
    await ClockCycles(dut.clk, clks_per_bit)

    # 2. 8 Data bits (LSB first)
    for i in range(8):
        dut.rx_serial.value = (byte_val >> i) & 1
        await ClockCycles(dut.clk, clks_per_bit)

    # 3. Stop bit (normally 1; pass 0 to simulate a framing error)
    dut.rx_serial.value = stop_bit
    await ClockCycles(dut.clk, clks_per_bit)

    # Return line to idle high
    dut.rx_serial.value = 1


@cocotb.test()
async def test_uart_rx_valid_bytes(dut):
    """Test receiving multiple valid bytes back-to-back."""
    clks_per_bit = 16
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())

    # Reset (rx_serial MUST idle high at 1)
    dut.rst_n.value = 0
    dut.clks_per_bit.value = clks_per_bit
    dut.rx_serial.value = 1
    await ClockCycles(dut.clk, 4)

    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 4)

    for test_byte in [0xA5, 0x41, 0x00, 0xFF]:
        # Launch serial transmission in the background
        tx_task = cocotb.start_soon(send_uart_frame(dut, test_byte, clks_per_bit))

        # Wait until rx_valid pulses high (with a timeout so it never hangs)
        for _ in range(clks_per_bit * 12):
            await RisingEdge(dut.clk)
            if int(dut.rx_valid.value) == 1:
                break
        else:
            assert False, f"Timed out waiting for rx_valid on byte {hex(test_byte)}"

        assert int(dut.rx_data.value) == test_byte, (
            f"Expected {hex(test_byte)}, got {hex(int(dut.rx_data.value))}"
        )
        assert int(dut.rx_error.value) == 0, "rx_error should be 0 on a valid frame"

        # Verify rx_valid is a 1-cycle pulse (drops back to 0 on the next clock)
        await RisingEdge(dut.clk)
        assert int(dut.rx_valid.value) == 0, "rx_valid must only stay high for 1 cycle"

        await tx_task
        await ClockCycles(dut.clk, clks_per_bit)


@cocotb.test()
async def test_uart_rx_glitch_and_framing_error(dut):
    """Test 1: short noise glitch is ignored. Test 2: bad stop bit triggers rx_error."""
    clks_per_bit = 16
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())

    dut.rst_n.value = 0
    dut.clks_per_bit.value = clks_per_bit
    dut.rx_serial.value = 1
    await ClockCycles(dut.clk, 4)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 4)

    # --- Part A: 3-cycle noise glitch (shorter than half a bit = 8 cycles) ---
    dut.rx_serial.value = 0
    await ClockCycles(dut.clk, 3)
    dut.rx_serial.value = 1
    await ClockCycles(dut.clk, clks_per_bit * 2)

    assert int(dut.rx_valid.value) == 0, "Receiver should ignore a 3-cycle noise glitch"
    assert int(dut.rx_error.value) == 0, "Glitch should return to IDLE cleanly without error"

    # --- Part B: Bad Stop Bit (stop_bit=0 -> Framing Error) ---
    tx_task = cocotb.start_soon(send_uart_frame(dut, 0x55, clks_per_bit, stop_bit=0))

    for _ in range(clks_per_bit * 12):
        await RisingEdge(dut.clk)
        if int(dut.rx_error.value) == 1:
            break
    else:
        assert False, "Timed out waiting for rx_error on bad stop bit"

    assert int(dut.rx_valid.value) == 0, "rx_valid must stay 0 when framing error occurs"
    await tx_task