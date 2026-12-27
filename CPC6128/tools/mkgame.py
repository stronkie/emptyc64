#!/usr/bin/env python3
"""mkgame.py out.dsk NAME game.bin loading.png [--bank data.b4 ...] [--file x:NAME.EXT ...] [--n 16] [--dither 40]
Finished disc: DISC.BIN + NAME.BIN (Stronkie Soft intro), LOADING.SCR, GAME.BIN, GAME.B4-B7 (extra 64K), other files."""
import sys,os
T=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,T+'/tools')
from cpcgfx import *; import mkdsk
def loading(png,banks,dither=40,prev=None):
    im=Image.open(png) if isinstance(png,str) else png
    i,p=fit(im,0,dither=dither,fixed=(0,26)); i[184:200]=0; stamp(i,'LOADING... CREATED BY MARK STRONKS',None,187,1); s=bytearray(screen(i,0)); p=(p+[0]*16)[:16]
    s[0x7D0:0x7E3]=bytes([0]+p+[0,banks])
    if prev: preview(i,p,0,prev)
    return bytes(s)
def build(out,name,game,png,banks=(),files=(),dither=40,prev=None):
    intro=open(T+'/intro/ssintro.bin','rb').read(); H=mkdsk.header
    f=[('DISC.BIN',H('DISC.BIN',intro,0x100,0x100)+intro),(name+'.BIN',H(name+'.BIN',intro,0x100,0x100)+intro)]
    l=loading(png,len(banks),dither,prev); f.append(('LOADING.SCR',H('LOADING.SCR',l,0xC000,0xC000)+l))
    g=open(game,'rb').read(); f.append(('GAME.BIN',H('GAME.BIN',g,0x100,0x100)+g))
    for i,b in enumerate(banks):
        d=b if isinstance(b,bytes) else open(b,'rb').read(); assert len(d)<=16384,'bank too big'
        f.append((f'GAME.B{4+i}',H(f'GAME.B{4+i}',d,0x4000,0x4000)+d))
    for n,d,a in files: f.append((n,H(n,d,a,a)+d))
    mkdsk.make(out,f)
if __name__=='__main__':
    a=sys.argv[1:]; bk=[]; dt=40; pv=None
    while '--bank' in a: i=a.index('--bank'); bk.append(a[i+1]); del a[i:i+2]
    if '--dither' in a: i=a.index('--dither'); dt=int(a[i+1]); del a[i:i+2]
    if '--prev' in a: i=a.index('--prev'); pv=a[i+1]; del a[i:i+2]
    fl=[]
    while '--file' in a: i=a.index('--file'); p=a[i+1].split(':'); fl.append((p[1],open(p[0],'rb').read(),int(p[2],16) if len(p)>2 else 0x4000)); del a[i:i+2]
    build(a[0],a[1],a[2],a[3],bk,fl,dt,pv)
