import std/[os, strutils, unittest]

import bfc/cli
import bfc/interpreter

suite "Brainfuck interpreter":
  test "hello world program produces output":
    let source = "++++++++++[>+++++++>++++++++++>+++>+<<<<-]>++.>+.+++++++..+++.>++." &
      "<<+++++++++++++++.>.+++.------.--------.>+.>."
    let state = executeString(source)
    check state.output == "Hello World!\n"

  test "echo program reads input":
    let state = executeString(",[.,]", "abc")
    check state.output == "abc"

  test "pointer underflow fails":
    expect BrainfuckError:
      discard executeString("<")

  test "no wrap mode rejects overflow":
    var config = defaultRuntimeConfig()
    config.wrapCells = false
    let source = repeat('+', 256)
    expect BrainfuckError:
      discard executeString(source, config = config)

  test "loops modify memory as expected":
    let state = executeString("++[>+++<-]>.")
    check state.output == "\x06"
    check state.pointer == 1
    check state.tape[1] == 6'u32

suite "CLI":
  test "help renders usage":
    let result = runCli(@["--help"])
    check result.exitCode == 0
    check "Usage:" in result.stdout

  test "eval runs inline program":
    let result = runCli(@["--eval", "+++++ +++++ ."])
    check result.exitCode == 0
    check result.stdout == "\n"

  test "dump memory appends memory snapshot":
    let result = runCli(@["--eval", "++>+++<", "--dump-memory", "2"])
    check result.exitCode == 0
    check result.stdout == "memory: *2 3\n"

  test "file execution works":
    let path = getTempDir() / "sample.bf"
    writeFile(path, "+++++++++++++++++++++++++++++++++.")
    defer:
      removeFile(path)

    let result = runCli(@[path])
    check result.exitCode == 0
    check result.stdout == "!"

  test "bundled hello example works":
    let result = runCli(@["examples/hello.bf"])
    check result.exitCode == 0
    check result.stdout == "Hello World!\n"

  test "bundled countdown example works":
    let result = runCli(@["examples/countdown.bf"])
    check result.exitCode == 0
    check result.stdout == "54321"

  test "bundled exclaim example works":
    let result = runCli(@["examples/exclaim.bf"])
    check result.exitCode == 0
    check result.stdout == "!"

  test "bundled abc example works":
    let result = runCli(@["examples/abc.bf"])
    check result.exitCode == 0
    check result.stdout == "ABC"

  test "bundled echo3 example works":
    let result = runCli(@["examples/echo3.bf", "--input", "xyz"])
    check result.exitCode == 0
    check result.stdout == "xyz"

  test "bundled memory demo works":
    let result = runCli(@["examples/memory_demo.bf", "--dump-memory", "3"])
    check result.exitCode == 0
    check result.stdout == "memory: *2 3 5\n"

  test "missing source fails":
    let result = runCli(@[])
    check result.exitCode == 1
    check "missing Brainfuck source" in result.stderr
