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
- `R/install_skill.R` supports `build_skill("m365")` for a root-level Copilot Chat skill archive. The upload variant uses the shared Python review and readability engines, HTML reviewer, editorial references, license and citation metadata.
- `tests/development/test_install_skill.R` includes checks for the Microsoft 365 package layout, supported file types, attribution, and host-specific instructions.

## Tests executed for alpha.2

- Original Python regression tests: 9 passed.
- Backend selector tests: 8 passed, including a complete review and finalization using actual Python when R is unavailable. R selection was tested with a controlled stand-in for Rscript.
- R interoperability suite: skipped during test discovery because Rscript is unavailable. Direct invocation exited nonzero with an explicit diagnostic.
- Python-generated HTML browser smoke test: could not launch Chromium in the current environment because its executable is missing. The same HTML template and Python review engine passed the browser smoke test in alpha.1.
- R-generated HTML browser smoke test: not executed.
- Codex and Claude Code skill installation and native invocation remain untested in this environment.
- Microsoft 365 Copilot Chat upload archive: checked its root `SKILL.md`, supported extensions, references, and preserved license/citation bytes. The 22-file test archive was assembled from the R builder's manifest and staging instructions while Rscript was unavailable.
- Packaged Microsoft 365 Python workflow: built a four-change review, validated the bundle, applied a mixed set of accepted and rejected decisions to a separate Markdown file, and calculated readability metrics with Git unavailable. JSON and HTML artifacts were produced.
- Microsoft 365 tenant upload, explicit skill invocation, managed Python execution, HTML delivery, and Git availability still require a live-host test. The updated R archive builder and its development tests await execution on an R installation.

R is the preferred backend for local agents in alpha.2. The Microsoft 365 upload variant targets the managed Python environment. R execution and cross-backend equivalence require validation with an actual R installation before a stable release. The original R and Python review engines, JSON schemas, and HTML template are unchanged in alpha.2.

See [backend guidance](references/r-backend.md) for local dependencies, limitations, commands, and acceptance criteria, and [Microsoft 365 Copilot Chat setup](docs/copilot.md) for its separate upload workflow.
