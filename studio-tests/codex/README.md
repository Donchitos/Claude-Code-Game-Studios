# Check Codex prototype discovery

This check helps contributors test a Codex adapter for the existing `/prototype` workflow. It asks the local Codex app-server to list skills from the checkout root and its `docs` folder. Both results must contain one enabled project skill named `prototype`.

You need Python 3.9 or newer and Codex CLI on `PATH`. Give the script the path to the checkout containing the adapter:

```sh
python3 -B studio-tests/codex/check-prototype.py /path/to/adapter-checkout
python3 -B -m unittest discover -s studio-tests/codex -p 'test_*.py'
```

The check uses a temporary home and Codex profile with no sign-in and trusts only that checkout in that profile. It stops if Codex reports user-scoped skills or an unknown scope, because isolation is then uncertain. Windows home discovery has not been verified. The check does not change your normal Codex settings or the checkout. It ends the local app-server and removes the temporary profile. It sends no model turn.

A missing or disabled adapter fails the check. Current Claude-only checkouts do not pass until a Codex entry exists. A pass establishes discovery only: it does not prove that the workflow asks for approval, builds a game, runs its checks, or works in Claude Code. Test those paths separately before claiming full support.
