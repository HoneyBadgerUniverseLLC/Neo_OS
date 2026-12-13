"""Create a fixed-address RAM application bundle; never write to a device."""
from pathlib import Path
base = 0x8000
image = bytearray()
for name, addr, limit in (
    ("session-apps.bin", 0x8000, 0x9000),
    ("pilot.bin", 0x9000, 0xb000),
    ("tessera.bin", 0xb000, 0xfc00),
):
    data = Path("build", name).read_bytes()
    if not data or addr + len(data) > limit or len(image) > addr-base:
        raise ValueError(f"Invalid application slot: {name}")
    image.extend(bytes(addr-base-len(image)))
    image.extend(data)
Path("build/NEOAPPS.BIN").write_bytes(image)
print(f"NEOAPPS.BIN: {len(image)} bytes, RAM 0x8000-0x{base+len(image)-1:04x}")
