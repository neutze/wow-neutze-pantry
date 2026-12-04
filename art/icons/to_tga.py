# Writes a 64x64 uncompressed 32-bit TGA, bottom-left origin (descriptor 8), like the existing icons.
import sys
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGBA').resize((64, 64), Image.LANCZOS)
hdr = bytes([0,0,2, 0,0,0,0,0, 0,0,0,0, 64,0,64,0, 32,8])
px = im.load(); out = bytearray(hdr)
for y in range(63, -1, -1):
    for x in range(64):
        r,g,b,a = px[x,y]; out += bytes([b,g,r,a])
out += bytes(8) + b'TRUEVISION-XFILE.\x00'
open(dst,'wb').write(out)
