# ghul-link

A static linker for x86-64 Linux, written in [ghūl](https://ghul.dev). It links the objects and archives of a
native ghūl program into an executable, in place of LLD. It is experimental: ghūl's own builds don't use it.

## building

You need the [`ghul`](https://ghul.dev/ghul-command) command, on x86-64 Linux:

```sh
ghul build
```

This writes `out/native/ghul-link`.

## using it

```sh
ghul-link -o program crt1.o crti.o program.o libghul.a libc.a crtn.o
```

Give `crt1.o` and `crti.o` first and `crtn.o` last, if you link with a C library. You can give archives in any
order, because the linker searches them as one group. The program starts at `_start`.

| option | effect |
| --- | --- |
| `-o <file>` | the executable to write, `a.out` if you leave it out |
| `--base <address>` | the address the program is loaded at, in hexadecimal and a multiple of 4096: `0x200000` if you leave it out. Code loaded above 2 GB must be position independent |
| `--no-merge` | keeps every copy of a repeated string or constant |
| `--times` | prints how long each step takes |

The linker leaves out sections that the program can't reach. It defines these symbols if the program refers to
them: `__ehdr_start`, `etext`, `edata`, `end`, `__bss_start`, `_GLOBAL_OFFSET_TABLE_`, and the start and end of
`.preinit_array`, `.init_array`, `.fini_array` and `.eh_frame_hdr`. `__eh_frame_hdr_start` is the address of the
unwind table's index, for a program with its own unwinder.

## what it doesn't support

- shared libraries, position-independent executables, linker scripts and other processors
- common symbols, indirect functions, thin archives, `.ctors` and `.dtors`
- compressed sections, and sections that are both writable and executable
- making relocated data read-only once the program has started (`GNU_RELRO`)

If an input uses something in the first three lines, or is damaged, the linker writes a message that names the
file, ends with status 1, and doesn't write an executable. It doesn't report the last one.

## testing

```sh
ghul test
tests/programs.sh
```

`ghul test` links small objects that the tests make, some of them damaged, and runs the results.
`tests/programs.sh` builds the programs in `tests/programs/` with LLD, links them again with `ghul-link`, and
checks that both executables do the same.

## layout

- `src/input.ghul`: reads and checks objects and archives, and resolves symbols.
- `src/linker.ghul`: finds what the program reaches, lays it out, applies relocations and writes the file.
- `src/output.ghul`: output sections, and strings and constants kept once.
- `src/frames.ghul`: the unwind table and its index.
- `src/bytes.ghul`: names and integers in the input, and the file being written.
