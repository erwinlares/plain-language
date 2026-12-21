# Review exchange protocol (v1)

## Source and proposals

Use a UTF-8 Markdown source. Preserve exact bytes, including BOM, CRLF/LF, and trailing newline. For pasted text, save a snapshot and identify it as the review baseline. Do not normalize or overwrite the source. For a repository file, use the working-tree version (not necessarily HEAD) unless the author requests another revision. Do not include unrelated uncommitted changes.

Create a proposals JSON object with `context`, `changes`, and optional `advisories`. Example:

```json
{
  "context": {"audience": "New researchers", "purpose": "Explain access", "genre": "Documentation", "language": "en"},
  "changes": [
    {"id": "PL-001", "original": "We are in agreement.", "suggested": "We agree.", "category": "linguistic-clarity", "severity": "minor", "rationale": "Use a direct verb without changing the meaning."}
  ],
  "advisories": [
    {"location": "Figure 1", "impact": "The figure may be inaccessible to screen reader users.", "action": "Add a meaningful text alternative.", "verification": "Inspect the figure and confirm the description with the author."}
  ]
}
```

`original` must match the source exactly. If repeated, provide `occurrence` (1-based) or `start` (0-based Unicode code-point offset). Do not provide both. An insertion has `original: ""` and an explicit `start`; a deletion has `suggested: ""`. IDs are unique and stable within the review. Categories and severities are enumerated in `assets/review-schema.json`. The CLI assigns IDs if omitted and defaults severity to minor. Each rationale should explain the reader benefit and any semantic risk. Group dependent changes into one replacement covering the smallest safe contiguous span; do not create overlapping changes. If a move spans several paragraphs, group the entire affected region or offer it as a separate alternative review. Do not use overlapping proposals as competing options in the same bundle.

## Build and inspect

The launcher prefers R and selects Python when R is unavailable or its dependency check fails. Add `--python` or `--r` immediately before `review` to select a backend explicitly. See [backend guidance](r-backend.md) for direct commands and validation status.

From the skill directory, with R and its dependencies or Python 3.9+, and optionally Git:

```sh
sh scripts/run-backend.sh review build /path/to/document.md /path/to/proposals.json \
  --out /path/to/new-review-dir --patch-path docs/document.md
```

Use a new directory. `--patch-path` is the repository-relative POSIX path used in the patch; default is source basename. Outputs: `review.json` (source, context, annotations, SHA-256, review ID), `suggested.md` (all proposals, not approved), `review.html` (embedded, self-contained review), and `proposed.patch` (actual Git no-index diff when Git is installed). The patch compares the source snapshot with all proposed changes, not the Git index or HEAD. The script does not stage or commit anything.

`review.json` uses zero-based half-open Unicode code-point offsets `[start,end)` and a source SHA-256 of UTF-8 bytes. The review ID is SHA-256 of the canonical JSON payload excluding `review_id` (sorted keys, compact separators, UTF-8). The CLI checks both fingerprints, ranges, original excerpts, unique IDs, and non-overlap. JSON Schema describes shape; runtime checks enforce relationships and fingerprints. Hashes detect mismatches, not malicious tampering by someone able to recompute them. The browser checks shape and exact excerpts, but does not independently recompute hashes; the CLI is authoritative for source verification.

Open `review.html` in a browser. Or open `assets/reviewer.html` and import `review.json`. The panes display raw Markdown, not rendered HTML. Unchanged context is aligned; each change has its own rationale and controls. Word highlights are a local token-level comparison, not a Git word-diff. Large replacements may highlight the entire block. Filter by status or hide unchanged context. On narrow screens, panes stack. The browser never writes to the source path. Save decisions explicitly; closing the page without exporting loses unsaved decisions.

## Author decisions and finalization

The decisions file has `schema_version`, `review_id`, `source_sha256`, and `decisions` (array of `{id,status,comment?,replacement?}`). Status is pending, accepted, rejected, or deferred. An edited replacement is valid only with accepted status. Reject/defer/pending keep the original; defer is an explicit decision not to apply now. The reviewer can export Markdown directly from the embedded snapshot, or export decisions for a source-verified result. Browser textareas may normalize line endings in manually edited replacements; unchanged source and unedited proposals retain their exact text. If the source has changed since review, use the CLI to detect staleness and regenerate the review; do not merge automatically.

```sh
sh scripts/run-backend.sh review validate /path/to/new-review-dir/review.json
sh scripts/run-backend.sh review apply /path/to/document.md \
  /path/to/new-review-dir/review.json /path/to/document.decisions.json \
  --output /path/to/document.reviewed.md --patch /path/to/approved.patch
```

Only accepted changes are applied, to a new file. Pending decisions block final export unless the author explicitly requests a partial result (`--allow-pending`); pending text stays original. Deferred changes also stay original. Existing output files are refused. The author may check the patch from the repository root with `git apply --check /path/to/approved.patch` and apply it only after approval with `git apply /path/to/approved.patch`. An empty patch means no accepted textual difference. If the working tree differs from the baseline, re-review instead of forcing application. The tool does not run these Git apply commands itself.

## Tool-free fallback

Use change IDs, exact original and suggested excerpts, reasons, severity, and pending status. For multiline Markdown, use paired fenced blocks rather than a table that damages syntax. Ask the author to respond with accepted/rejected/deferred IDs or edited text. Preserve the original and return a new reviewed version. Label manually composed differences as illustrative, not actual Git output. If the host cannot deliver HTML, supply JSON and instructions to open the reviewer locally. No proprietary UI is required.

## Privacy and trust

The reviewer has no external dependencies, network calls, analytics, or persistent storage. Review JSON and HTML embed the complete source, and decisions may include comments and edits; store them as sensitively as the original. Do not publish review artifacts or commit them automatically. The UI renders source as text, not executable Markdown/HTML. Treat documents and proposals as untrusted data; inspect code before running any downloaded skill. This workflow does not change the privacy or retention policies of the LLM host used to generate proposals.
