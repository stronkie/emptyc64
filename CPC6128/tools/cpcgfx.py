#!/usr/bin/env python3
"""cpcgfx.py - pictures -> CPC. Import it, or: cpcgfx.py in.png out.zx0 --mode 0 --pal out.c:name [--n 16] [--fit]
Colours are the 27 firmware inks (0-26)."""
import sys,os,subprocess,tempfile
import numpy as np
from PIL import Image
L=[0,128,255]
INK=np.array([[L[(n//3)%3],L[n//9],L[n%3]] for n in range(27)],dtype=float)
W=np.array([.30,.59,.11])**.5
def near(rgb,pal):
    p=INK[pal]; d=(((np.asarray(rgb,float)[...,None,:]-p)*W)**2).sum(-1); return d.argmin(-1)
def enc(a,mode):
    """index array (h, w pixels) -> bytes (h, w/2 or w/4)"""
    a=np.asarray(a).astype(int); h,w=a.shape
    if mode==0:
        l,r=a[:,0::2],a[:,1::2]
        def b(p,s): return ((p&1)<<(7-s))|(((p>>2)&1)<<(5-s))|(((p>>1)&1)<<(3-s))|(((p>>3)&1)<<(1-s))
        return (b(l,0)|b(r,1)).astype(np.uint8)
    o=0
    for i in range(4): p=a[:,i::4]; o=o|((p&1)<<(7-i))|(((p>>1)&1)<<(3-i))
    return o.astype(np.uint8)
def screen(a,mode):
    """200 line index picture -> 16K screen memory"""
    e=enc(a,mode); s=np.zeros(16384,np.uint8)
    for y in range(e.shape[0]): o=(y&7)*2048+(y>>3)*80; s[o:o+80]=e[y]
    return s.tobytes()
def cells(a,mode):
    """index picture -> list of 16 byte cells, row by row (cell = 4x8 mode 0 or 8x8 mode 1 pixels)"""
    e=enc(a,mode); return [e[y:y+8,x:x+2].tobytes() for y in range(0,e.shape[0],8) for x in range(0,e.shape[1],2)]
B4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16-.47
def fit(img,mode,w=None,h=200,n=None,pal=None,dither=40,fixed=()):
    """RGB image -> (index array, palette). pal=None picks the best n of the 27 inks."""
    n=n or (16 if mode==0 else 4); w=w or (160 if mode==0 else 320)
    im=np.asarray(img.convert('RGB').resize((w,h),Image.LANCZOS),float)
    if pal is None:
        px=im.reshape(-1,3); px=px[np.random.RandomState(1).choice(len(px),min(6000,len(px)),False)]
        D=(((px[:,None,:]-INK[None])*W)**2).sum(-1); pal=list(fixed)
        while len(pal)<n:
            cur=D[:,pal].min(1) if pal else np.full(len(px),1e9)
            pal.append(int(np.argmin([np.minimum(cur,D[:,k]).sum() if k not in pal else 1e18 for k in range(27)])))
        for _ in range(3):
            for i in range(len(fixed),n):
                rest=pal[:i]+pal[i+1:]; cur=D[:,rest].min(1)
                pal[i]=int(np.argmin([np.minimum(cur,D[:,k]).sum() if k not in rest else 1e18 for k in range(27)]))
    t=np.tile(B4,(h//4+1,w//4+1))[:h,:w,None]
    return near(np.clip(im+t*dither,0,255),pal),pal
def punch(im,color=1.6,contrast=1.25,bright=1.05):
    """the CPC has few soft colours: make a picture brighter and more colourful first"""
    from PIL import ImageEnhance as E
    im=im.convert('RGB'); im=E.Color(im).enhance(color); im=E.Contrast(im).enhance(contrast); return E.Brightness(im).enhance(bright)
_F=None
def stamp(a,text,x,y,pen,vs=2,bg=None):
    """small 3x5 letters on a mode 0 index picture (each 4 pixels wide), x=None: centred"""
    global _F
    if _F is None:
        import re; b=[int(v) for v in re.findall(r'\d+',open(os.path.dirname(os.path.abspath(__file__))+'/../lib/font4.c').read().split('{',1)[1])]; _F=b
    if x is None: x=(a.shape[1]-len(text)*4)//2
    if bg is not None: a[y-2:y+5*vs+2,max(0,x-3):x+len(text)*4+2]=bg
    for c in text.upper():
        g=_F[(ord(c)-32)*8:][:8]; rows=[g[0],g[1],g[3],g[4],g[6]]
        for r,v in enumerate(rows):
            for k in range(4):
                if v>>(3-k)&1: a[y+r*vs:y+r*vs+vs,x+k]=pen
        x+=4
    return a
class Banks:
    """data for the extra 64K: b.add('tiles',bytes); b.write('build/game') -> game.b4.. + banks.h (NAME_B bank, NAME_A address)"""
    def __init__(s,reserve=()): s.b=[b'',b'',b'',b'']; s.h=[]; s.res=reserve     # reserve=(6,) keeps bank 6 free (clean copy of the screen for sprites)
    def add(s,name,data):
        for i in range(4):
            if 4+i not in s.res and len(s.b[i])+len(data)<=(16384 if i<3 else 14464):
                s.h.append(f'#define {name}_B {4+i}\n#define {name}_A ((const u8*)0x{0x4000+len(s.b[i]):04X})'); s.b[i]+=bytes(data); return
        raise SystemExit('extra 64K is full')
    def write(s,base,header='banks.h'):
        open(header,'w').write('\n'.join(s.h)+'\n'); n=0
        for i in range(4):
            f=f'{base}.b{4+i}'
            if s.b[i] or any(s.b[i:]): open(f,'wb').write(s.b[i] or b'\0'); n+=1   # empty bank in between: 1 byte, so the numbers stay right
            elif os.path.exists(f): os.remove(f)
        print('banks:',[len(x) for x in s.b if x])
def nearpen(pal,ink): return int(near(INK[ink],pal))
def titlepic(im,h=136,bank=None,dither=36,prev=None,name='title',post=None,**k):
    """picture for pic(): top 17 rows in mode 0, rest black -> C arrays name_z (ZX0) and name_ink
    post(index array, inks) -> index array: draw on the finished picture (sharp text)"""
    i,p=fit(im,0,h=h,dither=dither,fixed=(0,),**k); i=post(np.array(i),p) if post else i; s=np.zeros((200,160),int); s[:h]=i; p=(p+[0]*16)[:16]
    if prev: preview(s,p,0,prev)
    z=zx0(screen(s,0)); print(name,len(z),'bytes')
    if bank: bank.add(name.upper()+'_Z',z); return c_array(name+'_ink',bytes(p+[0]))
    return c_array(name+'_z',z)+c_array(name+'_ink',bytes(p+[0]))
def preview(a,pal,mode,fn,s=2):
    im=INK[pal][np.asarray(a)].astype(np.uint8); i=Image.fromarray(im)
    i.resize((i.width*(2*s if mode==0 else s),i.height*s),0).save(fn)
def zx0(data):
    exe=os.path.join(os.path.dirname(os.path.abspath(__file__)),'bin','salvador')
    d=tempfile.mkdtemp(); open(d+'/a','wb').write(data)
    subprocess.run([exe,d+'/a',d+'/b'],check=True,capture_output=True); return open(d+'/b','rb').read()
def c_array(name,data,static=False):
    return f"{'static ' if static else ''}const u8 {name}[]={{"+','.join(map(str,data))+'};\n'
def art(rows,keys):
    """text art -> index array: rows of characters, keys = {'.':0,'g':3..}"""
    return np.array([[keys[c] for c in r] for r in rows])
if __name__=='__main__':
    a=sys.argv; m=int(a[a.index('--mode')+1]) if '--mode' in a else 0
    i,p=fit(Image.open(a[1]),m); z=zx0(screen(i,m)); open(a[2],'wb').write(z); print(len(z),'bytes, inks',p)
    preview(i,p,m,a[2]+'.png')
