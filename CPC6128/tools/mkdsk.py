#!/usr/bin/env python3
"""mkdsk.py out.dsk [--sides 1] file:NAME.EXT[:load[:exec]] ... - CPC DATA format disc (178K) with AMSDOS headers.
A part without load address is stored as plain ASCII file."""
import sys,struct
def header(name,data,load,ex):
    h=bytearray(128); n,e=(name.split('.')+[''])[:2]
    h[1:12]=(n.ljust(8)[:8]+e.ljust(3)[:3]).upper().encode()
    h[18]=2; struct.pack_into('<H',h,19,0); struct.pack_into('<H',h,21,load); h[23]=0xFF
    struct.pack_into('<H',h,24,len(data)); struct.pack_into('<H',h,26,ex)
    h[64:67]=struct.pack('<I',len(data))[:3]; struct.pack_into('<H',h,67,sum(h[:67])&0xFFFF)
    return bytes(h)
def make(out,files):
    disk=bytearray(b'\xE5'*(40*9*512)); blk=2; ent=[]
    for name,data in files:
        n,e=(name.upper().split('.')+[''])[:2]; nm=(n.ljust(8)+e.ljust(3)).encode()
        recs=(len(data)+127)//128; data=data+b'\x1a'*(recs*128-len(data)); pos=0; ex=0
        while recs>0 or ex==0:
            r=min(recs,128); nb=(r+7)//8; bl=list(range(blk,blk+nb)); blk+=nb
            if blk>180: sys.exit(f'{out}: DISC FULL at {name}')
            for b in bl:
                disk[b*1024:b*1024+1024]=data[pos:pos+1024].ljust(1024,b'\x1a'); pos+=1024
            ent.append(bytes([0])+nm+bytes([ex,0,0,r])+bytes(bl).ljust(16,b'\0')); ex+=1; recs-=r
    assert len(ent)<=64
    for i,e in enumerate(ent): disk[i*32:i*32+32]=e
    img=bytearray(256); img[0:34]=b'MV - CPCEMU Disk-File\r\nDisk-Info\r\n'; img[34:48]=b'StronkieSoft\0\0'
    img[48]=40; img[49]=1; struct.pack_into('<H',img,50,256+9*512)
    order=[0,5,1,6,2,7,3,8,4]
    for t in range(40):
        ti=bytearray(256); ti[0:12]=b'Track-Info\r\n'; ti[16]=t; ti[20]=2; ti[21]=9; ti[22]=0x4E; ti[23]=0xE5
        body=b''
        for i,s in enumerate(order):
            ti[24+i*8:24+i*8+8]=bytes([t,0,0xC1+s,2,0,0,0,2]); o=(t*9+s)*512; body+=disk[o:o+512]
        img+=ti+body
    open(out,'wb').write(img); print(f'{out}: {len(files)} files, {blk-2}K used of 178K')
def parse(a):
    p=a.split(':'); d=open(p[0],'rb').read()
    if len(p)>2:
        l=int(p[2],16); x=int(p[3],16) if len(p)>3 else l; d=header(p[1],d,l,x)+d
    return p[1],d
if __name__=='__main__': make(sys.argv[1],[parse(a) for a in sys.argv[2:]])
