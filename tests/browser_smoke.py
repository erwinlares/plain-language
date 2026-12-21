"""Optional browser integration test. Requires playwright and Chromium.
Run: python3 tests/browser_smoke.py [--chromium /path/to/chromium]
Uses set_content so it also works where file:// navigation is blocked.
"""
import argparse
import json
from pathlib import Path
import shutil
import sys
import subprocess
import tempfile
from playwright.sync_api import sync_playwright, expect

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT/'scripts'))
import review as r


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--chromium', default=shutil.which('chromium'))
    parser.add_argument('--backend', choices=('python', 'r'), default='python')
    args = parser.parse_args()
    source = r.read_text(ROOT/'examples/original.md')
    review = r.make_review(source, 'docs/research-platform.md', r.read_json(ROOT/'examples/proposals.json'))
    errors = []
    with tempfile.TemporaryDirectory() as tmp, sync_playwright() as p:
        html = r.render(review)
        r_cmd = None
        if args.backend == 'r':
            exe = shutil.which('Rscript')
            if not exe:
                raise SystemExit('R browser test NOT RUN: Rscript unavailable')
            r_cmd = [exe, '--vanilla', str(ROOT/'scripts/review.R')]
            bundle = Path(tmp)/'r-review'
            subprocess.run([*r_cmd, 'build', str(ROOT/'examples/original.md'),
                str(ROOT/'examples/proposals.json'), '--out', str(bundle),
                '--patch-path', 'docs/research-platform.md'], check=True)
            assert r.validate(r.read_json(bundle/'review.json')) == review
            html = r.read_text(bundle/'review.html')
        opts = {'headless': True}
        if args.chromium: opts['executable_path'] = args.chromium
        browser = p.chromium.launch(**opts)
        page = browser.new_page(accept_downloads=True, viewport={'width': 1280, 'height': 900})
        page.on('pageerror', lambda e: errors.append(str(e)))
        page.set_content(html)
        assert page.locator('.change').count() == 4
        assert page.locator('#export').is_disabled()
        cards = page.locator('.change')
        cards.nth(0).get_by_role('button', name='Accept', exact=True).click()
        cards.nth(1).get_by_role('button', name='Reject', exact=True).click()
        cards.nth(2).get_by_role('button', name='Defer', exact=True).click()
        cards.nth(3).get_by_role('button', name='Edit suggestion').click()
        cards.nth(3).locator('textarea').first.fill('See [platform details](https://example.org/platform).')
        cards.nth(3).get_by_role('button', name='Accept edited text').click()
        cards.nth(3).locator('summary').click()
        cards.nth(3).locator('textarea').last.fill('Author approved the shorter label.')
        assert page.locator('#export').is_enabled()
        page.locator('#filter').select_option('accepted')
        assert page.locator('.change').count() == 2
        page.locator('#filter').select_option('all')
        with page.expect_download() as d:
            page.locator('#save-decisions').click()
        path = Path(tmp)/'decisions.json'; d.value.save_as(path)
        data = json.loads(path.read_text()); checked = r.validate_decisions(review, data)
        expected = r.assemble(review, checked)
        assert checked['PL-004']['comment'] == 'Author approved the shorter label.'
        with page.expect_download() as d:
            page.locator('#export').click()
        md = Path(tmp)/'reviewed.md'; d.value.save_as(md)
        assert md.read_bytes() == expected.encode('utf-8')
        if r_cmd:
            verified = Path(tmp)/'r-verified.md'
            subprocess.run([*r_cmd, 'apply', str(ROOT/'examples/original.md'),
                str(bundle/'review.json'), str(path), '--output', str(verified)], check=True)
            assert verified.read_bytes() == md.read_bytes()
        assert review['changes'][1]['original'] in expected and review['changes'][2]['original'] in expected
        page.close()
        page = browser.new_page(accept_downloads=True)
        page.on('pageerror', lambda e: errors.append(str(e)))
        page.set_content(html); page.locator('#decisions-file').set_input_files(path)
        expect(page.locator('#notice')).to_have_text('Decisions restored.')
        assert page.locator('#export').is_enabled()
        assert page.locator('.change').nth(3).locator('.status').inner_text() == 'Accepted · edited'
        page.set_viewport_size({'width': 390, 'height': 844})
        assert page.evaluate('document.documentElement.scrollWidth <= window.innerWidth')
        assert not errors, errors
        browser.close()
    print(f'Browser smoke test ({args.backend}) passed: review rendering, decisions, editing, comments, filtering, download, resume, responsive width.')


if __name__ == '__main__': main()
