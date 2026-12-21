# Backend selection (0.2.0-alpha.2)

R is the default preference and Python is the backup. The R source remains experimental until runtime and interoperability tests pass. Both engines implement the v1 review protocol and use the same HTML template.

## Install dependencies

Install a current R release (R 4.1+ intended) and install the needed packages in R once:

```r
install.packages(c("jsonlite", "digest", "stringi", "processx"))
```

The review engine checks all four packages. Readability requires `jsonlite` and `stringi`. Python 3.9+ requires only its standard library. Git is optional. Dependency installation is a setup operation.

## Agent invocation

```text
$plain-language review proposal.md
/plain-language review proposal.md
/plain-language review proposal --python
$plain-language review proposal.md --r
```

`review` and `revise` are aliases. Without a selector, R is tried first. `--r` and `--python` require the specified backend. These are agent invocation arguments, not flags passed to the underlying scripts. The agent resolves the document and handles the editorial consultation.

## Backend launcher

In a POSIX shell, from the skill directory:

```sh
sh scripts/run-backend.sh review --check-deps
sh scripts/run-backend.sh readability --check-deps
sh scripts/run-backend.sh review build examples/original.md examples/proposals.json --out demo-review-r --patch-path docs/research-platform.md
sh scripts/run-backend.sh review validate demo-review-r/review.json
sh scripts/run-backend.sh readability examples/original.md demo-review-r/suggested.md --language en
```

Place `--r` or `--python` before `review` or `readability` when selecting a backend explicitly. On default selection, the launcher checks that `Rscript` and the required packages work and falls back to Python if this preflight fails. Selection and fallback diagnostics go to stderr so the command's stdout is available for programmatic use. After an operation starts, its errors and exit status are returned directly. Repair invalid data or handle failed operations before retrying. An unavailable explicit backend or two unavailable runtimes exits with status 69. If neither runtime is available, the skill can provide a textual review.

When finalizing, prefer the backend that built the review. For example, if R generated the bundle:

```sh
sh scripts/run-backend.sh --r review apply examples/original.md demo-review-r/review.json \
  ~/Downloads/research-platform.decisions.json \
  --output demo-review-r/reviewed.md --patch demo-review-r/approved.patch
```

Use `--python` if Python generated the bundle. The apply operation validates review fingerprints, decisions, and source bytes. If a later session must use another backend, verify the bundle first and resolve any incompatibilities before finalization. Reject, defer, and pending decisions preserve the source passage. Use new output paths.

## Direct commands for hosts without a POSIX shell

R review preflight:

```text
Rscript --vanilla scripts/review.R --check-deps
Rscript --vanilla scripts/readability.R --check-deps
```

If R is unavailable or preflight fails and no explicit R request was made, use a Python 3.9+ runtime. To build a review, these are the equivalent commands, with distinct output directories:

```text
Rscript --vanilla scripts/review.R build examples/original.md examples/proposals.json --out demo-review-r
python3 scripts/review.py build examples/original.md examples/proposals.json --out demo-review-python
```

The direct CLIs also support `validate` and `apply`. Substitute `Rscript --vanilla scripts/readability.R` or `python3 scripts/readability.py` for optional metrics. The shell launcher is optional and is not required for the R or Python engines.

## Tests

```sh
python3 tests/test_review.py
python3 tests/test_r_compat.py
python3 -m unittest discover -s tests -p 'test_*.py' -v
```

The cross-backend test requires both runtimes. It reports a nonzero exit when invoked directly without R. The optional browser test is `python3 tests/browser_smoke.py --backend r`. See [validation status](../R-PORT-STATUS.md) for tests actually run.

## Design and compatibility boundaries

- Protocol v1 retains zero-based, half-open Unicode code-point offsets. The R implementation translates to R's one-based substring positions internally.
- Binary I/O is intended to preserve UTF-8, BOM, CRLF/LF, and trailing newlines. R strings cannot represent embedded NUL bytes; those sources are explicitly rejected. The implementation uses strict UTF-8 validation and does not intentionally normalize Unicode.
- Canonical JSON is serialized with sorted keys, compact separators, and Python-style string escaping. Standard schema-v1 fields use strings, arrays, objects, booleans, nulls, and integer offsets. Arbitrary floating-point or large-integer extension metadata is not supported by the R canonicalizer; use Python for those bundles. The handling of empty JSON objects and numeric parsing must be verified on the target jsonlite version.
- New files are published via hard links from temporary files in the same directory. This is intended to avoid overwriting an existing destination even if another process creates it concurrently. Filesystems without hard-link support fail closed. Multiple output files are not an atomic transaction; a failed build can leave a partial new directory, as in the Python implementation. Use a fresh directory on retry.
- Windows drive-qualified patch paths are rejected for safety. Git patches are produced by Git, not an R diff algorithm.
- Readability uses ICU regular expressions and approximate syllable counts. Unicode classifications, case conversion, regex boundaries, and rounding may differ from Python on edge cases; the compatibility suite compares representative cases, not every possible text.
- No R package, native editor integration, or new HTML modes are introduced. No R runtime or R-generated HTML browser test has yet been run. The original Python tests and HTML reviewer are not substitutes for R integration tests.

## Validation for a stable release

1. Run all compatibility tests on macOS and Linux; include Windows if supported.
2. Verify cross-backend fingerprints, exact output bytes, accepted/rejected/deferred/pending decisions, Unicode offsets, ambiguous and overlapping edits, stale sources, invalid UTF-8, no-overwrite behavior, HTML escaping, and Git patch applicability.
3. Open an R-generated HTML review and test browser decisions, export, and R finalization. With Playwright and Chromium installed, run `python3 tests/browser_smoke.py --backend r` to automate this check.
4. Exercise a real README in Codex and Claude Code with explicit R selection. Verify source remains unchanged.
5. Resolve any failures and document supported R/package versions. R is already the preferred backend in alpha.2 at the author’s request; use the results to determine readiness for a stable release.
