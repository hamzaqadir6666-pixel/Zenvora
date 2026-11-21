"""Original deterministic seamless stylized sand PBR maps (no downloaded imagery)."""
import math, random, struct, zlib
from pathlib import Path
out=Path(__file__).resolve().parents[1]/'assets/textures';out.mkdir(parents=True,exist_ok=True)
N=256
rng=random.Random(762)
height=[[rng.random()*.12+math.sin(x*math.tau/32+math.sin(y*math.tau/64))*.12 for x in range(N)] for y in range(N)]
def png(name,pixels):
 def chunk(tag,data):return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data)&0xffffffff)
 raw=b''.join(b'\0'+bytes(sum((list(pixels(x,y)) for x in range(N)),[])) for y in range(N))
 (out/name).write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',N,N,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(raw))+chunk(b'IEND',b''))
# The albedo is neutral so in-engine palettes tint it without mismatched hue.
png('sand_albedo.png',lambda x,y:(int(208+height[y][x]*110),)*3)
png('sand_roughness.png',lambda x,y:(int(215+height[y][x]*70),)*3)
png('sand_ao.png',lambda x,y:(int(239+height[y][x]*40),)*3)
def normal(x,y):
 dx=(height[y][(x+1)%N]-height[y][(x-1)%N])*.65
 dy=(height[(y+1)%N][x]-height[(y-1)%N][x])*.65
 l=math.sqrt(dx*dx+dy*dy+1)
 return int(127.5-dx/l*127),int(127.5-dy/l*127),int(127.5+1/l*127)
png('sand_normal.png',normal)
print('Generated 4 original sand PBR maps')
