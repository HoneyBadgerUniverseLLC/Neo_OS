from pathlib import Path
from collections import deque
import unittest
from py65.devices.mpu65c02 import MPU

ROM = Path("build/kernel.bin").read_bytes()

class Bus:
    def __init__(self, mode="ok", keys=b""):
        self.mem = bytearray(65536)
        self.mem[0x8000:] = ROM
        self.mode = mode
        self.keys = deque(keys)
        self.output = bytearray()
        self.clears = 0
    def __getitem__(self, address):
        return self.mem[address]
    def __setitem__(self, address, value):
        self.mem[address] = value
        if address != 0xff00 or not value:
            return
        if self.mode == "timeout":
            return
        fn = self.mem[0xff01]
        self.mem[0xff02] = 0
        if self.mode == "error" or value != 2:
            self.mem[0xff02] = 1
        elif fn == 6:
            self.output.append(self.mem[0xff04])
        elif fn == 1:
            self.mem[0xff04] = self.keys.popleft() if self.keys else 0
        elif fn == 12:
            self.clears += 1
        else:
            self.mem[0xff02] = 1
        self.mem[0xff00] = 0

class Tests(unittest.TestCase):
    def run_until(self, bus, predicate, limit=500000):
        cpu = MPU(memory=bus, pc=None)
        for _ in range(limit):
            cpu.step()
            if predicate(bus):
                return cpu
        self.fail("execution limit exceeded")
    def test_image(self):
        self.assertEqual(len(ROM), 32768)
        self.assertEqual(int.from_bytes(ROM[-4:-2], "little"), 0x8000)
    def test_boot(self):
        bus = Bus()
        cpu = self.run_until(bus, lambda b: b.mem[0x0200] == 1)
        self.assertEqual(bus.output, b"Neo/OS 0.1-dev\r\n")
        self.assertEqual(cpu.sp, 255)
    def test_shell(self):
        bus = Bus(keys=b"hvC")
        self.run_until(bus, lambda b: b.clears == 1)
        self.assertEqual(bus.output, b"Neo/OS 0.1-dev\r\nH=HELP V=VER C=CLS\r\nNeo/OS 0.1-dev\r\n")
    def test_error(self):
        self.run_until(Bus("error"), lambda b: b.mem[0x0200] == 255)
    def test_timeout(self):
        self.run_until(Bus("timeout"), lambda b: b.mem[0x0200] == 255)

if __name__ == "__main__":
    unittest.main(verbosity=2)
