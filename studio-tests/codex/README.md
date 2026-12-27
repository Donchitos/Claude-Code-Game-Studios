# Check if Codex finds the prototype skill

This check helps contributors test a Codex adapter for the existing `/prototype` workflow. An adapter adds the files Codex needs to find the skill. The check asks the local Codex app-server to list skills from the project folder and its `docs` folder. Each list must include one enabled project skill named `prototype`.

You need Python 3.9 or newer and Codex CLI on your `PATH`. Give the script the path to the project folder that contains the adapter:

```sh
python3 -B studio-tests/codex/check-prototype.py /path/to/adapter-checkout
python3 -B -m unittest discover -s studio-tests/codex -p 'test_*.py'
```

The check uses a temporary home folder and Codex profile. It does not sign in, and it trusts only the given project folder in that profile. It stops if Codex lists personal skills or a skill with an unknown scope. A scope tells Codex where a skill comes from; an unknown scope means the check cannot confirm that personal skills were kept out. The way Codex finds the home folder has not been checked on Windows. The check does not change your normal Codex settings or the project folder. It stops the local app-server and removes the temporary profile. It does not send a request to an AI model.

The check fails if it cannot find one enabled project `prototype` skill. Current Claude-only versions do not pass until they have a Codex entry for that skill. A pass only means Codex can find the skill. It does not prove that the workflow asks for approval, builds a game, runs its checks, or works in Claude Code. Test those steps separately before claiming full support.
