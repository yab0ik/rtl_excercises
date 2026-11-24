import cocotb
from cocotb.triggers import Timer


#arrange,act,assert
@cocotb.test()
async def test_encoder_init(dut):
    await Timer(3, unit = "ns")
    assert(dut.valid.value == 0)
    assert(dut.out.value == 0)

@cocotb.test()
async def test_4_init(dut):
    dut.en.value =1 
    dut.a.value = 4
    await Timer(3, unit = "ns")
    assert(dut.valid.value == 1)
    assert(dut.out.value == 16)

@cocotb.test()
async def test_0_init(dut):
    dut.en.value = 0
    dut.a.value = 0
    await Timer(3, unit = "ns")
    assert(dut.valid.value == 0)
    assert(dut.out.value == 0)

@cocotb.test()
async def test_all_value(dut):
    dut.en.value = 1
    for i in range(8):
        dut.a.value = i
        await Timer(1, unit = "ns")
        assert dut.out.value == (1 << i )