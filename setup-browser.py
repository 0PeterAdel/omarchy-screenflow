#!/usr/bin/python3
import json
from pathlib import Path
base=Path(__file__).resolve().parent
host=base/'browser-bridge/native_host.py'
host.chmod(0o755)
target=Path.home()/'.mozilla/native-messaging-hosts/screenflow_queue.json'
target.parent.mkdir(parents=True,exist_ok=True)
data={'name':'screenflow_queue','description':'ScreenFlow local queue bridge','path':str(host),'type':'stdio','allowed_extensions':['screenflow-queue@local']}
if target.exists():
    old=json.loads(target.read_text())
    if old!=data:
        raise SystemExit('Existing native host differs; back it up manually before replacing it.')
target.write_text(json.dumps(data,indent=2)+'\n')
print('Load this manifest in Firefox about:debugging:',base/'browser-bridge/extension/manifest.json')
