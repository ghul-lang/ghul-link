# ghul-link

A static linker for x86-64 Linux, written in ghūl. A spike: it links what ghul-llvm hands LLD today
into an executable that behaves the same.

```sh
COMPILER=<native ghūl compiler> GHUL_LLVM=<ghul-llvm> LIBRARIES=<response file of runtime sources> ./build.sh
out/ghul-link [--no-merge] [--times] [--base 0x200000] -o program crt1.o crti.o program.o libghul.a ... libc.a crtn.o
```

Archives are searched as one group, whatever their order. Give `crt1.o` and `crti.o` first and `crtn.o` last.

`--base` is the address the program is loaded at. Only position-independent code can be above 2 GB.
`__eh_frame_hdr_start` is the address of the unwind table's index, for a program with its own unwinder.

## layout

- `src/input.ghul`: reads objects and archives, and resolves symbols.
- `src/linker.ghul`: finds what the program reaches, lays it out, applies relocations and writes the file.
- `src/output.ghul`: output sections, and strings and constants kept once.
- `src/frames.ghul`: the unwind table and its index.
- `src/bytes.ghul`: names and integers in the input, and the file being written.

## not supported

- shared libraries, position-independent executables, linker scripts, other processors
- common symbols, indirect functions, compressed debugging information
- making the relocated data read-only after startup (`GNU_RELRO`), which LLD does
