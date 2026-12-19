"""Create a fixed-address RAM application bundle; never write to a device."""
from pathlib import Path
import sys
base = 0x8000
image = bytearray()
desktop = "--desktop" in sys.argv[1:]
slots = (
    ("session-desktop.bin" if desktop else "session-apps.bin", 0x8000, 0x9000),
    ("pilot.bin", 0x9000, 0xb000),
    ("tessera.bin", 0xb000, 0xc000 if desktop else 0xfc00),
)
if desktop:
    slots += (("desktop.bin",0xc000,0xfc00),)
for name, addr, limit in slots:
    data = Path("build", name).read_bytes()
    if not data or addr + len(data) > limit or len(image) > addr-base:
        raise ValueError(f"Invalid application slot: {name}")
    image.extend(bytes(addr-base-len(image)))
    image.extend(data)
output = "NEODESK.BIN" if desktop else "NEOAPPS.BIN"
Path("build",output).write_bytes(image)
print(f"{output}: {len(image)} bytes, RAM 0x8000-0x{base+len(image)-1:04x}")
