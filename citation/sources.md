# Sources and provenance

The editorial framework was developed from three materials supplied by Erwin Lares in December 2026. The following citations identify their sources where the available evidence permits. The references guide editorial judgment and remain subordinate to factual accuracy, semantic fidelity, audience needs, and the author's decisions.

## Core editorial sources

1. Ridpath, J. R., Greene, S. M., & Wiese, C. J. (2007). *PRISM Readability Toolkit* (3rd ed., version 3 updated April 2008). Group Health Center for Health Studies, Seattle. The section "The Principles of Plain Language" is the source of the pasted excerpt. [Toolkit PDF](https://ovpr.uconn.edu/wp-content/uploads/sites/2557/2014/04/PRISMReadabilityToolkit_ThirdEdv3_042908.pdf). The title, author citation, and excerpt wording were verified against this edition on 2026-12-21. The precise edition of the pasted excerpt is not established. Basis for audience-centered language, conversational style, coherent chunks, visual readability, iterative refinement, readability limitations, and reader testing.
2. *Plain Language Tips*. (n.d.). One-page handout supplied as `m4_plain_language_tips_handout.pdf`. Author and date were not identified from the supplied page. It refers readers to the [UW–Madison University Communications Editing Style Guide](https://editorial-styleguide.umark.wisc.edu/). Basis for audience identification, action-first ordering, direct verbs, simplification, pronouns, active voice, lists, tables, and white space. The exact supplied handout is the source; the linked style guide is a supplemental reference. The PDF is not redistributed in this package.
3. Centers for Medicare & Medicaid Services. (n.d.). *Guidelines for effective writing*. [CMS webpage](https://www.cms.gov/training-education/learn/find-tools-to-help-you-help-others/guidelines-for-effective-writing). The text matches the additional resource supplied by the author; verified on 2026-12-21. Basis for relevance, concise style, lexical consistency, independently meaningful sections and headings, cross-cultural accessibility, scannability, and web-specific information organization.

## Additional resources mentioned in the original materials

These were referred to in the supplied excerpts. The skill's rules were derived from the three core sources above. The following resources provide further context; they were not independently evaluated as editorial-rule sources.

- MAXIMUS Center for Health Literacy. *The Health Literacy Style Manual*. Developed with support from the Robert Wood Johnson Foundation.
- Doak, C. C., Doak, L. G., & Root, J. H. *Teaching Patients with Low Literacy Skills* (2nd ed.).
- Pfizer. *Principles for Clear Health Communication Handbook*.
- CMS. [Writing for the Web (PDF)](https://www.cms.gov/files/document/writing-web.pdf).
- [PlainLanguage.gov](https://www.plainlanguage.gov/).
- [UW–Madison University Communications Editing Style Guide](https://editorial-styleguide.umark.wisc.edu/).

## References for quantitative readability diagnostics

The scripts implement approximate English-language versions of these formulas. The publications are cited here to document their provenance; the skill's tokenizer and syllable approximation are its own heuristics.

- Flesch, R. (1948). A new readability yardstick. *Journal of Applied Psychology, 32*(3), 221–233. [DOI](https://doi.org/10.1037/h0057532).
- Kincaid, J. P., Fishburne, R. P., Jr., Rogers, R. L., & Chissom, B. S. (1975). *Derivation of New Readability Formulas (Automated Readability Index, Fog Count and Flesch Reading Ease Formula) for Navy Enlisted Personnel*. [Technical report](https://stars.library.ucf.edu/istlibrary/56/).

## Author-approved design extensions

The design combines and extends the supplied materials with explicit activation, audience consultation, multilingual and genre adaptation, a priority hierarchy, developmental editing, author approval, non-destructive Git-based comparisons, structured rationales, AI-writing conventions, optional metrics, a qualitative rubric, five modes, accessibility advisories, modular packaging, and a portable offline review interface. The R/Python backends and selection behavior are implementation decisions. The numerical readability targets are contextual guidelines. Git records changes to the text; this file records intellectual provenance.

## Technical sources used for portability and installation research

- [Agent Skills specification](https://agentskills.io/specification) and [client implementation guidance](https://agentskills.io/client-implementation/adding-skills-support).
- [OpenAI Agent Skills](https://developers.openai.com/api/docs/guides/tools-skills), [Build skills](https://developers.openai.com/plugins/build/skills), [Codex skills](https://developers.openai.com/codex/skills), [Skills in ChatGPT](https://help.openai.com/en/articles/20001066-skills-in-chatgpt), [Codex CLI](https://developers.openai.com/codex/cli).
- [Claude custom skills](https://support.claude.com/en/articles/12512198-how-to-create-custom-skills), [Claude Code skills](https://code.claude.com/docs/en/skills), [Claude Code workflow](https://code.claude.com/docs/en/how-claude-code-works).
- [GitHub Copilot CLI agent skills](https://docs.github.com/en/copilot/how-tos/copilot-cli/customize-copilot/add-skills) and [VS Code Agent Skills reference](https://code.visualstudio.com/docs/agents/reference/agent-skills-reference).
- [Microsoft 365 Copilot Chat skills](https://learn.microsoft.com/en-us/plugins/build-copilot-chat-skills), [skills in declarative agents and sandbox tools](https://learn.microsoft.com/en-us/plugins/declarative-agent-skills), [personal skill upload and explicit invocation](https://support.microsoft.com/en-us/microsoft-365-copilot/create-edit-skills-copilot), and [supported document attachments](https://support.microsoft.com/en-us/microsoft-365-copilot/file-formats-supported-by-microsoft-365-copilot). Checked 2026-12-22 for the Microsoft 365 upload variant.
- [OpenCode skills](https://opencode.ai/docs/skills) and [model configuration](https://opencode.ai/docs/models).
- [Ollama quickstart](https://docs.ollama.com/quickstart), [CLI reference](https://docs.ollama.com/cli), and [local-only configuration](https://docs.ollama.com/faq).

Technical references describe host capabilities and were consulted during design and subsequent compatibility discussions. Host availability and installation mechanisms may change. The package's implementation and test evidence determine its validation status.

## Related work

[Related work](related-work.md) records the independent projects and scholarly literature surveyed after the initial implementation. They provide context for its originality and future development. Their code was not integrated into the alpha release.
