#!/usr/bin/env python3
"""ovl.py build/game build/bank - puts the overlays build/game.ov1.. (made by cc.sh) in the free space of the bank files (packed) build/bank.b4..b7,
fills in the table of lib/overlay.h in build/game.bin and writes build/game.b4..b7"""
import sys,os,re; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from cpcgfx import zx0
A=sys.argv[1:]; dc=[]
while '--disc' in A: i=A.index('--disc'); dc.append(int(A[i+1])); del A[i:i+2]
full='--noask' in A          # the game never calls ask(): bank 7 is free to the end
g,b=A[:2]; B=[open(f'{b}.b{i}','rb').read() if os.path.exists(f'{b}.b{i}') else b'' for i in range(4,8)]; keep=B[2] in(b'',b'\0')
bin_=bytearray(open(g+'.bin','rb').read()); m=open(g+'.map').read(); at=int(re.search(r'([0-9A-F]{8})\s+_ov_tab\b',m)[1],16)-0x100; ov=sorted(((n,zx0(open(f'{g}.ov{n}','rb').read())) for n in range(1,8) if n not in dc and os.path.exists(f'{g}.ov{n}')),key=lambda t:-len(t[1]))
for n,d in ov:
    fit=[i for i in(0,1,3) if len(B[i])+len(d)<=(16384 if i<3 or full else 14464)]
    if not fit: sys.exit(f'no room for overlay {n}: {len(d)}, banks {[len(x) for x in B]}')
    i=min(fit,key=lambda i:-len(B[i])); a=0x4000+len(B[i]); B[i]+=d; bin_[at+n*5:at+n*5+5]=bytes([4+i,a&255,a>>8,len(d)&255,len(d)>>8])
open(g+'.bin','wb').write(bin_)
for i in range(4):
    f=f'{g}.b{4+i}'
    if any(B[i:]): open(f,'wb').write(B[i] or b'\0')
    elif os.path.exists(f): os.remove(f)
print('banks with overlays:',[len(x) for x in B])
