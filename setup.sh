#!/bin/sh
# setup.sh - get the Stronkie Soft C64 tools ready (once per session, ~1 minute)
#   . /home/claude/c64-toolkit/setup.sh
# Installs: 64tass (assembler), VICE (x64sc emulator + c1541 disk tool), Xvfb,
# py65 (6502 emulator for the cruncher check), Pillow; fetches the C64 + 1541
# ROMs from the VICE project's GitHub mirror into ~/.local/share/vice.
TK="$(cd "$(dirname "${0:-.}")" 2>/dev/null && pwd)"
[ -f "$TK/setup.sh" ] || TK="$(pwd)"
need=""
for b in 64tass x64sc c1541 xvfb-run; do command -v $b >/dev/null 2>&1 || need=1; done
if [ -n "$need" ]; then
  (apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq 64tass vice xvfb) >/dev/null 2>&1
fi
python3 -c "import py65, PIL" 2>/dev/null || pip install -q --break-system-packages py65 pillow >/dev/null 2>&1
R=https://raw.githubusercontent.com/VICE-Team/svn-mirror/main/vice/data
V="$HOME/.local/share/vice"
mkdir -p "$V/C64" "$V/DRIVES"
for f in C64/kernal-901227-03.bin C64/basic-901226-01.bin C64/chargen-901225-01.bin \
         DRIVES/dos1541-325302-01+901229-05.bin DRIVES/dos1541ii-251968-03.bin; do
  [ -s "$V/$f" ] || curl -sSfL -o "$V/$f" "$R/$f" || echo "could not fetch $f"
done
export C64_TK="$TK"
export PATH="$TK/tools:$PATH"
chmod +x "$TK"/tools/*.py "$TK"/intro/build.sh "$TK"/templates/game/build.sh 2>/dev/null
echo "c64-toolkit ready: $(64tass --version 2>&1 | head -1 | cut -c1-40), $(x64sc --version 2>/dev/null | head -1 | cut -c1-30), c1541, ROMs in $V"
