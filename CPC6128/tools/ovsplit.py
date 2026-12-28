#!/usr/bin/env python3
"""ovsplit.py game.c 1=fn,fn,.. 2=fn,.. [--before things] - moves top level functions of a C file into overlay parts (lib/overlay.h) and adds the
prototypes at the line /* PROTO */. You add the ov(n) calls yourself."""
import re,sys
def name(l):
    m=re.match(r'static (?:const )?(?:struct \w+ ?\*?|char\*|u8|u16|u32|void|s32|s16|char) ?\*?(\w+)\(',l); return m[1] if m else None
def split(s,G,before):
    ch=[]; depth=0
    for l in s.split('\n'):
        if l and not l[0].isspace() and l[0] not in '#}' and not re.match(r'\w+:( |$)',l) and depth==0: ch.append([l])
        else: ch[-1].append(l) if ch else ch.append([l])
        t=re.sub(r"'(\\.|[^'\\])'|\"(\\.|[^\"\\])*\"",'',re.sub(r'/\*.*?\*/','',l)); depth+=t.count('{')-t.count('}')
    pos={}; keep=[]; pr=[]
    for c in ch:
        n=name(c[0]); k=next((k for k,v in G.items() if n in v),None)
        if k: pos.setdefault(k,{})[n]='\n'.join(c); pr.append(c[0][:c[0].index('{')].rstrip()+';')
        else: keep.append((n,'\n'.join(c)))
    for k,v in G.items():
        for x in v: assert x in pos.get(k,{}),x
    i=next(i for i,(n,_) in enumerate(keep) if n==before); o=[t for _,t in keep]; v=['/* ==== parts that are loaded from the extra 64K at &8000 (lib/overlay.h) ==== */']
    for k in sorted(pos): v+=[f'void ov_begin{k}(void){{}}']+list(pos[k].values())+[f'void ov_end{k}(void){{}}']
    return '\n'.join(o[:i]+v+['/* ==== main program ==== */']+o[i:]).replace('/* PROTO */','\n'.join(pr),1)
if __name__=='__main__':
    a=sys.argv[1:]; b='main'
    if '--before' in a: i=a.index('--before'); b=a[i+1]; del a[i:i+2]
    s=open(a[0]).read(); open(a[0],'w').write(split(s,{int(x.split('=')[0]):x.split('=')[1].split(',') for x in a[1:]},b))
