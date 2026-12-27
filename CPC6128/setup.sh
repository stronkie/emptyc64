#!/bin/bash
# . setup.sh  - everything for CPC 6128 games: SDCC, rasm's ZX0 packer, Caprice32 with the test harness
CPCTK="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; export CPCTK
which sdcc >/dev/null || (apt-get update; apt-get install -y sdcc libsdl2-dev libfreetype-dev libpng-dev zlib1g-dev) >/dev/null 2>&1
python3 -c "import PIL,numpy" 2>/dev/null || pip install --break-system-packages pillow numpy >/dev/null 2>&1
EXT=${EXT:-/home/claude/ext}; mkdir -p $EXT "$CPCTK/tools/bin"
[ -d $EXT/rasm ] || git clone -q --depth 1 https://github.com/EdouardBERGE/rasm $EXT/rasm
[ -d $EXT/caprice32 ] || git clone -q --depth 1 https://github.com/ColinPitrat/caprice32 $EXT/caprice32
if [ ! -x "$CPCTK/tools/bin/salvador" ]; then S=$EXT/rasm/salvador/src; D=$EXT/rasm/apultra-master/src/libdivsufsort
 gcc -O2 -w -I$S -I$S/libdivsufsort/include -I$D/include "$CPCTK/tools/zx0main.c" $S/shrink.c $S/expand.c $S/matchfinder.c $D/lib/*.c -o "$CPCTK/tools/bin/salvador"; fi
export CAP32=$EXT/caprice32
if ! grep -q CAPSCRIPT $CAP32/src/cap32.cpp || [ ! -x $CAP32/cap32 ]; then python3 "$CPCTK/tools/patch_cap32.py" $CAP32; (cd $CAP32; make -j2 >/dev/null 2>&1); fi
export PATH="$CPCTK/tools:$PATH"; chmod +x "$CPCTK"/tools/*.py "$CPCTK"/tools/*.sh 2>/dev/null
echo "CPC6128 toolkit ready: $CPCTK"
