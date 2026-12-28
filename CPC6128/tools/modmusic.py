#!/usr/bin/env python3
"""modmusic.py - the note listings of the Amiga games (art/music/*.txt: row | lead | voice 2 | drums | bass) -> AY song.
  song = listing('game.txt') ; o += cpcmusic.emit('song', song)      lead = channel A, bass = B, drums = C"""
import re
SEMI={'C-':0,'C#':1,'D-':2,'D#':3,'E-':4,'F-':5,'F#':6,'G-':7,'G#':8,'A-':9,'A#':10,'B-':11}
DR=dict(kick=28,snare=11,hat=2,ohat=4,crash=7,tom=20,clap=9)
def listing(fn,up=1,maxrows=None,first=0,lead=(0x08,0x86),bass=(0x07,0x66)):
    t=open(fn).read(); L=t.splitlines(); bpm=float(re.search(r'BPM (\d+)',t)[1]); sp=float(re.search(r'speed (\d+)',t)[1])
    rf=sp*2.5/bpm*50; smp={int(a,16):n for a,n in re.findall(r'([0-9A-F]{2})=(\w+)',t)}; ev={1:[],2:[],3:[]}; rows=0
    for l in L:
        m=re.match(r'\s*(\d+) \|(.*)',l)
        if not m: continue
        r=int(m[1])-first
        if r<0 or(maxrows and r>=maxrows): continue
        rows=r+1
        for ci,c in enumerate(m[2].split('|')):
            p=c.split()
            if len(p)<3: continue
            s=smp.get(int(p[1],16),'') if p[1]!='..' else ''
            if p[0]=='---':
                if p[1]=='00' and p[2]=='C00' and ci==0: ev[1].append((r,0,9))
                continue
            n=SEMI[p[0][:2]]+12*(int(p[0][2])+up+1)
            if s in DR: ev[3].append((r,0x80|DR[s],{'kick':0,'snare':0,'crash':1,'clap':1,'tom':2}.get(s,5)))
            elif 'bass' in s: ev[2].append((r,n,0))
            else: ev[1].append((r,n,ci+(2 if s in('strings','choir') else 0)))
    seq={}; tot=round(rows*rf)
    for v in ev:
        d={}
        for r,n,pr in sorted(ev[v],key=lambda e:(e[0],-e[2])): d[r]=n          # best one of a row wins
        ks=sorted(d); out=[]; at=0
        if not ks or ks[0]: out.append([0,0])
        for r in ks:
            out.append([d[r],round(r*rf)])
        q=[]
        for i,(n,s) in enumerate(out):
            e=out[i+1][1] if i+1<len(out) else tot; f=e-s
            if n and not n&0x80:
                m=n-12
                while m<24: m+=12
                n=min(84,m-23)
            first=True
            while f>0: k=min(f,250); q.append((n if first or n==0 else n,k)); f-=k; first=False
        seq[v]=q
    inst={1:dict(wave='pulse',ad=lead[0],sr=lead[1]),2:dict(wave='pulse',ad=bass[0],sr=bass[1]),3:dict(wave='noise',ad=5,sr=0)}
    return (int('loops' in t.splitlines()[0]) or 0),inst,seq
