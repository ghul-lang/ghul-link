#!/usr/bin/env bash
# Links each program in tests/programs/ from the objects and archives that ghul gives
# LLD, and checks that it does what LLD's executable does. Needs ghul on the PATH, and
# the linker, which `ghul build` in command/ makes. With names, runs only those programs.
#
# --dotnet, given first, also links each program with the linker built for .NET, and checks
# that it writes the same bytes. It needs `ghul build --target dotnet` in command/.
#
# GHUL_LLVM names the ghul-llvm to use: the newest one ghul has fetched if it isn't set.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
linker="${GHUL_LINK:-$here/command/out/native/ghul-link}"
store="${XDG_CACHE_HOME:-$HOME/.cache}/ghul-cli/tools/ghul-llvm"
GHUL_LLVM="${GHUL_LLVM:-$(find "$store" -path '*/bin/ghul-llvm' 2>/dev/null | sort -V | tail -n 1)}"
[[ -x "$GHUL_LLVM" ]] || { echo "ghul-llvm isn't there: run ghul install llvm, or set GHUL_LLVM"; exit 1; }
dotnet_linker=
if [[ "${1:-}" == --dotnet ]]; then
    shift
    dotnet_linker="$here/command/out/dotnet/ghul-link.exe"
    [[ -f "$dotnet_linker" ]] || { echo "the linker isn't built for .NET"; exit 1; }
fi

export here linker dotnet_linker GHUL_LLVM

check() {
    local name="$1" work="$here/out/programs/$1" word skip= inputs=() a b
    rm -rf "$work"
    mkdir -p "$work/src"
    cp "$here/tests/programs/$name.ghul" "$work/src/"
    cat > "$work/ghul-project.json" <<JSON
{
    "name": "$name", "kind": "program", "targets": ["native"], "sources": ["src/*.ghul"],
    "dependencies": { "ghul-runtime": { "version": ">=63.18.1" } }
}
JSON

    # Stands for ghul-llvm, and keeps the object and the command that LLD is given.
    printf '#!/bin/sh\nexec "%s" "$@" --keep -v 2> "%s"\n' "$GHUL_LLVM" "$work/link.txt" > "$work/ghul-llvm"
    chmod +x "$work/ghul-llvm"

    cd "$work"
    GHUL_LLVM="$work/ghul-llvm" ghul build > build.log 2>&1 || { echo "failed: $name doesn't build"; tail -n 5 build.log; return 1; }

    for word in $(grep -a '^ld.lld -static' link.txt); do
        case "$skip$word" in
            -o|-z) skip=1 ;;
            1*) skip= ;;
            *.o|*.a) inputs+=("$word") ;;
        esac
    done

    [[ ${#inputs[@]} != 0 ]] || { echo "failed: $name wasn't linked by LLD"; return 1; }
    mkdir -p linked
    "$linker" -o "linked/$name" "${inputs[@]}" || { echo "failed: $name doesn't link"; return 1; }

    a=0; (cd out/native && timeout 20 "./$name") > lld.out 2>&1 || a=$?
    b=0; (cd linked && timeout 20 "./$name") > ghul-link.out 2>&1 || b=$?

    if [[ $a != "$b" ]] || ! diff lld.out ghul-link.out; then
        echo "failed: $name ends with $b, and LLD's ends with $a"
        return 1
    fi

    if [[ -n "$dotnet_linker" ]]; then
        dotnet "$dotnet_linker" -o "linked/$name.dotnet" "${inputs[@]}" || { echo "failed: $name doesn't link on .NET"; return 1; }
        cmp "linked/$name" "linked/$name.dotnet" || { echo "failed: $name is linked differently on .NET"; return 1; }
    fi

    echo "passed: $name"
}
export -f check

if [[ $# == 0 ]]; then
    set -- $(cd "$here/tests/programs" && ls *.ghul | sed 's/\.ghul$//')
fi

printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'check {}'
