#!/usr/bin/env python3
"""strpool.py - texts out of the main memory. Write _("text") in the C file; pool = Pool(); c = pool.source('game.c') gives the C text with
tx(number) in place of every _("..."); pool.ids('NAME', [texts]) adds a table: NAME+i is the number of text i.
pool.max=240: longer texts (copy them with bankstr()). pool.pack=1: pairs of letters packed, 40% smaller, and the
table of positions goes in the bank too (needs a low buffer: const u8 strt_[176]={0}; in spr.c).
pool.add_to(banks) -> C text with the tables (goes in data.c); needs lib/strpool.h. tx() copies a text to one of 3 buffers of 168 bytes in bbuf."""
import re,ast
class Pool:
    def __init__(s): s.t=[]; s.m={}; s.h=''
    def id(s,x):
        if x not in s.m: s.m[x]=len(s.t); s.t.append(x)
        return s.m[x]
    def ids(s,name,L):
        b=len(s.t); s.t+=list(L); s.h+=f'#define {name} {b}\n'
    def source(s,fn):
        c=open(fn).read(); return re.sub(r'\b_\(\s*((?:"(?:[^"\\]|\\.)*"\s*)+)\)',lambda m:f'tx({s.id(ast.literal_eval("("+m[1]+")"))})',c)
    def add_to(s,banks,name='STR'):
        d=b''; o=[]; L=[x.encode('latin1')+b'\0' for x in s.t]; pr=''
        for b in L: assert len(b)<=getattr(s,'max',168),b
        if getattr(s,'pack',0):          # the 128 most used pairs of characters become one byte, again and again: about 40% smaller
            import collections; T=[]; W=[list(b) for b in L]; n0=sum(map(len,W))
            for c in range(128,256):
                k=collections.Counter()
                for w in W:
                    i=0
                    while i<len(w)-1: k[(w[i],w[i+1])]+=1; i+=2 if i<len(w)-2 and w[i]==w[i+1]==w[i+2] else 1
                (a,b),n=max(((p,n) for p,n in k.items() if p[1]),key=lambda t:t[1])
                if n<4: break
                T.append((a,b))
                for w in W:
                    i=0
                    while i<len(w)-1:
                        if w[i]==a and w[i+1]==b: w[i:i+2]=[c]
                        i+=1
            L=[bytes(w) for w in W]; assert max(map(len,L))<=176,'a packed text is too long'; T+=[(0,0)]*(128-len(T)); print('texts packed:',n0,'->',sum(map(len,L))); pr='const u8 str_p[]={'+','.join(f'{a},{b}' for a,b in T)+'};\n'; s.h+='#define STR_PACK 1\nextern const u8 strt_[];\n'
        for b in L: o.append(len(d)); d+=b
        if pr: d=b''.join(bytes([v+2*len(o)&255,v+2*len(o)>>8]) for v in o)+d; banks.add(name,d); print('texts:',len(s.t),len(d),'bytes'); return pr+f'const u8 str_b={name}_B; const u8*const str_a={name}_A;\n'
        banks.add(name,d); print('texts:',len(s.t),len(d),'bytes')
        return pr+f'const u8 str_b={name}_B; const u8*const str_a={name}_A; const u16 str_o[]={{'+','.join(map(str,o))+'};\n'
