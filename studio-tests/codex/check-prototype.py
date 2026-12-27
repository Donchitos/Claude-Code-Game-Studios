#!/usr/bin/env python3
"""Check that Codex can find this project's prototype skill."""

import json
import os
from pathlib import Path
import shutil
import sys
import tempfile

sys.dont_write_bytecode = True
from server import CheckError, Server


def isolated_env(profile):
    names = ('PATH', 'USER', 'LOGNAME', 'SHELL', 'TMPDIR', 'TEMP', 'TMP',
             'SYSTEMROOT', 'WINDIR', 'LANG', 'LC_ALL', 'LC_CTYPE')
    env = {name: os.environ[name] for name in names if name in os.environ}
    env['HOME'] = str(profile)
    env['USERPROFILE'] = str(profile)
    drive, path = os.path.splitdrive(str(profile))
    if drive:
        env['HOMEDRIVE'], env['HOMEPATH'] = drive, path
    env['CODEX_HOME'] = str(profile)
    return env


def check_rows(result, root, locations):
    rows = result.get('data')
    if not isinstance(rows, list) or len(rows) != len(locations):
        raise CheckError('Codex did not return a result for every folder.')
    for location in locations:
        matches = [row for row in rows if isinstance(row, dict) and row.get('cwd') == str(location)]
        if (len(matches) != 1 or not isinstance(matches[0].get('errors'), list)
                or matches[0]['errors'] or not isinstance(matches[0].get('skills'), list)):
            raise CheckError('Codex reported a skill error or an unclear result for a folder.')
        if any(not isinstance(item, dict) or item.get('scope') not in ('repo', 'system', 'admin')
               for item in matches[0]['skills']):
            raise CheckError('Codex listed personal skills or an unknown scope; personal skills may not be kept out.')
        found = []
        for skill in matches[0]['skills']:
            if not isinstance(skill, dict) or skill.get('name') != 'prototype' or not skill.get('enabled'):
                continue
            try:
                Path(skill['path']).resolve().relative_to(root)
            except (KeyError, TypeError, ValueError):
                continue
            found.append(skill)
        if len(found) != 1:
            raise CheckError('Expected one enabled project prototype skill in ' + str(location))


def main():
    if len(sys.argv) != 2:
        print('Usage: python3 check-prototype.py /path/to/adapter-checkout', file=sys.stderr)
        return 2
    root = Path(sys.argv[1]).resolve()
    if not (root / '.claude/skills/prototype/SKILL.md').is_file() or not (root / 'docs').is_dir():
        print('Choose a CCGS project folder with the prototype workflow and docs folder.', file=sys.stderr)
        return 2
    codex = shutil.which('codex')
    if not codex:
        print('Codex CLI is needed for this check.', file=sys.stderr)
        return 2
    with tempfile.TemporaryDirectory(prefix='ccgs-codex-check-') as folder:
        profile = Path(folder)
        (profile / 'config.toml').write_text('[projects.' + json.dumps(str(root)) + ']\ntrust_level = "trusted"\n')
        server = Server(codex, root, isolated_env(profile))
        try:
            server.request(1, 'initialize', {'clientInfo': {'name': 'ccgs-check', 'version': '1'}})
            server.send({'method': 'initialized', 'params': {}})
            locations = [root, root / 'docs']
            result = server.request(2, 'skills/list', {'cwds': list(map(str, locations)), 'forceReload': True})
            check_rows(result, root, locations)
        finally:
            server.close()
    print('PASS: Codex finds the project prototype skill from the project and docs folders.')
    print('This only checks if Codex finds the skill; it does not run the workflow or test a game.')
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (OSError, ValueError, CheckError) as error:
        print('NOT VERIFIED: ' + str(error), file=sys.stderr)
        sys.exit(1)
