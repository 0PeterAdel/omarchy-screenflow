#!/usr/bin/python3
import array, json, math, signal, subprocess, sys
def analyze(samples, low=0.0):
    energy=bass=0.0
    for sample in samples:
        v=sample/32768.0
        low+=0.09*(v-low)
        energy+=v*v
        bass+=low*low
    n=max(1,len(samples))
    return min(1,math.sqrt(energy/n)*4),min(1,math.sqrt(bass/n)*6),low
if '--self-test' in sys.argv:
    silence=array.array('h',[0]*800)
    tone=array.array('h',(int(12000*math.sin(i*2*math.pi*100/8000)) for i in range(800)))
    assert analyze(silence)[:2]==(0,0)
    assert analyze(tone)[1]>.2
    print('PASS: silence and synthetic bass')
    sys.exit(0)
def stop(*args):raise SystemExit(0)
signal.signal(signal.SIGTERM,stop)
p=subprocess.Popen(['/usr/bin/parec','--device=@DEFAULT_MONITOR@','--raw','--format=s16le','--rate=8000','--channels=1','--latency-msec=50'],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL)
low=0.0
try:
    while True:
        b=p.stdout.read(800)
        if len(b)!=800:break
        samples=array.array('h');samples.frombytes(b)
        if sys.byteorder!='little':samples.byteswap()
        rms,bass,low=analyze(samples,low)
        print(json.dumps([round(rms,3),round(bass,3)]),flush=True)
except BrokenPipeError:
    pass
finally:
    p.terminate()
    try:p.wait(timeout=1)
    except subprocess.TimeoutExpired:p.kill();p.wait()
