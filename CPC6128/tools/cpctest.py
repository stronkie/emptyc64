#!/usr/bin/env python3
"""cpctest.py game.bin script.txt [--bank f]... [--file x:NAME.EXT]... - starts game.bin at once (no intro/loading screen).
@name in the script = address of a C variable (from game.map), e.g.  waitmem @lives 02 500   peek @score 2"""
import sys,os,re,tempfile
T=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,T+'/tools')
import mkdsk,cpcrun,subprocess
def test(game,script,banks=(),files=(),timeout=900):
    m=open(game[:-4]+'.map').read()
    def sym(k):
        r=re.search(r'([0-9A-F]{8})\s+_'+k.group(1)+r'\b',m)
        if not r: sys.exit('no symbol '+k.group(1))
        return r[1][4:]
    s=re.sub(r'@(\w+)',sym,script); d=tempfile.mkdtemp(); H=mkdsk.header; g=open(game,'rb').read()
    f=[]
    if banks:                       # tiny loader: same as the real one, black screen
        src=open(T+'/intro/loader.asm').read(); a=src.index('	ld hl,scr'); b=src.index('main	ld hl,gm')
        src=src[:a]+f'	ld a,{len(banks)}\n	ld (banks),a\n	ld a,#C4\n'+src[src.index('bk	push af'):]
        src=src.replace('	call #BC6B','	call #BC6B\n	ld hl,(#BE7D)\n	ld a,(hl)\n	push af\n	ld c,7\n	ld de,#40\n	ld hl,#B0FF\n	call #BCCE\n	pop af\n	ld hl,(#BE7D)\n	ld (hl),a',1)
        open(d+'/l.asm','w').write(src); subprocess.run([os.environ.get('RASM','/home/claude/ext/rasm/rasm.exe'),'l.asm','-ob','l.bin'],cwd=d,check=True,capture_output=True)
        l=open(d+'/l.bin','rb').read(); f.append(('DISC.BIN',H('DISC.BIN',l,0xA000,0xA000)+l)); f.append(('GAME.BIN',H('GAME.BIN',g,0x100,0x100)+g))
        for i,x in enumerate(banks): x=open(x,'rb').read(); f.append((f'GAME.B{4+i}',H(f'GAME.B{4+i}',x,0x4000,0x4000)+x))
    else: f.append(('DISC.BIN',H('DISC.BIN',g,0x100,0x100)+g))
    for x in files: p,n=x.split(':')[:2]; x=open(p,'rb').read(); f.append((n,H(n,x,0x4000,0x4000)+x))
    import contextlib,io
    with contextlib.redirect_stdout(io.StringIO()): mkdsk.make(d+'/t.dsk',f)
    return cpcrun.run(d+'/t.dsk',s,timeout=timeout)
if __name__=='__main__':
    a=sys.argv[1:]; bk=[];fl=[]
    while '--bank' in a: i=a.index('--bank'); bk.append(a[i+1]); del a[i:i+2]
    while '--file' in a: i=a.index('--file'); fl.append(a[i+1]); del a[i:i+2]
    s=open(a[1]).read() if os.path.exists(a[1]) else a[1].replace(';','\n'); print(test(a[0],s,bk,fl))
