---
title: "Plain Language for campus writing"
subtitle: "An author-controlled editing skill for AI agents"
author: "Erwin Lares"
date: "December 2026"
lang: en
---

We spend a great deal of time writing proposals, research documentation, training materials, service announcements, and instructions for our colleagues. How often do we have someone review that writing from the perspective of the intended reader?

I have been developing **Plain Language**, a reusable AI agent skill that helps us write and review documents with our readers in mind. It combines established plain-language principles, an LLM's ability to interpret and revise text, conventional software for processing changes, and an interactive interface where the author decides which suggestions to keep.

I would like to invite colleagues across campus to try it, examine its design, and help improve it. A project README, a workshop invitation, or a short proposal would make a good first document.

## What is a plain-language skill?

Plain language helps readers find, understand, and use the information they need. For a researcher reading technical documentation, that may involve retaining a specialized term and explaining it. For someone applying for a service, it may involve making the eligibility requirements and next step easier to find.

The skill draws on the *PRISM Readability Toolkit*, the Centers for Medicare & Medicaid Services' *Guidelines for effective writing*, and a plain-language tips handout. These informed eight editorial principles, including attention to the audience, preservation of meaning, relevance, linguistic clarity, consistent terminology, information organization, actionability, and accessibility. [PRISM toolkit](https://www.kpwashingtonresearch.org/index.php/about-us/capabilities/research-communications/prism) · [CMS guidelines](https://www.cms.gov/training-education/learn/find-tools-to-help-you-help-others/guidelines-for-effective-writing)

An Agent Skill is a folder of instructions, reference materials, and optional scripts that an AI agent can load when asked to perform a task. Plain Language uses the open Agent Skills format and is packaged for Codex, Claude Code, and Microsoft 365 Copilot Chat. Its editorial instructions are written in Markdown, so they are available for anyone using the skill to read and adapt. [Agent Skills standard](https://agentskills.io/specification)

## How does it fit among existing tools?

Several established and emerging tools address parts of the same problem. The following examples illustrate different approaches to readability, plain-language editing, and human review.

| Tool or research project | What it offers |
|---|---|
| Hemingway Editor | Readability estimates, text statistics, and highlights for difficult sentences and common writing problems. [Guide](https://hemingwayapp.com/help/docs/quick-start-guide) |
| Readability Skill | An Agent Skill with editorial guidance, accessibility recommendations, and a Python script for quantitative text analysis. [Repository](https://github.com/techczech/readability-skill) |
| HHS NOFO Scanner | A workflow for identifying complex portions of funding announcements and offering AI-generated plain-language suggestions for human editors. [Project description](https://www.bloomworks.digital/work/simplifying-complex-documents-with-ai/) |
| Change Review | An Agent Skill for reviewing AI-generated file changes in a browser, applying selected changes, and returning decisions as JSON. [Repository](https://github.com/marinsokol5/change-review) |
| InkSync (Laban et al., 2024) | A research prototype for reviewing executable text edits from LLMs, verifying newly introduced information, and auditing AI-generated content. [Research paper](https://arxiv.org/abs/2309.15337) |

Readability Skill is especially relevant to the instructional and analytical layers of Plain Language. Change Review and InkSync share the focus on author-controlled edits. The NOFO Scanner shows how plain-language review can support an important research-related workflow.

My implementation combines these concerns in a general-purpose, audience-aware editorial skill. Its contributions include the local side-by-side Markdown reviewer, standardized proposals and decisions, and two computational backends designed for interchangeability through a common data format. This combination lets colleagues adapt the editorial instructions and reuse the same review workflow with different agents and runtimes.

The implementation also treats plain-language editing as **developmental editing**. Suggestions can address the structure of a document, missing information, the sequence of ideas, unclear instructions, and accessibility, as well as individual sentences. The author can evaluate the reasoning behind each substantive change and decide whether to use it.

## How the architecture works

The skill combines an LLM, R or Python, Git, and a standalone HTML reviewer. Each component has a specific role.

| Component | Responsibility |
|---|---|
| LLM and `SKILL.md` | Establish the audience and purpose, interpret the editorial principles, read the document, and propose changes with explanations. |
| R or Python | Locate the passages in the original, validate proposals, calculate source and review fingerprints, assemble revised text, render the review, and apply the author's recorded decisions. |
| Git | Generate conventional patches showing the differences between the original and the proposed or approved revision. |
| HTML and JavaScript | Display the original and suggestions side by side, highlight changed words, capture author decisions and comments, and export the reviewed text and decisions. |

The review follows five steps.

1. The author supplies a document and describes its intended audience and purpose.
2. The LLM produces structured proposals containing the original passages, suggested wording, editorial reasons, and issue categories. It can also identify questions or accessibility concerns requiring attention.
3. The selected computational backend checks the proposals against the exact source. It creates a suggested draft, a structured `review.json`, and the HTML review. If Git is available, it also creates `proposed.patch`.
4. The author examines the suggestions in the browser and accepts, rejects, defers, or edits them. Decisions and comments can be saved for another session.
5. The backend validates the saved decisions against the source and creates a reviewed Markdown file. It can also create a Git patch reflecting the accepted changes.

For example, the review might suggest changing “Researchers are required to submit an account request” to “Researchers must submit an account request.” The obligation stays clear, and the author can see and evaluate the reason for the edit.

![The Plain Language review interface shows an original passage on the left and a shorter suggested passage on the right, with word highlights, a reason for the revision, progress counts, and controls for accepting, rejecting, deferring, and editing the proposal.](../assets/plain-language-revise.png)

*The four-change research platform demonstration. This screenshot is from the earlier reviewer, whose HTML template is unchanged in alpha.2. Turn off Full document to focus on the changed passages, or turn it on to see their surrounding context.*

### Deterministic processing with R and Python

I wanted to reserve the LLM for work that benefits from language interpretation and editorial judgment. Conventional software handles file operations, validation, text assembly, highlighting, and comparison. Given the same valid proposals, source, and decisions, these operations follow explicit computational rules.

For local agents, R is the default backend. A small launcher, `scripts/run-backend.sh`, checks whether R and its required packages are available before starting a review. If that check fails, it selects Python. You can explicitly request either backend. Errors during an operation are reported so the author can address them.

For Microsoft 365 Copilot Chat, the upload variant uses the bundled Python scripts in the managed sandbox when execution is available. It works with the files supplied to the conversation and can produce the same review artifacts when the host permits file delivery. Git patches require an available Git executable. If script execution or artifact delivery is unavailable, the agent presents the changes and their reasons in text for author approval.

The two implementations use the same review and decision JSON schemas and the same HTML template. Functions such as `make_review()`, `validate_review()` (or `validate()` in Python), `assemble()`, and `git_patch()` handle the mechanics of review. The optional `readability.R` and `readability.py` scripts estimate English readability and text statistics.

This design reduces the amount of mechanical work assigned to the LLM and may reduce token use. The model still reads the source and uses tokens to reason about editorial changes. Its suggestions can vary between runs, even when the source stays the same. A fixed set of proposals and decisions can be processed repeatedly without additional model calls.

The local reviewer and computational scripts do not call an external AI service. The choice of AI agent and model determines where the editorial processing occurs, so use an appropriate campus-approved environment for the material being reviewed.

**Current status.** This is version `0.2.0-alpha.2`. The Python engine and backend-selection tests have passed, including a local build and finalization. R is the preferred runtime for local agents. The packaged Microsoft 365 Python workflow was also tested locally with Git unavailable. The R review engine, installer, release builder and cross-backend compatibility still need testing on machines with R installed. Live Microsoft 365 upload, skill invocation and sandbox artifact delivery remain pending. Readability measures are optional diagnostics. They do not establish whether a reader understands a text.

## Examine and customize the skill

The instructions are part of the distributed skill. Open its installed `plain-language/` folder in any text editor to see how it works. If you want to develop the skill, open the RStudio source project and edit the shared files there.

| File or folder | What you can examine or change |
|---|---|
| `SKILL.md` | Activation, modes, editorial priorities, author approval, and the overall workflow. |
| `references/principles.md` | The eight plain-language principles. |
| `references/editorial-rules.md` | Wording, sentences, structure, and preservation of meaning. |
| `references/genre-guidelines.md` | Adaptation to academic, technical, web, policy, and other writing, including different languages. |
| `references/accessibility.md` | Guidance on accessible content, presentation, links, and visuals. |
| `references/assessment-rubric.md` | Criteria for evaluating a document and prioritizing issues. |
| `references/alternative-wording.md` | Examples of simpler expressions. |
| `scripts/` and `assets/` | The R and Python implementations, JSON schemas, and HTML interface. |
| `citation/` | Editorial sources, BibTeX records, technical references, and related research. |
| `docs/` | Documentation index and future user and developer guides. |
| `tests/` | Software tests and examples for evaluating the skill's editorial behavior. |
| `R/install_skill.R` and `scripts/install-skill.sh` (source project) | R installation and release functions, with a terminal wrapper for direct installation. |
| `LICENSE` and `CITATION.cff` | MIT license and preferred software citation. |

Start by reading `SKILL.md` and the editorial rules. The priority order places factual accuracy and preservation of meaning ahead of brevity or a reading-grade target. Preferences for sentence length, headings, active voice, and everyday words are flexible. They should fit the audience and medium.

You can customize the skill for your discipline, department, or publication. For example, add terminology guidance for your research community, incorporate a campus editorial style guide, or specify how you want links and accessibility recommendations handled. Edit a copy of the Markdown instructions and test the changes on representative documents. Keep your modifications under version control so you can compare their effects and recover earlier versions. For a single review, you can also add instructions directly to your request, such as asking the agent to retain disciplinary terminology and define it at first use.

## Try the five modes

The skill supports five modes. The examples below use Codex syntax. In Claude Code, replace `$plain-language` with `/plain-language`. Open the project containing your documents in the local agent, then enter the command in the conversation. In Microsoft 365 Copilot Chat, select the installed skill, attach or paste the document, and ask for the corresponding mode using ordinary language.

### 1. Write

Ask for a new draft based on your brief, audience, and purpose.

```text
$plain-language write a short workshop invitation for graduate
students who are new to research computing. Ask me for missing
logistical details and draft the invitation in Markdown.
```

Expect a draft that identifies necessary missing information and matches the intended readers. You can refine it through further conversation.

### 2. Review (revise)

Ask for a developmental edit of an existing document.

```text
$plain-language review proposal.md
```

Tell the agent who will read the proposal and what you want them to understand or do. It will propose changes, explain their rationale, and generate an annotated HTML review when the required tools are available. The original is preserved, and you approve the changes individually. `revise` is an alias for `review`.

This Claude Code command selects Python explicitly.

```text
/plain-language review proposal.md --python
```

### 3. Assess

Ask for feedback on a document while deciding what to revise yourself.

```text
$plain-language assess README.md for researchers using this
software for the first time. Prioritize barriers to getting started.
```

Expect a qualitative assessment with strengths, specific problems, their locations, and priorities. The agent can include accessibility advice and optional readability diagnostics.

### 4. Compare

Evaluate two versions intended for the same audience.

```text
$plain-language compare instructions-old.md and instructions-new.md.
The audience is researchers requesting access to a campus service.
Which changes improve comprehension or introduce ambiguity?
```

Expect a reasoned comparison of the versions against the stated purpose and editorial principles, including any changes in meaning or requirements.

### 5. Explain

Explore why an aspect of writing creates difficulty for readers.

```text
$plain-language explain why the eligibility section in proposal.md
might be confusing to first-time applicants. Give two examples
of how I could clarify it.
```

Expect an explanation of the problem, its likely effect on readers, and possible remedies. This mode can also support learning about plain-language principles.

## Get started on your computer

The development project is the single source of the skill. You can maintain it in RStudio and install local copies for Codex or Claude Code, or build an upload package for Microsoft 365 Copilot Chat. The editorial rules, review protocol and browser interface are shared. Each host has its own installation and runtime arrangement.

### Install directly from the source project

Extract the development project into your usual projects folder and open `plain-language.Rproj` in RStudio. Run one of the following installation calls in the R console after loading the installer.

```r
source("R/install_skill.R")
install_skill("codex")
install_skill("claude")
install_skill(c("claude", "codex"))
```

You can also run the shell wrapper from the project root in a terminal.

```sh
sh scripts/install-skill.sh codex
sh scripts/install-skill.sh claude
sh scripts/install-skill.sh both
```

The shell wrapper invokes the same R installer. Both forms default to installing for both agents when called without a selection. Previous installed copies are backed up outside the agents' skill-discovery directories. Start a new agent session after installation and run the installer again whenever you want to update the installed skill from the source project.

### Install a local release archive

On macOS or Linux, extract the appropriate archive into the skill directory for your agent.

| Agent | Package | Installation directory |
|---|---|---|
| Codex | `plain-language-0.2.0-alpha.2.zip` | `~/.agents/skills/` |
| Claude Code | `plain-language-claude-code-0.2.0-alpha.2.zip` | `~/.claude/skills/` |

Each archive contains a top-level `plain-language/` folder with the skill, license, and citation metadata. If you maintain the source project, use `build_skill()` in R to generate optional release archives for sharing. These archives are written to the project's `dist/` folder by default.

### Install in Microsoft 365 Copilot Chat

From the RStudio source project, build the upload variant for Microsoft 365 Copilot Chat.

```r
source("R/install_skill.R")
build_skill("m365")
```

Upload the resulting `dist/plain-language-m365-copilot-0.2.0-alpha.2.zip` in the Copilot skill upload interface. The ZIP contains `SKILL.md` at its root, the shared editorial references, Python backend, HTML review template and JSON schemas. Personal skill uploads require an eligible Microsoft Copilot (Premium) account.

Select the installed Plain Language skill explicitly, turn off automatic invocation in its settings, and attach or paste the document. Ask for a mode, such as “Review the attached proposal for researchers unfamiliar with the service.” See the [Microsoft 365 Copilot Chat setup guide](copilot.md) for the upload procedure, download options and validation status.

### Prepare the review backend

To use R, install the review dependencies in your R environment.

```r
install.packages(c("jsonlite", "digest", "stringi", "processx"))
```

The RStudio development project uses `renv` and includes a lockfile. Developers can run `renv::restore()` in the source project to restore its recorded dependencies. The review launcher uses `Rscript --vanilla`, so ensure that the R runtime available to your agent can access the required packages. See the [installation and backend guidance](../README.md#select-the-review-backend).

Python 3.9 or newer provides the fallback using its standard library. Git enables patch generation. The local review workflow requires an agent with access to the Markdown files and a browser for the HTML interface. The Microsoft 365 upload variant uses Python when the cloud sandbox permits execution.

### Try the bundled demonstration

You can open the HTML reviewer using the supplied example proposals without invoking an LLM. Run the following commands from within the installed `plain-language/` directory.

```sh
sh scripts/run-backend.sh review --check-deps
sh scripts/run-backend.sh review build examples/original.md \
  examples/proposals.json --out demo-review \
  --patch-path docs/research-platform.md
```

Open `demo-review/review.html` in your browser, for example with `open demo-review/review.html` on macOS or `xdg-open demo-review/review.html` on Linux. This generates the four-change demonstration pictured above. Use a fresh output directory if you run the demo again. To recreate the screenshot, open the review at a desktop window size of about 1280 × 1000 pixels and capture the review progress and first proposal. Save it as `assets/plain-language-revise.png` in the source project. This document lives in `docs/`.

## Cite and share Plain Language

I welcome reuse and adaptation under the [MIT License](../LICENSE). If you use the skill for research, teaching, or professional work, please acknowledge its origin by citing it.

> Lares, E. (2026). *Plain Language* (Version 0.2.0-alpha.2) [Computer software].

The [CITATION.cff](../CITATION.cff) file records the preferred citation. The [citation directory](../citation/sources.md) documents the editorial principles and other resources that informed the project. Each distribution includes the license and citation files. The Microsoft 365 upload uses `.txt` versions to meet the supported file formats.

## Join the pilot

I would welcome feedback from researchers, instructors, technical staff, and campus communicators. Try the skill on a document you would normally ask a colleague to review. Which suggestions did you accept? Did the explanations help you make decisions? Did the review preserve the technical meaning and your voice? What would make it more useful in your work?

I would also like to test the R backend with colleagues who use R regularly and explore how the skill behaves across different AI agents and models. The aim is to build a reusable resource whose editorial principles are visible, whose computational behavior can be tested, and whose final decisions belong to the author.
