# ghul-link

A static linker for x86-64 Linux, written in [ghūl](https://ghul.dev). It links the objects and archives of a
native ghūl program into an executable, in place of LLD. You can run it from the command line, or call it from
a ghūl program.

It is experimental. It links what the ghūl compiler and its C library produce, and it isn't a replacement for a
general linker.

## running it

You need the [`ghul`](https://ghul.dev/ghul-command) command, on x86-64 Linux. To build the linker:

```sh
cd command
ghul build
```

This writes `command/out/native/ghul-link`. To link a program that uses a C library, give `crt1.o` and `crti.o`
first and `crtn.o` last:

```sh
ghul-link -o program crt1.o crti.o program.o libghul.a libc.a crtn.o
```

You can give archives in any order, because the linker searches them as one group. The program starts at
`_start`.

| option | effect |
| --- | --- |
| `-o <file>` | the executable to write, `a.out` if you leave it out |
| `--base <address>` | the address the program is loaded at, in hexadecimal and a multiple of 4096: `0x200000` if you leave it out. Code loaded above 2 GB must be position independent |
| `--no-merge` | keeps every copy of a repeated string or constant |
| `--times` | prints how long each step takes |

The linker leaves out sections that the program can't reach. It defines these symbols if the program refers to
them: `__ehdr_start`, `etext`, `edata`, `end`, `__bss_start`, `_GLOBAL_OFFSET_TABLE_`, and the start and end of
`.preinit_array`, `.init_array`, `.fini_array` and `.eh_frame_hdr`. `__eh_frame_hdr_start` is the address of the
unwind table's index, for a program with its own unwinder. `etext` is the end of the program's last section of code.

If a section's name is a C identifier, such as `my_table`, the linker also defines `__start_my_table` and
`__stop_my_table`, the start and end of that section.

## calling it from a program

`ghul-link` is a source library: the `ghul` command fetches it and compiles it into your program. Name it in
your `ghul-project.json`:

```json
{
    "name": "my-linker",
    "targets": ["native"],
    "sources": ["*.ghul"],
    "dependencies": {
        "ghul-runtime": { "version": ">=63.18.1" },
        "ghul-link": {
            "git": "https://github.com/ghul-lang/ghul-link",
            "version": ">=0.1.0"
        }
    }
}
```

```ghul
use default

try
    // Keep one copy of each repeated string, and load the program at the usual address.
    let linker = Link.LINKER(true, long(Link.BASE))

    linker.link(["start.o", "program.o"], "program")
catch e: Link.LinkException
    write_line("can't link: {e.message}")
yrt
```

To link objects that are in memory, call `linker.add(name, bytes)` for each object or archive, then
`linker.finish()`, which returns the executable's bytes. Make a new `LINKER` for each executable.

To link code that a running program loads, such as a plugin, tell the linker what the program has already:

```ghul
let linker = Link.LINKER(true, 0x4000_0000L)

linker.entry = "start_plugin"
linker.keeps_everything = true
linker.add("plugin.o", plugin)
linker.define("write_text", write_text_address)

let executable = linker.finish()

for (name, address) in linker.definitions do
    write_line("{name} is loaded at {address:X}")
od
```

- `entry` is the function to start at, in place of `_start`.
- `keeps_everything` keeps code and data that the entry doesn't reach.
- `define` gives the address of something that is in memory already. You can't use it for a thread-local variable.
- `definitions` has the names that the executable defines, so you can pass them to `define` for the next one.

The linker makes an ordinary executable, for the address you choose. Your program has to load it there. Direct
calls and references only reach addresses that are less than 2 GB away. Code compiled to go through the global
offset table reaches any address.

A WebAssembly program can use `add` and `finish`. `link` throws `LinkException` there after it writes the file,
because it can't make the file executable.

## what it doesn't support

- shared libraries, position-independent executables, linker scripts and other processors
- common symbols, indirect functions, thin archives, `.ctors` and `.dtors`
- compressed sections, and sections that are both writable and executable

If an input uses one of these, or is damaged, the linker writes a message that names the file, ends with status
1, and doesn't write an executable.

The linker doesn't make relocated data read-only once the program has started (`GNU_RELRO`), and it doesn't
report that when it links.

## testing

```sh
(cd tests && ghul test)
(cd command && ghul build)
tests/programs.sh
```

`ghul test` links small objects that the tests make, some of them damaged, and runs the results.
`tests/programs.sh` builds the programs in `tests/programs/` with LLD, links them again with `ghul-link`, and
checks that both executables do the same.

The linker writes the same bytes when it runs on .NET. To check that too, run `ghul build --target dotnet` in
`command/`, then `tests/programs.sh --dotnet`.

## layout

- `src/input.ghul`: reads and checks objects and archives, and resolves symbols.
- `src/linker.ghul`: finds what the program reaches, lays it out, applies relocations and writes the file.
- `src/output.ghul`: output sections, and strings and constants kept once.
- `src/frames.ghul`: the unwind table and its index.
- `src/bytes.ghul`: names and integers in the input, and the file being written.
- `command/`: the command-line program.
