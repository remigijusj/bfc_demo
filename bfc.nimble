version       = "0.1.0"
author        = "OpenAI Codex"
description   = "Brainfuck interpreter written in Nim"
license       = "MIT"
srcDir        = "src"
bin           = @["bfc"]

requires "nim >= 2.0.0"

task test, "Run unit tests":
  exec "nim c -r --path:src tests/test_bfc.nim"
