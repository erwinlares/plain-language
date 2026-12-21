"""Black-box compatibility tests for the experimental R CLI.

Run directly to require R and dependencies (exit 2 if unavailable).
Discovery with unittest skips this suite if R is not installed.
"""
import copy
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
PY = [sys.executable, str(ROOT / 'scripts/review.py')]
RSCRIPT = shutil.which('Rscript')
R = [RSCRIPT or 'Rscript', '--vanilla', str(ROOT / 'scripts/review.R')]
RP = [RSCRIPT or 'Rscript', '--vanilla', str(ROOT / 'scripts/readability.R')]
PP = [sys.executable, str(ROOT / 'scripts/readability.py')]
CONTEXT = dict(audience='研究者 🐕', purpose='Explain', genre='Documentation', language='en')


def run(cmd, *args):
    return subprocess.run([*cmd, *map(str, args)], capture_output=True, timeout=60)


def dependency_check():
    if not RSCRIPT:
        return 'Rscript unavailable'
    p = run(R, '--check-deps')
    return None if p.returncode == 0 else p.stderr.decode(errors='replace')


def prop(old, new, **kw):
    return dict(original=old, suggested=new, rationale='Improve clarity.', category='linguistic-clarity', **kw)


def write_json(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False), encoding='utf-8')


def read_json(path):
    return json.loads(path.read_bytes())


class Compatibility(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        missing = dependency_check()
        if missing:
            raise unittest.SkipTest(missing)

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(prefix='plain language 🐕 ')
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.src = self.root / 'source.md'
        self.proposals = self.root / 'proposals.json'

    def ok(self, cmd, *args):
        p = run(cmd, *args)
        self.assertEqual(p.returncode, 0, p.stderr.decode(errors='replace'))
        return p.stdout

    def bad(self, cmd, *args, contains=None):
        p = run(cmd, *args)
        self.assertNotEqual(p.returncode, 0, p.stdout.decode(errors='replace'))
        if contains:
            self.assertIn(contains.lower(), p.stderr.decode(errors='replace').lower())

    def fixture(self, source, changes, context=None, advisories=None):
        self.src.write_bytes(source.encode('utf-8'))
        write_json(self.proposals, dict(context=context or CONTEXT, changes=changes,
                                        advisories=advisories or []))

    def build(self, cmd, name):
        out = self.root / name
        self.ok(cmd, 'build', self.src, self.proposals, '--out', out, '--patch-path', 'docs/test.md')
        return out

    def decision_file(self, review, items):
        p = self.root / 'decisions.json'
        write_json(p, dict(schema_version=1, review_id=review['review_id'],
                           source_sha256=review['source_sha256'], decisions=items))
        return p

    def test_bidirectional_review_and_decisions(self):
        source = '\ufeff🐕 Hola.\r\nWe agree.\r\nKeep.\r\n'
        self.fixture(source, [prop('Hola.', 'Saludos.'), prop('We agree.', 'Agreed.'), prop('Keep.', '')])
        p, r = self.build(PY, 'python'), self.build(R, 'r')
        py_review, r_review = read_json(p/'review.json'), read_json(r/'review.json')
        self.assertEqual(py_review, r_review)
        self.assertEqual((p/'suggested.md').read_bytes(), (r/'suggested.md').read_bytes())
        self.ok(PY, 'validate', r/'review.json'); self.ok(R, 'validate', p/'review.json')
        d = self.decision_file(py_review, [dict(id='PL-001', status='accepted', replacement='¡Hola!'),
            dict(id='PL-002', status='rejected'), dict(id='PL-003', status='deferred')])
        expected = '\ufeff🐕 ¡Hola!\r\nWe agree.\r\nKeep.\r\n'.encode()
        for cmd, bundle, name in [(R, p, 'r-final'), (PY, r, 'py-final')]:
            out = self.root / name
            self.ok(cmd, 'apply', self.src, bundle/'review.json', d, '--output', out)
            self.assertEqual(out.read_bytes(), expected)
            self.bad(cmd, 'apply', self.src, bundle/'review.json', d, '--output', out)
        self.assertEqual(self.src.read_bytes(), source.encode())

    def test_offsets_overlapping_occurrences_and_insertions(self):
        self.fixture('🐕aaa', [prop('aa', 'X', occurrence=2), prop('', '!', start=1)])
        p, r = self.build(PY, 'python'), self.build(R, 'r')
        self.assertEqual(read_json(p/'review.json'), read_json(r/'review.json'))
        self.assertEqual((r/'suggested.md').read_text(), '🐕!aX')
        for i, changes in enumerate([[prop('aa', 'X')], [prop('aa', 'X', start=0)],
            [prop('aa', 'X', start=1), prop('aa', 'Y', start=2)], [prop('a', 'a', occurrence=1)],
            [prop('a', 'X', occurrence=1, id='same'), prop('a', 'Y', occurrence=2, id='same')]]):
            self.fixture('🐕aaa', changes)
            out = self.root / f'bad{i}'
            self.bad(R, 'build', self.src, self.proposals, '--out', out)
            self.assertFalse(out.exists())

    def test_pending_stale_tampered_and_invalid_decisions(self):
        self.fixture('abc\r\n', [prop('a', 'x')])
        r = self.build(R, 'r'); review = read_json(r/'review.json')
        d = self.decision_file(review, []); out = self.root/'final.md'
        self.bad(R, 'apply', self.src, r/'review.json', d, '--output', out, contains='pending')
        self.assertFalse(out.exists())
        self.ok(R, 'apply', self.src, r/'review.json', d, '--output', out, '--allow-pending')
        self.assertEqual(out.read_bytes(), self.src.read_bytes()); out.unlink()
        for items in [[dict(id='PL-001', status='rejected', replacement='x')],
                      [dict(id='unknown', status='accepted')],
                      [dict(id='PL-001', status='accepted'), dict(id='PL-001', status='accepted')]]:
            self.bad(R, 'apply', self.src, r/'review.json', self.decision_file(review, items), '--output', out)
            self.assertFalse(out.exists())
        d = self.decision_file(review, [dict(id='PL-001', status='accepted')])
        altered = copy.deepcopy(review); altered['changes'][0]['suggested'] = 'z'
        write_json(self.root/'tampered.json', altered)
        self.bad(R, 'validate', self.root/'tampered.json', contains='fingerprint')
        self.src.write_bytes(b'changed')
        self.bad(R, 'apply', self.src, r/'review.json', d, '--output', out, contains='stale')
        self.assertFalse(out.exists())

    def test_empty_and_html_escaping_and_metadata(self):
        source = '</script><script>alert(1)</script> & " \\ \t \u2028 🐕'
        context = dict(CONTEXT, extra={'z': [1, True, None, 'é'], 'a': {'x': 'quote"'}})
        self.fixture(source, [], context=context)
        p, r = self.build(PY, 'python'), self.build(R, 'r')
        self.assertEqual(read_json(p/'review.json'), read_json(r/'review.json'))
        html = (r/'review.html').read_text(encoding='utf-8')
        self.assertNotIn('</script><script>alert(1)</script>', html)
        self.assertIn(r'\u003c/script\u003e', html)
        self.assertEqual((r/'suggested.md').read_bytes(), source.encode())
        self.fixture('', [prop('', 'new', start=0)])
        p, r = self.build(PY, 'python-empty'), self.build(R, 'r-empty')
        self.assertEqual(read_json(p/'review.json'), read_json(r/'review.json'))

    @unittest.skipUnless(shutil.which('git'), 'Git unavailable')
    def test_patch_applies(self):
        self.fixture('hello\n', [prop('hello', 'world')])
        r = self.build(R, 'r'); p = self.build(PY, 'python')
        self.assertEqual((r/'proposed.patch').read_bytes(), (p/'proposed.patch').read_bytes())
        (self.root/'docs').mkdir(); target = self.root/'docs/test.md'; target.write_bytes(b'hello\n')
        for args in [('apply', '--check', r/'proposed.patch'), ('apply', r/'proposed.patch')]:
            subprocess.run(['git', *map(str,args)], cwd=self.root, check=True, capture_output=True)
        self.assertEqual(target.read_bytes(), b'world\n')

    def test_invalid_paths_and_utf8(self):
        self.fixture('abc', [])
        for path in ['../a.md', '/a.md', 'a/../b.md', 'a//b.md', 'C:/a.md']:
            self.bad(R, 'build', self.src, self.proposals, '--out', self.root/'bad', '--patch-path', path)
        self.src.write_bytes(b'\xff')
        self.bad(R, 'build', self.src, self.proposals, '--out', self.root/'bad', contains='UTF-8')

    def test_readability_parity(self):
        cases = [('This is a test. It is short.', 'en'), ('Hola. ¿Qué tal?', 'es'), ('', 'en'),
                 ('---\ntitle: Test\n---\n# Hello\n\nDr. Smith uses `R`. [Link](https://example.org).\n\n```r\nx <- 1\n```\n', 'en-US'),
                 ('A 1.2 value.\r\n\r\nAnother paragraph.', 'en')]
        for text, lang in cases:
            with self.subTest(text=text, lang=lang):
                self.src.write_bytes(text.encode())
                a = json.loads(self.ok(PP, self.src, '--language', lang))['original']
                b = json.loads(self.ok(RP, self.src, '--language', lang))['original']
                self.assertEqual(a.keys(), b.keys())
                for key in a:
                    if isinstance(a[key], float):
                        self.assertAlmostEqual(a[key], b[key], delta=0.011, msg=key)
                    else:
                        self.assertEqual(a[key], b[key], key)


if __name__ == '__main__':
    missing = dependency_check()
    if missing:
        print(f'R compatibility tests NOT RUN: {missing}', file=sys.stderr)
        sys.exit(2)
    unittest.main(verbosity=2)
