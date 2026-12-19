import sys
from pathlib import Path

boot, loader, kernel, output = map(Path, sys.argv[1:])
b, l, k = (p.read_bytes() for p in (boot, loader, kernel))
assert len(b)==512 and b[-2:]==b'\x55\xaa'
assert 0<len(l)<=2048 and 0<len(k)<=32768
image=b+l.ljust(2048,b'\0')+k.ljust(32768,b'\0')
output.write_bytes(image.ljust(1024*1024,b'\0'))