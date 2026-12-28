"""Encode a resolution-independent, three-letter geometric mark as Windows ICO."""
from pathlib import Path
import struct

def icon(n):
    pixels = bytearray()
    for j in reversed(range(n)):
        for i in range(n):
            x, y = (i+.5)*64/n, (j+.5)*64/n
            inside = max(0, abs(x-32)-20)**2 + max(0, abs(y-32)-20)**2 < 144
            ink = 20 <= y < 44 and abs(abs(x-15) - (44-y)*.30) < 2.3
            for left in (26, 44):
                u = x-left
                ink |= 0 <= u < 14 and (20 <= y < 24 or 30 <= y < 34 or 40 <= y < 44
                                          or (u < 4 and 24 <= y < 30) or (u >= 10 and 34 <= y < 40))
            pixels.extend((249,250,250,255) if ink else (96,84,12,255) if inside else (0,0,0,0))
    return struct.pack('<IiiHHIIiiII',40,n,n*2,1,32,0,len(pixels),0,0,0,0)+pixels+bytes(((n+31)//32)*4*n)

sizes = [16, 24, 32, 48, 64, 128]
data = b''
header = struct.pack('<HHH',0,1,len(sizes))
for size in sizes:
    bmp = icon(size)
    header += struct.pack('<BBBBHHII',size,size,0,0,1,32,len(bmp),6+16*len(sizes)+len(data))
    data += bmp
Path('build/VSS.ico').write_bytes(header + data)
