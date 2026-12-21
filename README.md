# Plain Language

Version 0.2.0-alpha.2 · Portable Agent Skill and local editorial reviewer

A human-in-the-loop developmental editing workflow for Markdown. Use it explicitly to write, review (or revise), assess, compare, or explain content. The author decides what changes. Start with [SKILL.md](SKILL.md) for instructions, and [references/review-protocol.md](references/review-protocol.md) for the review format.

## Install and invoke

The canonical folder uses the Agent Skills standard. No vendor API or network connection is needed by the local reviewer. Installation and invocation depend on the host; an identical slash command is not guaranteed.

| Host | Setup | Explicit invocation |
|---|---|---|
| Codex | Copy the entire `plain-language/` directory into `.agents/skills/` in a project or `~/.agents/skills/` for user scope. | `$plain-language` or select from `/skills`. |
| Claude Code | Copy into `.claude/skills/` in a project or `~/.claude/skills/` for user scope. For strict manual activation, use the Claude Code variant described below. | `/plain-language` |
| Claude.ai | Where custom Skills are available, upload the canonical ZIP through the Skills interface. | Explicitly ask to use plain-language. |
| ChatGPT | Where native Skills are available, Plugins → Skills → Add → Upload from your computer. Otherwise provide `SKILL.md` and the relevant Markdown reference files as context and explicitly request the workflow. | Explicitly ask to use plain-language; host syntax may vary. |
| Other agents | Install the folder using the host's Agent Skills mechanism, or provide `SKILL.md` and the relevant references as context. | Explicitly ask to use plain-language. |

OpenAI's current Help Center lists native ChatGPT Skills for eligible Business, Enterprise, Healthcare, and Edu users; do not assume access on other plans. Codex availability is separate. Claude availability also depends on plan, settings, and surface. See [sources](citation/sources.md) for vendor documentation. No live installation has been tested in this release.

The canonical skill's description and body require explicit invocation. `agents/openai.yaml` additionally requests no implicit invocation in supporting OpenAI hosts. For Claude Code, add `disable-model-invocation: true` to the YAML front matter of the installed `SKILL.md` (or use the distributed Claude Code variant). This is a host-specific extension, not a required field of the portable standard. Other hosts may still select the skill implicitly; the instruction requires the agent to refrain from running it without an explicit request. Host-level enforcement cannot be guaranteed everywhere.

## Review a document

Open the project in your agent and invoke the installed skill. For Codex:

```text
$plain-language review proposal.md
$plain-language review proposal.md --python
```

For Claude Code:

```text
/plain-language review proposal.md
/plain-language review proposal --python
```

`review` is the main revision mode. `revise` remains an alias. The agent accepts an exact path or an unambiguous Markdown filename without its extension. It asks about the intended audience and establishes the purpose, then proposes edits and generates the HTML review. The author approves changes individually.

R is the preferred backend. The skill selects Python automatically if the R runtime or its dependencies are unavailable. `--python` and `--r` explicitly select a backend. Both flags are supported by the skill; the agent handles them as invocation arguments. The backend and any fallback reason are reported.

Install R dependencies once in your R environment if needed:

```r
install.packages(c("jsonlite", "digest", "stringi", "processx"))
```

Python 3.9+ requires no external packages. Git is optional for patches. The HTML reviewer requires a modern browser. R execution and cross-backend equivalence have yet to be validated; see [validation status](R-PORT-STATUS.md) and [backend guidance](references/r-backend.md).

## Try the reviewer directly

From the installed skill directory on macOS/Linux, run:

```sh
sh scripts/run-backend.sh review --check-deps
sh scripts/run-backend.sh review build examples/original.md examples/proposals.json --out demo-review --patch-path docs/research-platform.md
```

To force Python, use `sh scripts/run-backend.sh --python review build ...` with the same arguments and a new output directory. The launcher chooses the runtime before invoking the operation and forwards its exit status. The agent handles these commands during normal skill invocation.

Open `demo-review/review.html` locally. Accept, reject, defer, or edit each suggestion. Save decisions to JSON and export reviewed Markdown. If the original review used R, you can also verify the source and create a Git patch with:

```sh
sh scripts/run-backend.sh --r review apply examples/original.md demo-review/review.json \
  ~/Downloads/research-platform.decisions.json \
  --output demo-review/reviewed.md --patch demo-review/approved.patch
```

Use `--python` instead if the review used Python. Adjust the decisions path to the downloaded file. The output path must be new. To use your own Markdown, ask an LLM to create the proposals JSON according to the review protocol, then run `build`. The scripts do not call an LLM or generate editorial suggestions themselves.

Optional diagnostics:

```sh
sh scripts/run-backend.sh readability examples/original.md demo-review/suggested.md --language en
```

English formulas are approximate; for other languages they are disabled. Counts are also heuristic. No metric is an acceptance threshold. For a host without a POSIX shell, [backend guidance](references/r-backend.md) provides direct commands.

## Documentation and citations

See the [documentation index](docs/README.md) and [citation directory](citation/sources.md) for the editorial sources, the bibliography, technical references, and the related-work survey.

## Test

```sh
python3 -m unittest discover -s tests -p 'test_*.py' -v
```

The backend selector tests exercise runtime selection, explicit flags, argument forwarding, and failure handling. The R interoperability suite is included in discovery and skips if R or its dependencies are missing. To require it, run `python3 tests/test_r_compat.py` directly; missing R or dependencies causes a nonzero exit. The original Python unit suite uses only the standard library and skips Git-specific checks if Git is missing. `tests/browser_smoke.py` is an optional integration check requiring Playwright and Chromium. `tests/editorial-cases.md` defines behavioral cases for manual LLM evaluations; those cases are not automated or claimed to pass on every host.

## Limitations and privacy

The standalone reviewer is not a native editor plugin. It uses raw Markdown, not rendered preview, and applies independent, nonoverlapping proposals. Complex dependent changes must be grouped. Browser export uses the embedded snapshot; the CLI verifies the current source before creating a reviewed copy. The reviewer does not write directly to the source, generate a Git patch in the browser, or synchronize with a remote service. Save decisions before closing. The interface is in English; document content and editorial reasoning may be multilingual. The skill itself is multilingual, not a translation tool.

Review artifacts contain source text and author comments. Keep them private as appropriate. This package contains no API keys or external service calls. The LLM host's data handling is separate. See [source attribution](citation/sources.md) for the supplied materials and design extensions.
