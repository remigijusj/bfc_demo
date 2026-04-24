import std/[strutils]

type
  BrainfuckError* = object of CatchableError

  RuntimeConfig* = object
    cellBits*: range[8 .. 32]
    wrapCells*: bool
    maxSteps*: int

  ExecutionState* = object
    tape*: seq[uint32]
    pointer*: int
    steps*: int
    output*: string

  InputReader* = proc(): int {.closure.}
  OutputWriter* = proc(ch: char) {.closure.}

const
  BrainfuckOps = {'>', '<', '+', '-', '.', ',', '[', ']'}

func defaultRuntimeConfig*(): RuntimeConfig =
  RuntimeConfig(cellBits: 8, wrapCells: true, maxSteps: 0)

func maskFor(bits: int): uint32 =
  if bits == 32:
    high(uint32)
  else:
    (1'u32 shl bits) - 1'u32

proc normalizeProgram(source: string): string =
  result = newStringOfCap(source.len)
  for ch in source:
    if ch in BrainfuckOps:
      result.add(ch)

proc buildJumpTable(program: string): seq[int] =
  result = newSeq[int](program.len)
  var stack: seq[int] = @[]

  for idx, ch in program:
    case ch
    of '[':
      stack.add(idx)
    of ']':
      if stack.len == 0:
        raise newException(BrainfuckError, "unmatched closing bracket at instruction " & $idx)
      let openIdx = stack.pop()
      result[openIdx] = idx
      result[idx] = openIdx
    else:
      discard

  if stack.len > 0:
    raise newException(BrainfuckError, "unmatched opening bracket at instruction " & $stack[^1])

proc ensureTapeCell(tape: var seq[uint32], pointer: int) =
  if pointer >= tape.len:
    tape.setLen(pointer + 1)

proc incrementCell(tape: var seq[uint32], pointer: int, config: RuntimeConfig, mask: uint32) =
  let current = tape[pointer]
  if config.wrapCells:
    tape[pointer] = (current + 1'u32) and mask
  else:
    if current == mask:
      raise newException(BrainfuckError, "cell overflow at pointer " & $pointer)
    tape[pointer] = current + 1'u32

proc decrementCell(tape: var seq[uint32], pointer: int, config: RuntimeConfig, mask: uint32) =
  let current = tape[pointer]
  if config.wrapCells:
    tape[pointer] = (current - 1'u32) and mask
  else:
    if current == 0'u32:
      raise newException(BrainfuckError, "cell underflow at pointer " & $pointer)
    tape[pointer] = current - 1'u32

proc executeWithIo*(
  source: string,
  inputReader: InputReader = nil,
  outputWriter: OutputWriter = nil,
  config: RuntimeConfig = defaultRuntimeConfig()
): ExecutionState =
  if config.cellBits notin 8 .. 32:
    raise newException(BrainfuckError, "cell bits must be between 8 and 32")
  if config.maxSteps < 0:
    raise newException(BrainfuckError, "max steps cannot be negative")

  let program = normalizeProgram(source)
  let jumps = buildJumpTable(program)
  let mask = maskFor(config.cellBits)

  result = ExecutionState(tape: @[0'u32], pointer: 0, steps: 0, output: "")

  var ip = 0
  while ip < program.len:
    if config.maxSteps > 0 and result.steps >= config.maxSteps:
      raise newException(BrainfuckError, "maximum step count exceeded")

    ensureTapeCell(result.tape, result.pointer)
    inc(result.steps)

    case program[ip]
    of '>':
      inc(result.pointer)
      ensureTapeCell(result.tape, result.pointer)
    of '<':
      if result.pointer == 0:
        raise newException(BrainfuckError, "data pointer moved before cell 0")
      dec(result.pointer)
    of '+':
      incrementCell(result.tape, result.pointer, config, mask)
    of '-':
      decrementCell(result.tape, result.pointer, config, mask)
    of '.':
      let ch = char(result.tape[result.pointer] and 0xff'u32)
      result.output.add(ch)
      if outputWriter != nil:
        outputWriter(ch)
    of ',':
      let nextValue =
        if inputReader == nil:
          0
        else:
          inputReader()
      if nextValue < 0:
        result.tape[result.pointer] = 0'u32
      else:
        result.tape[result.pointer] = uint32(nextValue) and mask
    of '[':
      if result.tape[result.pointer] == 0'u32:
        ip = jumps[ip]
    of ']':
      if result.tape[result.pointer] != 0'u32:
        ip = jumps[ip]
    else:
      discard

    inc(ip)

proc executeString*(
  source: string,
  input: string = "",
  config: RuntimeConfig = defaultRuntimeConfig()
): ExecutionState =
  var inputPos = 0

  proc readInput(): int =
    if inputPos >= input.len:
      return -1
    let value = ord(input[inputPos])
    inc(inputPos)
    value

  executeWithIo(source, readInput, nil, config)

proc formatTape*(state: ExecutionState, cellCount: int): string =
  let cappedCount = max(0, min(cellCount, state.tape.len))
  var values: seq[string] = @[]
  for idx in 0 ..< cappedCount:
    let prefix = if idx == state.pointer: "*" else: ""
    values.add(prefix & $state.tape[idx])
  values.join(" ")
