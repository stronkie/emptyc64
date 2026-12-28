#!/bin/bash
# cc.sh out.bin [-DDEMO ...] a.c b.c ...  : crt0 + util + game -> binary for &0100 (writes out.map too)
set -e; O=$1; shift; D=""; F=""; for a in "$@"; do case $a in -*) D="$D $a";; *) F="$F $a";; esac; done
T=$(mktemp -d); L="$CPCTK/lib"; (cd "$L"; sdasz80 -o $T/crt0.rel crt0.s)
one(){ sdcc -mz80 --std-c11 --opt-code-size --max-allocs-per-node ${ALLOCS:-3000} --disable-warning 126 --disable-warning 110 --disable-warning 158 -I"$L" -I. $D -S $1 -o $T/$2.asm && sed -i -E 's/^\tld\t(hl|de|bc),a$/\tCLR \1/' $T/$2.asm && python3 - $T/$2.asm <<'Q' && sdasz80 -plosgffw -o $T/$2.rel $T/$2.asm
import sys,re
s=open(sys.argv[1]).read()          # SDCC 4.2 slip: "ld hl,a" (A = 0) is not a Z80 instruction
s=re.sub(r'\tCLR (\w)(\w)',r'\tld\t\1,a\n\tld\t\2,a',s)
R8=dict(b=0,c=1,d=2,e=3,a=7)         # ld d,iyh and friends: the assembler does not know them
s=re.sub(r'\tld\t([a-e]),\s*iy([hl])\b',lambda m:'\t.db\t0xFD,0x%02X'%(0x44+8*R8[m[1]]+(m[2]=='l')),s)
if 'util' not in sys.argv[1]:         # static names in the .map too (for cpctest.py)
    s='\n'.join('\t.globl '+n for n in dict.fromkeys(re.findall(r'(?m)^(_[a-zA-Z]\w*)::?$',s)))+'\n'+s
if '_ov_begin' in s:                  # overlays: everything between void ov_begin1(void) and void ov_end1(void) goes in area _OV1
    o=[]; n=0
    for l in s.split('\n'):
        m=re.match(r'_ov_(begin|end)(\d)::?$',l)
        if m: n=int(m[2]) if m[1]=='begin' else 0; o.append('\t.area\t'+('_OV%d'%n if n else '_CODE'))
        if n and re.match(r'\s*\.area\s+_(CODE|OV\d)',l): l='\t.area\t_OV%d'%n
        o.append(l)
    s='\n'.join(o); ar={}; c='0'; use=[]                # a part may not call another part
    for l in o:
        m=re.match(r'\s*\.area\s+_(CODE|OV(\d))',l); c=(m[2] or '0') if m else c
        m=re.match(r'(_\w+):',l)
        if m: ar[m[1]]=c; f=m[1]
        for w in re.findall(r'(?<![\w])(_\w+)',l.split(';')[0]) if l[:1]=='\t' and '.globl' not in l else (): use.append((c,f if ar else '',w))
    bad={(f,w) for c,f,w in use if c!='0' and ar.get(w,'0') not in('0',c)}
    if bad: sys.exit('overlay calls another overlay: '+str(sorted(bad)))
open(sys.argv[1],'w').write(s)
Q
}
R=""; for f in "$L/util.c" "$L/font4.c" $F; do b=$(basename $f .c); one $f $b & R="$R $T/$b.rel"; [ $(jobs -r|wc -l) -ge 2 ] && wait -n; done; wait
for r in $R; do [ -f $r ] || { echo "FAILED: $r"; exit 1; }; done
OV=""; for n in 1 2 3 4 5 6 7; do grep -qs "ov_begin$n" $F && OV="$OV -Wl-b_OV$n=0x${n}8000"; done
sdcc -mz80 --no-std-crt0 --code-loc 0x0100 --data-loc 0 $OV $T/crt0.rel $R -o $T/o.ihx
cp $T/o.map "${O%.bin}.map"
python3 - $T/o.ihx $O "${O%.bin}.map" <<'P'
import sys,re
m={}; hi=0; ov={}
for l in open(sys.argv[1]):
    n=int(l[1:3],16);a=int(l[3:7],16);t=int(l[7:9],16)
    if t==4: hi=int(l[9:13],16)
    if t==0:
        for i in range(n): (ov.setdefault(hi,{}) if hi else m)[a+i]=int(l[9+2*i:11+2*i],16)
import glob,os
for f in glob.glob(sys.argv[2][:-4]+'.ov?'): os.remove(f)
for k,v in ov.items(): d=bytes(v.get(a,0) for a in range(0x8000,max(v)+1)); open(sys.argv[2][:-4]+f'.ov{k}','wb').write(d); print(f'overlay {k}: {len(d)} bytes (limit 7680)'); assert len(d)<=7680,'overlay too big'
e=max(m); open(sys.argv[2],'wb').write(bytes(m.get(a,0) for a in range(0x100,e+1)))
s=open(sys.argv[3]).read(); g=lambda n:int(re.search(r'([0-9A-F]{8})\s+'+n+r'\b',s)[1],16)
end=max(g('s__BSS')+g('l__BSS'),g('s__INITIALIZED')+g('l__INITIALIZED'),g('s__DATA')+g('l__DATA'),e)
print(f"{sys.argv[2]}: code/data to &{e:04X}, RAM to &{end:04X}, free {(0x8000 if ov else 0x9E00)-end}")
if end>(0x8000 if ov else 0x9E00): sys.exit('TOO BIG (limit &%s)'%('8000' if ov else '9E00'))
P
rm -rf $T
