#!/usr/bin/env python3
"""Build and finalize a non-destructive Markdown review. Python 3.9+, Git optional."""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import shutil
import subprocess
import sys
import tempfile

VERSION = 1
ROOT = Path(__file__).resolve().parents[1]
STATUSES = {'pending', 'accepted', 'rejected', 'deferred'}
SEVERITIES = {'critical', 'major', 'minor'}
CATEGORIES = {'audience-alignment', 'semantic-fidelity', 'relevance', 'linguistic-clarity',
              'terminological-consistency', 'discourse-coherence', 'information-architecture',
              'actionability', 'accessibility', 'factual-accuracy', 'authorial-voice'}


def read_text(path):
    return Path(path).read_bytes().decode('utf-8')


def write_new(path, text):
    with Path(path).open('xb') as f:
        f.write(text.encode('utf-8'))


def read_json(path):
    return json.loads(read_text(path))


def dump(value):
    return json.dumps(value, ensure_ascii=False, indent=2, allow_nan=False) + '\n'


def sha(text):
    return hashlib.sha256(text.encode('utf-8')).hexdigest()


def fingerprint(review):
    payload = {k: v for k, v in review.items() if k != 'review_id'}
    return sha(json.dumps(payload, ensure_ascii=False, sort_keys=True, separators=(',', ':'), allow_nan=False))


def require(condition, message):
    if not condition:
        raise ValueError(message)


def text_field(obj, key, nonempty=False):
    value = obj.get(key)
    require(isinstance(value, str) and (not nonempty or bool(value.strip())), f'Invalid {key}')
    value.encode('utf-8')  # Reject unpaired surrogates.
    return value


def patch_path(value):
    require(isinstance(value, str) and bool(value), 'Missing patch path')
    p = PurePosixPath(value)
    require(not p.is_absolute() and p.parts and all(x not in ('.', '..') for x in p.parts)
            and not any(c in value for c in '\\\n\r\t\x00') and p.as_posix() == value,
            'Patch path must be a normalized relative POSIX file path')
    return value


def find_start(source, proposal):
    original = text_field(proposal, 'original')
    if 'start' in proposal:
        require('occurrence' not in proposal, 'Use start or occurrence, not both')
        start = proposal['start']
        require(type(start) is int and 0 <= start <= len(source), 'Invalid start offset')
        require(source[start:start + len(original)] == original, 'Original does not match start offset')
        return start
    require(bool(original), 'An insertion requires an explicit start offset')
    matches = []
    at = source.find(original)
    while at != -1:
        matches.append(at)
        at = source.find(original, at + 1)
    require(bool(matches), 'Original excerpt not found; use exact source text')
    if 'occurrence' in proposal:
        n = proposal['occurrence']
        require(type(n) is int and 1 <= n <= len(matches), 'Invalid occurrence (1-based)')
        return matches[n-1]
    require(len(matches) == 1, 'Ambiguous excerpt; specify occurrence or start')
    return matches[0]


def validate(review):
    require(isinstance(review, dict) and review.get('schema_version') == VERSION, 'Unsupported review schema')
    source = text_field(review, 'source')
    require(sha(source) == review.get('source_sha256'), 'Source fingerprint mismatch')
    patch_path(review.get('source_path'))
    require(fingerprint(review) == review.get('review_id'), 'Review fingerprint mismatch')
    require(isinstance(review.get('context'), dict), 'Invalid context')
    for key in ('audience', 'purpose', 'genre', 'language'):
        text_field(review['context'], key, True)
    require(isinstance(review.get('advisories'), list), 'Invalid advisories')
    for a in review['advisories']:
        require(isinstance(a, dict), 'Invalid advisory')
        for k in ('location', 'impact', 'action', 'verification'):
            text_field(a, k, True)
    changes = review.get('changes')
    require(isinstance(changes, list), 'Invalid changes')
    ids, previous_start, previous_end = set(), -1, 0
    for c in changes:
        require(isinstance(c, dict), 'Invalid change')
        cid = text_field(c, 'id', True)
        require(cid not in ids, f'Duplicate change ID: {cid}')
        ids.add(cid)
        start, end = c.get('start'), c.get('end')
        require(type(start) is int and type(end) is int and 0 <= start <= end <= len(source), f'{cid}: invalid range')
        require(start > previous_start and start >= previous_end, f'{cid}: overlapping, duplicate-start, or unsorted changes')
        original, suggested = text_field(c, 'original'), text_field(c, 'suggested')
        require(source[start:end] == original, f'{cid}: original mismatch')
        require(original != suggested, f'{cid}: no-op change')
        text_field(c, 'rationale', True)
        require(c.get('category') in CATEGORIES, f'{cid}: invalid category')
        require(c.get('severity') in SEVERITIES, f'{cid}: invalid severity')
        previous_start, previous_end = start, end
    return review


def make_review(source, source_path, proposals):
    require(isinstance(proposals, dict) and isinstance(proposals.get('changes'), list), 'Expected proposals object with changes array')
    changes = []
    for i, p in enumerate(proposals['changes'], 1):
        require(isinstance(p, dict), 'Invalid proposal')
        start = find_start(source, p)
        changes.append(dict(id=p.get('id', f'PL-{i:03d}'), start=start, end=start+len(p['original']),
                            original=p['original'], suggested=p.get('suggested'), rationale=p.get('rationale'),
                            category=p.get('category'), severity=p.get('severity', 'minor')))
    changes.sort(key=lambda c: c['start'])
    review = dict(schema_version=VERSION, source_path=patch_path(source_path), source=source,
                  source_sha256=sha(source), context=proposals.get('context'),
                  advisories=proposals.get('advisories', []), changes=changes)
    review['review_id'] = fingerprint(review)
    return validate(review)


def all_proposed(review):
    return assemble(review, {c['id']: {'status': 'accepted'} for c in review['changes']})


def assemble(review, decisions):
    """Only accepted replacements are applied. All untouched bytes survive UTF-8 round trip."""
    chunks, pos = [], 0
    for c in review['changes']:
        chunks.append(review['source'][pos:c['start']])
        d = decisions.get(c['id'], {'status': 'pending'})
        chunks.append(d.get('replacement', c['suggested']) if d['status'] == 'accepted' else c['original'])
        pos = c['end']
    chunks.append(review['source'][pos:])
    return ''.join(chunks)


def validate_decisions(review, data, allow_pending=False):
    require(isinstance(data, dict) and data.get('schema_version') == VERSION, 'Unsupported decisions schema')
    require(data.get('review_id') == review['review_id'] and data.get('source_sha256') == review['source_sha256'], 'Decisions belong to a different review or source')
    items = data.get('decisions')
    require(isinstance(items, list), 'Invalid decisions')
    ids = {c['id'] for c in review['changes']}
    result = {}
    for d in items:
        require(isinstance(d, dict) and isinstance(d.get('id'), str), 'Invalid decision')
        cid = d['id']
        require(cid in ids and cid not in result, f'Unknown or duplicate decision: {cid}')
        require(d.get('status') in STATUSES, f'{cid}: invalid decision status')
        if 'replacement' in d:
            require(d['status'] == 'accepted', f'{cid}: replacement requires accepted status')
            text_field(d, 'replacement')
        if 'comment' in d:
            text_field(d, 'comment')
        result[cid] = d
    if not allow_pending:
        require(all(result.get(cid, {}).get('status') in {'accepted', 'rejected', 'deferred'} for cid in ids),
                'Pending decisions remain; use --allow-pending only for an explicitly requested partial result')
    return result


def git_patch(original, revised, name):
    if not shutil.which('git'):
        return None
    with tempfile.TemporaryDirectory(prefix='plain-language-') as tmp:
        root = Path(tmp)
        for side, content in [('a', original), ('b', revised)]:
            path = root / side / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(content.encode('utf-8'))
        result = subprocess.run(['git', '-c', 'core.autocrlf=false', 'diff', '--no-index', '--no-color',
                                 '--no-ext-diff', '--no-textconv', '--binary', '--no-prefix', '--', 'a/'+name, 'b/'+name],
                                cwd=root, capture_output=True)
        if result.returncode not in (0, 1):
            raise ValueError('Git diff failed: ' + result.stderr.decode('utf-8', errors='replace'))
        return result.stdout.decode('utf-8')


def render(review):
    template = read_text(ROOT / 'assets' / 'reviewer.html')
    marker = '<script type="application/json" id="embedded-review">null</script>'
    require(template.count(marker) == 1, 'Invalid reviewer template')
    safe = json.dumps(review, ensure_ascii=True, allow_nan=False).replace('&', '\\u0026').replace('<', '\\u003c').replace('>', '\\u003e')
    return template.replace(marker, '<script type="application/json" id="embedded-review">' + safe + '</script>')


def build(args):
    source = read_text(args.source)
    review = make_review(source, args.patch_path or Path(args.source).name, read_json(args.proposals))
    suggested = all_proposed(review)
    patch = git_patch(source, suggested, review['source_path'])
    html = render(review)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=False)
    write_new(out / 'review.json', dump(review))
    write_new(out / 'suggested.md', suggested)
    write_new(out / 'review.html', html)
    if patch is not None:
        write_new(out / 'proposed.patch', patch)
    print(f'{len(review["changes"])} proposed changes; source unchanged. Review: {out / "review.html"}')
    if patch is None:
        print('Git unavailable; no patch generated. JSON and HTML review are available.')


def apply(args):
    review = validate(read_json(args.review))
    source = read_text(args.source)
    require(sha(source) == review['source_sha256'] and source == review['source'], 'Stale source: create a new review; no output written')
    decisions = validate_decisions(review, read_json(args.decisions), args.allow_pending)
    result = assemble(review, decisions)
    patch = git_patch(source, result, review['source_path']) if args.patch else None
    if args.patch:
        require(Path(args.patch).resolve() != Path(args.output).resolve(), 'Output and patch must be distinct')
        require(not Path(args.patch).exists(), 'Patch output already exists')
    write_new(args.output, result)
    if args.patch and patch is not None:
        write_new(args.patch, patch)
    if args.patch and patch is None:
        print('Git unavailable; no approved patch generated.')
    print(f'Reviewed copy: {args.output}; original unchanged.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='command', required=True)
    b = sub.add_parser('build', help='Build a review in a new directory')
    b.add_argument('source'); b.add_argument('proposals'); b.add_argument('--out', required=True)
    b.add_argument('--patch-path', help='Repository-relative POSIX path (default: source basename)')
    b.set_defaults(func=build)
    a = sub.add_parser('apply', help='Apply author decisions to a new copy only')
    a.add_argument('source'); a.add_argument('review'); a.add_argument('decisions')
    a.add_argument('--output', required=True); a.add_argument('--patch'); a.add_argument('--allow-pending', action='store_true')
    a.set_defaults(func=apply)
    v = sub.add_parser('validate', help='Validate a review JSON')
    v.add_argument('review'); v.set_defaults(func=lambda args: (validate(read_json(args.review)), print('Review valid.')))
    args = parser.parse_args()
    try:
        args.func(args)
    except (ValueError, OSError, TypeError, KeyError) as e:
        print(f'Error: {e}', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
