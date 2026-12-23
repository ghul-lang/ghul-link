#!/usr/bin/env bash
# Builds out/ghul-link. COMPILER is a native ghūl compiler, GHUL_LLVM the
# ghul-llvm it uses, and LIBRARIES a response file naming the runtime's sources.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
mkdir -p out
"$COMPILER" --target native --optimise 2 -o out/ghul-link @"$LIBRARIES" ${EXTRA:-} src/*.ghul
