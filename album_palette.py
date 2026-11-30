#!/usr/bin/python3
import colorsys, json, sys, math
from pathlib import Path
from urllib.parse import urlparse, unquote
try:
    from PIL import Image
except ImportError:
    print("#65a8ff")
    sys.exit(0)
from artwork_cache import get
Image.MAX_IMAGE_PIXELS=20000000
DEFAULT='#65a8ff'
def palette(im):
    im=im.convert('RGB')
    im.thumbnail((64,64))
    q=im.quantize(colors=16)
    colors=q.getpalette()
    choices=[]
    for count,idx in q.getcolors():
        rgb=[x/255 for x in colors[3*idx:3*idx+3]]
        h,s,v=colorsys.rgb_to_hsv(*rgb)
        if s<.15 or v<.12:continue
        score=count**.72*s**1.5*(.45+.55*v)
        choices.append((score,h,s,v))
    if not choices:
        # Neutral artwork stays neutral; use a luminous grayscale accent.
        avg=sum(count*sum(colors[3*idx:3*idx+3])/3 for count,idx in q.getcolors())/max(1,im.width*im.height)
        tone=round(max(145,min(235,avg)))
        return '#'+f'{tone:02x}'*3
    _,h,s,v=max(choices)
    rgb=colorsys.hsv_to_rgb(h,min(.94,max(.20,s)),max(.72,v))
    return '#'+''.join(f'{round(x*255):02x}' for x in rgb)
def extract(primary,fallback):
    if primary.startswith('file:') and urlparse(primary).netloc in ('','localhost'):
        path=Path(unquote(urlparse(primary).path))
    else:
        uri=get(primary,fallback)
        if not uri:return DEFAULT
        path=Path(unquote(urlparse(uri).path))
    if not path.is_file() or path.stat().st_size>10*1024*1024:
        if fallback and primary!=fallback:return extract(fallback,'')
        return DEFAULT
    try:
        with Image.open(path) as im:return palette(im)
    except (OSError,ValueError,Image.DecompressionBombError):
        return extract(fallback,'') if fallback and primary!=fallback else DEFAULT
if __name__=='__main__':
    if '--self-test' in sys.argv:
        neutral=palette(Image.new('RGB',(20,20),'gray'))
        assert neutral[1:3]==neutral[3:5]==neutral[5:7] and neutral!=DEFAULT
        red=palette(Image.new('RGB',(20,20),'#aa2222'))
        blue=palette(Image.new('RGB',(20,20),'#2244aa'))
        assert red!=blue and red!=DEFAULT and blue!=DEFAULT
        print(json.dumps({'red':red,'blue':blue,'neutral':neutral}))
    else:
        try:print(extract(*(sys.argv[1:3]+['',''])[:2]))
        except (OSError,ValueError,Image.DecompressionBombError):print(DEFAULT)
