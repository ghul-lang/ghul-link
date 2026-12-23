# Cloud code review brief

What this repository is, and what to watch for in it. Everything else - what PR
context is available, how to post a review, what makes a finding worth raising,
comment hygiene, PR-description shape, the versioning mechanism - comes from the
review workflow's runtime notes. Don't restate it here: this file is read first,
so a stale copy would silently override the current text.

## What this repo is

`ghul-link` is a static linker for x86-64 Linux, written in ghūl. `src/` is a
source library: a project names this repository in its `ghul-project.json`, and
`ghul` compiles the library into the program. A release is a git tag. `command/`
is the command-line program, and uses the library as any other project does.

`src/input.ghul` reads and checks objects and archives. `src/linker.ghul`
resolves, lays out, relocates and writes. `src/output.ghul` has the output
sections and merged constants, and `src/frames.ghul` the unwind table.

## What to watch for here

- **Never a wrong executable.** Input the linker can't handle, or that is
  damaged, gives a `LinkException` whose message names the input. A new
  unsupported case is refused, not ignored.
- **No other exception for bad input.** Every offset, count and index from a file
  is checked before it is used, sums that could overflow included.
- **The same input gives the same bytes**, on native and on .NET. A sort has an
  order for equal items, text is compared by its characters' values and not by a
  culture, and nothing goes through a map or a set in its own order.
- **`src/` is only a library.** It doesn't print, doesn't have an entry function,
  and compiles for native and .NET without warnings.
- **The README stays true**, its list of what isn't supported above all.

## Versioning

Major means a consumer's existing program stops compiling. Minor means
additions. Patch is a fix that a correct program can't tell apart.
