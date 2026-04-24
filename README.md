# bfc

`bfc` is a Brainfuck interpreter written in Nim. It can run `.bf` files or inline Brainfuck source from the command line.

## Features

- Runs Brainfuck from a file or from `--eval`.
- Ignores any non-Brainfuck characters in the source.
- Uses an auto-growing tape that expands to the right as needed.
- Rejects moves to the left of cell `0`.
- Uses 8-bit wrapping cells by default.
- Supports `8`, `16`, or `32` bit cells with `--cell-bits`.
- Can disable wrapping with `--no-wrap`.
- Can stop runaway programs with `--max-steps`.
- Can print a memory snapshot with `--dump-memory`.
- Treats end-of-input as `0`.

## Project Layout

- `src/bfc/interpreter.nim`: Brainfuck runtime.
- `src/bfc/cli.nim`: command line parsing and program execution.
- `src/bfc.nim`: executable entrypoint.
- `tests/test_bfc.nim`: unit tests.
- `examples/`: sample Brainfuck programs.
- `bfc.nimble`: Nimble package file and test task.

## Build

Build a release binary:

```bash
mkdir -p bin
nim c -d:release --path:src -o:bin/bfc src/bfc.nim
```

Run it:

```bash
./bin/bfc examples/hello.bf
```

## Test

Direct Nim command:

```bash
nim c -r --nimcache:nimcache/tests --path:src tests/test_bfc.nim
```

Nimble task:

```bash
nimble test
```

## Usage

```text
bfc [options] <program.bf>
bfc [options] --eval <program>
```

### Options

- `-e`, `--eval <program>`: execute Brainfuck source passed on the command line.
- `-i`, `--input <text>`: provide input for `,` instructions.
- `--cell-bits <n>`: set cell width to `8`, `16`, or `32`.
- `--no-wrap`: fail on overflow or underflow instead of wrapping.
- `--max-steps <n>`: stop after `n` executed instructions. `0` disables the limit.
- `--dump-memory <n>`: print the first `n` memory cells after execution.
- `-h`, `--help`: print help.
- `-V`, `--version`: print version.

## Examples

### `examples/hello.bf`

Classic Hello World.

```bash
./bin/bfc examples/hello.bf
```

Expected output:

```text
Hello World!
```

### `examples/countdown.bf`

Prints `54321`.

```bash
./bin/bfc examples/countdown.bf
```

### `examples/exclaim.bf`

Prints a single `!`.

```bash
./bin/bfc examples/exclaim.bf
```

### `examples/abc.bf`

Prints `ABC`.

```bash
./bin/bfc examples/abc.bf
```

### `examples/echo3.bf`

Reads exactly three input bytes and echoes them back.

```bash
./bin/bfc examples/echo3.bf --input xyz
```

Expected output:

```text
xyz
```

### `examples/memory_demo.bf`

Does not print text. It sets a few cells so `--dump-memory` can show the tape state.

```bash
./bin/bfc examples/memory_demo.bf --dump-memory 3
```

Expected output:

```text
memory: *2 3 5
```

## Inline Programs

Run Brainfuck directly from the command line:

```bash
./bin/bfc --eval "+++++ +++++ ."
```

Use inline input:

```bash
./bin/bfc --eval ",[.,]" --input hello
```

## Runtime Behavior

- The tape starts as one zeroed cell.
- The pointer starts at cell `0`.
- Moving left from cell `0` is an error.
- When input is exhausted, `,` stores `0`.
- With wrapping enabled, cells wrap modulo the selected cell width.
- With `--no-wrap`, overflow and underflow are runtime errors.
- Brackets are validated before execution starts.
