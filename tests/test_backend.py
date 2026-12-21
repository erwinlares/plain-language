"""Exercise backend selection with controlled runtime availability."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
LAUNCHER = ROOT / 'scripts' / 'run-backend.sh'


@unittest.skipUnless(os.name == 'posix' and shutil.which('sh') and shutil.which('dirname'), 'POSIX shell required')
class BackendTests(unittest.TestCase):
    def setUp(self):
        workspace = tempfile.TemporaryDirectory(prefix='plain language ')
        self.addCleanup(workspace.cleanup)
        self.root = Path(workspace.name)
        self.bin = self.root / 'bin'
        self.bin.mkdir()
        (self.bin / 'dirname').symlink_to(shutil.which('dirname'))
        self.log = self.root / 'calls.txt'
        self.env = dict(os.environ, PATH=str(self.bin), CALL_LOG=str(self.log),
                        MOCK_R_PREFLIGHT='0', MOCK_R_OPERATION='0')

    def create_stub(self, name, body):
        path = self.bin / name
        path.write_text('#!/bin/sh\n' + body, encoding='utf-8')
        path.chmod(0o755)

    def stub_r(self):
        self.create_stub('Rscript', '''printf 'R %s\\n' "$*" >> "$CALL_LOG"
if [ "$3" = --check-deps ]; then
  if [ "$MOCK_R_PREFLIGHT" -ne 0 ]; then
    printf '%s\\n' 'Missing R package: jsonlite' >&2
  fi
  exit "$MOCK_R_PREFLIGHT"
fi
printf '%s\\n' 'R operation output'
exit "$MOCK_R_OPERATION"
''')

    def stub_python(self):
        self.create_stub('python3', '''printf 'Python %s\\n' "$*" >> "$CALL_LOG"
if [ "$1" = -c ]; then exit 0; fi
printf '%s\\n' 'Python operation output'
''')

    def run_launcher(self, *args):
        return subprocess.run([shutil.which('sh'), str(LAUNCHER), *map(str, args)],
                              env=self.env, cwd=self.root, capture_output=True, text=True)

    def calls(self):
        return self.log.read_text(encoding='utf-8') if self.log.exists() else ''

    def test_auto_prefers_r(self):
        self.stub_r()
        self.stub_python()
        result = self.run_launcher('review', 'build', 'my proposal.md', 'proposals.json', '--out', 'new review')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('Backend: R', result.stderr)
        self.assertEqual(result.stdout, 'R operation output\n')
        self.assertIn('review.R --check-deps', self.calls())
        self.assertIn('review.R build my proposal.md proposals.json --out new review', self.calls())
        self.assertNotIn('Python', self.calls())

    def test_auto_fallback_if_r_missing(self):
        self.stub_python()
        result = self.run_launcher('review', 'validate', 'review.json')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('Rscript is unavailable', result.stderr)
        self.assertIn('Backend: Python', result.stderr)
        self.assertEqual(result.stdout, 'Python operation output\n')

    def test_failed_preflight_falls_back(self):
        self.stub_r()
        self.stub_python()
        self.env['MOCK_R_PREFLIGHT'] = '1'
        result = self.run_launcher('readability', 'my file.md', '--language', 'en')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('Missing R package: jsonlite', result.stderr)
        self.assertIn('readability.R --check-deps', self.calls())
        self.assertIn('readability.py my file.md --language en', self.calls())
        self.assertNotIn('readability.R my file.md', self.calls())

    def test_explicit_python_bypasses_r(self):
        self.stub_r()
        self.stub_python()
        result = self.run_launcher('--python', 'review', 'validate', 'bundle.json')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('Backend: Python', result.stderr)
        self.assertNotIn('R --vanilla', self.calls())
        self.assertNotIn('fallback', result.stderr)

    def test_explicit_r_unavailable_does_not_use_python(self):
        self.stub_python()
        result = self.run_launcher('--r', 'review', 'validate', 'bundle.json')
        self.assertEqual(result.returncode, 69)
        self.assertIn('Requested R backend unavailable', result.stderr)
        self.assertEqual(self.calls(), '')

    def test_operation_failure_is_not_retried_in_python(self):
        self.stub_r()
        self.stub_python()
        self.env['MOCK_R_OPERATION'] = '1'
        result = self.run_launcher('review', 'apply', 'source.md', 'bundle.json', 'decisions.json')
        self.assertEqual(result.returncode, 1)
        self.assertIn('Backend: R', result.stderr)
        self.assertNotIn('Python', self.calls())

    def test_runtime_unavailable_and_conflicting_selectors(self):
        self.assertEqual(self.run_launcher('review', '--check-deps').returncode, 69)
        self.assertEqual(self.run_launcher('--python', 'review', '--check-deps').returncode, 69)
        self.assertEqual(self.run_launcher('--r', '--python', 'review').returncode, 2)

    def test_python_fallback_full_build_and_apply(self):
        # Use actual Python with no R in PATH. No mock runtime for this case.
        (self.bin / 'python3').symlink_to(sys.executable)
        original = self.root / 'my proposal.md'
        original.write_bytes(b'We utilize R.\r\n')
        proposals = self.root / 'proposals.json'
        proposals.write_text(json.dumps({'context': {'audience': 'Researchers', 'purpose': 'Inform',
            'genre': 'Documentation', 'language': 'en'}, 'changes': [{'id': 'PL-001', 'original': 'utilize',
            'suggested': 'use', 'category': 'linguistic-clarity', 'severity': 'minor', 'rationale': 'Use a direct verb.'}]}), encoding='utf-8')
        review_dir = self.root / 'my review'
        result = self.run_launcher('review', 'build', original, proposals, '--out', review_dir)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('Backend: Python', result.stderr)
        self.assertTrue((review_dir / 'review.html').is_file())
        self.assertEqual((review_dir / 'suggested.md').read_bytes(), b'We use R.\r\n')
        review = json.loads((review_dir / 'review.json').read_bytes())
        decisions = self.root / 'decisions.json'
        decisions.write_text(json.dumps({'schema_version': 1, 'review_id': review['review_id'],
            'source_sha256': review['source_sha256'], 'decisions': [{'id': 'PL-001', 'status': 'accepted'}]}), encoding='utf-8')
        output = self.root / 'reviewed.md'
        result = self.run_launcher('--python', 'review', 'apply', original, review_dir / 'review.json', decisions, '--output', output)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(output.read_bytes(), b'We use R.\r\n')
        self.assertEqual(original.read_bytes(), b'We utilize R.\r\n')
        result = self.run_launcher('readability', original, output, '--language', 'en')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(json.loads(result.stdout)['original']['words_approx'], 3)


if __name__ == '__main__':
    unittest.main(verbosity=2)
