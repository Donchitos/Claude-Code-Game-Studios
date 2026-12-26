# Unity CLI and this template

Unity ships two different programs that are easy to confuse. This note says
which one the template's `commands.*` use, which one the official Unity agent
plugin uses, and how they fit together.

Checked against Unity CLI 1.0.1 (`unity --help`, `unity test --help`,
`unity build --help`, `unity skill show`) on Linux, with editor 6000.7.1f1.

## Two programs

| | Editor | Unity CLI |
|---|---|---|
| Name | `Unity` (Linux), `Unity.exe` (Windows) | `unity` (lowercase) |
| Lives in | `<Hub>/Editor/<version>/Editor/` | `~/.local/bin/unity` on this machine |
| Version | one per installed editor | one per machine (1.0.1 here) |
| Used for | batch mode: compile, test, build | installing editors, creating projects, driving an open editor, plus its own `build` / `test` / `run` |

On Linux the filesystem is case-sensitive, so these are two different files.
On Windows and macOS the names collide, and a bare `Unity` on `PATH` can resolve
to the CLI. The CLI rejects editor flags such as `-batchmode` with exit code 2,
which is also the code a failed test run uses. That is why `/setup-engine`
writes the editor's full path, quoted, into every `commands.*` value and never
bare `Unity`.

## Which one the template uses

The template's `commands.test`, `commands.smoke`, `commands.build` and
`commands.run` all call the **editor** directly with `-batchmode` flags, and
`.claude/scripts/test-run.sh` parses the NUnit XML those runs write. The
template does not call the `unity` CLI anywhere. Nothing in it needs the CLI
installed.

## Which one the official plugin uses

The official Unity plugin (`Unity-Technologies/unity-agent-plugin`, beta) is the
other way round. It is skills plus a SessionStart hook, with no agents and no MCP
server, and its skills drive the **CLI**. Its main job is controlling a running
editor: `unity status`, `unity command ...`, `unity recompile`. That needs the
Pipeline package (`com.unity.pipeline`) in the project, installed with
`unity pipeline install`.

## How they fit

They cover different jobs, so they do not conflict:

| Job | Use |
|---|---|
| Gate checks, `/smoke-check`, `/dev-story` verification, CI | Template's `commands.*` (editor in batch mode) |
| Inspect or change a scene while the editor is open, enter Play mode, read the console | CLI via the plugin (`unity command`, `unity recompile`) |
| Install an editor or module, create or open a project | CLI (`unity install`, `unity projects create`, `unity open`) |

The CLI also has its own `unity test`, `unity build` and `unity run`. They
overlap with `commands.test` and `commands.build` but are not interchangeable:

- `unity test` writes `test-results.xml` by default and takes `--mode
  EditMode|PlayMode`. The template's runner expects its own result paths
  (`test-results/editmode.xml`, `test-results/playmode.xml`) and rule-matching
  in `test-run.sh`.
- `unity build` takes `--target` with PascalCase names such as
  `StandaloneWindows64` and supports build profiles on Unity 6+. The template's
  `commands.build` uses the editor's `-buildTarget` and `-build*Player` flags.
- The CLI's exit codes (0 success, 1 error, 2 bad arguments, 3 auth, 4 needs
  config) are its own and are not the editor's.

Keep `commands.*` on the editor unless there is a reason to switch. If you
switch a value to `unity test` or `unity build`, check that the output path and
exit code still match what `test-run.sh` and the gate expect.

## Not tested

I did not run `unity test` or `unity build` against the template's gates, and I
did not install the plugin or the Pipeline package. The overlap notes above come
from the CLI's help text, not from a run.
