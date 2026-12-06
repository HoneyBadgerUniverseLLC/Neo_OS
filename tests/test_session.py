from collections import deque
from pathlib import Path
import unittest
from py65.devices.mpu65c02 import MPU

IMAGE = Path("build/NEOOS.BIN").read_bytes()

class Bus:
    def __init__(self, keys, fail=None):
        self.mem = bytearray(65536)
        self.mem[0x8000:0x8000+len(IMAGE)] = IMAGE
        self.keys = deque(keys)
        self.out = bytearray()
        self.calls = []
        self.fail = fail
    def __getitem__(self, a):
        return self.mem[a]
    def __setitem__(self, a, v):
        self.mem[a] = v
        if a != 0xff00 or not v:
            return
        call = (v, self.mem[0xff01])
        self.calls.append(call)
        if self.fail == "timeout":
            return
        self.mem[0xff02] = 0
        if call == self.fail:
            self.mem[0xff02] = 7
        elif call == (2,6):
            self.out.append(self.mem[0xff04])
        elif call == (2,1):
            self.mem[0xff04] = self.keys.popleft() if self.keys else 0
        elif call == (1,11):
            self.mem[0xff04:0xff07] = bytes([1,2,0xaf])
        elif call not in ((2,12),(3,1)):
            self.mem[0xff02] = 1
        self.mem[0xff00] = 0

class SessionTests(unittest.TestCase):
    def run_session(self, keys, fail=None):
        bus = Bus(keys,fail)
        # JSR at a synthetic BASIC caller; no reset vectors used.
        bus.mem[0x400:0x403] = bytes([0x20,0x00,0x80])
        bus.mem[0xfffa:0x10000] = bytes([0x11,0x22,0x33,0x44,0x55,0x66])
        cpu = MPU(memory=bus,pc=0x400)
        cpu.a,cpu.x,cpu.y,cpu.p = 0x12,0x34,0x56,0x38
        initial = (cpu.a,cpu.x,cpu.y,cpu.p,cpu.sp)
        for _ in range(600000):
            cpu.step()
            if cpu.pc == 0x403:
                break
        else:
            self.fail("did not return to caller")
        self.assertEqual((cpu.a,cpu.x,cpu.y,cpu.p,cpu.sp),initial)
        self.assertEqual(bus.mem[0xfffa:0x10000],bytes([0x11,0x22,0x33,0x44,0x55,0x66]))
        return bus
    def test_shell(self):
        b = self.run_session(b"hciDq")
        self.assertIn(b"Neo/OS 0.1-dev",b.out)
        self.assertIn(b"H HELP",b.out)
        self.assertIn(b"FW (HEX): 01.02.AF",b.out)
        self.assertIn((2,12),b.calls)
        self.assertIn((3,1),b.calls)
    def test_escape(self):
        self.run_session(bytes([27]))
    def test_directory_error(self):
        b = self.run_session(b"dq",(3,1))
        self.assertIn(b"Service unavailable",b.out)
    def test_timeout_returns(self):
        self.run_session(b"q","timeout")
    def test_image_bounds(self):
        self.assertLess(len(IMAGE),0x1000)
        self.assertGreater(len(IMAGE),0)

if __name__=="__main__":
    unittest.main(verbosity=2)
