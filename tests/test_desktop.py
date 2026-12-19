"""Exercise the complete native desktop bundle on the 65C02 mailbox model."""
from pathlib import Path
import unittest
from test_apps import run, labels
IMAGE=Path("build/NEODESK.BIN").read_bytes()

def desktop(keys, **config):
    return run(keys, image=IMAGE, **config)

class Desktop(unittest.TestCase):
    def test_layout_and_cursor(self):
        b=desktop(b"q")
        frame, text, _=b.frames[0]
        self.assertIn((10,9,b"Neo/OS 0.3.1-dev"),text)
        labels_expected=(b"FILES",b"PILOT",b"TESSERAGRID",b"CALCULATOR",b"NOTES",b"MEMORY",b"DIAGNOSTICS",b"TEXT SHELL",b"EXIT TO BASIC")
        for i,label in enumerate(labels_expected):
            x=8+104*(i%3);y=34+62*(i//3)
            self.assertIn((x+(96-len(label)*6)//2,y+37,label),text)
            self.assertEqual(frame[y*320+x],4 if i==0 else 9)
            self.assertEqual(frame[(y+30)*320+x+10],7)
        self.assertEqual(frame[30*320],15)
        self.assertEqual(frame[0],4)
        self.assertIn((8,227,b"Arrows/Tab select  Enter open  Esc shell"),text)
        self.assertTrue(b.cursor_visible)
        self.assertEqual(set(b.frame),{0})
    def test_transparent_desktop_text(self):
        b=desktop(b"q")
        # Firmware solid text clears background pixels to black; that would
        # turn black-on-white titles into unreadable solid black rectangles.
        self.assertEqual(len(b.text_modes),21)
        for x,y,label,color,fill in b.text_modes:
            self.assertEqual(fill,0,(x,y,label))
            self.assertEqual(color,7 if y in (9,227) else 8,(x,y,label))
    def test_navigation_and_incremental_render(self):
        b=desktop(bytes([4,19,1,23,9,1,1,13]))
        # 0 -> 1 -> 4 -> 3 -> 0 -> 1 -> 0 -> 8 -> exit
        for i,sel in enumerate([0,1,4,3,0,1,0,8]):
            frame, _, count=b.frames[i]
            for tile in range(9):
                x=8+104*(tile%3);y=34+62*(tile//3)
                self.assertEqual(frame[y*320+x],4 if tile==sel else 9)
            if i:self.assertEqual(count-b.frames[i-1][2],4)
    def test_application_launch_and_return(self):
        cases=[
            (b"fqq",b"FILES (read only)"),
            (b"pT:HI\r/RUN\r/QUIT\rq",b"HI\r\n"),
            (b"aFF+1\r\rq",b"= $0100"),
            (b"naHELLO\rlqq",b"HELLO\r\n"),
            (b"m9000\r\rq",b"9000:"),
            (b"x\rq",b"Private scratch RAM: PASS"),
        ]
        for keys,expected in cases:
            with self.subTest(keys=keys):
                b=desktop(keys)
                self.assertIn(expected,b.out)
                self.assertGreaterEqual(b.text.count((10,9,b"Neo/OS 0.3.1-dev")),2)
                self.assertTrue(b.cursor_visible)
    def test_tessera_run_returns(self):
        b=desktop(b"tp\x00\x00pqq")
        a=labels("tessera")["generation"]
        self.assertEqual(b.mem[a],2)
        self.assertIn((209,100,b"RUNNING"),b.text)
        self.assertGreaterEqual(b.text.count((10,9,b"Neo/OS 0.3.1-dev")),2)
    def test_shell_roundtrip_and_notes_persist(self):
        b=desktop(b"naHELLO\rq\x1bbnlqq")
        self.assertIn(b"NEO> ",b.out)
        self.assertIn(b"HELLO\r\n",b.out)
        self.assertGreaterEqual(b.text.count((10,9,b"Neo/OS 0.3.1-dev")),4)
    def test_legacy_shortcut_and_fallback(self):
        b=desktop(b"d bq".replace(b" ",b""))
        self.assertIn((3,1),b.calls)
        self.assertIn(b"NEO> ",b.out)
        b=desktop(b"tqq",graphics_fail=True)
        self.assertIn(b"Graphics unavailable; text shell.",b.out)
        self.assertIn(b"G(hex) 0000 P(hex) 0005",b.out)
        self.assertTrue(b.cursor_visible)
    def test_mid_navigation_graphics_failure(self):
        first=desktop(b"q")
        b=desktop(bytes([4])+b"q",graphics_fail_after=first.graphics_calls)
        self.assertIn(b"Graphics unavailable; text shell.",b.out)
        self.assertTrue(b.cursor_visible)
    def test_bundle_bounds_and_legacy_unchanged(self):
        self.assertLess(0x8000+len(IMAGE),0xfc00)
        self.assertEqual(IMAGE[0x4000:],Path("build/desktop.bin").read_bytes())
        self.assertLess(len(Path("build/session-desktop.bin").read_bytes()),4096)
        self.assertEqual(IMAGE[0x1000:0x2000+0x1000],Path("build/NEOAPPS.BIN").read_bytes()[0x1000:0x3000])
        self.assertEqual(IMAGE[0x3000:0x3000+len(Path("build/tessera.bin").read_bytes())],Path("build/tessera.bin").read_bytes())
if __name__=="__main__":unittest.main(verbosity=2)
