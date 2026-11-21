"""Dependency-free source-asset integrity checks; not a Godot runtime test."""
from pathlib import Path
import hashlib, json, struct, wave, re, math
ROOT=Path(__file__).resolve().parents[1]
checks=[]
def check(value,name):
 checks.append({'name':name,'passed':bool(value)})
 print(('PASS ' if value else 'FAIL ')+name)
for p in sorted((ROOT/'assets/models').rglob('*.glb')):
 b=p.read_bytes()
 check(b[:4]==b'glTF' and struct.unpack_from('<I',b,8)[0]==len(b),'GLB integrity: '+p.name)
 n=struct.unpack_from('<I',b,12)[0]
 model=json.loads(b[20:20+n])
 for image in model.get('images',[]):
  uri=image.get('uri')
  if uri and not uri.startswith('data:'):
   check((p.parent/uri).is_file(),'GLB external image: '+str((p.parent/uri).relative_to(ROOT)))
# Validate the original modeller's full geometry buffers, not just the GLB header.
for p in sorted((ROOT/'assets/models/original').glob('*.glb')):
 b=p.read_bytes();json_size=struct.unpack_from('<I',b,12)[0]
 model=json.loads(b[20:20+json_size]);binary=b[28+json_size:]
 def values(accessor_index):
  accessor=model['accessors'][accessor_index];view=model['bufferViews'][accessor['bufferView']]
  components={'SCALAR':1,'VEC3':3,'VEC4':4}[accessor['type']]
  fmt={5126:'f',5125:'I'}[accessor['componentType']]
  offset=view.get('byteOffset',0)+accessor.get('byteOffset',0)
  return struct.unpack_from('<'+fmt*(accessor['count']*components),binary,offset)
 primitive=model['meshes'][0]['primitives'][0]
 pos=values(primitive['attributes']['POSITION']);normals=values(primitive['attributes']['NORMAL']);indices=values(primitive['indices'])
 check(bool(pos) and all(math.isfinite(x) for x in pos),'Original mesh finite vertices: '+p.name)
 check(len(pos)==len(normals) and all(math.isfinite(x) for x in normals),'Original mesh normals: '+p.name)
 check(bool(indices) and len(indices)%3==0 and min(indices)>=0 and max(indices)<len(pos)//3,'Original mesh triangle indices: '+p.name)
 check(all(.98<sum(normals[j+k]**2 for k in range(3))<1.02 for j in range(0,len(normals),3)),'Original mesh unit normals: '+p.name)
for p in sorted((ROOT/'assets/audio').glob('*.wav')):
 with wave.open(str(p),'rb') as audio:
  samples=audio.readframes(audio.getnframes())
  check(audio.getnframes()>100 and len(set(samples))>30,'Non-silent PCM: '+p.name)
for p in sorted((ROOT/'assets/textures').glob('*.png')):
 check(p.read_bytes()[:8]==b'\x89PNG\r\n\x1a\n','PNG signature: '+p.name)
for p in list((ROOT/'scripts').glob('*.gd'))+[ROOT/'scenes/main.tscn',ROOT/'project.godot']:
 for path in re.findall(r'"(res://[^"\n]+)"',p.read_text()):
  if not path.endswith(('/', '+')) and not any(x in path for x in ['+','%']):
   q=ROOT/path[6:]
   # Fragments used for computed resource paths are checked through GLB scanning instead.
   if q.suffix in ['.gd','.tscn','.tres','.gdshader','.png','.wav']:
    check(q.exists(),'Literal resource: '+path)
manifest={str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted((ROOT/'assets').rglob('*')) if p.is_file() and not p.name.endswith(('.import','.uid'))}
(ROOT/'documentation/asset_sha256.json').write_text(json.dumps(manifest,indent=2)+'\n')
(ROOT/'documentation/asset_integrity_results.json').write_text(json.dumps(checks,indent=2)+'\n')
failed=sum(not x['passed'] for x in checks)
print(f'{len(checks)} checks, {failed} failures')
raise SystemExit(bool(failed))
