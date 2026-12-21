# Related work

The following sources were surveyed after the initial development of Plain Language for a comparison of editorial approaches, review protocols, and agent portability. They are reference material for future evaluation, not sources of code incorporated into the current skill. See `references.bib` for bibliographic records of the scholarly publications.

## Research publications

- Du et al. (2022), [Read, Revise, Repeat](https://aclanthology.org/2022.in2writing-1.14/). Human-in-the-loop iterative editing with acceptance and rejection of proposals. [Code and data](https://github.com/vipulraheja/IteraTeR).
- Schick et al. (2022), [PEER: A Collaborative Language Model](https://arxiv.org/abs/2208.11663). A model trained to propose, revise, and explain edits.
- Poupet et al. (2023), [An automated tool with human supervision to adapt difficult texts into Plain Language](https://aclanthology.org/2023.tsar-1.13/). Human-approved French plain-language simplification.
- Laban et al. (2024), [Beyond the Chat: Executable and Verifiable Text-Editing with LLMs](https://doi.org/10.1145/3654777.3676419). Structured executable edits, author review, and auditing. [InkSync code](https://github.com/SalesforceAIResearch/inksync).
- Arnold and Kim (2025), [Interaction-Required Suggestions for Control, Ownership, and Awareness in Human-AI Co-Writing](https://kenarnold.org/pubs/enact-edits/). Interaction techniques to support author agency.

## Applications and Agent Skills

| Project | Relevance |
|---|---|
| [HHS NOFO Scanner](https://github.com/HHS/simpler-grants-nofo-scanner) · [Bloom Works description](https://www.bloomworks.digital/work/simplifying-complex-documents-with-ai/) | Readability metrics and human-supervised plain-language proposals for funding notices. |
| [Change Review](https://github.com/marinsokol5/change-review) | Browser review, JSON decisions, selective application and integrity checks. |
| [Critique Clarity](https://github.com/product-on-purpose/critique-skills) | Rubric-based assessment, scripted checks, structured findings and published evaluations. |
| [Readability Skill](https://github.com/techczech/readability-skill) | Readability, accessibility and quantitative text diagnostics. |
| [Code Review Claude Skill](https://github.com/yuenshingyan/code-review-claude-skill) | HTML side-by-side visual review, Git and script-based processing. |
| [Plain Language by David A. Mitchell](https://github.com/davidamitchell/Skills/tree/main/plain-language) | Plain-language editing instructions and audience adaptation. |
| [Anthropic DOCX Skill](https://github.com/anthropics/skills/tree/main/skills/docx) | Word document tracked changes and validation. |
| [Plain Writing Skill](https://github.com/docwriter-org/plain-writing-skill) | Plain-style editorial instructions and evaluation materials. |
| [GitHub Docs readability editor](https://github.com/github/docs/blob/main/.github/agents/readability-editor.md) | Plain-language review for Markdown documentation. |
| [DocWriter](https://github.com/docwriter-org/docwriter) | Local Markdown editing with an agent and author-reviewed changes. |
| [Skribe](https://github.com/devtunehq/skribe) | Agent Skills, local models and reviewable Markdown differences. |
| [OpenWriter](https://github.com/travsteward/openwriter) | Markdown with agent proposal review, MCP and Git synchronization. |
| [ChangeDown](https://github.com/hackerbara/changedown) | Tracked Markdown changes with rationales and author attribution. |
| [Tether MD](https://github.com/tether-md/tether-md) | Anchored suggestions and author-approved changes. |
| [Draftwatch](https://www.mikekonczal.com/draftwatch.html) | Git-backed word-level review of writing. |
| [Readability for Agents](https://github.com/alesdrobysh/readability-agents) | Scripted quantitative diagnostics and LLM rewriting. |
| [JetRedline](https://github.com/jet52/jetredline) | Legal editorial review, Python tooling, tracked changes and HTML reports. |

The survey relied on public documentation, source listings, and publication abstracts or paper excerpts. The projects were not installed or independently run. No claim of being the first solution in this field or of superior performance follows from the survey.
