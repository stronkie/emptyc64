#!/usr/bin/env python3
"""cpcmusic.py out.c name=song.txt ... - text songs (same format as the C64 toolkit) -> C data for the AY player.
  tempo 6 | voice1 pulse ad=09 sr=a6 | v1: c4 2 e4 2 r 4 ... | end loop / end stop      noise voices = drums"""
import re,sys,math
SEMI=dict(c=0,d=2,e=4,f=5,g=7,a=9,b=11)
ATT=[2,8,16,24,38,56,68,80,100,250,500,800,1000,3000,5000,8000]
def midi(t):
    m=re.fullmatch(r'([a-g])(#?)(\d)',t.lower())
    if not m: raise ValueError('bad note '+t)
    return SEMI[m[1]]+(m[2]=='#')+12*(int(m[3])+1)
def lv(a): return max(0,min(15,round(15+2*math.log2(a)))) if a>0.004 else 0
def env(ad,sr,noise):
    a,d,s=ad>>4,ad&15,sr>>4
    out=[]; fa=ATT[a]/20; n=int(fa)
    for i in range(n): out.append(lv((i+1)/(n+1)))
    if noise: return (out+[lv(1),lv(.5),lv(.25),lv(.12),lv(.06),0x80])[:40]
    fd=max(4,ATT[d]*3/20); sus=s/15*0.75; i=0
    while i<fd and len(out)<40: out.append(lv(sus+(1-sus)*(1-i/fd)**2)); i+=1
    k=sus
    while k>0.10 and len(out)<90: k*=0.985; out.append(lv(max(k,sus*0.45)))
    out.append(lv(max(k,sus*.45))|0x80 if sus else 0x80)
    return out
def compile_song(text):
    tempo=6;loop=1;inst={};seq={1:[],2:[],3:[]}; carry={1:0,2:0,3:0}
    for raw in text.splitlines():
        l=raw.split(';')[0].strip()
        if not l: continue
        if l.startswith('tempo'): tempo=float(l.split()[1])
        elif l.startswith('end'): loop=int('loop' in l)
        elif re.match(r'voice[123]\s',l):
            p=l.split(); d=dict(wave=p[1],ad=9,sr=0)
            for kv in p[2:]:
                k,v=kv.split('=')
                if k in('ad','sr'): d[k]=int(v,16)
            inst[int(p[0][5])]=d
        elif re.match(r'v[123]:',l):
            v=int(l[1]); t=l[3:].replace('|',' ').split()
            for i in range(0,len(t),2):
                f=float(t[i+1])*tempo+carry[v]; fr=int(f+1e-6); carry[v]=f-fr
                noise=inst.get(v,{}).get('wave')=='noise'
                if t[i].lower() in('r','-'): n=0
                else:
                    m=midi(t[i])
                    if noise: n=0x80|max(1,min(31,round((96-m)*0.42)+1))
                    else:
                        while m<24: m+=12
                        n=min(84,m-23)
                first=True
                while fr>0:
                    k=min(fr,250); seq[v].append((n if first or n==0 else n,k)); fr-=k; first=False
    return loop,inst,seq
def emit(name,song):
    loop,inst,seq=song; o=''
    for v in(1,2,3):
        i=inst.get(v,dict(wave='pulse',ad=9,sr=0))
        o+=f"static const u8 {name}_e{v}[]={{{','.join(map(str,env(i['ad'],i['sr'],i['wave']=='noise')))}}};\n"
        b=[x for n in seq[v] for x in n] or [0,250]
        o+=f"static const u8 {name}_s{v}[]={{{','.join(map(str,b+[255]))}}};\n"
    o+=f"const struct {{const u8*p[6];u8 loop;}} {name}={{{{{','.join(f'{name}_s{v},{name}_e{v}' for v in(1,2,3))}}},{loop}}};\n"
    tot=[sum(f for _,f in seq[v]) for v in(1,2,3)]
    print(name,'frames per voice',tot,'bytes',o.count(',')); return o
def blob(song):
    '''one block for the extra 64K: 6 offsets, loop, envelopes and notes. C: unzx0bank(b,a,buf); add buf to the 6 words; mus_play(buf)'''
    loop,inst,seq=song; d=b''; p=[]
    for v in(1,2,3):
        i=inst.get(v,dict(wave='pulse',ad=9,sr=0))
        for x in([x for n in seq[v] for x in n] or [0,250])+[255],env(i['ad'],i['sr'],i['wave']=='noise'): p.append(13+len(d)); d+=bytes(int(q)&255 for q in x)
    return b''.join(bytes([x&255,x>>8]) for x in p)+bytes([int(loop)])+d
if __name__=='__main__':
    o='#include "cpc.h"\n'
    for a in sys.argv[2:]:
        n,f=a.split('='); o+=emit(n,compile_song(open(f).read()))
    open(sys.argv[1],'w').write(o)
