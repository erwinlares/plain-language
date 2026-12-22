# Plain Language development project

This RStudio project is the source of the Codex, Claude Code, and Microsoft 365 Copilot Chat distributions. It starts from the `0.2.0-alpha.2` skill, with the campus introduction in `docs/` and R-based development installation and distribution functions in `R/install_skill.R`. All existing R and Python implementations, schemas, editorial instructions, and tests come from that release.

## Open the project

1. Extract the project archive into your usual projects directory.
2. Open `plain-language.Rproj` in RStudio. The project directory becomes your working directory.
3. Read [SKILL.md](SKILL.md) and [README.md](README.md) to understand the skill and its installation. The [documentation index](docs/README.md) includes the draft introduction for colleagues, and [citation/sources.md](citation/sources.md) records its sources.

The project uses ordinary R scripts. You can open and edit them in RStudio and run the commands below in the RStudio Terminal. The RStudio project is for development. The skill distributions run through their respective agents.

## Set up local development

The source project includes a `renv.lock` file with the recorded R package versions and `.Rprofile` activates `renv`. Open the project in RStudio and restore the development environment when needed.

```r
renv::restore()
```

For an R environment outside the project, install the backend dependencies in the library visible to that runtime.

```r
install.packages(c("jsonlite", "digest", "stringi", "processx"))
```

The installer and release builder use R. Direct installation requires only base R. ZIP distribution also requires the operating system's `zip` command. Python 3.9 or newer is used for the fallback backend and existing automated tests, with no third-party Python packages needed for those operations. Git provides patches and version history. The optional browser smoke test also requires Playwright and Chromium.

The current backend launcher invokes R with `--vanilla`, which skips automatic `.Rprofile` activation of `renv`. The development lockfile records the project environment. The installed skill uses the R installation and libraries available to the invoking agent. For command-line tests, obtain the project library path from `renv::paths$library()` in RStudio and, if needed, export that absolute path as `R_LIBS` in the terminal that runs the agent. Verify access to the packages with the R preflight below. A lockfile records dependencies, while successful R runtime and interoperability tests establish compatibility.

## Test both backends

In RStudio's Terminal, from the project root, run these preflight checks.

```sh
sh scripts/run-backend.sh --r review --check-deps
sh scripts/run-backend.sh --r readability --check-deps
sh scripts/run-backend.sh --python review --check-deps
```

With R and its packages available, the default command selects R. It reports the runtime used. If R fails preflight, the default command selects Python.

```sh
sh scripts/run-backend.sh review build examples/original.md \
  examples/proposals.json --out demo-review \
  --patch-path docs/research-platform.md
```

Open `demo-review/review.html` in a browser. On macOS, run `open demo-review/review.html`. To test the alternative backend, use an explicit flag and a different output directory.

```sh
sh scripts/run-backend.sh --python review build examples/original.md \
  examples/proposals.json --out demo-review-python \
  --patch-path docs/research-platform.md
```

Run the automated tests with the following commands.

```sh
python3 -m unittest discover -s tests -p 'test_*.py' -v
python3 tests/test_r_compat.py
```

The second command specifically requires a functioning R runtime and its dependencies. See [R-PORT-STATUS.md](R-PORT-STATUS.md) and [references/r-backend.md](references/r-backend.md) for the alpha validation status and optional browser tests.

## Install directly from the project

Open `plain-language.Rproj`, then run these commands in the RStudio R console. Source the functions once per session.

```r
source("R/install_skill.R")

install_skill("codex")
install_skill("claude")
install_skill(c("claude", "codex"))
```

Choose the invocation that matches your intended installation. Calling `install_skill()` with no argument selects both Codex and Claude Code. The `llm` argument identifies the agent host. The project defaults to the current working directory. You can supply a different source project and a temporary home directory using `project` and `home`, for example when testing.

You can also invoke the same installer from a terminal in the project root.

```sh
sh scripts/install-skill.sh codex
sh scripts/install-skill.sh claude
sh scripts/install-skill.sh both
```

Omit the argument to install both. The wrapper resolves the project's root from its location in `scripts/` and runs `Rscript --vanilla` with the selected agent names. It installs a copy of the shared skill directly at the appropriate path.

| Agent | Destination |
|---|---|
| `codex` | `~/.agents/skills/plain-language/` |
| `claude` | `~/.claude/skills/plain-language/` |

If a previous version exists, the installer moves it to a uniquely named backup in `~/.agents/skill-backups/` or `~/.claude/skill-backups/` before publishing the staged replacement. The paths of the installation and backup are printed. These backups are outside the agents' skill discovery folders. The function returns the installed paths invisibly. Start a new agent session to discover the installed skill.

Test on a project document with `$plain-language review proposal.md` in Codex or `/plain-language review proposal.md` in Claude Code. R remains the default backend. Use `--r` or `--python` to select a backend explicitly.

### Install new host support

The `.skill_hosts()` function in `R/install_skill.R` defines the supported agents, install locations, archive names, and host-specific configuration choices. Add a host entry and any necessary staging behavior when extending support to another Agent Skills client. Both `install_skill()` and `build_skill()` use that same configuration. Keep `SKILL.md` in portable form and use `agents/openai.yaml` for Codex. The installer adds the Claude Code manual-activation setting to the staged copy of `SKILL.md` and omits `agents/` for Claude Code.

## Build optional ZIP distributions

ZIP files are useful for handing a named release to colleagues. Install locally with `install_skill()` directly. To produce distributable archives, run the following in the R console after sourcing `R/install_skill.R`.

```r
build_skill(c("claude", "codex"))
```

The `output_dir` argument defaults to `file.path(project, "dist")`. The builder creates `dist/` automatically when you run it. You can choose another destination with `output_dir = "releases"` or an absolute path. For the current source version, the output files are:

- `dist/plain-language-0.2.0-alpha.2.zip`
- `dist/plain-language-claude-code-0.2.0-alpha.2.zip`

Both archives contain a top-level `plain-language/` directory with the same resources and the appropriate host-specific settings. The direct installer and archive builder share the staging implementation. The payload contains the canonical skill files from `agents/`, `assets/`, `citation/`, `docs/`, `examples/`, `references/`, `scripts/`, and the runtime tests in `tests/`. The payload also includes `LICENSE` and `CITATION.cff`. The source-project R installer, `scripts/install-skill.sh`, RStudio and renv project settings, development tests, Git metadata, caches and generated releases stay in the development repository. `utils::zip()` uses the system's zip command to create archives.

Update the quoted `metadata.version` in `SKILL.md`, the version and release date in `CITATION.cff`, and the version references in documentation when preparing a new release. The builder derives archive names from that metadata. Generated archives can be rebuilt in the same output directory. The earlier alpha.2 release archives remain available separately. The current development snapshot includes the campus introduction and the new R-based development workflow.

## Build the Microsoft 365 Copilot Chat upload package

Microsoft 365 Copilot Chat uses a ZIP upload instead of a local skills directory. Run the R builder from the source project.

```r
source("R/install_skill.R")
build_skill("m365")
```

The `m365` host configuration generates `dist/plain-language-m365-copilot-0.2.0-alpha.2.zip` with `SKILL.md` at its root. The `.m365_files()` helper selects the supported editorial resources, Python scripts, review template and schemas. `.prepare_m365_skill()` adapts the canonical skill's staged invocation and runtime sections and the staged review-protocol commands for the cloud host. The core editorial instructions and Python implementation are reused. The original `LICENSE` and `CITATION.cff` bytes are copied as `LICENSE.txt` and `CITATION.txt` to meet the documented supported file types.

`install_skill("m365")` reports the upload workflow. Use [Copilot Chat setup](docs/copilot.md) to upload and test the resulting archive. The cloud runtime uses Python when script execution is available. Test file attachment, Python execution, HTML delivery and author-controlled finalization in an eligible Microsoft 365 tenant before claiming end-to-end compatibility.

## Test installation and distribution

Run the following in the RStudio Terminal, from the source project root.

```sh
Rscript --vanilla tests/development/test_install_skill.R
```

This exercises host selection, direct installation into a temporary home directory, configuration differences, preservation of the original installation during an update, equality of distributed source files, preservation of the license and citation files, exclusion of the development-only shell installer, and archive generation when the zip command is available. The Microsoft 365 checks verify root-level packaging, supported file types and attribution files. Your real installed skills are outside the test directory. The installation and packaging tests are prepared for execution on a machine with R. R execution remains pending in the environment where this development snapshot was prepared. A test Microsoft 365 upload archive was assembled from the same manifest and staging instructions, and its packaged Python workflow passed a local review build, validation, selective finalization and readability test without Git.

## Version control

The project includes a `.gitignore` for RStudio session files, caches, and generated outputs. To initialize your own local repository, run `git init` in the project root, then add and commit the project contents. A version tag such as `v0.2.0-alpha.2` identifies a particular source snapshot. Keep your distributed release archives alongside the corresponding tags if you want an exact archive of previous releases.
