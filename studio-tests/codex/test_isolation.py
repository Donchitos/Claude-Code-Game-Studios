"""Verify that the real Codex check does not load a simulated personal skill."""

import importlib.util
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from unittest.mock import patch

SPEC = importlib.util.spec_from_file_location('check_prototype', Path(__file__).with_name('check-prototype.py'))
CHECK = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(CHECK)


@unittest.skipUnless(shutil.which('codex') and shutil.which('git'), 'Codex CLI and Git are needed')
class IsolationTests(unittest.TestCase):
    def test_project_skill_loads_without_personal_skill(self):
        with tempfile.TemporaryDirectory(prefix='ccgs-isolation-') as folder:
            base = Path(folder).resolve()
            root, personal, profile = (base / name for name in ('project', 'personal', 'profile'))
            for path in (root, personal, profile):
                path.mkdir()
            git_env = dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_SYSTEM=os.devnull)
            subprocess.run(['git', 'init', '--quiet', str(root)], env=git_env, check=True, timeout=10)
            for path, name in ((root / '.agents/skills/prototype', 'prototype'),
                               (personal / '.agents/skills/personal-sentinel', 'personal-sentinel')):
                path.mkdir(parents=True)
                (path / 'SKILL.md').write_text('---\nname: ' + name + '\ndescription: Test skill.\n---\n', encoding='utf-8')
            (profile / 'config.toml').write_text('[projects.' + json.dumps(str(root)) +
                                                 ']\ntrust_level = "trusted"\n', encoding='utf-8')
            with patch.dict(os.environ, {'HOME': str(personal), 'USERPROFILE': str(personal)}):
                env = CHECK.isolated_env(profile)
            server = CHECK.Server(shutil.which('codex'), root, env)
            try:
                server.request(1, 'initialize', {'clientInfo': {'name': 'ccgs-test', 'version': '1'}})
                server.send({'method': 'initialized', 'params': {}})
                rows = server.request(2, 'skills/list', {'cwds': [str(root)], 'forceReload': True})['data']
                names = [item['name'] for item in rows[0]['skills']]
                CHECK.check_rows({'data': rows}, root, [root])
                self.assertIn('prototype', names)
                self.assertNotIn('personal-sentinel', names)
            finally:
                server.close()
