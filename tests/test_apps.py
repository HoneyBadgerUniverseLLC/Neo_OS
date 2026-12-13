"""Run real W65C02 instructions through the Neo mailbox model."""
from pathlib import Path
from collections import deque
import unittest
import random
import re
from py65.devices.mpu65c02 import MPU

CASES = [
    ('text', ['T:HELLO','E:'], [], ['HELLO']),
    ('math', ['C:A=99+2','T:#A','C:A=3-9','T:#A','C:A=12*12','T:#A',
              'C:A=25/4','T:#A','E:'], [], ['01','94','44','06']),
    ('counter', ['Z:A','B:A','B:A','T:#A','E:'], [], ['02']),
    ('compare', ['C:A=5','X:A>4','Y:T:YES','N:T:NO','E:'], [], ['YES']),
    ('match', ['A:','M:YES,Y','Y:T:OK','N:T:NO','E:'], ['YES'], ['OK']),
    ('match case', ['A:','M:YES,Y','Y:T:OK','N:T:NO','E:'], ['yes'], ['NO']),
    ('branch', ['J:A','T:SKIP','%A:T:OK','E:'], [], ['OK']),
    ('subroutine', ['U:A','T:BACK','E:','%A:T:SUB','R:'], [], ['SUB','BACK']),
    ('numeric input', ['A:#A','T:#A','E:'], ['24'], ['24']),
    ('zero divisor', ['C:A=1/0','E:'], [], ['DIVISION BY ZERO']),
    ('bad return', ['R:'], [], ['[PILOT ERROR]']),
    ('strings', ['A:$A','A:$Z','T:$A/$Z','E:'], ['HELLO','WORLD'], ['HELLO/WORLD']),
    ('string bounds', ['A:$A','T:$A','E:'], ['12345678901234567890'], ['12345678901234']),
    ('string numeric isolation', ['A:$A','A:#A','T:$A/#A','E:'], ['HELLO','24'], ['HELLO/24']),
    ('random', ['Q:99','T:#Z','Q:99','T:#Z','Q:01','T:#Z','E:'], [], ['64','75','00']),
    ('answer isolation', ['A:','A:#A','M:YES','Y:T:OK','N:T:NO','E:'], ['YES','24'], ['OK']),
    ('invalid random', ['Q:00','E:'], [], ['[PILOT ERROR]']),
]
IMAGE=Path("build/NEOAPPS.BIN").read_bytes()

class Bus:
    def __init__(self,keys):
        self.mem=bytearray(65536)
        self.mem[0x8000:0x8000+len(IMAGE)]=IMAGE
        self.keys=deque(keys)
        self.out=bytearray()
        self.calls=[]
        self.clears=0
    def __getitem__(self,a): return self.mem[a]
    def __setitem__(self,a,v):
        self.mem[a]=v
        if a!=0xff00 or not v:return
        call=(v,self.mem[0xff01])
        self.calls.append(call)
        self.mem[0xff02]=0
        if call==(2,6):self.out.append(self.mem[0xff04])
        elif call==(2,1):
            if not self.keys:raise AssertionError("Unexpected keyboard request: "+str(self.out[-100:]))
            self.mem[0xff04]=self.keys.popleft()
        elif call==(2,12):self.clears+=1
        else:raise AssertionError(call)
        self.mem[0xff00]=0

def run(keys):
    bus=Bus(keys)
    bus.mem[0x400:0x403]=bytes([0x20,0,0x80])
    bus.mem[0x20:0x2a]=bytes(range(10))
    bus.mem[0xfffa:]=bytes([1,2,3,4,5,6])
    cpu=MPU(memory=bus,pc=0x400)
    cpu.a,cpu.x,cpu.y,cpu.p=0x12,0x34,0x56,0x38
    initial=(cpu.a,cpu.x,cpu.y,cpu.p,cpu.sp)
    for i in range(3000000):
        cpu.step()
        if cpu.pc==0x403:break
    else:raise AssertionError("Execution limit: "+str(bus.out[-100:]))
    assert (cpu.a,cpu.x,cpu.y,cpu.p,cpu.sp)==initial
    assert bus.mem[0x20:0x2a]==bytes(range(10))
    assert bus.mem[0xfffa:]==bytes([1,2,3,4,5,6])
    assert not bus.keys
    return bus

def labels(name):
    return {key:int(value,16) for key,value in re.findall(
        r"^([A-Za-z_][A-Za-z_0-9]*)\s*=\s*\$([0-9a-fA-F]+)",
        Path("build",name+".labels").read_text(),re.M)}

def life_reference(board,rule,wrap):
    result=bytearray(256)
    for y in range(16):
        for x in range(16):
            n=0
            for dy in (-1,0,1):
                for dx in (-1,0,1):
                    if not (dx or dy):continue
                    xx,yy=x+dx,y+dy
                    if wrap:xx,yy=xx%16,yy%16
                    if 0<=xx<16 and 0<=yy<16:n+=board[yy*16+xx]
            alive=board[y*16+x]
            result[y*16+x]=int((not alive and n==2) if rule==2 else
                (n in (2,3) if alive else n==3 or (rule==1 and n==6)))
    return result

class Apps(unittest.TestCase):
    def test_pilot_cases(self):
        for name,lines,answers,expected in CASES:
            with self.subTest(name=name):
                keys=("p"+"\r".join(lines+["/RUN"]+answers+["/QUIT",""])+"q").encode()
                out=run(keys).out.decode()
                actual=out.split("/RUN\r\n",1)[1].split("PILOT> ",1)[0]
                for answer in answers:actual=actual.replace("? "+answer+"\r\n","",1)
                self.assertEqual([line for line in actual.splitlines() if line and line!="[END]"],expected,out)
    def test_tessera(self):
        b=run(b"tnnnnq q".replace(b" ",b""))
        self.assertIn(b"G(hex) 0004 P(hex) 0005",b.out)
        self.assertIn(b"TesseraGrid closed.",b.out)
        self.assertGreaterEqual(b.clears,5)
        addr=labels("tessera")["board"]
        self.assertEqual([i for i in range(256) if b.mem[addr+i]], [18,35,49,50,51])
    def test_tessera_engine_reference(self):
        lab=labels("tessera")
        rng=random.Random(42)
        patterns=[bytearray([rng.randrange(2) for _ in range(256)]) for _ in range(4)]
        edge=bytearray(256)
        for i in (15,0,1,16,31,255):edge[i]=1
        patterns.append(edge)
        for rule in range(3):
            for wrap in range(2):
                for board in patterns:
                    with self.subTest(rule=rule,wrap=wrap):
                        bus=Bus(b"")
                        addr=lab["board"]
                        bus.mem[addr:addr+256]=board
                        bus.mem[lab["rule"]]=rule
                        bus.mem[lab["wrap"]]=wrap
                        entry=lab["step"]
                        bus.mem[0x400:0x403]=bytes([0x20,entry&255,entry>>8])
                        cpu=MPU(memory=bus,pc=0x400)
                        sp=cpu.sp
                        for _ in range(150000):
                            cpu.step()
                            if cpu.pc==0x403:break
                        else:self.fail("Tessera step exceeded instruction budget")
                        self.assertEqual(cpu.sp,sp)
                        self.assertEqual(bus.mem[addr:addr+256],life_reference(board,rule,wrap))
                        self.assertEqual(bus.mem[lab["generation"]],1)
    def test_tessera_random_and_relaunch(self):
        a=run(b"trqq"); b=run(b"trqq")
        addr=labels("tessera")["board"]
        self.assertEqual(a.mem[addr:addr+256],b.mem[addr:addr+256])
        self.assertTrue(0<sum(a.mem[addr:addr+256])<256)
        c=run(b"tnnqtqq")
        self.assertIn(b"G(hex) 0000 P(hex) 0005",c.out)
        self.assertEqual(c.out.count(b"TesseraGrid closed."),2)
    def test_both_and_return(self):
        b=run(b"pT:HELLO\r/RUN\r/QUIT\rtq q".replace(b" ",b""))
        self.assertIn(b"HELLO\r\n",b.out)
        self.assertIn(b"TesseraGrid closed.",b.out)
    def test_bounds(self):
        self.assertLess(0x8000+len(IMAGE),0xfc00)
        self.assertLessEqual(len(Path("build/pilot.bin").read_bytes()),0x2000)

if __name__=="__main__":unittest.main(verbosity=2)
