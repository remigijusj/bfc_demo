import std/[os, parseopt, strformat, strutils]

import bfc/interpreter

type
  CliRunResult* = object
    exitCode*: int
    stdout*: string
    stderr*: string

const
  AppName = "bfc"
  AppVersion = "0.1.0"

proc usageText(): string =
  result = fmt"""
{AppName} {AppVersion}

Usage:
  {AppName} [options] <program.bf>
  {AppName} [options] --eval <program>

Options:
  -e, --eval <program>      Execute Brainfuck source passed on the command line.
  -i, --input <text>        Provide input consumed by ',' instructions.
      --cell-bits <n>       Cell width: 8, 16, or 32. Default: 8.
      --no-wrap             Raise an error on cell overflow/underflow.
      --max-steps <n>       Stop after n instructions. 0 disables the limit.
      --dump-memory <n>     Print the first n memory cells after execution.
  -h, --help                Show this help text.
  -V, --version             Show the program version.
"""

proc parseNonNegativeInt(value, optionName: string): int =
  try:
    result = parseInt(value)
  except ValueError:
    raise newException(BrainfuckError, "invalid integer for " & optionName & ": " & value)
  if result < 0:
    raise newException(BrainfuckError, optionName & " cannot be negative")

proc parseCellBits(value: string): int =
  let bits = parseNonNegativeInt(value, "--cell-bits")
  if bits notin [8, 16, 32]:
    raise newException(BrainfuckError, "cell bits must be one of: 8, 16, 32")
  bits

proc runCli*(
  args: seq[string],
  stdinReader: InputReader = nil,
  stdoutWriter: OutputWriter = nil
): CliRunResult =
  var parser = initOptParser(
    args,
    shortNoVal = {'h', 'V'},
    longNoVal = @["help", "version", "no-wrap"]
  )
  var sourcePath = ""
  var inlineProgram = ""
  var config = defaultRuntimeConfig()
  var inputText = ""
  var hasInputText = false
  var dumpMemory = 0

  try:
    while true:
      parser.next()
      case parser.kind
      of cmdEnd:
        break
      of cmdShortOption, cmdLongOption:
        case parser.key
        of "":
          discard
        of "h", "help":
          result.stdout = usageText()
          return
        of "V", "version":
          result.stdout = AppVersion & "\n"
          return
        of "e", "eval":
          inlineProgram = parser.val
        of "i", "input":
          inputText = parser.val
          hasInputText = true
        of "cell-bits":
          config.cellBits = parseCellBits(parser.val)
        of "no-wrap":
          config.wrapCells = false
        of "max-steps":
          config.maxSteps = parseNonNegativeInt(parser.val, "--max-steps")
        of "dump-memory":
          dumpMemory = parseNonNegativeInt(parser.val, "--dump-memory")
        else:
          raise newException(BrainfuckError, "unknown option: " & parser.key)
      of cmdArgument:
        if sourcePath.len > 0:
          raise newException(BrainfuckError, "only one Brainfuck file can be provided")
        sourcePath = parser.key

    if inlineProgram.len > 0 and sourcePath.len > 0:
      raise newException(BrainfuckError, "choose either a file path or --eval, not both")
    if inlineProgram.len == 0 and sourcePath.len == 0:
      raise newException(BrainfuckError, "missing Brainfuck source; pass a file or --eval")

    let source =
      if inlineProgram.len > 0:
        inlineProgram
      else:
        if not fileExists(sourcePath):
          raise newException(BrainfuckError, "file not found: " & sourcePath)
        readFile(sourcePath)

    var bufferedInputPos = 0

    proc readInput(): int =
      if hasInputText:
        if bufferedInputPos >= inputText.len:
          return -1
        let value = ord(inputText[bufferedInputPos])
        inc(bufferedInputPos)
        return value

      if stdinReader == nil:
        return -1
      stdinReader()

    let state = executeWithIo(source, readInput, stdoutWriter, config)

    if stdoutWriter == nil:
      result.stdout = state.output

    if dumpMemory > 0:
      let line = "memory: " & formatTape(state, dumpMemory) & "\n"
      if stdoutWriter == nil:
        result.stdout.add(line)
      else:
        for ch in line:
          stdoutWriter(ch)
  except BrainfuckError as exc:
    result.exitCode = 1
    result.stderr = exc.msg & "\n"
  except IOError as exc:
    result.exitCode = 1
    result.stderr = exc.msg & "\n"

proc runMain*() =
  proc stdinChar(): int =
    try:
      ord(stdin.readChar())
    except EOFError:
      -1

  proc stdoutChar(ch: char) =
    stdout.write(ch)

  let outcome = runCli(commandLineParams(), stdinChar, stdoutChar)
  if outcome.stdout.len > 0:
    stdout.write(outcome.stdout)
  if outcome.stderr.len > 0:
    stderr.write(outcome.stderr)
  quit(outcome.exitCode)
