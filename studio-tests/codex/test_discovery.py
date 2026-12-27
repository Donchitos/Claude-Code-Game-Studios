"""Check for skills that are missing, disabled, or from another project."""

import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

SPEC = importlib.util.spec_from_file_location('check_prototype', Path(__file__).with_name('check-prototype.py'))
CHECK = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(CHECK)


class DiscoveryTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix='ccgs project ')
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        self.locations = [self.root, self.root / 'docs']

    def reply(self, **changes):
        skill = {'name': 'prototype', 'enabled': True, 'scope': 'repo',
                 'path': str(self.root / '.agents/skills/prototype/SKILL.md')}
        skill.update(changes)
        return {'data': [{'cwd': str(location), 'skills': [skill], 'errors': []}
                         for location in self.locations]}

    def test_project_skill_is_accepted_in_both_locations(self):
        CHECK.check_rows(self.reply(), self.root, self.locations)

    def test_temporary_environment_does_not_inherit_credentials(self):
        with patch.dict('os.environ', {'OPENAI_API_KEY': 'secret', 'CODEX_THREAD_ID': 'private',
                                      'HOME': '/outside', 'USERPROFILE': '/outside'}):
            env = CHECK.isolated_env(self.root)
        self.assertNotIn('OPENAI_API_KEY', env)
        self.assertNotIn('CODEX_THREAD_ID', env)
        self.assertEqual(env['CODEX_HOME'], str(self.root))
        self.assertEqual(env['HOME'], str(self.root))
        self.assertEqual(env['USERPROFILE'], str(self.root))

    def test_disabled_missing_and_foreign_skills_are_refused(self):
        foreign = str(self.root.parent / 'other-project/prototype/SKILL.md')
        for change in ({'enabled': False}, {'name': 'other'}, {'path': foreign}):
            with self.subTest(change=change), self.assertRaises(CHECK.CheckError):
                CHECK.check_rows(self.reply(**change), self.root, self.locations)

    def test_duplicate_and_error_results_are_refused(self):
        duplicate = self.reply()
        duplicate['data'][0]['skills'].append(duplicate['data'][0]['skills'][0])
        error = self.reply()
        error['data'][0]['errors'].append({'message': 'invalid'})
        missing = self.reply()
        missing['data'].pop()
        invalid = self.reply()
        invalid['data'][0]['skills'] = None
        for reply in (duplicate, error, missing, invalid):
            with self.subTest(reply=reply), self.assertRaises(CHECK.CheckError):
                CHECK.check_rows(reply, self.root, self.locations)

    def test_user_or_unknown_skill_scope_is_refused(self):
        for scope in ('user', None):
            with self.subTest(scope=scope), self.assertRaises(CHECK.CheckError):
                CHECK.check_rows(self.reply(scope=scope), self.root, self.locations)
