# Plain Language Skill

<p align="center">
  <img src="assets/logo.png" alt="wareboard. Every piece, every stage." width="180">
</p>

Version 0.2.0-alpha.2 · Portable Agent Skill and local editorial reviewer

Developed by Erwin Lares and released under the [MIT License](LICENSE).

Plain Language helps authors write and review documents with their readers in mind. It combines an AI agent's editorial judgment, established plain-language principles, an R-first computational backend with Python fallback, Git, and a local HTML review interface. The author makes the final editorial decisions.

The skill supports writing, review, assessment, comparison, and explanation. It uses Markdown instructions and the open [Agent Skills format](https://agentskills.io/specification). See [SKILL.md](SKILL.md) for the editorial workflow and [references/review-protocol.md](references/review-protocol.md) for the review format.

## Install and invoke

### Install from the source project

Open `plain-language.Rproj` in RStudio. Run the following in the R console to load the installation and release functions from the development project.

```r
source("R/install_skill.R")
```

Choose the installation that corresponds to your agent.

```r
install_skill("codex")
install_skill("claude")
install_skill(c("claude", "codex"))
```

Choose one of these installation calls. Calling `install_skill()` without arguments installs both host variants.

You can also install from the project root in a terminal using the shell wrapper. It calls the same R installer.

```sh
sh scripts/install-skill.sh codex
sh scripts/install-skill.sh claude
sh scripts/install-skill.sh both
```

Running `sh scripts/install-skill.sh` without an argument installs both. The wrapper requires `Rscript` on your PATH.

The installer uses base R and copies the shared skill files with the appropriate host configuration. Previous installed copies are backed up outside the agent's skill-discovery directory. Run the installer again after editing the source project to update your installed skill. Launch a new agent session after installation.

| Agent | Installed skill location | Explicit invocation |
|---|---|---|
| Codex | `~/.agents/skills/plain-language/` | `$plain-language` |
| Claude Code | `~/.claude/skills/plain-language/` | `/plain-language` |

### Install from a release archive

On macOS or Linux, extract the appropriate ZIP archive into the discovery directory for your agent. Each archive contains the top-level `plain-language/` directory, including the license and preferred citation.

| Agent | Archive for alpha.2 | Extract into |
|---|---|---|
| Codex | `plain-language-0.2.0-alpha.2.zip` | `~/.agents/skills/` |
| Claude Code | `plain-language-claude-code-0.2.0-alpha.2.zip` | `~/.claude/skills/` |

If you maintain the RStudio project and want to share a versioned release, use the following R command after sourcing `R/install_skill.R`.

```r
build_skill(c("claude", "codex"))
```

The release builder uses the system's `zip` command and writes archives to `dist/` by default. Set `output_dir` to choose another destination. The direct installer and the archive builder use the same source files and staging logic. `dist/` holds distributable archives. Agents discover installed skills in the directories listed above.

### Other Agent Skills clients

| Host | Setup and invocation |
|---|---|
| Claude.ai | Where custom Skills are available, upload the canonical ZIP through the Skills interface and explicitly ask to use Plain Language. |
| ChatGPT | Where native Skills are available, use the Skills upload interface. Otherwise provide `SKILL.md` and the relevant Markdown references as context and explicitly request the workflow. |
| Microsoft 365 Copilot Chat | Build and upload the Microsoft 365 skill package. Select the installed skill explicitly. See [Copilot Chat setup](docs/copilot.md). |
| Other agents | Use the host's Agent Skills installation mechanism or provide the editorial instructions and relevant references as context. |

Host capabilities and access vary. See [technical references](citation/sources.md) for the vendor documentation. The full local HTML workflow requires an agent capable of reading and writing files and running the bundled scripts. Native installation and invocation across hosts have yet to be validated in this alpha release.

Plain Language requires an explicit request to activate. The Codex installation includes `agents/openai.yaml`, which requests manual invocation. The Claude Code variant adds `disable-model-invocation: true` to its copy of `SKILL.md`. Both use the same editorial instructions and scripts.

### Microsoft 365 Copilot Chat

From the RStudio source project, generate the upload-specific package.

```r
source("R/install_skill.R")
build_skill("m365")
```

The builder creates `dist/plain-language-m365-copilot-0.2.0-alpha.2.zip` with `SKILL.md` at the archive root. Upload this ZIP in Microsoft 365 Copilot Chat through the skill upload interface, where available. Select the installed skill and attach or paste the source document. Turn off its automatic invocation in Copilot's settings.

The Microsoft 365 package uses the shared editorial framework, review protocol and bundled Python engine. It targets a managed sandbox, with optional HTML artifact delivery and actual Git patches when those capabilities are available. See [Copilot Chat setup and limitations](docs/copilot.md) for the upload procedure and [cloud execution](references/m365-copilot.md) for the review workflow. The R-first local installation workflow applies to Codex and Claude Code.

## Review a document

Open the project containing your Markdown document in your agent and invoke the installed skill. Use this command in Codex.

```text
$plain-language review proposal.md
```

Use this command in Claude Code.

```text
/plain-language review proposal.md
```

The agent asks about the intended audience and establishes the purpose. It proposes edits, explains its reasoning, and generates an HTML review when the necessary tools are available. Open the original and suggested passages side by side, then accept, reject, defer, or edit individual suggestions. The original document is preserved. Use Full document in the interface to see surrounding context or focus on the changed passages.

### Select the review backend

R is the preferred backend. The launcher checks its required dependencies and automatically selects Python when R is unavailable. An explicit `--r` or `--python` selects the corresponding backend. The agent reports the selected runtime and any fallback reason.

Install the R dependencies in your R environment if needed.

```r
install.packages(c("jsonlite", "digest", "stringi", "processx"))
```

The development project includes a `renv.lock` file and activates `renv` through `.Rprofile`. Open the RStudio source project and run `renv::restore()` to restore its recorded R dependencies. The installed skill's backend launcher uses `Rscript --vanilla`, which skips that project activation. Make the required packages available to the R runtime your agent uses. If needed, use `renv::paths$library()` in RStudio to identify the project library and export its absolute path as `R_LIBS` in the terminal before launching the agent. Check R availability before your first review.

```sh
sh scripts/run-backend.sh --r review --check-deps
sh scripts/run-backend.sh --r readability --check-deps
```

Python 3.9 or newer provides the fallback using its standard library. Git is optional and enables patch generation. The HTML reviewer requires a modern browser.

This Codex command selects Python explicitly.

```text
$plain-language review proposal.md --python
```

This Claude Code command selects R explicitly.

```text
/plain-language review proposal --r
```

The agent accepts an exact path or an unambiguous Markdown filename without its extension. See [backend guidance](references/r-backend.md) for dependency checks and direct commands.

### Try the five modes

| Mode | Example in Codex | Purpose |
|---|---|---|
| Write | `$plain-language write a workshop invitation` | Draft new content from a brief and audience. |
| Review | `$plain-language review proposal.md` | Suggest developmental edits and prepare an interactive review. `revise` is an alias. |
| Assess | `$plain-language assess README.md for new researchers` | Identify strengths, issues and priorities. |
| Compare | `$plain-language compare draft-old.md and draft-new.md` | Evaluate versions against audience and purpose. |
| Explain | `$plain-language explain the eligibility section in proposal.md` | Explain an editorial difficulty and possible remedies. |

Replace `$plain-language` with `/plain-language` in Claude Code. See the [documentation index](docs/README.md) for additional guidance.

## Try the reviewer directly

The bundled proposals let you try the HTML interface independently of an LLM. From the skill directory on macOS or Linux, run the following commands.

```sh
sh scripts/run-backend.sh review --check-deps
sh scripts/run-backend.sh review build examples/original.md \
  examples/proposals.json --out demo-review \
  --patch-path docs/research-platform.md
```

To force Python, use `sh scripts/run-backend.sh --python review build ...` with the same arguments and a new output directory. The launcher selects the runtime and forwards its exit status. The agent runs these commands during normal skill invocation.

Open `demo-review/review.html` in a browser. Accept, reject, defer or edit the suggestions. Save your decisions to JSON and export reviewed Markdown. If the original review used R, verify the source and create an approved Git patch with the following command.

```sh
sh scripts/run-backend.sh --r review apply examples/original.md demo-review/review.json \
  ~/Downloads/research-platform.decisions.json \
  --output demo-review/reviewed.md --patch demo-review/approved.patch
```

Use `--python` if Python generated the review. Adjust the decisions filename to the downloaded file and use a new output path. To review your own Markdown through the CLI, ask an LLM to create proposals JSON using the [review protocol](references/review-protocol.md), then run `build`. The scripts perform review mechanics locally.

The following command calculates optional readability diagnostics.

```sh
sh scripts/run-backend.sh readability examples/original.md demo-review/suggested.md --language en
```

English readability formulas and text counts are approximate diagnostics. They do not determine whether a document is acceptable to its audience. For a host without a POSIX shell, [backend guidance](references/r-backend.md) provides direct commands.

## Examine and develop the skill

The editorial instructions are available as Markdown. Start with [SKILL.md](SKILL.md), [principles.md](references/principles.md), [editorial-rules.md](references/editorial-rules.md), and [assessment-rubric.md](references/assessment-rubric.md). You can adapt the rules to your discipline or audience, test the changes on representative documents, and keep your modifications under version control.

The RStudio source project contains `R/install_skill.R` for direct installation and ZIP generation. The terminal wrapper is `scripts/install-skill.sh`. Both installation tools stay in the development project. The computational backends and the R-first launcher are in `scripts/`, the review interface and JSON schemas are in `assets/`, and the editorial references are in `references/`. The installed packages include the shared runtime files, documentation, references, license, and citation metadata. The [documentation index](docs/README.md) links to the campus introduction and instructions for rendering its Quarto source. The [citation directory](citation/sources.md) records the intellectual sources. Developers can consult `DEVELOPMENT.md` in the source project for setup and testing instructions.

When preparing a new release, update `metadata.version` in `SKILL.md`, the version in `CITATION.cff`, and the version references in the documentation. The release builder uses the skill metadata to name the archives. Both `install_skill()` and `build_skill()` include the original `LICENSE` and `CITATION.cff` files in every host variant.

## Test and validation status

From the project root, run:

```sh
python3 -m unittest discover -s tests -p 'test_*.py' -v
```

The selector tests exercise runtime selection, explicit flags, argument forwarding and failure handling. The R interoperability suite skips during discovery when R or required packages are unavailable. To verify it explicitly, run `python3 tests/test_r_compat.py`. The Python regression suite uses the standard library and skips Git-specific checks when Git is unavailable. `tests/browser_smoke.py` provides an optional integration check requiring Playwright and Chromium. `tests/editorial-cases.md` contains cases for evaluating editorial behavior with an LLM.

From the development project, run the R installation and archive-generation tests with:

```sh
Rscript --vanilla tests/development/test_install_skill.R
```

These tests use a temporary home and check both host variants, previous-installation backups, preservation of the license and citation files in installations and ZIP archives, and exclusion of the development-only shell installer. The shell wrapper has passed 11 argument-handling checks with a simulated Rscript. All 17 executable Python and backend-selection tests have passed. The packaged Microsoft 365 Python workflow also passed a local build, validation, selective finalization and readability test with Git unavailable. Live Copilot Chat upload and execution, the R review engine, R installer, release builder and cross-backend interoperability need runtime validation. See [R-PORT-STATUS.md](R-PORT-STATUS.md) for the review-backend validation status.

## Cite this project

If you use Plain Language in research, teaching, professional work or another project, please acknowledge its origin and cite the software.

> Lares, E. (2026). *Plain Language* (Version 0.2.0-alpha.2) [Computer software].

The machine-readable [CITATION.cff](CITATION.cff) provides the preferred citation for this release. The [citation directory](citation/sources.md) identifies the editorial and technical resources that informed the skill.

## License

Plain Language is distributed under the [MIT License](LICENSE). You may use, adapt and redistribute it under those terms. Copies or substantial portions of the software must retain the copyright and permission notices.

## Limitations and privacy

The standalone reviewer displays raw Markdown and applies independent, nonoverlapping proposals. Interdependent edits should be grouped. Browser export uses the embedded source snapshot. The CLI verifies that the source still matches before creating a reviewed copy. Save decisions before closing the review. The interface is currently in English and supports multilingual documents and editorial reasoning.

Review artifacts contain the source text and author comments. Handle them according to the document's privacy needs. The local scripts and reviewer make no external service calls. The choice of LLM host determines the data handling of editorial processing. See [source attribution](citation/sources.md) for the materials and design choices that informed the skill.
