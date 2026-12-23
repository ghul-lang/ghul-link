#!/usr/bin/env bash
# try.sh <directory> <object>: links a program with both, runs both and compares.
. ~/.cache/ghul-work/t1444/env.sh
cd "$W/$1"
LIBS="$SYS/libghul.a $SYS/libtommath.a $SYS/libgc-parallel.a $SYS/libbacktrace.a $SYS/libunwind.a $SYS/libc.a $SYS/libclang_rt.builtins.a"
~/src/ghul-language/ghul-link/out/ghul-link ${FLAGS:-} -o $1.gl $SYS/crt1.o $SYS/crti.o $1.lld.o $LIBS $SYS/crtn.o || exit 1
ls -l $1.gl $1.lld | awk '{print $5, $9}'
[ "$1" = self ] && exit
timeout 20 ./$1.lld > lld.out 2>&1; a=$?; timeout 20 ./$1.gl > gl.out 2>&1; b=$?
sed -i "s/$1\.gl/$1.lld/g" gl.out
echo "status $a $b"; diff lld.out gl.out > diff.txt && echo "same output" || head -20 diff.txt
