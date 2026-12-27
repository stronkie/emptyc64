#!/bin/bash
# cc.sh out.bin [-DDEMO ...] a.c b.c ...  : crt0 + util + game -> binary for &0100 (writes out.map too)
set -e; O=$1; shift; D=""; F=""; for a in "$@"; do case $a in -*) D="$D $a";; *) F="$F $a";; esac; done
T=$(mktemp -d); L="$CPCTK/lib"; (cd "$L"; sdasz80 -o $T/crt0.rel crt0.s)
one(){ sdcc -mz80 --std-c11 --opt-code-size --max-allocs-per-node ${ALLOCS:-3000} --disable-warning 126 --disable-warning 110 --disable-warning 158 -I"$L" -I. $D -S $1 -o $T/$2.asm && sed -i -E 's/^\tld\t(hl|de|bc),a$/\tCLR \1/' $T/$2.asm && python3 - $T/$2.asm <<'Q' && sdasz80 -plosgffw -o $T/$2.rel $T/$2.asm
import sys,re
s=open(sys.argv[1]).read()          # SDCC 4.2 slip: "ld hl,a" (A = 0) is not a Z80 instruction
s=re.sub(r'\tCLR (\w)(\w)',r'\tld\t\1,a\n\tld\t\2,a',s)
if 'util' not in sys.argv[1]:         # static names in the .map too (for cpctest.py)
    s='\n'.join('\t.globl '+n for n in dict.fromkeys(re.findall(r'(?m)^(_[a-zA-Z]\w*)::?$',s)))+'\n'+s
open(sys.argv[1],'w').write(s)
Q
}
R=""; for f in "$L/util.c" "$L/font4.c" $F; do b=$(basename $f .c); one $f $b & R="$R $T/$b.rel"; [ $(jobs -r|wc -l) -ge 2 ] && wait -n; done; wait
for r in $R; do [ -f $r ] || { echo "FAILED: $r"; exit 1; }; done
sdcc -mz80 --no-std-crt0 --code-loc 0x0100 --data-loc 0 $T/crt0.rel $R -o $T/o.ihx
cp $T/o.map "${O%.bin}.map"
python3 - $T/o.ihx $O "${O%.bin}.map" <<'P'
import sys,re
m={}
for l in open(sys.argv[1]):
    n=int(l[1:3],16);a=int(l[3:7],16);t=int(l[7:9],16)
    if t==0:
        for i in range(n): m[a+i]=int(l[9+2*i:11+2*i],16)
e=max(m); open(sys.argv[2],'wb').write(bytes(m.get(a,0) for a in range(0x100,e+1)))
s=open(sys.argv[3]).read(); g=lambda n:int(re.search(r'([0-9A-F]{8})\s+'+n+r'\b',s)[1],16)
end=max(g('s__BSS')+g('l__BSS'),g('s__INITIALIZED')+g('l__INITIALIZED'),g('s__DATA')+g('l__DATA'),e)
print(f"{sys.argv[2]}: code/data to &{e:04X}, RAM to &{end:04X}, free {0x9E00-end}")
if end>0x9E00: sys.exit('TOO BIG (limit &9E00)')
P
rm -rf $T
