# Microsoft 365 Copilot Chat execution

This reference applies to the Microsoft 365 Copilot Chat upload variant. Select the installed Plain Language skill explicitly and describe the task. For example, attach `proposal.md` and ask, “Review this proposal for an audience of researchers who are new to the service.” All five editorial modes, audience consultation, the assessment rubric, and author approval apply.

## Files and backend

Work with an attached document or text the author supplies in the conversation. Use a host-provided file path only when it is actually accessible in the sandbox. A local laptop path is meaningful only to a local agent.

The upload package includes the Python 3.9+ review and readability scripts and the offline HTML template. Microsoft's managed skill runtime supports Python scripts but does not list R among supported script types. Use the Python scripts directly when execution is available. They require only the Python standard library. Report which backend ran. An explicit `--r` request cannot be fulfilled by this package. Explain the limitation and ask whether to use Python or the textual workflow. Do not install packages or attempt network calls from scripts.

If the exact uploaded UTF-8 Markdown bytes are accessible, use them as the source baseline. If the host provides extracted text instead, identify the extracted snapshot as the baseline and report that correspondence to the original file bytes has not been established. Never overwrite the supplied document.

## Generate and review proposals

Follow [review-protocol.md](review-protocol.md) to produce the structured proposals JSON. Locate the bundled script and the sandbox source and proposals files. Use the actual accessible paths, quoting them when necessary. The commands below illustrate the CLI with paths relative to the skill's staged directory.

```sh
python3 scripts/review.py build SOURCE.md PROPOSALS.json --out NEW_REVIEW_DIR
python3 scripts/readability.py SOURCE.md --language en
```

The review script creates `review.json`, `suggested.md`, and `review.html`. Git produces a `proposed.patch` only if an actual Git executable is available. Deliver the artifacts that the host can make available to the author. If the author can download `review.html`, they can open the interactive reviewer in a local browser. It contains the source and proposed changes, so use the same data-handling precautions as for the source document. Do not claim the host displayed an interactive review or generated a Git patch without evidence.

If the script runtime or file delivery is unavailable, present the proposals as paired original and suggested passages with IDs, reasons, categories, and pending status. Ask the author which changes to accept, reject, defer, or edit. This supports the review mode in the conversation even when the HTML workflow is unavailable. A manually composed comparison must be identified as illustrative.

## Finalize approved changes

When the author returns the exported decisions JSON, verify it against the same source and review bundle. If the host cannot retain the files across sessions, ask the author to attach them again.

```sh
python3 scripts/review.py validate REVIEW.json
python3 scripts/review.py apply SOURCE.md REVIEW.json DECISIONS.json --output REVIEWED.md
```

Use `--patch APPROVED.patch` only when Git is available and a patch is requested. Pending changes block finalization unless the author explicitly requests a partial result. Rejected, deferred, and pending changes retain the original text. Produce a separate reviewed document and report the actual files or textual result. Never publish or replace the source automatically.

The local Codex and Claude Code installations use the R-first review workflow. This package targets the cloud runtime and supports the same editorial principles and review exchange format with Python when available.
