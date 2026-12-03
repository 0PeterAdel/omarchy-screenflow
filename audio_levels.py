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
# Twelve logarithmically spaced spectral probes, no external DSP dependency.
FREQUENCIES=(60,90,140,220,340,520,760,1050,1450,1950,2600,3400)
WINDOW=tuple(.5-.5*math.cos(2*math.pi*i/399) for i in range(400))
COEFFS=tuple(2*math.cos(2*math.pi*f/8000) for f in FREQUENCIES)
def spectrum(samples):
    windowed=[v/32768.0*w for v,w in zip(samples,WINDOW)]
    bands=[]
    for c in COEFFS:
        a=b=0.0
        for v in windowed:
            a,b=v+c*a-b,a
        amplitude=4*math.sqrt(max(0,a*a+b*b-c*a*b))/max(1,len(windowed))
        bands.append(min(1.0,amplitude*5))
    return bands

class SpectralEnvelope:
    def __init__(self):
        self.values=[0.0]*len(FREQUENCIES)
    def step(self,samples):
        raw=spectrum(samples)
        self.values=[old+(new-old)*(.72 if new>old else .22)
                     for old,new in zip(self.values,raw)]
        return self.values

class Rhythm:
    """Adaptive bass-envelope onset detector, 50 ms frames."""
    def __init__(self):
        self.frame=0
        self.floor=0.0
        self.prev=0.0
        self.last=-100
        self.interval=.5
    def step(self,rms,bass):
        self.frame+=1
        # Fast envelope rise versus slower local baseline; suppress silence.
        baseline=max(.008,self.floor)
        onset=(self.frame>8 and rms>.009 and bass>max(.018,baseline*1.42)
               and bass-self.prev>max(.006,baseline*.12)
               and self.frame-self.last>=5)
        power=0.0
        if onset:
            gap=(self.frame-self.last)*.05
            if .25<=gap<=1.25:
                self.interval=.7*self.interval+.3*gap
            self.last=self.frame
            power=min(1.0,max(.28,(bass-baseline)/max(.025,baseline)))
        self.floor=.94*self.floor+.06*bass
        self.prev=bass
        return power,self.interval

if '--self-test' in sys.argv:
    silence=array.array('h',[0]*800)
    tone=array.array('h',(int(12000*math.sin(i*2*math.pi*100/8000)) for i in range(800)))
    assert analyze(silence)[:2]==(0,0)
    assert analyze(tone)[1]>.2
    detector=Rhythm()
    hits=[]
    for i in range(120):
        amp=.24 if i%10 in (0,1) else .025
        power,interval=detector.step(amp,amp)
        if power:hits.append(i)
    assert len(hits)>=8 and all(i%10==0 for i in hits),hits
    quiet=Rhythm()
    assert not any(quiet.step(0,0)[0] for _ in range(100))
    steady=Rhythm()
    assert not any(steady.step(.04,.04)[0] for _ in range(100))
    assert max(spectrum([0]*400))==0
    for k in (0,4,8,11):
        freq=FREQUENCIES[k]
        samples=[int(12000*math.sin(i*2*math.pi*freq/8000)) for i in range(400)]
        values=spectrum(samples)
        assert max(range(len(values)),key=values.__getitem__)==k,(k,values)
    print('PASS: silence, bass, onsets, steady tone, four spectral frequencies')
    sys.exit(0)
def stop(*args):raise SystemExit(0)
signal.signal(signal.SIGTERM,stop)
p=subprocess.Popen(['/usr/bin/parec','--device=@DEFAULT_MONITOR@','--raw','--format=s16le','--rate=8000','--channels=1','--latency-msec=50'],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL)
low=0.0
rhythm=Rhythm()
spectral=SpectralEnvelope()
try:
    while True:
        b=p.stdout.read(800)
        if len(b)!=800:break
        samples=array.array('h');samples.frombytes(b)
        if sys.byteorder!='little':samples.byteswap()
        rms,bass,low=analyze(samples,low)
        onset,interval=rhythm.step(rms,bass)
        print(json.dumps([round(rms,3),round(bass,3),round(onset,3),round(interval,3),*[round(v,4) for v in spectral.step(samples)]]),flush=True)
except BrokenPipeError:
    pass
finally:
    p.terminate()
    try:p.wait(timeout=1)
    except subprocess.TimeoutExpired:p.kill();p.wait()
