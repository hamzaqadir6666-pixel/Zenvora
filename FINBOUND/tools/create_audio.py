"""Deterministic original synthesis. No third party samples."""
import wave, math, random, struct
from pathlib import Path
r=random.Random(194)
p=Path(__file__).resolve().parents[1]/'assets/audio';p.mkdir(parents=True,exist_ok=True)
rate=22050
def write(name,duration,fn):
 with wave.open(str(p/(name+'.wav')),'wb') as f:
  f.setparams((1,2,rate,0,'NONE','not compressed'))
  f.writeframes(b''.join(struct.pack('<h',int(max(-1,min(1,fn(i/rate)))*24000)) for i in range(int(rate*duration))))
write('pearl',.65,lambda t: .35*math.exp(-t*7)*math.sin(2*math.pi*(880 if t<.16 else 1320)*t))
write('click',.12,lambda t:.18*math.exp(-t*40)*math.sin(2*math.pi*600*t))
write('splash',.65,lambda t:.4*(r.random()*2-1)*math.exp(-t*6)+.1*math.sin(2*math.pi*145*t)*math.exp(-t*10))
write('bite',.3,lambda t:.3*(r.random()*2-1)*math.exp(-t*18))
write('bubble',.4,lambda t:.22*math.sin(2*math.pi*(300*t+1200*t*t))*math.exp(-t*10))
write('glass',.8,lambda t:.13*sum(math.sin(2*math.pi*f*t)*math.exp(-t*(4+i)) for i,f in enumerate([1400,1943,2311])))
write('complete',1.8,lambda t: .15*sum(math.sin(2*math.pi*f*t)*math.exp(-max(0,t-i*.12)*3) if t>i*.12 else 0 for i,f in enumerate([523.25,659.25,783.99,1046.5])))
# Seamless 16-second pentatonic ambient composition, all oscillators are integral periods.
write('tide_song',16,lambda t:.055*sum(math.sin(2*math.pi*f*t)*(0.6+.4*math.sin(2*math.pi*t/16+i)) for i,f in enumerate([130.75,196,261.5,329.5]))+.065*math.sin(2*math.pi*[523.25,587.25,659.25,784,659.25,587.25,523.25,392][int(t//2)]*t)*math.sin(math.pi*(t%2)/2)**2)
write('underwater',8,lambda t:.035*math.sin(2*math.pi*52*t)+.02*math.sin(2*math.pi*83*t)+.012*(r.random()*2-1))
print('Generated 9 original, non-silent PCM files')
