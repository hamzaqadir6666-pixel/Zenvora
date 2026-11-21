"""Original FINBOUND marine meshes, generated as self-contained glTF 2.0 binaries.
No third-party geometry, images, samples or dependencies. Deterministic seed.
Axes: +Y up, metres. Run from any working directory.
"""
from pathlib import Path
import json, math, random, struct
OUT=Path(__file__).resolve().parents[1]/'assets/models/original'
OUT.mkdir(parents=True,exist_ok=True)

def add(a,b):return tuple(x+y for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def mul(a,s):return tuple(x*s for x in a)
def dot(a,b):return sum(x*y for x,y in zip(a,b))
def cross(a,b):return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def norm(v):return mul(v,1/max(1e-8,math.sqrt(dot(v,v))))

class Mesh:
 def __init__(self):self.pos=[];self.normal=[];self.color=[];self.index=[]
 def vertex(self,p,n,c):
  self.pos.append(p);self.normal.append(n);self.color.append((*c,1));return len(self.pos)-1
 def tube(self,points,radii,color,sides=7):
  start=len(self.pos)
  for i,(p,radius) in enumerate(zip(points,radii)):
   tangent=norm(sub(points[min(i+1,len(points)-1)],points[max(0,i-1)]))
   axis=(1,0,0) if abs(tangent[1])>.9 else (0,1,0)
   right=norm(cross(tangent,axis));forward=norm(cross(tangent,right))
   for j in range(sides):
    t=j*math.tau/sides
    n=add(mul(right,math.cos(t)),mul(forward,math.sin(t)))
    shade=.88+.12*i/max(1,len(points)-1)
    self.vertex(add(p,mul(n,radius)),n,mul(color,shade))
  for i in range(len(points)-1):
   for j in range(sides):
    a=start+i*sides+j;b=start+i*sides+(j+1)%sides;c=a+sides;d=b+sides
    self.index.extend((a,b,c,b,d,c))
  # Caps are explicit triangles, no missing tube ends.
  bottom=self.vertex(points[0],norm(sub(points[0],points[1])),color)
  top=self.vertex(points[-1],norm(sub(points[-1],points[-2])),color)
  for j in range(sides):
   self.index.extend((bottom,start+(j+1)%sides,start+j))
   a=start+(len(points)-1)*sides
   self.index.extend((top,a+j,a+(j+1)%sides))
 def leaf(self,base,angle,height,width,phase,color):
  # Thick-looking curved double-sided blade, midrib and alternating scalloped edge.
  start=len(self.pos)
  forward=(math.cos(angle),0,math.sin(angle));side=(-math.sin(angle),0,math.cos(angle))
  rows=14
  for i in range(rows+1):
   t=i/rows
   center=add(base,add(mul(forward,math.sin(t*math.pi*.8+phase)*height*.22), (0,t*height,0)))
   w=width*(math.sin(math.pi*t)**.7)*(.9+.1*math.sin(t*math.pi*10))
   for j in [-1,0,1]:
    p=add(center,mul(side,j*w))
    p=add(p,mul(forward,.05*(1-abs(j))*math.sin(math.pi*t)))
    self.vertex(p,forward,mul(color,.8+t*.3))
  for i in range(rows):
   for j in range(2):
    a=start+i*3+j;b=a+1;c=a+3;d=c+1
    self.index.extend((a,c,b,b,c,d))
 def save(self,name,double_sided=False):
  arrays=[(self.pos,'VEC3',5126,'f'),(self.normal,'VEC3',5126,'f'),(self.color,'VEC4',5126,'f'),(self.index,'SCALAR',5125,'I')]
  binary=bytearray();views=[];accessors=[]
  for index,(data,kind,component,fmt) in enumerate(arrays):
   while len(binary)%4:binary.append(0)
   values=data if kind=='SCALAR' else [x for vector in data for x in vector]
   raw=struct.pack('<'+fmt*len(values),*values)
   views.append({'buffer':0,'byteOffset':len(binary),'byteLength':len(raw),'target':34963 if index==3 else 34962})
   binary.extend(raw)
   accessor={'bufferView':index,'componentType':component,'count':len(data),'type':kind}
   if index==0:
    accessor['min']=[min(p[i] for p in self.pos) for i in range(3)]
    accessor['max']=[max(p[i] for p in self.pos) for i in range(3)]
   accessors.append(accessor)
  gltf={'asset':{'version':'2.0','generator':'FINBOUND original marine modeller 1.0','copyright':'Original FINBOUND project asset'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':name,'mesh':0}],'meshes':[{'name':name,'primitives':[{'attributes':{'POSITION':0,'NORMAL':1,'COLOR_0':2},'indices':3,'material':0}]}],'materials':[{'name':name+'_pigment','doubleSided':double_sided,'pbrMetallicRoughness':{'baseColorFactor':[1,1,1,1],'metallicFactor':0,'roughnessFactor':.78}}],'buffers':[{'byteLength':len(binary)}],'bufferViews':views,'accessors':accessors}
  text=json.dumps(gltf,separators=(',',':')).encode();text+=b' '*((-len(text))%4)
  binary+=b'\0'*((-len(binary))%4)
  result=struct.pack('<4sII',b'glTF',2,12+8+len(text)+8+len(binary))+struct.pack('<I4s',len(text),b'JSON')+text+struct.pack('<I4s',len(binary),b'BIN\0')+binary
  path=OUT/(name+'.glb');path.write_bytes(result)
  print(f'{path.name}: {len(self.pos)} vertices, {len(self.index)//3} triangles')

rng=random.Random(3029)
# Orange branching staghorn. Branches split into short tapered forks.
m=Mesh()
for stem in range(9):
 a=stem*math.tau/9
 root=(math.cos(a)*.28,0,math.sin(a)*.28)
 h=rng.uniform(.85,1.55)
 trunk=[add(root,(math.cos(a)*t*.38,t*h,math.sin(a)*t*.38)) for t in [0,.3,.6,1]]
 m.tube(trunk,[.11,.09,.065,.018],(.85,.43,.27),8)
 for k in [1,2,3]:
  begin=trunk[k]
  b=a+(-.7 if k%2 else .8)
  tip=add(begin,(math.cos(b)*.43,.42,math.sin(b)*.43))
  m.tube([begin,add(begin,mul(sub(tip,begin),.5)),tip],[.065,.043,.012],(.96,.58,.37))
  for side in [-1,1]:
   end=add(tip,(math.cos(b+side*.8)*.2,.26,math.sin(b+side*.8)*.2))
   m.tube([tip,end],[.025,.006],(.98,.69,.48),6)
m.save('staghorn_coral')
# Sea fan with recursively branched flattened fronds.
m=Mesh()
def fan(base,direction,length,radius,depth):
 end=add(base,mul(direction,length));middle=add(base,mul(direction,length*.48))
 m.tube([base,middle,end],[radius,radius*.78,radius*.4],(.59,.36,.49),6)
 if depth:
  for s in [-1,1]:
   angle=math.atan2(direction[0],direction[1])+s*.48
   fan(end,(math.sin(angle),math.cos(angle),rng.uniform(-.08,.08)),length*.71,radius*.59,depth-1)
fan((0,0,0),(0,1,0),.55,.09,5)
m.save('sea_fan')
# Kelp cluster; each broad blade has a visible segmented curve and fine midrib.
m=Mesh()
for i in range(11):
 a=i*2.39996
 base=(math.cos(a)*rng.uniform(.05,.3),0,math.sin(a)*rng.uniform(.05,.3))
 h=rng.uniform(1.25,2.8)
 color=(rng.uniform(.16,.24),rng.uniform(.42,.56),rng.uniform(.32,.42))
 m.leaf(base,a,h,rng.uniform(.12,.22),i*.2,color)
m.save('ribbon_kelp',True)
# Anemone colony, curved short tentacles arranged in rings, not sphere props.
m=Mesh()
for ring in range(3):
 for i in range(12+ring*6):
  a=i*math.tau/(12+ring*6)
  radius=.13+ring*.16
  root=(math.cos(a)*radius,0,math.sin(a)*radius)
  height=rng.uniform(.35,.7)
  points=[add(root,(math.cos(a)*t*.15,t*height,math.sin(a)*t*.15+math.sin(t*math.pi)*.07)) for t in [0,.33,.66,1]]
  m.tube(points,[.045,.05,.04,.024],(.60+ring*.07,.63,.48+ring*.04),6)
m.save('tide_anemone')
