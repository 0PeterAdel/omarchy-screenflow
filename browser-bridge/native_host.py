#!/usr/bin/python3
import json, os, re, struct, sys, time, tempfile
from pathlib import Path
ROOT=Path('/run/user')/str(os.getuid())/'screenflow-web'
ROOT.mkdir(mode=0o700,exist_ok=True)
os.chmod(ROOT,0o700)
def atomic(path,obj):
 fd,tmp=tempfile.mkstemp(dir=ROOT)
 with os.fdopen(fd,'w') as f: json.dump(obj,f)
 os.replace(tmp,path)
def load(p):
 try:return json.loads(p.read_text())
 except (OSError,ValueError):return {}
def norm(s):return ' '.join(str(s).casefold().split())
def valid(t):return isinstance(t,str) and re.fullmatch('[a-f0-9]{32}',t)
def clean(x,n):return str(x or '')[:n]
def cover(x):
 x=clean(x,2048)
 return x if re.match(r'^https://(?:[a-z0-9-]+\.)*(?:googleusercontent\.com|ytimg\.com|ggpht\.com)/',x,re.I) else ''
def snapshots(title):
 for p in ROOT.glob('queue-*.json'):
  q=load(p)
  if time.time()-q.get('time',0)<8 and norm(q.get('current',''))==norm(title):yield q
def read_queue(title):
 return max(snapshots(title),key=lambda q:q['time'],default={})
def handle(m):
 token=m.get('token')
 if m.get('type')!='queue' or not valid(token):return {}
 tracks=[]
 for t in m.get('tracks',[])[:100]:
  if not isinstance(t,dict) or not isinstance(t.get('index'),int) or not 0<=t['index']<100:continue
  title=clean(t.get('title'),300)
  if title:tracks.append({'index':t['index'],'title':title,'by':clean(t.get('by'),300),'cover':cover(t.get('cover')),'current':bool(t.get('current')),'id':token+'-'+str(t['index'])})
 q={'token':token,'current':clean(m.get('current'),300),'tracks':tracks,'time':time.time()}
 atomic(ROOT/('queue-'+token+'.json'),q)
 c=ROOT/('select-'+token+'.json')
 cmd=load(c)
 if cmd:
  c.unlink(missing_ok=True)
  if time.time()-cmd.get('time',0)<5 and cmd.get('current')==q['current'] and any(t['index']==cmd.get('index') and t['title']==cmd.get('title') for t in tracks):return {'select':cmd}
 return {}
if len(sys.argv)>1:
 if sys.argv[1]=='read': print(json.dumps(read_queue(sys.argv[2])))
 elif sys.argv[1]=='select':
  token,index,title,current=sys.argv[2:6]
  q=load(ROOT/('queue-'+token+'.json')) if valid(token) else {}
  if q and time.time()-q.get('time',0)<8 and q.get('current')==current and any(t['index']==int(index) and t['title']==title for t in q['tracks']):
   atomic(ROOT/('select-'+token+'.json'),{'token':token,'index':int(index),'title':title,'current':current,'time':time.time()})
   print('queued')
  else:sys.exit(2)
else:
 h=sys.stdin.buffer.read(4)
 if len(h)==4:
  n=struct.unpack('=I',h)[0]
  if 0<n<=262144:
   try:reply=handle(json.loads(sys.stdin.buffer.read(n)))
   except (ValueError,TypeError,OSError):reply={}
   data=json.dumps(reply).encode()
   sys.stdout.buffer.write(struct.pack('=I',len(data))+data)
   sys.stdout.buffer.flush()
