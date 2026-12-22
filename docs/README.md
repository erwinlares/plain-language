# Documentation

This directory contains the skill's user and developer documentation.

- [Introduction for campus colleagues (Quarto source)](plain-language-introduction.qmd)
- [Introduction for campus colleagues (Markdown)](plain-language-introduction.md)
- [Rendered introduction (HTML)](plain-language-introduction.html)
- [Installation, invocation, and examples](../README.md)
- [Microsoft 365 Copilot Chat setup](copilot.md)
- [Editorial instructions](../SKILL.md)
- [Backend selection and compatibility](../references/r-backend.md)
- [Review exchange protocol](../references/review-protocol.md)
- [Validation status](../R-PORT-STATUS.md)
- [Preferred software citation](../CITATION.cff)
- [Editorial and technical sources](../citation/sources.md)
- [MIT License](../LICENSE)

Source references live in `citation/`. Editorial instructions and agent-facing resources live in `references/`.

## Render the introduction

The Quarto source is `plain-language-introduction.qmd`. It uses Mermaid diagrams and the reviewer screenshot in `../assets/plain-language-revise.png`. From the source project root, render the document after editing it.

```sh
quarto render docs/plain-language-introduction.qmd --to html
```

Quarto generates the self-contained HTML introduction in this directory. The Markdown introduction offers a text-based version of the same material. Keep both descriptions consistent when updating the installation workflow or release information.
