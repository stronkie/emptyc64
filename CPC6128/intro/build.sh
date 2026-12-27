#!/bin/bash
# builds ssintro.bin (&0100)
. "$(dirname "$0")/../setup.sh" >/dev/null; cd "$CPCTK/intro"; python3 make_data.py && cc.sh ssintro.bin ssintro.c data.c
