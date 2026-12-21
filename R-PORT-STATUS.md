# R port status — 0.2.0-alpha.2

## Implemented in source

- `scripts/review.R`: build, validate, apply, dependency check, source hashing, canonical JSON, Unicode offsets, review validation, decision validation, non-overwriting output, Git patches, HTML embedding.
- `scripts/readability.R`: Markdown-oriented text counts, English readability heuristics, JSON output.
- `scripts/common.R`: shared CLI, UTF-8 I/O, canonical JSON and safe new-file publication.
- `scripts/run-backend.sh`: R-first backend selection with dependency preflight, automatic Python fallback, and explicit `--r` and `--python` selectors.
- `tests/test_backend.py`: backend selection and failure handling with controlled runtime availability, plus a real Python build, apply, and readability integration test.
- `tests/test_r_compat.py`: seven cross-backend test methods, including both directions of review/decision exchange.
- `tests/browser_smoke.py --backend r`: optional browser-to-R finalization test.
- Skill and documentation support `review` as the main editing command, preserve `revise` as an alias, and describe R-first selection.

## Tests executed for alpha.2

- Original Python regression tests: 9 passed.
- Backend selector tests: 8 passed, including a complete review and finalization using actual Python when R is unavailable. R selection was tested with a controlled stand-in for Rscript.
- R interoperability suite: skipped during test discovery because Rscript is unavailable. Direct invocation exited nonzero with an explicit diagnostic.
- Python-generated HTML browser smoke test: could not launch Chromium in the current environment because its executable is missing. The same HTML template and Python review engine passed the browser smoke test in alpha.1.
- R-generated HTML browser smoke test: not executed.
- Neither the Codex nor Claude Code skill installation and native invocation was exercised in this environment.

R is the preferred backend in alpha.2. R execution and cross-backend equivalence require validation with an actual R installation before a stable release. The original R and Python review engines, JSON schemas, and HTML template are unchanged in alpha.2.

See [backend guidance](references/r-backend.md) for dependencies, limitations, commands, and acceptance criteria.
