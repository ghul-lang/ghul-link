#!/usr/bin/env bash
# mk.sh <directory>: builds a test program's object and LLD's executable of it.
. ~/.cache/ghul-work/t1444/env.sh; cd "$W/$1"
GHUL_LLVM=$W/keep-llvm $W/ghul --target native --optimise 2 -o $1.lld @$W/self/libraries.rsp $1.ghul 2>&1 | grep error
