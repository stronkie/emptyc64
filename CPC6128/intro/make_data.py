import sys,os; T=os.environ['CPCTK']; sys.path.insert(0,T+'/tools')
from cpcgfx import *; import cpcmusic
im=Image.open(T+'/../art/stronkiesoft_logo.png').convert('RGBA'); print(im.size)
a=np.array(im); op=a[...,3]>127
cols=[tuple(c) for c in np.unique(a[op][:,:3],axis=0)]
inks=[]
for c in cols:
    k=int(near(np.array(c),list(range(27)))); inks.append(k)
print(list(zip(cols,inks)))
u=[]; [u.append(k) for k in inks if k not in u]
pens={k:i+1 for i,k in enumerate(u)}           # pen 0 = sky
idx=np.zeros(op.shape,int)
for c,k in zip(cols,inks): idx[(a[...,:3]==c).all(-1)&op]=pens[k]
big=np.repeat(np.repeat(idx,4,0),2,1); h,w=big.shape; W=min(160,(w+3)//4*4); 
b=np.zeros((h,W),int); b[:,:min(w,W)]=big[:,:W]
e=enc(b,0); z=zx0(e.tobytes()); print('logo',W,h,len(z),'inks',u)
o='#include "cpc.h"\n'+c_array('logo_z',z)+c_array('logo_ink',bytes(u))
o+=f'const u8 logo_n={len(u)},logo_w={W//2},logo_h={h};\n'
os.system(f'{os.environ.get("RASM","/home/claude/ext/rasm/rasm.exe")} loader.asm -ob /tmp/loader.bin >/dev/null')
o+=c_array('loader',open('/tmp/loader.bin','rb').read())+f"const u16 loader_n={os.path.getsize('/tmp/loader.bin')};\n"
o+=cpcmusic.emit('jingle',cpcmusic.compile_song(open('jingle.txt').read()))
open('data.c','w').write(o)
