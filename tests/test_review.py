import copy
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'scripts'))
import review as r
import readability as rd

CONTEXT = dict(audience='Researchers', purpose='Explain', genre='Documentation', language='en')


def prop(old, new, **kw):
    return dict(original=old, suggested=new, rationale='Improve clarity.', category='linguistic-clarity', **kw)


def make(source, changes):
    return r.make_review(source, 'docs/test.md', dict(context=CONTEXT, changes=changes))


def decisions(review, items):
    return dict(schema_version=1, review_id=review['review_id'], source_sha256=review['source_sha256'], decisions=items)


class ReviewTests(unittest.TestCase):
    def test_unicode_crlf_and_author_choices(self):
        source = '\ufeff🐕 Hola.\r\nWe agree.\r\nKeep.\r\n'
        review = make(source, [prop('Hola.', 'Saludos.'), prop('We agree.', 'Agreed.'), prop('Keep.', '')])
        d = r.validate_decisions(review, decisions(review, [dict(id='PL-001', status='accepted', replacement='¡Hola!'), dict(id='PL-002', status='rejected'), dict(id='PL-003', status='deferred')]))
        self.assertEqual(r.assemble(review, d), '\ufeff🐕 ¡Hola!\r\nWe agree.\r\nKeep.\r\n')

    def test_ambiguous_and_exact_offsets(self):
        with self.assertRaisesRegex(ValueError, 'Ambiguous'):
            make('a a', [prop('a', 'b')])
        self.assertEqual(r.all_proposed(make('a a', [prop('a', 'b', occurrence=2)])), 'a b')
        self.assertEqual(r.all_proposed(make('🐕a', [prop('', '!', start=1)])), '🐕!a')
        with self.assertRaisesRegex(ValueError, 'does not match'):
            make('abc', [prop('b', 'd', start=0)])

    def test_overlap_and_noop(self):
        with self.assertRaisesRegex(ValueError, 'overlapping'):
            make('abcd', [prop('ab', 'x'), prop('bc', 'y')])
        with self.assertRaisesRegex(ValueError, 'no-op'):
            make('a', [prop('a', 'a')])
        with self.assertRaisesRegex(ValueError, 'Duplicate'):
            make('ab', [prop('a', 'x', id='same'), prop('b', 'y', id='same')])

    def test_fingerprint_and_pending(self):
        review = make('abc', [prop('a', 'x')])
        tampered = copy.deepcopy(review); tampered['changes'][0]['suggested'] = 'z'
        with self.assertRaisesRegex(ValueError, 'fingerprint'):
            r.validate(tampered)
        with self.assertRaisesRegex(ValueError, 'Pending'):
            r.validate_decisions(review, decisions(review, []))
        self.assertEqual(r.assemble(review, r.validate_decisions(review, decisions(review, []), True)), 'abc')
        with self.assertRaisesRegex(ValueError, 'replacement requires'):
            r.validate_decisions(review, decisions(review, [dict(id='PL-001', status='rejected', replacement='x')]))
        bad = decisions(review, []); bad['review_id'] = 'bad'
        with self.assertRaisesRegex(ValueError, 'different review'):
            r.validate_decisions(review, bad, True)

    def test_html_escape(self):
        review = make('</script><script>alert(1)</script>', [])
        html = r.render(review)
        self.assertNotIn('</script><script>alert(1)</script>', html)
        self.assertIn('\\u003c/script\\u003e', html)

    def test_cli_non_destructive_stale_and_existing(self):
        with tempfile.TemporaryDirectory() as tmp:
            p = Path(tmp); src = p/'original.md'; src.write_bytes(b'abc\r\n')
            review = make(r.read_text(src), [prop('a', 'x')]); rp = p/'review.json'; rp.write_text(r.dump(review))
            dp = p/'decisions.json'; dp.write_text(r.dump(decisions(review, [dict(id='PL-001', status='accepted')])))
            out = p/'out.md'; cmd = [sys.executable, str(ROOT/'scripts/review.py'), 'apply', str(src), str(rp), str(dp), '--output', str(out)]
            self.assertEqual(subprocess.run(cmd, capture_output=True).returncode, 0)
            self.assertEqual(out.read_bytes(), b'xbc\r\n'); self.assertEqual(src.read_bytes(), b'abc\r\n')
            self.assertNotEqual(subprocess.run(cmd, capture_output=True).returncode, 0)
            src.write_bytes(b'changed'); out.unlink()
            self.assertNotEqual(subprocess.run(cmd, capture_output=True).returncode, 0); self.assertFalse(out.exists())

    @unittest.skipUnless(shutil.which('git'), 'Git unavailable')
    def test_patch_applies(self):
        original, new = 'hello\n', 'world\n'
        patch = r.git_patch(original, new, 'docs/test.md')
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp); (root/'docs').mkdir(); (root/'docs/test.md').write_text(original)
            path = root/'change.patch'; path.write_text(patch)
            subprocess.run(['git','apply','--check',str(path)],cwd=root,check=True,capture_output=True)
            subprocess.run(['git','apply',str(path)],cwd=root,check=True,capture_output=True)
            self.assertEqual((root/'docs/test.md').read_text(),new)

    def test_readability(self):
        en = rd.metrics('This is a test. It is short.', 'en')
        self.assertEqual(en['words_approx'], 7); self.assertEqual(en['sentences_approx'], 2)
        self.assertIsNotNone(en['flesch_kincaid_grade_approx'])
        self.assertIsNone(rd.metrics('Hola. ¿Qué tal?', 'es')['flesch_kincaid_grade_approx'])
        self.assertIsNone(rd.metrics('', 'en')['flesch_kincaid_grade_approx'])

    def test_invalid_path(self):
        for path in ('../a.md', '/a.md', 'a/../b.md', 'a//b.md'):
            with self.assertRaises(ValueError): r.patch_path(path)


if __name__ == '__main__': unittest.main()
