#!/usr/bin/python3
import hashlib, os, re, subprocess, sys, tempfile, fcntl
from pathlib import Path
from urllib.parse import urlparse
CACHE=Path.home()/'.cache/screenflow/artwork'
CACHE.mkdir(parents=True,exist_ok=True,mode=0o700)
def allowed(s):
 try:
  u=urlparse(s); h=u.hostname or ''
  return u.scheme=='https' and not u.username and not u.password and u.port in (None,443) and any(h==d or h.endswith('.'+d) for d in ('googleusercontent.com','ytimg.com','ggpht.com','scdn.co','mzstatic.com'))
 except ValueError:return False
def valid(p):
 try:
  with p.open('rb') as f:h=f.read(16)
  return h.startswith((b'\xff\xd8\xff',b'\x89PNG\r\n\x1a\n')) or (h.startswith(b'RIFF') and h[8:12]==b'WEBP')
 except OSError:return False
def get(primary,fallback):
 urls=list(dict.fromkeys(u for u in (primary,fallback) if allowed(u)))
 if not urls:return ''
 key=hashlib.sha256('\n'.join(urls).encode()).hexdigest()
 dest=CACHE/(key+'.img')
 with (CACHE/(key+'.lock')).open('a') as lock:
  fcntl.flock(lock,fcntl.LOCK_EX)
  if valid(dest):return dest.as_uri()
  for u in urls:
   fd,tmp=tempfile.mkstemp(dir=CACHE);os.close(fd);tmp=Path(tmp)
   try:
    r=subprocess.run(['/usr/bin/curl','-fsS','--proto','=https','--connect-timeout','2','--max-time','5','--max-filesize','5242880','-o',str(tmp),'--',u],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    if r.returncode==0 and valid(tmp):
     os.replace(tmp,dest);return dest.as_uri()
   finally:tmp.unlink(missing_ok=True)
 return ''
if __name__=='__main__':print(get(*(sys.argv[1:3]+['',''])[:2]))
